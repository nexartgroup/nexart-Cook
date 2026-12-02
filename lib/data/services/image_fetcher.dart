import 'dart:typed_data';

import 'http_get.dart';

/// Das Foto konnte nicht geladen werden.
class ImageFetchException implements Exception {
  const ImageFetchException({this.offline = false});

  /// Keine Verbindung (statt eines Fehlers der Quelle).
  final bool offline;

  @override
  String toString() => 'ImageFetchException(offline: $offline)';
}

/// Lädt Fotos aus den offenen Quellen. Wirft [ImageFetchException].
abstract interface class ImageFetcher {
  Future<Uint8List> fetch(String url);
}

/// Lädt nur Bilder von den Servern von Open Food Facts und Wikimedia, nur
/// verschlüsselt und mit begrenzter Größe. Zuletzt geladene Bilder bleiben im
/// Arbeitsspeicher, damit Listen beim Blättern nicht erneut laden.
class HttpImageFetcher implements ImageFetcher {
  HttpImageFetcher({
    bool Function(Uri uri)? allow,
    this.timeout = const Duration(seconds: 20),
    this.maxBytes = 8 * 1024 * 1024,
    this.cacheBytes = 16 * 1024 * 1024,
    String? userAgent,
  }) : allow = allow ?? isTrustedPhotoUrl,
       userAgent = userAgent ?? appUserAgent;

  static const Set<String> hosts = <String>{
    'images.openfoodfacts.org',
    'upload.wikimedia.org',
    'thumb.wikimedia.org',
  };

  static bool isTrustedPhotoUrl(Uri uri) =>
      uri.scheme == 'https' && hosts.contains(uri.host);

  final bool Function(Uri uri) allow;
  final Duration timeout;
  final int maxBytes;
  final int cacheBytes;
  final String userAgent;

  final Map<String, Uint8List> _cache = <String, Uint8List>{};
  int _cached = 0;

  @override
  Future<Uint8List> fetch(String url) async {
    final known = _cache[url];
    if (known != null) return known;
    final uri = Uri.tryParse(url);
    if (uri == null || !allow(uri)) throw const ImageFetchException();
    final HttpGetResult result;
    try {
      result = await httpGet(
        uri,
        userAgent: userAgent,
        timeout: timeout,
        maxBytes: maxBytes,
        accept: 'image/jpeg,image/png,image/webp,image/*;q=0.8',
        allow: allow,
      );
    } on HttpGetException catch (e) {
      throw ImageFetchException(
        offline:
            e.failure == HttpFailure.offline ||
            e.failure == HttpFailure.timeout,
      );
    }
    if (!result.isOk ||
        result.bytes.isEmpty ||
        !(result.mimeType ?? '').startsWith('image/')) {
      throw const ImageFetchException();
    }
    _remember(url, result.bytes);
    return result.bytes;
  }

  void _remember(String url, Uint8List bytes) {
    if (bytes.length > cacheBytes ~/ 4) return;
    while (_cache.isNotEmpty && _cached + bytes.length > cacheBytes) {
      _cached -= _cache.remove(_cache.keys.first)!.length;
    }
    _cache[url] = bytes;
    _cached += bytes.length;
  }
}
