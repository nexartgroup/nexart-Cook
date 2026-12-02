import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../core/app_info.dart';
import '../../domain/products/barcode.dart';
import '../../domain/products/product_info.dart';

enum ProductLookupError {
  /// Die Nummer ist kein gültiger Strichcode (Länge, Prüfziffer).
  invalidBarcode,

  /// Keine Verbindung (Flugmodus, kein Netz, DNS-Fehler).
  offline,
  timeout,
  secureConnectionFailed,
  rateLimited,
  serverError,
  unexpectedResponse,
}

class ProductLookupException implements Exception {
  const ProductLookupException(this.error, {this.statusCode});

  final ProductLookupError error;
  final int? statusCode;

  @override
  String toString() =>
      'ProductLookupException($error${statusCode == null ? '' : ', $statusCode'})';
}

/// Sucht zu einem Strichcode das Produkt. Wird ausschließlich nach
/// ausdrücklicher Aktion des Benutzers (und seiner Zustimmung) aufgerufen; es
/// geht nur die Nummer hinaus.
abstract interface class ProductLookup {
  /// Das Produkt oder `null`, wenn die Datenbank es nicht kennt.
  Future<ProductInfo?> lookup(String barcode);
}

/// Open Food Facts (openfoodfacts.org): offene Datenbank für Lebensmittel,
/// Inhalte unter ODbL/DbCL. Die Abfrage schickt nur den Strichcode und
/// nennt sich mit einem eigenen User-Agent, wie es die Nutzungsregeln der
/// Datenbank verlangen.
class OpenFoodFactsLookup implements ProductLookup {
  OpenFoodFactsLookup({
    Uri? baseUrl,
    this.timeout = const Duration(seconds: 15),
    this.maxBytes = 1024 * 1024,
    String? userAgent,
  }) : baseUrl = baseUrl ?? Uri.parse('https://world.openfoodfacts.org/'),
       userAgent = userAgent ?? defaultUserAgent;

  /// Name und Version der App und die Adresse des Projekts, damit die Betreiber
  /// der Datenbank wissen, wer anfragt.
  static String get defaultUserAgent =>
      'neXart-cook/${AppInfo.version} (Android; https://nexart.de)';

  /// Nur diese Felder werden abgefragt (kleine Antwort, keine Nebendaten).
  static const String fields =
      'code,product_name,product_name_de,generic_name,generic_name_de,'
      'brands,quantity,ingredients_text,ingredients_text_de';

  final Uri baseUrl;
  final Duration timeout;
  final int maxBytes;
  final String userAgent;

  @override
  Future<ProductInfo?> lookup(String barcode) async {
    final code = Barcode.normalize(barcode);
    if (code == null) {
      throw const ProductLookupException(ProductLookupError.invalidBarcode);
    }
    final uri = baseUrl
        .resolve('api/v2/product/$code.json')
        .replace(queryParameters: <String, String>{'fields': fields});
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..userAgent = userAgent;
    try {
      return await _get(client, uri, code).timeout(timeout * 2);
    } on ProductLookupException {
      rethrow;
    } on TimeoutException {
      throw const ProductLookupException(ProductLookupError.timeout);
    } on HandshakeException {
      throw const ProductLookupException(
        ProductLookupError.secureConnectionFailed,
      );
    } on TlsException {
      throw const ProductLookupException(
        ProductLookupError.secureConnectionFailed,
      );
    } on SocketException {
      throw const ProductLookupException(ProductLookupError.offline);
    } on HttpException {
      throw const ProductLookupException(ProductLookupError.unexpectedResponse);
    } finally {
      client.close(force: true);
    }
  }

  Future<ProductInfo?> _get(HttpClient client, Uri uri, String code) async {
    final request = await client.getUrl(uri);
    request.followRedirects = true;
    request.maxRedirects = 3;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(HttpHeaders.acceptLanguageHeader, 'de,en;q=0.8');
    final response = await request.close();
    final status = response.statusCode;
    final bytes = await _readBody(response);
    // 404: Open Food Facts kennt die Nummer nicht.
    if (status == 404) return null;
    if (status == 429) {
      throw const ProductLookupException(
        ProductLookupError.rateLimited,
        statusCode: 429,
      );
    }
    if (status >= 500) {
      throw ProductLookupException(
        ProductLookupError.serverError,
        statusCode: status,
      );
    }
    if (status < 200 || status >= 300) {
      throw ProductLookupException(
        ProductLookupError.unexpectedResponse,
        statusCode: status,
      );
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes, allowMalformed: true));
    } on FormatException {
      throw ProductLookupException(
        ProductLookupError.unexpectedResponse,
        statusCode: status,
      );
    }
    if (json is! Map<String, Object?>) {
      throw ProductLookupException(
        ProductLookupError.unexpectedResponse,
        statusCode: status,
      );
    }
    // Die geprüfte Nummer gilt, egal wie die Datenbank sie zurückgibt.
    return ProductInfo.fromOpenFoodFacts(<String, Object?>{
      ...json,
      'code': code,
    });
  }

  Future<Uint8List> _readBody(HttpClientResponse response) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
      if (builder.length > maxBytes) {
        throw ProductLookupException(
          ProductLookupError.unexpectedResponse,
          statusCode: response.statusCode,
        );
      }
    }
    return builder.takeBytes();
  }
}
