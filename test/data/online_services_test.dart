import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/app_info.dart';
import 'package:nexart_cook/data/services/commons_search.dart';
import 'package:nexart_cook/data/services/image_fetcher.dart';
import 'package:nexart_cook/data/services/product_lookup.dart';
import 'package:nexart_cook/data/services/product_search.dart';

import '../support/test_server.dart';

Map<String, Object?> _hits(List<Map<String, Object?>> hits) =>
    <String, Object?>{'hits': hits, 'count': hits.length};

const Map<String, Object?> _famila = <String, Object?>{
  'code': '4001724051473',
  'product_name': 'La Famila 4 Käse',
  'brands': <String>['xx:dr-oetker', 'xx:La Mia Familia'],
  'quantity': '480 g',
};

/// Antwort von Wikimedia Commons (gekürzt wie die echte).
const Map<String, Object?> _commonsReply = <String, Object?>{
  'query': <String, Object?>{
    'pages': <Object?>[
      <String, Object?>{
        'index': 2,
        'title': 'File:Pizza quattro formaggi in Chernihiv.jpg',
        'imageinfo': <Object?>[
          <String, Object?>{
            'mime': 'image/jpeg',
            'width': 640,
            'thumburl':
                'https://thumb.wikimedia.org/wikipedia/commons/thumb/f/f3/Pizza.jpg/330px-Pizza.jpg?utm_source=x',
            'url':
                'https://upload.wikimedia.org/wikipedia/commons/f/f3/Pizza.jpg?utm_source=x',
            'descriptionurl':
                'https://commons.wikimedia.org/wiki/File:Pizza.jpg',
            'extmetadata': <String, Object?>{
              'LicenseShortName': <String, Object?>{'value': 'CC BY-SA 4.0'},
              'Artist': <String, Object?>{
                'value':
                    '<a href="//commons.wikimedia.org/wiki/User:N">Nick &amp; Co</a>',
              },
            },
          },
        ],
      },
      <String, Object?>{
        'index': 1,
        'title': 'File:Four_Cheese.png',
        'imageinfo': <Object?>[
          <String, Object?>{
            'mime': 'image/png',
            'width': 4000,
            'thumburl':
                'https://thumb.wikimedia.org/wikipedia/commons/thumb/2/2c/Four.png/330px-Four.png',
            'url':
                'https://upload.wikimedia.org/wikipedia/commons/2/2c/Four.png',
            'extmetadata': <String, Object?>{
              'LicenseShortName': <String, Object?>{'value': 'CC0'},
            },
          },
        ],
      },
      <String, Object?>{
        'index': 3,
        'title': 'File:Ohne Lizenz.jpg',
        'imageinfo': <Object?>[
          <String, Object?>{
            'mime': 'image/jpeg',
            'width': 100,
            'thumburl': 'https://thumb.wikimedia.org/a.jpg',
            'url': 'https://upload.wikimedia.org/a.jpg',
          },
        ],
      },
      <String, Object?>{
        'index': 4,
        'title': 'File:Plan.pdf',
        'imageinfo': <Object?>[
          <String, Object?>{'mime': 'application/pdf'},
        ],
      },
    ],
  },
};

