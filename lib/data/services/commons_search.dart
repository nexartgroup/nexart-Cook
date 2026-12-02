import 'dart:convert';

import '../../domain/products/online_photo.dart';
import '../../domain/products/product_query.dart';
import 'http_get.dart';

enum PhotoSearchError {
  offline,
  timeout,
  secureConnectionFailed,
  rateLimited,
  serverError,
  unexpectedResponse,
}

class PhotoSearchException implements Exception {
  const PhotoSearchException(this.error, {this.statusCode});

  final PhotoSearchError error;
  final int? statusCode;

  @override
  String toString() =>
      'PhotoSearchException($error${statusCode == null ? '' : ', $statusCode'})';
}

/// Sucht freie Fotos (zu Zutaten und Gerichten). Wird ausschließlich nach
/// ausdrücklicher Aktion des Benutzers aufgerufen; es gehen nur die
/// Suchwörter hinaus. Wirft [PhotoSearchException].
abstract interface class CommonsSearch {
  Future<List<OnlinePhoto>> search(String query);
}

/// Wikimedia Commons über die offene MediaWiki-API, ohne Anmeldung. Jedes Foto
/// trägt eine freie Lizenz, deren Namensnennung die App mitspeichert.
class WikimediaCommonsSearch implements CommonsSearch {
  WikimediaCommonsSearch({
    Uri? baseUrl,
    this.timeout = const Duration(seconds: 15),
    this.maxBytes = 1024 * 1024,
    String? userAgent,
  }) : baseUrl = baseUrl ?? Uri.parse('https://commons.wikimedia.org/'),
       userAgent = userAgent ?? appUserAgent;

  static const int resultLimit = 24;

  /// Breiten, die Wikimedia für Vorschaubilder anbietet: klein für die
  /// Auswahl, groß für das Rezept.
  static const int thumbnailWidth = 330;
  static const int imageWidth = 960;

  static const String source = 'Wikimedia Commons';

  final Uri baseUrl;
  final Duration timeout;
  final int maxBytes;
  final String userAgent;

  @override
  Future<List<OnlinePhoto>> search(String query) async {
    final words = ProductQuery(query);
    if (words.isEmpty) return const <OnlinePhoto>[];
    final uri = baseUrl
        .resolve('w/api.php')
        .replace(
          queryParameters: <String, String>{
            'action': 'query',
            'format': 'json',
            'formatversion': '2',
            'generator': 'search',
            'gsrsearch': '${words.terms.join(' ')} filetype:bitmap',
            'gsrnamespace': '6',
            'gsrlimit': '$resultLimit',
            'prop': 'imageinfo',
            'iiprop': 'url|size|mime|extmetadata',
            'iiurlwidth': '$thumbnailWidth',
            'iiextmetadatafilter': 'LicenseShortName|Artist',
          },
        );
    final HttpGetResult result;
    try {
      result = await httpGet(
        uri,
        userAgent: userAgent,
        timeout: timeout,
        maxBytes: maxBytes,
        accept: 'application/json',
        allow: (target) => target.host == baseUrl.host,
      );
    } on HttpGetException catch (e) {
      throw PhotoSearchException(switch (e.failure) {
        HttpFailure.offline => PhotoSearchError.offline,
        HttpFailure.timeout => PhotoSearchError.timeout,
        HttpFailure.secureConnectionFailed =>
          PhotoSearchError.secureConnectionFailed,
        HttpFailure.protocol => PhotoSearchError.unexpectedResponse,
      });
    }
    if (!result.isOk) {
      throw PhotoSearchException(
        result.status == 429
            ? PhotoSearchError.rateLimited
            : (result.status >= 500
                  ? PhotoSearchError.serverError
                  : PhotoSearchError.unexpectedResponse),
        statusCode: result.status,
      );
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(result.bytes, allowMalformed: true));
    } on FormatException {
      throw PhotoSearchException(
        PhotoSearchError.unexpectedResponse,
        statusCode: result.status,
      );
    }
    if (json is! Map<String, Object?> || json.containsKey('error')) {
      throw PhotoSearchException(
        PhotoSearchError.unexpectedResponse,
        statusCode: result.status,
      );
    }
    return parse(json);
  }

  /// Liest die Antwort der API, in der Reihenfolge der Suche.
  static List<OnlinePhoto> parse(Map<String, Object?> json) {
    final query = json['query'];
    // Ohne Treffer fehlt "query" ganz.
    if (query is! Map<String, Object?>) return const <OnlinePhoto>[];
    final pages = query['pages'];
    if (pages is! List) return const <OnlinePhoto>[];
    final found = <(int, OnlinePhoto)>[];
    for (final page in pages.whereType<Map<String, Object?>>()) {
      final infos = page['imageinfo'];
      if (infos is! List || infos.isEmpty) continue;
      final info = infos.first;
      if (info is! Map<String, Object?>) continue;
      final mime = info['mime'];
      if (mime != 'image/jpeg' && mime != 'image/png' && mime != 'image/webp') {
        continue;
      }
      final thumb = _withoutQuery(info['thumburl']);
      final original = _withoutQuery(info['url']);
      if (thumb == null || original == null) continue;
      final meta = info['extmetadata'];
      String? value(String key) {
        final entry = meta is Map<String, Object?> ? meta[key] : null;
        final text = entry is Map<String, Object?> ? entry['value'] : null;
        return text is String ? _plainText(text) : null;
      }

      final license = value('LicenseShortName');
      // Ohne Lizenzangabe lässt sich das Foto nicht korrekt nennen.
      if (license == null) continue;
      final width = (info['width'] as num?)?.toInt() ?? 0;
      final large = width > imageWidth
          ? thumb.replaceFirst('/${thumbnailWidth}px-', '/${imageWidth}px-')
          : original;
      final title = (page['title'] as String? ?? '')
          .replaceFirst(RegExp(r'^File:'), '')
          .replaceFirst(RegExp(r'\.[A-Za-z]{3,4}$'), '')
          .replaceAll('_', ' ')
          .trim();
      final link = _withoutQuery(info['descriptionurl']);
      found.add((
        (page['index'] as num?)?.toInt() ?? found.length,
        OnlinePhoto(
          title: title,
          thumbnailUrl: thumb,
          imageUrl: large,
          credit: <String>[
            ?value('Artist'),
            license,
            source,
            ?link,
          ].join(', '),
        ),
      ));
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return <OnlinePhoto>[for (final f in found) f.$2];
  }

  /// Ohne die Zählparameter (`utm_...`), die Wikimedia anhängt.
  static String? _withoutQuery(Object? url) {
    if (url is! String || url.isEmpty) return null;
    final cut = url.indexOf('?');
    return cut < 0 ? url : url.substring(0, cut);
  }

  /// Die Urheberangabe kommt als HTML.
  static String? _plainText(String html) {
    var text = html
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.length > 80) text = '${text.substring(0, 77)}...';
    return text.isEmpty ? null : text;
  }
}
