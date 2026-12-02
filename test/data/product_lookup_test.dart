import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/app_info.dart';
import 'package:nexart_cook/data/services/product_lookup.dart';

class _Recorded {
  _Recorded(this.method, this.uri, this.headers);

  final String method;
  final Uri uri;
  final HttpHeaders headers;
}

class _Reply {
  const _Reply(this.status, [this.body = '']);

  const _Reply.json(this.body, {this.status = 200});

  final int status;
  final String body;
}

class _TestServer {
  _TestServer(this.handler);

  final FutureOr<_Reply> Function(_Recorded request) handler;
  final List<_Recorded> requests = <_Recorded>[];
  late final HttpServer _server;

  Uri get baseUrl => Uri.parse('http://127.0.0.1:${_server.port}/');

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((request) async {
      final recorded = _Recorded(request.method, request.uri, request.headers);
      requests.add(recorded);
      final reply = await handler(recorded);
      request.response
        ..statusCode = reply.status
        ..headers.set(
          HttpHeaders.contentTypeHeader,
          'application/json; charset=utf-8',
        )
        ..add(utf8.encode(reply.body));
      await request.response.close();
    });
  }

  Future<void> stop() => _server.close(force: true);
}

const String _found = '''
{"code":"4006381333931","status":1,"status_verbose":"product found",
"product":{"product_name":"Fix for Tomato Bolognese",
"product_name_de":"Fix für Tomaten-Bolognese","brands":"Maggi,Nestlé",
"quantity":"42 g","ingredients_text_de":"Stärke, Salz"}}''';

Future<_TestServer> _start(FutureOr<_Reply> Function(_Recorded) handler) async {
  final server = _TestServer(handler);
  await server.start();
  addTearDown(server.stop);
  return server;
}

OpenFoodFactsLookup _lookup(_TestServer server, {Duration? timeout}) =>
    OpenFoodFactsLookup(
      baseUrl: server.baseUrl,
      timeout: timeout ?? const Duration(seconds: 5),
    );

Future<ProductLookupError> _errorOf(Future<Object?> future) async {
  try {
    await future;
  } on ProductLookupException catch (e) {
    return e.error;
  }
  fail('Es wurde keine ProductLookupException geworfen.');
}

void main() {
  test('findet ein Produkt: nur die Nummer geht hinaus', () async {
    final server = await _start((_) => const _Reply.json(_found));
    final info = await _lookup(server).lookup('4 006381 333931');
    expect(info, isNotNull);
    expect(info!.barcode, '4006381333931');
    expect(info.displayName, 'Maggi Fix für Tomaten-Bolognese');
    expect(info.quantity, '42 g');
    expect(info.ingredientsText, 'Stärke, Salz');
    expect(info.source, 'Open Food Facts');

    expect(server.requests, hasLength(1));
    final request = server.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/api/v2/product/4006381333931.json');
    expect(request.uri.queryParameters.keys, <String>['fields']);
    expect(request.uri.queryParameters['fields'], OpenFoodFactsLookup.fields);
    // Eigener User-Agent mit App und Version, keine Cookies, keine Anmeldung.
    final agent = request.headers.value(HttpHeaders.userAgentHeader)!;
    expect(agent, startsWith('neXart-cook/${AppInfo.version} '));
    expect(agent, contains('https://nexart.de'));
    expect(request.headers.value(HttpHeaders.cookieHeader), isNull);
    expect(request.headers.value(HttpHeaders.authorizationHeader), isNull);
  });

  test('UPC-A mit 12 Stellen wird als EAN-13 abgefragt', () async {
    final server = await _start((_) => const _Reply.json('{"status":0}'));
    expect(await _lookup(server).lookup('036000291452'), isNull);
    expect(
      server.requests.single.uri.path,
      '/api/v2/product/0036000291452.json',
    );
  });

  test('unbekannte Nummer: null (404 und Status 0)', () async {
    final notFound = await _start(
      (_) => const _Reply.json('{"code":"x","status":0}', status: 404),
    );
    expect(await _lookup(notFound).lookup('4006381333931'), isNull);
    final status0 = await _start(
      (_) => const _Reply.json(
        '{"code":"x","status":0,"status_verbose":"product not found"}',
      ),
    );
    expect(await _lookup(status0).lookup('4006381333931'), isNull);
  });

  test('Produkt ohne Namen zählt als nicht gefunden', () async {
    final server = await _start(
      (_) => const _Reply.json('{"status":1,"product":{"brands":"X"}}'),
    );
    expect(await _lookup(server).lookup('4006381333931'), isNull);
  });

  test('ungültige Nummer: Fehler, ohne dass etwas gesendet wird', () async {
    final server = await _start((_) => const _Reply.json(_found));
    final lookup = _lookup(server);
    expect(
      await _errorOf(lookup.lookup('4006381333932')),
      ProductLookupError.invalidBarcode,
    );
    expect(
      await _errorOf(lookup.lookup('12345')),
      ProductLookupError.invalidBarcode,
    );
    expect(server.requests, isEmpty);
  });

  test('Fehlerstatus werden übersetzt', () async {
    for (final entry in <int, ProductLookupError>{
      429: ProductLookupError.rateLimited,
      500: ProductLookupError.serverError,
      503: ProductLookupError.serverError,
      403: ProductLookupError.unexpectedResponse,
    }.entries) {
      final server = await _start((_) => _Reply(entry.key, 'x'));
      final error = await _errorOf(_lookup(server).lookup('4006381333931'));
      expect(error, entry.value, reason: '${entry.key}');
    }
  });

  test('kein JSON oder falsche Form: unerwartete Antwort', () async {
    for (final body in <String>['<html>Hallo</html>', '[1,2]', '']) {
      final server = await _start((_) => _Reply(200, body));
      expect(
        await _errorOf(_lookup(server).lookup('4006381333931')),
        ProductLookupError.unexpectedResponse,
        reason: body,
      );
    }
  });

  test('zu große Antwort wird abgebrochen', () async {
    final server = await _start(
      (_) => _Reply(200, jsonEncode(<String, Object?>{'x': 'a' * 5000})),
    );
    final lookup = OpenFoodFactsLookup(baseUrl: server.baseUrl, maxBytes: 1000);
    expect(
      await _errorOf(lookup.lookup('4006381333931')),
      ProductLookupError.unexpectedResponse,
    );
  });

  test('Zeitüberschreitung', () async {
    final server = await _start((_) async {
      await Future<void>.delayed(const Duration(seconds: 3));
      return const _Reply.json(_found);
    });
    final lookup = _lookup(server, timeout: const Duration(milliseconds: 200));
    expect(
      await _errorOf(lookup.lookup('4006381333931')),
      ProductLookupError.timeout,
    );
  });

  test('ohne Verbindung: offline', () async {
    final probe = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close(force: true);
    final lookup = OpenFoodFactsLookup(
      baseUrl: Uri.parse('http://127.0.0.1:$port/'),
      timeout: const Duration(seconds: 2),
    );
    expect(
      await _errorOf(lookup.lookup('4006381333931')),
      ProductLookupError.offline,
    );
  });

  test('der Standard-User-Agent nennt App, Version und Projekt', () {
    expect(
      OpenFoodFactsLookup.defaultUserAgent,
      'neXart-cook/${AppInfo.version} (Android; https://nexart.de)',
    );
  });
}
