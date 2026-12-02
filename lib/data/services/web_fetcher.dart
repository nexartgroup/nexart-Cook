import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

enum WebFetchError {
  /// Keine Verbindung (Flugmodus, kein Netz, DNS-Fehler).
  offline,
  timeout,
  invalidUrl,

  /// Server hat mit einem Fehlerstatus geantwortet.
  httpError,
  tooLarge,
  notHtml,
  secureConnectionFailed,
}

class WebFetchException implements Exception {
  const WebFetchException(this.error, {this.statusCode});

  final WebFetchError error;
  final int? statusCode;

  @override
  String toString() =>
      'WebFetchException($error${statusCode == null ? '' : ', $statusCode'})';
}

/// Lädt eine Webseite für den Rezeptimport. Wird ausschließlich durch eine
/// ausdrückliche Aktion des Benutzers aufgerufen; es werden keine Daten
/// gesendet außer der Anfrage selbst.
abstract interface class WebFetcher {
  Future<String> fetchHtml(String url);
}

class HttpWebFetcher implements WebFetcher {
  HttpWebFetcher({
    this.timeout = const Duration(seconds: 15),
    this.maxBytes = 4 * 1024 * 1024,
  });

  final Duration timeout;
  final int maxBytes;

  /// Normalisiert Benutzereingaben ("example.com/rezept" → https-URL).
  static Uri? parseUrl(String input) {
    var text = input.trim();
    if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
    if (!text.contains('://')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
      return null;
    }
    if (uri.host.isEmpty || !uri.host.contains('.')) return null;
    return uri;
  }

  @override
  Future<String> fetchHtml(String url) async {
    final uri = parseUrl(url);
    if (uri == null) throw const WebFetchException(WebFetchError.invalidUrl);
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..userAgent = 'Mozilla/5.0 (Android) neXart-cook/1.0';
    try {
      return await _fetch(client, uri).timeout(timeout * 2);
    } on WebFetchException {
      rethrow;
    } on TimeoutException {
      throw const WebFetchException(WebFetchError.timeout);
    } on HandshakeException {
      throw const WebFetchException(WebFetchError.secureConnectionFailed);
    } on TlsException {
      throw const WebFetchException(WebFetchError.secureConnectionFailed);
    } on SocketException {
      throw const WebFetchException(WebFetchError.offline);
    } on HttpException {
      throw const WebFetchException(WebFetchError.httpError);
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _fetch(HttpClient client, Uri uri) async {
    final request = await client.getUrl(uri);
    request.followRedirects = true;
    request.maxRedirects = 5;
    request.headers.set(
      HttpHeaders.acceptHeader,
      'text/html,application/xhtml+xml',
    );
    request.headers.set(HttpHeaders.acceptLanguageHeader, 'de,en;q=0.8');
    final response = await request.close();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw WebFetchException(
        WebFetchError.httpError,
        statusCode: response.statusCode,
      );
    }
    final contentType = response.headers.contentType;
    if (contentType != null &&
        !(contentType.mimeType.contains('html') ||
            contentType.mimeType.contains('xml'))) {
      throw const WebFetchException(WebFetchError.notHtml);
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
      if (builder.length > maxBytes) {
        throw const WebFetchException(WebFetchError.tooLarge);
      }
    }
    final bytes = builder.takeBytes();
    final charset = contentType?.charset?.toLowerCase();
    if (charset == 'iso-8859-1' ||
        charset == 'latin1' ||
        charset == 'windows-1252') {
      return latin1.decode(bytes);
    }
    return utf8.decode(bytes, allowMalformed: true);
  }
}
