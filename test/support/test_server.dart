import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Eine Antwort des Testservers.
class Reply {
  const Reply(
    this.status, {
    this.body = const <int>[],
    this.type = 'application/json; charset=utf-8',
    this.location,
  });

  Reply.json(Object? json)
    : status = 200,
      body = utf8.encode(jsonEncode(json)),
      type = 'application/json; charset=utf-8',
      location = null;

  final int status;
  final List<int> body;
  final String type;
  final String? location;
}

class Recorded {
  Recorded(this.uri, this.userAgent);

  final Uri uri;
  final String? userAgent;
}

/// Lokaler HTTP-Server für die Dienste, die ins Internet gehen.
class TestServer {
  TestServer(this.handler);

  final FutureOr<Reply> Function(Recorded request) handler;
  final List<Recorded> requests = <Recorded>[];
  late final HttpServer _server;

  Uri get baseUrl => Uri.parse('http://127.0.0.1:${_server.port}/');

  static Future<TestServer> start(
    FutureOr<Reply> Function(Recorded request) handler,
  ) async {
    final server = TestServer(handler);
    server._server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server._server.listen((request) async {
      final recorded = Recorded(
        request.uri,
        request.headers.value(HttpHeaders.userAgentHeader),
      );
      server.requests.add(recorded);
      final reply = await server.handler(recorded);
      request.response.statusCode = reply.status;
      request.response.headers.set(HttpHeaders.contentTypeHeader, reply.type);
      final location = reply.location;
      if (location != null) {
        request.response.headers.set(HttpHeaders.locationHeader, location);
      }
      request.response.add(reply.body);
      await request.response.close();
    });
    return server;
  }

  Future<void> stop() => _server.close(force: true);
}