void main() {
  late TestServer server;
  tearDown(() => server.stop());

  group('Namenssuche bei Open Food Facts', () {
    test('sendet nur die Suchwörter und nennt die App', () async {
      server = await TestServer.start(
        (_) => Reply.json(
          _hits(<Map<String, Object?>>[
            _famila,
            <String, Object?>{'code': '2', 'product_name': 'Vier Käse Pizza'},
            <String, Object?>{'code': '3', 'product_name': 'Mia Grande'},
          ]),
        ),
      );
      final found = await OpenFoodFactsSearch(
        baseUrl: server.baseUrl,
      ).search('La Mia Familia Vier Käse');

      // Ein guter Treffer und genug Auswahl: eine Anfrage reicht.
      final request = server.requests.single;
      expect(request.uri.path, '/search');
      expect(request.uri.queryParameters.keys.toSet(), <String>{
        'q',
        'langs',
        'page_size',
        'fields',
      });
      expect(request.uri.queryParameters['q'], contains('(mia AND familia)'));
      expect(request.userAgent, startsWith('neXart-cook/${AppInfo.version} '));
      expect(found.first.barcode, '4001724051473');
      expect(found.first.quantity, '480 g');
    });

    test('bei wenig Treffern folgt eine weiter gefasste Anfrage', () async {
      server = await TestServer.start(
        (request) => Reply.json(
          _hits(
            request.uri.queryParameters['q']!.contains('~1')
                ? <Map<String, Object?>>[_famila]
                : <Map<String, Object?>>[],
          ),
        ),
      );
      final found = await OpenFoodFactsSearch(
        baseUrl: server.baseUrl,
      ).search('familia käse');
      expect(server.requests.map((r) => r.uri.queryParameters['q']), <String>[
        'familia AND käse',
        'familia~1 OR käse',
      ]);
      expect(found.single.barcode, '4001724051473');
    });

    test(
      'scheitert nur die zweite Anfrage, bleiben die ersten Treffer',
      () async {
        var calls = 0;
        server = await TestServer.start((_) {
          calls++;
          return calls == 1
              ? Reply.json(_hits(<Map<String, Object?>>[_famila]))
              : const Reply(429);
        });
        final found = await OpenFoodFactsSearch(
          baseUrl: server.baseUrl,
        ).search('familia käse');
        expect(found, hasLength(1));
      },
    );

    test('leere Eingabe: keine Anfrage', () async {
      server = await TestServer.start((_) => const Reply(500));
      expect(
        await OpenFoodFactsSearch(baseUrl: server.baseUrl).search('  - '),
        isEmpty,
      );
      expect(server.requests, isEmpty);
    });

    test('Fehler werden übersetzt', () async {
      for (final (reply, error) in <(Reply, ProductLookupError)>[
        (const Reply(429), ProductLookupError.rateLimited),
        (const Reply(503), ProductLookupError.serverError),
        (const Reply(403), ProductLookupError.unexpectedResponse),
        (
          const Reply(200, body: <int>[1, 2]),
          ProductLookupError.unexpectedResponse,
        ),
        (
          Reply.json(<String, Object?>{'x': 1}),
          ProductLookupError.unexpectedResponse,
        ),
        (
          const Reply(302, location: 'https://example.org/'),
          ProductLookupError.unexpectedResponse,
        ),
      ]) {
        server = await TestServer.start((_) => reply);
        await expectLater(
          OpenFoodFactsSearch(baseUrl: server.baseUrl).search('mehl'),
          throwsA(
            isA<ProductLookupException>().having(
              (e) => e.error,
              'error',
              error,
            ),
          ),
          reason: '${reply.status}',
        );
        await server.stop();
      }
      server = await TestServer.start((_) => const Reply(200));
    });

    test('ohne Verbindung: offline', () async {
      server = await TestServer.start((_) => const Reply(200));
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = socket.port;
      await socket.close();
      await expectLater(
        OpenFoodFactsSearch(
          baseUrl: Uri.parse('http://127.0.0.1:$port/'),
        ).search('mehl'),
        throwsA(
          isA<ProductLookupException>().having(
            (e) => e.error,
            'error',
            ProductLookupError.offline,
          ),
        ),
      );
    });
  });

  group('Fotos bei Wikimedia Commons', () {
    test(
      'liest Fotos mit Namensnennung in der Reihenfolge der Suche',
      () async {
        server = await TestServer.start((_) => Reply.json(_commonsReply));
        final photos = await WikimediaCommonsSearch(
          baseUrl: server.baseUrl,
        ).search('Pizza Quattro Formaggi');

        final request = server.requests.single;
        expect(request.uri.path, '/w/api.php');
        expect(
          request.uri.queryParameters['gsrsearch'],
          'pizza quattro formaggi filetype:bitmap',
        );
        expect(request.uri.queryParameters['iiurlwidth'], '330');
        expect(request.userAgent, contains('https://nexart.de'));

        expect(photos.map((p) => p.title), <String>[
          'Four Cheese',
          'Pizza quattro formaggi in Chernihiv',
        ]);
        // Große Fotos in fester Breite, kleine im Original; ohne Zählparameter.
        expect(photos.first.imageUrl, endsWith('/960px-Four.png'));
        expect(
          photos.last.imageUrl,
          'https://upload.wikimedia.org/wikipedia/commons/f/f3/Pizza.jpg',
        );
        expect(photos.first.credit, 'CC0, Wikimedia Commons');
        expect(
          photos.last.credit,
          'Nick & Co, CC BY-SA 4.0, Wikimedia Commons, '
          'https://commons.wikimedia.org/wiki/File:Pizza.jpg',
        );
      },
    );

    test('keine Treffer: leere Liste', () async {
      server = await TestServer.start(
        (_) => Reply.json(<String, Object?>{'batchcomplete': true}),
      );
      expect(
        await WikimediaCommonsSearch(baseUrl: server.baseUrl).search('xyz'),
        isEmpty,
      );
    });

    test('Fehler werden übersetzt', () async {
      server = await TestServer.start((_) => const Reply(429));
      await expectLater(
        WikimediaCommonsSearch(baseUrl: server.baseUrl).search('pizza'),
        throwsA(
          isA<PhotoSearchException>().having(
            (e) => e.error,
            'error',
            PhotoSearchError.rateLimited,
          ),
        ),
      );
    });
  });

  group('Fotos laden', () {
    HttpImageFetcher fetcher({int maxBytes = 1024}) => HttpImageFetcher(
      allow: (uri) => uri.host == '127.0.0.1',
      maxBytes: maxBytes,
    );

    test('liefert Bilder und merkt sie sich', () async {
      server = await TestServer.start(
        (_) => const Reply(200, body: <int>[1, 2, 3], type: 'image/jpeg'),
      );
      final images = fetcher();
      final url = server.baseUrl.resolve('a.jpg').toString();
      expect(await images.fetch(url), <int>[1, 2, 3]);
      expect(await images.fetch(url), <int>[1, 2, 3]);
      expect(server.requests, hasLength(1));
    });

    test('folgt Weiterleitungen nur zu erlaubten Servern', () async {
      server = await TestServer.start(
        (request) => switch (request.uri.path) {
          '/a' => const Reply(302, location: '/b'),
          '/b' => const Reply(200, body: <int>[7], type: 'image/png'),
          _ => const Reply(302, location: 'http://localhost:1/evil'),
        },
      );
      expect(
        await fetcher().fetch(server.baseUrl.resolve('a').toString()),
        <int>[7],
      );
      await expectLater(
        fetcher().fetch(server.baseUrl.resolve('c').toString()),
        throwsA(isA<ImageFetchException>()),
      );
    });

    test('lehnt anderes als Bilder, Fehler und zu Großes ab', () async {
      server = await TestServer.start(
        (request) => switch (request.uri.path) {
          '/html' => const Reply(200, body: <int>[1], type: 'text/html'),
          '/gone' => const Reply(404, body: <int>[1], type: 'image/png'),
          _ => Reply(200, body: List<int>.filled(2000, 1), type: 'image/png'),
        },
      );
      for (final path in <String>['html', 'gone', 'big']) {
        await expectLater(
          fetcher().fetch(server.baseUrl.resolve(path).toString()),
          throwsA(isA<ImageFetchException>()),
          reason: path,
        );
      }
    });

    test('Vertraut werden nur die Foto-Server, nur verschlüsselt', () async {
      server = await TestServer.start((_) => const Reply(200));
      bool trusted(String url) =>
          HttpImageFetcher.isTrustedPhotoUrl(Uri.parse(url));
      expect(trusted('https://images.openfoodfacts.org/x.jpg'), isTrue);
      expect(trusted('https://upload.wikimedia.org/x.jpg'), isTrue);
      expect(trusted('https://thumb.wikimedia.org/x.jpg'), isTrue);
      expect(trusted('http://images.openfoodfacts.org/x.jpg'), isFalse);
      expect(trusted('https://images.openfoodfacts.org.evil.de/x'), isFalse);
      expect(trusted('https://example.org/x.jpg'), isFalse);
      await expectLater(
        HttpImageFetcher().fetch(server.baseUrl.resolve('x.jpg').toString()),
        throwsA(isA<ImageFetchException>()),
      );
      expect(server.requests, isEmpty);
    });
  });
}
