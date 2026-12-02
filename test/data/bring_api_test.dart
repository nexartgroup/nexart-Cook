import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/bring_api.dart';

/// Aufgezeichnete Anfrage an den Testserver.
class _Recorded {
  _Recorded(this.method, this.path, this.headers, this.body);

  final String method;
  final String path;
  final HttpHeaders headers;
  final String body;

  Map<String, String> get form => Uri.splitQueryString(body);
  Map<String, Object?> get json => jsonDecode(body) as Map<String, Object?>;
}

class _Reply {
  const _Reply(this.status, [this.body = '', this.contentType = 'text/plain']);

  const _Reply.json(this.body, {this.status = 200})
    : contentType = 'application/json';

  final int status;
  final String body;
  final String contentType;
}

/// Lokaler Server, der Bring! nachstellt. Antworten steuert [handler].
class _TestServer {
  _TestServer(this.handler);

  final FutureOr<_Reply> Function(_Recorded request) handler;
  final List<_Recorded> requests = <_Recorded>[];
  late final HttpServer _server;

  Uri get baseUrl => Uri.parse('http://127.0.0.1:${_server.port}/rest/');

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final recorded = _Recorded(
        request.method,
        request.uri.path,
        request.headers,
        body,
      );
      requests.add(recorded);
      final reply = await handler(recorded);
      request.response
        ..statusCode = reply.status
        ..headers.set(HttpHeaders.contentTypeHeader, reply.contentType)
        ..write(reply.body);
      await request.response.close();
    });
  }

  Future<void> stop() => _server.close(force: true);
}

const String _loginJson = '''
{"uuid":"u-1","publicUuid":"p-1","email":"Anna@Example.com","name":"Anna",
"bringListUUID":"l-home","access_token":"acc-1","refresh_token":"ref-1",
"token_type":"Bearer","expires_in":604799}''';

final DateTime _now = DateTime.utc(2026, 10, 6, 12);

HttpBringApi _api(_TestServer server, {Duration? timeout}) => HttpBringApi(
  baseUrl: server.baseUrl,
  timeout: timeout ?? const Duration(seconds: 5),
  now: () => _now,
);

BringSession _session() => BringSession(
  userUuid: 'u-1',
  accessToken: 'acc-1',
  refreshToken: 'ref-1',
  expiresAt: _now.add(const Duration(days: 1)),
  email: 'anna@example.com',
);

Future<_TestServer> _serve(FutureOr<_Reply> Function(_Recorded) handler) async {
  final server = _TestServer(handler);
  await server.start();
  addTearDown(server.stop);
  return server;
}

