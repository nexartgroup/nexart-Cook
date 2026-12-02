import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../core/app_info.dart';

/// Name und Version der App und die Adresse des Projekts, damit die Betreiber
/// der offenen Dienste wissen, wer anfragt (so verlangen es ihre Regeln).
String get appUserAgent =>
    'neXart-cook/${AppInfo.version} (Android; https://nexart.de)';

enum HttpFailure {
  /// Keine Verbindung (Flugmodus, kein Netz, DNS-Fehler).
  offline,
  timeout,
  secureConnectionFailed,

  /// Antwort größer als erlaubt, zu viele oder verbotene Weiterleitungen,
  /// kaputtes HTTP.
  protocol,
}

class HttpGetException implements Exception {
  const HttpGetException(this.failure);

  final HttpFailure failure;

  @override
  String toString() => 'HttpGetException($failure)';
}

class HttpGetResult {
  const HttpGetResult({
    required this.status,
    required this.bytes,
    this.mimeType,
  });

  final int status;
  final Uint8List bytes;

  /// `image/jpeg`, `application/json` ...
  final String? mimeType;

  bool get isOk => status >= 200 && status < 300;
}

/// Ein einzelner Abruf mit Zeitlimit und Größengrenze. Weiterleitungen werden
/// nur verfolgt, wenn [allow] das Ziel erlaubt. Wirft [HttpGetException].
Future<HttpGetResult> httpGet(
  Uri uri, {
  required String userAgent,
  required Duration timeout,
  required int maxBytes,
  String accept = '*/*',
  bool Function(Uri uri)? allow,
  int maxRedirects = 3,
}) async {
  final client = HttpClient()
    ..connectionTimeout = timeout
    ..userAgent = userAgent;
  Future<HttpGetResult> run() async {
    var target = uri;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      if (allow != null && !allow(target)) {
        throw const HttpGetException(HttpFailure.protocol);
      }
      final request = await client.getUrl(target);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, accept);
      request.headers.set(HttpHeaders.acceptLanguageHeader, 'de,en;q=0.8');
      final response = await request.close();
      if (response.isRedirect) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null) break;
        target = target.resolve(location);
        continue;
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response) {
        builder.add(chunk);
        if (builder.length > maxBytes) {
          throw const HttpGetException(HttpFailure.protocol);
        }
      }
      return HttpGetResult(
        status: response.statusCode,
        bytes: builder.takeBytes(),
        mimeType: response.headers.contentType?.mimeType,
      );
    }
    throw const HttpGetException(HttpFailure.protocol);
  }

  try {
    return await run().timeout(timeout * 2);
  } on HttpGetException {
    rethrow;
  } on TimeoutException {
    throw const HttpGetException(HttpFailure.timeout);
  } on HandshakeException {
    throw const HttpGetException(HttpFailure.secureConnectionFailed);
  } on TlsException {
    throw const HttpGetException(HttpFailure.secureConnectionFailed);
  } on SocketException {
    throw const HttpGetException(HttpFailure.offline);
  } on HttpException {
    throw const HttpGetException(HttpFailure.protocol);
  } finally {
    client.close(force: true);
  }
}
