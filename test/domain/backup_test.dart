import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/backup/backup_codec.dart';
import 'package:nexart_cook/domain/backup/backup_crypto.dart';
import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/domain/backup/backup_exception.dart';
import 'package:nexart_cook/domain/backup/backup_migrations.dart';
import 'package:nexart_cook/domain/models/recipe.dart';

import '../support/builders.dart';

/// Wenige Iterationen, damit Tests schnell laufen (Produktiv: 200 000).
const int _testIterations = 1000;

void main() {
  const codec = BackupCodec();
  final data = sampleBackupData();

  Future<void> expectCode(
    Future<Object?> Function() action,
    BackupErrorCode code,
  ) async {
    try {
      await action();
      fail('BackupException($code) erwartet');
    } on BackupException catch (e) {
      expect(e.code, code, reason: e.toString());
    }
  }

  void expectSameData(BackupData restored, BackupData original) {
    expect(restored.household.id, original.household.id);
    expect(restored.household.name, original.household.name);
    expect(restored.household.settings, original.household.settings);
    expect(
      restored.persons.map((p) => p.toJson()),
      original.persons.map((p) => p.toJson()),
    );
    expect(
      restored.recipes.map((r) => r.toJson()),
      original.recipes.map((r) => r.toJson()),
    );
    expect(
      restored.mealPlan.map((e) => e.toJson()),
      original.mealPlan.map((e) => e.toJson()),
    );
    expect(
      restored.manualShoppingItems.map((e) => e.toJson()),
      original.manualShoppingItems.map((e) => e.toJson()),
    );
    expect(restored.shoppingChecks, original.shoppingChecks);
    expect(
      restored.pantry.map((e) => e.toJson()),
      original.pantry.map((e) => e.toJson()),
    );
    expect(
      restored.customCategories.map((c) => c.id),
      original.customCategories.map((c) => c.id),
    );
    expect(
      restored.customCategories.single.names.resolve('de'),
      'Bäckerei Müller',
    );
    expect(restored.settings, original.settings);
    expect(
      restored.cookingSession!.toJson(),
      original.cookingSession!.toJson(),
    );
    expect(
      restored.images.map((i) => i.id).toSet(),
      original.images.map((i) => i.id).toSet(),
    );
  }

  group('Backup Serialization', () {
    test('JSON ist menschenlesbar, versioniert und stabil strukturiert', () {
      final bytes = codec.encodeJson(
        data,
        createdAt: DateTime.utc(2026, 10, 6, 12),
        appVersion: '1.0.0',
      );
      final text = utf8.decode(bytes);
      expect(text, contains('\n  "format": "nexartcook-backup"'));
      expect(text, contains('"version": 1'));
      expect(text, contains('"createdAt": "2026-10-06T12:00:00.000Z"'));
      expect(text, contains('"name": "neXart cook"'));
      expect(text, contains('Pasta mit Tomatensoße'));
      final json = jsonDecode(text) as Map<String, dynamic>;
      expect(
        json.keys,
        containsAll(<String>[
          'format',
          'version',
          'createdAt',
          'app',
          'summary',
          'data',
          'images',
        ]),
      );
      expect(json['summary']['recipes'], 2);
      expect(
        (json['data'] as Map).keys,
        containsAll(<String>[
          'household',
          'persons',
          'recipes',
          'mealPlan',
          'shopping',
          'pantry',
          'settings',
          'cookingSession',
        ]),
      );
    });

    test(
      'Serialisierung ist deterministisch (gleiche Daten, gleicher Zeitpunkt → gleiche Bytes)',
      () {
        final a = codec.encodeJson(data, createdAt: DateTime.utc(2026, 1, 1));
        final b = codec.encodeJson(data, createdAt: DateTime.utc(2026, 1, 1));
        expect(a, b);
      },
    );

    test('Bilder können ausgelassen werden', () {
      final bytes = codec.encodeJson(data, includeImages: false);
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      expect(json.containsKey('images'), isFalse);
      expect(json['includesImages'], isFalse);
      final recipes = (json['data'] as Map)['recipes'] as List;
      expect((recipes.first as Map).containsKey('image'), isFalse);
    });
  });

  group('Backup Deserialization', () {
    test('JSON-Rundreise erhält alle Daten verlustfrei', () async {
      final bytes = codec.encodeJson(data);
      final restored = await codec.decode(bytes);
      expectSameData(restored, data);
      final image = restored.images.firstWhere((i) => i.id == 'img-p1');
      expect(image.bytes, <int>[1, 2, 3, 4, 5]);
    });

    test(
      'Rundreise ohne Bilder entfernt Bildverweise statt zu brechen',
      () async {
        final bytes = codec.encodeJson(data, includeImages: false);
        final restored = await codec.decode(bytes);
        expect(restored.images, isEmpty);
        expect(restored.recipes.first.imageId, isNull);
        expect(restored.persons.first.imageId, isNull);
        expect(restored.recipes.length, 2);
      },
    );

    test('UTF-8-BOM und Leerraum vor dem JSON werden toleriert', () async {
      final bytes = <int>[0xEF, 0xBB, 0xBF, 0x0A, ...codec.encodeJson(data)];
      expect(codec.detect(bytes), BackupContainer.json);
      final restored = await codec.decode(bytes);
      expect(restored.recipes.length, 2);
    });

    test(
      'Nur-JSON-Datei mit fehlenden optionalen Abschnitten ist lesbar',
      () async {
        final minimal = utf8.encode(
          jsonEncode(<String, Object?>{
            'format': 'nexartcook-backup',
            'version': 1,
            'data': <String, Object?>{
              'household': <String, Object?>{'id': 'h', 'name': 'Zuhause'},
            },
          }),
        );
        final restored = await codec.decode(minimal);
        expect(restored.household.name, 'Zuhause');
        expect(restored.recipes, isEmpty);
      },
    );
  });

  group('GZip', () {
    test('Rundreise und Größe', () async {
      final json = codec.encodeJson(data);
      final gz = codec.gzipBytes(json);
      expect(gz[0], 0x1f);
      expect(gz[1], 0x8b);
      expect(gz.length, lessThan(json.length));
      expect(codec.detect(gz), BackupContainer.gzip);
      expectSameData(await codec.decode(gz), data);
    });

    test('abgeschnittene GZip-Datei wird verständlich abgelehnt', () async {
      final gz = codec.gzipBytes(codec.encodeJson(data));
      final truncated = gz.sublist(0, gz.length ~/ 2);
      await expectCode(
        () => codec.decode(truncated),
        BackupErrorCode.unreadable,
      );
    });

    test('GZip mit zufälligem Inhalt', () async {
      final garbage = Uint8List.fromList(<int>[
        0x1f,
        0x8b,
        8,
        0,
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        10,
      ]);
      await expectCode(() => codec.decode(garbage), BackupErrorCode.unreadable);
    });

    test('GZip mit Nicht-Backup-Inhalt', () async {
      final gz = Uint8List.fromList(
        gzip.encode(utf8.encode('{"hallo": "welt"}')),
      );
      await expectCode(() => codec.decode(gz), BackupErrorCode.notABackup);
    });
  });

  group('Verschlüsselung AES-256-GCM', () {
    const crypto = BackupCrypto();

    test('beginnt mit den Magic Bytes ENC (0x45 0x4E 0x43)', () async {
      final enc = await crypto.encrypt(
        utf8.encode('geheim'),
        'pw',
        iterations: _testIterations,
      );
      expect(enc.sublist(0, 3), <int>[0x45, 0x4E, 0x43]);
      expect(String.fromCharCodes(enc.sublist(0, 3)), 'ENC');
      expect(BackupCrypto.isEncrypted(enc), isTrue);
      expect(BackupCrypto.isEncrypted(utf8.encode('{"a":1}')), isFalse);
    });

    test('Verschlüsselung und Entschlüsselung', () async {
      final plain = utf8.encode(
        'Dies ist ein vertrauliches Backup mit Umlauten: äöüß 🍝',
      );
      final enc = await crypto.encrypt(
        plain,
        'Pässwörd!',
        iterations: _testIterations,
      );
      expect(enc.length, plain.length + 36 + 16);
      expect(enc.sublist(36, enc.length - 16), isNot(plain));
      expect(await crypto.decrypt(enc, 'Pässwörd!'), plain);
    });

    test('jede Verschlüsselung nutzt neues Salt und neue Nonce', () async {
      final a = await crypto.encrypt(
        <int>[1, 2, 3],
        'pw',
        iterations: _testIterations,
      );
      final b = await crypto.encrypt(
        <int>[1, 2, 3],
        'pw',
        iterations: _testIterations,
      );
      expect(a, isNot(b));
      expect(a.sublist(8, 36), isNot(b.sublist(8, 36)));
    });

    test('falsches Passwort liefert verständlichen Fehlercode', () async {
      final enc = await crypto.encrypt(
        utf8.encode('x'),
        'richtig',
        iterations: _testIterations,
      );
      await expectCode(
        () => crypto.decrypt(enc, 'falsch'),
        BackupErrorCode.wrongPassword,
      );
    });

    test('manipulierter Ciphertext, Header oder Tag wird erkannt', () async {
      final enc = await crypto.encrypt(
        utf8.encode('Backup-Inhalt'),
        'pw',
        iterations: _testIterations,
      );
      for (final index in <int>[5, 10, 30, 40, enc.length - 1]) {
        final tampered = Uint8List.fromList(enc)..[index] ^= 0x01;
        await expectCode(
          () => crypto.decrypt(tampered, 'pw'),
          BackupErrorCode.wrongPassword,
        );
      }
    });

    test('zu kurze oder unbekannte verschlüsselte Dateien', () async {
      await expectCode(
        () => crypto.decrypt(<int>[0x45, 0x4E, 0x43, 1, 0, 0], 'pw'),
        BackupErrorCode.unreadable,
      );
      final enc = await crypto.encrypt(
        <int>[1],
        'pw',
        iterations: _testIterations,
      );
      final future = Uint8List.fromList(enc)..[3] = 9;
      await expectCode(
        () => crypto.decrypt(future, 'pw'),
        BackupErrorCode.unsupportedVersion,
      );
    });

    test('leeres Passwort wird abgelehnt', () async {
      expect(
        () => crypto.encrypt(<int>[1], '', iterations: _testIterations),
        throwsArgumentError,
      );
    });

    test('vollständiges verschlüsseltes Backup: Rundreise', () async {
      final json = codec.encodeJson(data);
      final enc = await codec.encodeEncrypted(
        json,
        'pw123',
        iterations: _testIterations,
      );
      expect(codec.detect(enc), BackupContainer.encrypted);
      // Klartext (z. B. Rezeptname) darf nicht im Ciphertext vorkommen.
      expect(utf8.decode(enc, allowMalformed: true), isNot(contains('Pasta')));
      final restored = await codec.decode(enc, password: 'pw123');
      expectSameData(restored, data);
    });

    test(
      'verschlüsseltes Backup ohne Passwort → Passwort erforderlich',
      () async {
        final enc = await codec.encodeEncrypted(
          codec.encodeJson(data),
          'pw',
          iterations: _testIterations,
        );
        await expectCode(
          () => codec.decode(enc),
          BackupErrorCode.passwordRequired,
        );
        await expectCode(
          () => codec.decode(enc, password: ''),
          BackupErrorCode.passwordRequired,
        );
      },
    );

    test('verschlüsseltes Backup mit falschem Passwort', () async {
      final enc = await codec.encodeEncrypted(
        codec.encodeJson(data),
        'pw',
        iterations: _testIterations,
      );
      await expectCode(
        () => codec.decode(enc, password: 'x'),
        BackupErrorCode.wrongPassword,
      );
    });

    test('Iterationszahl steckt im Header (zukünftig erhöhbar)', () async {
      final enc = await crypto.encrypt(<int>[1], 'pw', iterations: 1234);
      expect(ByteData.sublistView(enc).getUint32(4), 1234);
      expect(BackupCrypto.defaultIterations, greaterThanOrEqualTo(200000));
    });
  });

  group('Erkennung am Inhalt (nicht an der Endung)', () {
    test('Container-Erkennung', () async {
      final json = codec.encodeJson(data);
      expect(codec.detect(json), BackupContainer.json);
      expect(codec.detect(codec.gzipBytes(json)), BackupContainer.gzip);
      expect(
        codec.detect(
          await codec.encodeEncrypted(json, 'pw', iterations: _testIterations),
        ),
        BackupContainer.encrypted,
      );
      expect(codec.detect(utf8.encode('Hallo Welt')), BackupContainer.unknown);
      expect(codec.detect(<int>[]), BackupContainer.unknown);
    });

    test(
      'gzip-komprimiertes Backup wird auch mit falscher Endung gelesen',
      () async {
        final gz = codec.gzipBytes(codec.encodeJson(data));
        final restored = await codec.decode(gz); // Dateiname spielt keine Rolle
        expect(restored.recipes.length, 2);
      },
    );
  });

  group('Beschädigte oder fremde Dateien', () {
    test('leere Datei', () async {
      await expectCode(() => codec.decode(<int>[]), BackupErrorCode.unreadable);
    });

    test('kein Backup (Text)', () async {
      await expectCode(
        () => codec.decode(utf8.encode('Einkaufszettel')),
        BackupErrorCode.notABackup,
      );
    });

    test('abgeschnittenes JSON', () async {
      final json = codec.encodeJson(data);
      await expectCode(
        () => codec.decode(json.sublist(0, json.length ~/ 2)),
        BackupErrorCode.unreadable,
      );
    });

    test('JSON, aber kein neXart-Backup', () async {
      await expectCode(
        () => codec.decode(utf8.encode('{"foo": 1}')),
        BackupErrorCode.notABackup,
      );
      await expectCode(
        () => codec.decode(utf8.encode('{"format": "anderes", "version": 1}')),
        BackupErrorCode.notABackup,
      );
    });

    test('unbekannte (neuere) Backup-Version', () async {
      final doc =
          jsonDecode(utf8.decode(codec.encodeJson(data)))
              as Map<String, dynamic>;
      doc['version'] = 99;
      await expectCode(
        () => codec.decode(utf8.encode(jsonEncode(doc))),
        BackupErrorCode.unsupportedVersion,
      );
      doc['version'] = 0;
      await expectCode(
        () => codec.decode(utf8.encode(jsonEncode(doc))),
        BackupErrorCode.unsupportedVersion,
      );
      doc['version'] = 'eins';
      await expectCode(
        () => codec.decode(utf8.encode(jsonEncode(doc))),
        BackupErrorCode.unsupportedVersion,
      );
    });

    test(
      'inkonsistente Daten: Wochenplan verweist auf nicht vorhandenes Rezept',
      () async {
        final doc =
            jsonDecode(utf8.decode(codec.encodeJson(data)))
                as Map<String, dynamic>;
        ((doc['data'] as Map)['mealPlan'] as List).first['recipe'] =
            'gibt-es-nicht';
        try {
          await codec.decode(utf8.encode(jsonEncode(doc)));
          fail('erwartet');
        } on BackupException catch (e) {
          expect(e.code, BackupErrorCode.invalidData);
          expect(e.details.join(' '), contains('unbekanntes Rezept'));
        }
      },
    );

    test('ungültige Personenreferenz im Wochenplan', () async {
      final doc =
          jsonDecode(utf8.decode(codec.encodeJson(data)))
              as Map<String, dynamic>;
      ((doc['data'] as Map)['mealPlan'] as List).first['persons'] = ['geist'];
      await expectCode(
        () => codec.decode(utf8.encode(jsonEncode(doc))),
        BackupErrorCode.invalidData,
      );
    });

    test('nicht vorhandene Zutatenreferenz in einem Schritt', () async {
      final doc =
          jsonDecode(utf8.decode(codec.encodeJson(data)))
              as Map<String, dynamic>;
      final recipe = ((doc['data'] as Map)['recipes'] as List).first as Map;
      ((recipe['steps'] as List).first as Map)['uses'] = [
        {'ingredient': 'fremd', 'amount': 1, 'unit': 'g'},
      ];
      try {
        await codec.decode(utf8.encode(jsonEncode(doc)));
        fail('erwartet');
      } on BackupException catch (e) {
        expect(e.code, BackupErrorCode.invalidData);
        expect(e.details.join(' '), contains('stepUnknownIngredient'));
      }
    });

    test('negative Menge und ungültige Einheit in einem Rezept', () async {
      final doc =
          jsonDecode(utf8.decode(codec.encodeJson(data)))
              as Map<String, dynamic>;
      final recipe = ((doc['data'] as Map)['recipes'] as List).first as Map;
      ((recipe['ingredients'] as List).first as Map)['amount'] = -5;
      ((recipe['ingredients'] as List)[1] as Map)['unit'] = 'xyz';
      try {
        await codec.decode(utf8.encode(jsonEncode(doc)));
        fail('erwartet');
      } on BackupException catch (e) {
        expect(e.code, BackupErrorCode.invalidData);
        expect(
          e.details.join(' '),
          allOf(
            contains('ingredientInvalidAmount'),
            contains('ingredientInvalidUnit'),
          ),
        );
      }
    });

    test(
      'falscher Datentyp wird als ungültige Daten gemeldet (kein Absturz)',
      () async {
        final doc =
            jsonDecode(utf8.decode(codec.encodeJson(data)))
                as Map<String, dynamic>;
        (doc['data'] as Map)['recipes'] = 'kaputt';
        await expectCode(
          () => codec.decode(utf8.encode(jsonEncode(doc))),
          BackupErrorCode.invalidData,
        );
      },
    );

    test('beschädigte Base64-Bilddaten', () async {
      final doc =
          jsonDecode(utf8.decode(codec.encodeJson(data)))
              as Map<String, dynamic>;
      ((doc['images'] as Map).values.first as Map)['data'] =
          '***kein base64***';
      await expectCode(
        () => codec.decode(utf8.encode(jsonEncode(doc))),
        BackupErrorCode.invalidData,
      );
    });

    test('fehlende Bilder entfernen nur den Bildverweis', () async {
      final doc =
          jsonDecode(utf8.decode(codec.encodeJson(data)))
              as Map<String, dynamic>;
      (doc['images'] as Map).remove('img-r1');
      final restored = await codec.decode(utf8.encode(jsonEncode(doc)));
      expect(restored.recipes.first.imageId, isNull);
      expect(restored.persons.first.imageId, 'img-p1');
    });

    test('unbekannte Warengruppe wird auf "Sonstiges" gesetzt', () async {
      final doc =
          jsonDecode(utf8.decode(codec.encodeJson(data)))
              as Map<String, dynamic>;
      final recipe = ((doc['data'] as Map)['recipes'] as List).first as Map;
      ((recipe['ingredients'] as List).first as Map)['category'] = 'fantasie';
      final restored = await codec.decode(utf8.encode(jsonEncode(doc)));
      expect(restored.recipes.first.ingredients.first.categoryId, 'other');
    });

    test('Kochvorgang mit nicht vorhandenem Rezept wird verworfen', () async {
      final doc =
          jsonDecode(utf8.decode(codec.encodeJson(data)))
              as Map<String, dynamic>;
      ((doc['data'] as Map)['cookingSession'] as Map)['recipe'] = 'weg';
      final restored = await codec.decode(utf8.encode(jsonEncode(doc)));
      expect(restored.cookingSession, isNull);
    });
  });

  group('Migrationen (Backup-Format)', () {
    test('ältere Version wird schrittweise migriert', () async {
      // Zukünftiges Szenario: App schreibt v3; v1 und v2 müssen migriert werden.
      final migrator = BackupMigrator(
        currentVersion: 3,
        migrations: <int, BackupMigration>{
          1: (doc) {
            final data = Map<String, Object?>.of(
              doc['data']! as Map<String, Object?>,
            );
            data['settings'] = <String, Object?>{'migratedFrom1': true};
            return <String, Object?>{...doc, 'data': data};
          },
          2: (doc) {
            final data = Map<String, Object?>.of(
              doc['data']! as Map<String, Object?>,
            );
            data['settings'] = <String, Object?>{
              ...(data['settings']! as Map<String, Object?>),
              'migratedFrom2': true,
            };
            return <String, Object?>{...doc, 'data': data};
          },
        },
      );
      final newCodec = BackupCodec(migrator: migrator);
      final v1 = utf8.encode(
        jsonEncode(<String, Object?>{
          'format': 'nexartcook-backup',
          'version': 1,
          'data': <String, Object?>{
            'household': <String, Object?>{'id': 'h', 'name': 'Alt'},
          },
        }),
      );
      final restored = await newCodec.decode(v1);
      expect(restored.settings, <String, Object?>{
        'migratedFrom1': true,
        'migratedFrom2': true,
      });
      expect(restored.household.name, 'Alt');
    });

    test('Migrator kennt unterstützte Versionen', () {
      const migrator = BackupMigrator(
        currentVersion: 2,
        migrations: <int, BackupMigration>{1: _identity},
      );
      expect(migrator.supports(1), isTrue);
      expect(migrator.supports(2), isTrue);
      expect(migrator.supports(3), isFalse);
      expect(migrator.supports(0), isFalse);
      const gap = BackupMigrator(
        currentVersion: 3,
        migrations: <int, BackupMigration>{2: _identity},
      );
      expect(gap.supports(1), isFalse);
      expect(gap.supports(2), isTrue);
    });

    test('aktuelle Version ist 1 und wird ohne Migration gelesen', () {
      expect(const BackupMigrator().currentVersion, 1);
      expect(const BackupMigrator().supports(1), isTrue);
    });
  });

  test(
    'großes Backup (500 Rezepte, 2-MB-Bild) bleibt performant und lesbar',
    () async {
      final base = sampleBackupData(withImages: false);
      final many = BackupData(
        household: base.household,
        recipes: <Recipe>[
          for (var i = 0; i < 500; i++)
            recipe(
              id: 'r$i',
              name: 'Rezept $i',
              ingredients: <Ingredient>[
                ing('a', 'Zutat', 100, 'g'),
                ing('b', 'Salz', 1, 'pinch'),
              ],
              steps: <RecipeStep>[
                step(
                  's',
                  'Alles mischen',
                  uses: <StepIngredientUse>[
                    use('a', 100, 'g'),
                    use('b', 1, 'pinch'),
                  ],
                ),
              ],
            ),
        ],
        images: <BackupImage>[
          BackupImage(
            id: 'img-big',
            mimeType: 'image/jpeg',
            bytes: Uint8List(2 * 1024 * 1024),
          ),
        ],
      );
      final sw = Stopwatch()..start();
      final json = codec.encodeJson(many);
      final gz = codec.gzipBytes(json);
      final restored = await codec.decode(gz);
      sw.stop();
      expect(gz.length, lessThan(json.length));
      expect(restored.recipes.length, 500);
      expect(restored.images.single.bytes.length, 2 * 1024 * 1024);
      expect(sw.elapsedMilliseconds, lessThan(8000));
    },
  );
}

Map<String, Object?> _identity(Map<String, Object?> doc) => doc;