void main() {
  group('Anmelden', () {
    test(
      'sendet E-Mail und Passwort als Formular und liest die Sitzung',
      () async {
        final server = await _serve((_) => const _Reply.json(_loginJson));
        final session = await _api(
          server,
        ).login(' anna@example.com ', 'p&w=1+ü%');
        final request = server.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/rest/v2/bringauth');
        expect(
          request.headers.contentType?.mimeType,
          'application/x-www-form-urlencoded',
        );
        // Sonderzeichen im Passwort kommen unverändert an, die E-Mail ist getrimmt.
        expect(request.form, <String, String>{
          'email': 'anna@example.com',
          'password': 'p&w=1+ü%',
        });
        expect(request.headers.value('X-BRING-API-KEY'), isNotEmpty);
        expect(session.userUuid, 'u-1');
        expect(session.accessToken, 'acc-1');
        expect(session.refreshToken, 'ref-1');
        expect(session.email, 'Anna@Example.com');
        expect(session.name, 'Anna');
        expect(session.expiresAt, _now.add(const Duration(seconds: 604799)));
      },
    );

    test('falsche Zugangsdaten (401) werden erkannt', () async {
      final server = await _serve(
        (_) => const _Reply.json(
          '{"message":"email password combination not existing","error":"unauthorized","errorcode":200}',
          status: 401,
        ),
      );
      await expectLater(
        _api(server).login('anna@example.com', 'falsch'),
        throwsA(
          isA<BringException>().having(
            (e) => e.error,
            'error',
            BringError.invalidCredentials,
          ),
        ),
      );
    });

    test('ungültige E-Mail (400, Klartext) wird erkannt', () async {
      final server = await _serve((_) => const _Reply(400, 'Invalid Email.'));
      await expectLater(
        _api(server).login('kaputt', 'x'),
        throwsA(
          isA<BringException>().having(
            (e) => e.error,
            'error',
            BringError.invalidEmail,
          ),
        ),
      );
    });

    test(
      'unbekannte Antwortform ist ein klarer Fehler, kein Absturz',
      () async {
        for (final reply in <_Reply>[
          const _Reply.json('{"uuid":"u-1"}'),
          const _Reply.json('[]'),
          const _Reply(200, '<html>Wartung</html>', 'text/html'),
          const _Reply(200, ''),
        ]) {
          final server = await _serve((_) => reply);
          await expectLater(
            _api(server).login('anna@example.com', 'x'),
            throwsA(
              isA<BringException>().having(
                (e) => e.error,
                'error',
                BringError.unexpectedResponse,
              ),
            ),
            reason: reply.body,
          );
        }
      },
    );
  });

  group('Schlüssel erneuern', () {
    test(
      'liefert neuen Zugriffsschlüssel und behält den Erneuerungsschlüssel',
      () async {
        final server = await _serve(
          (_) => const _Reply.json(
            '{"access_token":"acc-2","token_type":"Bearer","expires_in":3600}',
          ),
        );
        final renewed = await _api(server).refresh(_session());
        final request = server.requests.single;
        expect(request.path, '/rest/v2/bringauth/token');
        expect(request.form, <String, String>{
          'grant_type': 'refresh_token',
          'refresh_token': 'ref-1',
        });
        expect(renewed.accessToken, 'acc-2');
        expect(renewed.refreshToken, 'ref-1');
        expect(renewed.expiresAt, _now.add(const Duration(hours: 1)));
        expect(renewed.userUuid, 'u-1');
      },
    );

    test(
      'übernimmt einen neuen Erneuerungsschlüssel, wenn Bring! ihn schickt',
      () async {
        final server = await _serve(
          (_) => const _Reply.json(
            '{"access_token":"acc-2","refresh_token":"ref-2","expires_in":60}',
          ),
        );
        final renewed = await _api(server).refresh(_session());
        expect(renewed.refreshToken, 'ref-2');
      },
    );

    test(
      'abgelehnter Erneuerungsschlüssel (401) heißt: neu anmelden',
      () async {
        final server = await _serve(
          (_) => const _Reply.json(
            '{"error":"invalid_token","errorcode":202}',
            status: 401,
          ),
        );
        await expectLater(
          _api(server).refresh(_session()),
          throwsA(
            isA<BringException>().having(
              (e) => e.error,
              'error',
              BringError.authExpired,
            ),
          ),
        );
      },
    );
  });

  group('Listen laden', () {
    test('liest die Listen und überspringt unbrauchbare Einträge', () async {
      final server = await _serve(
        (_) => const _Reply.json(
          '{"lists":[{"listUuid":"l-1","name":"Zuhause","theme":"home"},'
          '{"name":"ohne Id"},{"listUuid":"l-2","name":"Party"},5]}',
        ),
      );
      final lists = await _api(server).loadLists(_session());
      expect(lists.map((l) => (l.uuid, l.name)), <(String, String)>[
        ('l-1', 'Zuhause'),
        ('l-2', 'Party'),
      ]);
      final request = server.requests.single;
      expect(request.method, 'GET');
      expect(request.path, '/rest/v2/bringusers/u-1/lists');
      expect(request.headers.value('Authorization'), 'Bearer acc-1');
      expect(request.headers.value('X-BRING-USER-UUID'), 'u-1');
    });

    test('Antwort ohne "lists" ist ein klarer Fehler', () async {
      final server = await _serve((_) => const _Reply.json('{"foo":1}'));
      await expectLater(
        _api(server).loadLists(_session()),
        throwsA(
          isA<BringException>().having(
            (e) => e.error,
            'error',
            BringError.unexpectedResponse,
          ),
        ),
      );
    });

    test('abgelaufener Zugriffsschlüssel (401) wird gemeldet', () async {
      final server = await _serve((_) => const _Reply(401, '{}'));
      await expectLater(
        _api(server).loadLists(_session()),
        throwsA(
          isA<BringException>().having(
            (e) => e.error,
            'error',
            BringError.authExpired,
          ),
        ),
      );
    });
  });

  group('Artikel hinzufügen', () {
    const items = <BringEntry>[
      BringEntry(name: 'Knoblauch', spec: '2 Zehen'),
      BringEntry(name: 'Käse & Co', spec: '200 g'),
      BringEntry(name: 'Salz'),
    ];

    test('schickt alle Artikel in einer Sammelanfrage', () async {
      final server = await _serve((_) => const _Reply(204));
      final result = await _api(server).addItems(_session(), 'l-1', items);
      expect(result.added, 3);
      final request = server.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/rest/v2/bringlists/l-1/items');
      expect(request.headers.contentType?.mimeType, 'application/json');
      expect(request.headers.value('Authorization'), 'Bearer acc-1');
      final body = request.json;
      expect(body['sender'], '');
      final changes = (body['changes']! as List).cast<Map<String, Object?>>();
      expect(changes, hasLength(3));
      expect(changes.map((c) => c['itemId']), <String>[
        'Knoblauch',
        'Käse & Co',
        'Salz',
      ]);
      expect(changes.map((c) => c['spec']), <String>['2 Zehen', '200 g', '']);
      expect(changes.every((c) => c['operation'] == 'TO_PURCHASE'), isTrue);
      final ids = changes.map((c) => c['uuid']).toSet();
      expect(ids, hasLength(3), reason: 'jede Position hat eine eigene ID');
      expect(ids.every((id) => (id! as String).length == 36), isTrue);
    });

    test('ohne Artikel wird nichts gesendet', () async {
      final server = await _serve((_) => const _Reply(204));
      final result = await _api(server).addItems(_session(), 'l-1', const []);
      expect(result.added, 0);
      expect(server.requests, isEmpty);
    });

    test(
      'lehnt Bring! die Sammelanfrage ab (400), geht es einzeln weiter',
      () async {
        final server = await _serve(
          (r) =>
              r.path.endsWith('/items') ? const _Reply(400) : const _Reply(204),
        );
        final result = await _api(server).addItems(_session(), 'l-1', items);
        expect(result.added, 3);
        final single = server.requests.skip(1).toList();
        expect(single, hasLength(3));
        for (final request in single) {
          expect(request.method, 'PUT');
          expect(request.path, '/rest/v2/bringlists/l-1');
          expect(
            request.headers.contentType?.mimeType,
            'application/x-www-form-urlencoded',
          );
        }
        expect(single[1].form, <String, String>{
          'purchase': 'Käse & Co',
          'recently': '',
          'specification': '200 g',
          'remove': '',
          'sender': 'null',
        });
      },
    );

    test(
      'Anmeldefehler, Serverfehler und Begrenzung fallen nicht auf den Einzelweg zurück',
      () async {
        for (final (status, expected) in <(int, BringError)>[
          (401, BringError.authExpired),
          (429, BringError.rateLimited),
          (500, BringError.serverError),
          (503, BringError.serverError),
        ]) {
          final server = await _serve((_) => _Reply(status));
          await expectLater(
            _api(server).addItems(_session(), 'l-1', items),
            throwsA(
              isA<BringException>().having((e) => e.error, 'error', expected),
            ),
            reason: '$status',
          );
          expect(server.requests, hasLength(1), reason: '$status');
        }
      },
    );

    test('scheitert auch der Einzelweg, ist es ein klarer Fehler', () async {
      final server = await _serve((_) => const _Reply(404));
      await expectLater(
        _api(server).addItems(_session(), 'l-1', items),
        throwsA(
          isA<BringException>().having(
            (e) => e.error,
            'error',
            BringError.unexpectedResponse,
          ),
        ),
      );
    });
  });

  group('Netzfehler', () {
    test('kein Server erreichbar: offline', () async {
      final server = await _serve((_) => const _Reply(204));
      final api = _api(server);
      await server.stop();
      await expectLater(
        api.loadLists(_session()),
        throwsA(
          isA<BringException>().having(
            (e) => e.error,
            'error',
            BringError.offline,
          ),
        ),
      );
    });

    test('Server antwortet nicht rechtzeitig: Zeitüberschreitung', () async {
      final server = await _serve((_) async {
        await Future<void>.delayed(const Duration(seconds: 2));
        return const _Reply(204);
      });
      await expectLater(
        _api(
          server,
          timeout: const Duration(milliseconds: 100),
        ).loadLists(_session()),
        throwsA(
          isA<BringException>().having(
            (e) => e.error,
            'error',
            BringError.timeout,
          ),
        ),
      );
    });
  });

  group('Liste lesen', () {
    test('übersetzt Katalogartikel und liest offen und erledigt', () async {
      final server = await _serve(
        (request) => request.path.endsWith('articles.de-DE.json')
            ? const _Reply(
                200,
                '{"Poulet":"Hähnchen","Milch":"Milch"}',
                'application/json; charset=utf-8',
              )
            : const _Reply.json(
                '{"uuid":"l-home","status":"SHARED","items":{'
                '"purchase":[{"uuid":"1","itemId":"Poulet","specification":"500 g"},'
                '{"uuid":"2","itemId":"Mein Spezialmehl","specification":""}],'
                '"recently":[{"uuid":"3","itemId":"Milch","specification":"1 l"}]}}',
              ),
      );
      final api = HttpBringApi(
        baseUrl: server.baseUrl,
        catalogUrl: server.baseUrl,
        now: () => _now,
      );
      final content = await api.loadItems(
        _session(),
        'l-home',
        locale: 'de-DE',
      );
      expect(content.purchase.map((e) => '${e.name}|${e.spec}'), <String>[
        'Hähnchen|500 g',
        'Mein Spezialmehl|',
      ]);
      expect(content.recently.single.name, 'Milch');
      final list = server.requests.first;
      expect(list.method, 'GET');
      expect(list.path, '/rest/v2/bringlists/l-home');
      expect(list.headers.value('Authorization'), 'Bearer acc-1');
      // Der Katalog ist öffentlich: ohne Anmeldedaten und nur einmal.
      final catalog = server.requests.last;
      expect(catalog.headers.value('Authorization'), isNull);
      await api.loadItems(_session(), 'l-home', locale: 'de-DE');
      expect(
        server.requests.where((r) => r.path.endsWith('.json')),
        hasLength(1),
      );
    });

    test(
      'ohne Katalog bleiben die Namen, alte Antwortform geht auch',
      () async {
        final server = await _serve(
          (request) => request.path.endsWith('.json')
              ? const _Reply(404)
              : const _Reply.json(
                  '{"purchase":[{"name":"Poulet","specification":"2"}],'
                  '"recently":[]}',
                ),
        );
        final content = await HttpBringApi(
          baseUrl: server.baseUrl,
          catalogUrl: server.baseUrl,
          now: () => _now,
        ).loadItems(_session(), 'l', locale: 'de-DE');
        expect(content.purchase.single.name, 'Poulet');
      },
    );

    test('unbekannte Form ist ein verständlicher Fehler', () async {
      final server = await _serve((_) => const _Reply.json('{"x":1}'));
      await expectLater(
        _api(server).loadItems(_session(), 'l', locale: 'de-CH'),
        throwsA(
          isA<BringException>().having(
            (e) => e.error,
            'error',
            BringError.unexpectedResponse,
          ),
        ),
      );
    });
  });

  group('BringSession', () {
    test('wird verlustfrei serialisiert; kaputte Daten ergeben null', () {
      final session = _session();
      final copy = BringSession.fromJson(session.toJson())!;
      expect(copy.userUuid, session.userUuid);
      expect(copy.accessToken, session.accessToken);
      expect(copy.refreshToken, session.refreshToken);
      expect(copy.expiresAt, session.expiresAt);
      expect(copy.email, session.email);
      expect(BringSession.fromJson(null), isNull);
      expect(BringSession.fromJson(<String, Object?>{'userUuid': 'x'}), isNull);
    });
  });
}
