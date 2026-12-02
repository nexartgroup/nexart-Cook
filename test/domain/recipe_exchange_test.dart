import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/exchange/recipe_exchange.dart';

import '../support/builders.dart';

void main() {
  const exchange = RecipeExchange();
  final base = sampleBackupData();
  final pasta = base.recipes.first;
  final image = base.images.firstWhere((i) => i.id == 'img-r1');

  group('Rezept-Export / Import', () {
    test(
      'MINIMAL enthält nur die relevanten Daten (ohne Bild und Zeitstempel)',
      () {
        final bytes = exchange.export(
          [pasta],
          variant: ExchangeVariant.minimal,
          images: base.images,
        );
        final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        expect(json['format'], 'nexartcook-recipes');
        expect(json['version'], 1);
        expect(json['variant'], 'minimal');
        expect(json.containsKey('images'), isFalse);
        final r = (json['recipes'] as List).single as Map<String, dynamic>;
        expect(r['name'], 'Pasta mit Tomatensoße');
        expect(r.containsKey('image'), isFalse);
        expect(r.containsKey('createdAt'), isFalse);
        expect(r.containsKey('favorite'), isFalse);
        expect((r['ingredients'] as List).length, 3);
        expect((r['steps'] as List).length, 3);
        expect(r['tags'], ['Pasta', 'schnell']);
        expect(r['yield'], {'amount': 2.0, 'unit': 'portion'});
      },
    );

    test('KOMPLETT enthält Bilder und vollständige Metadaten', () {
      final bytes = exchange.export(
        [pasta],
        variant: ExchangeVariant.complete,
        images: base.images,
      );
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      expect(json['variant'], 'complete');
      expect((json['images'] as Map).keys, ['img-r1']);
      final r = (json['recipes'] as List).single as Map<String, dynamic>;
      expect(r['image'], 'img-r1');
      expect(r['favorite'], true);
      expect(r.containsKey('createdAt'), isTrue);
    });

    test(
      'Rundreise minimal: Inhalt bleibt, IDs sind neu, Verbrauch bleibt konsistent',
      () {
        final bytes = exchange.export([
          pasta,
        ], variant: ExchangeVariant.minimal);
        final result = exchange.parse(bytes);
        expect(result.rejected, isEmpty);
        final imported = result.recipes.single;
        expect(imported.isImportable, isTrue);
        expect(imported.validation.isComplete, isTrue);
        final r = imported.recipe;
        expect(r.id, isNot(pasta.id));
        expect(r.name, pasta.name);
        expect(r.imageId, isNull);
        expect(
          r.ingredients.map((i) => (i.name, i.amount, i.unitId)),
          pasta.ingredients.map((i) => (i.name, i.amount, i.unitId)),
        );
        expect(r.ingredients.first.id, isNot(pasta.ingredients.first.id));
        expect(
          r.ingredients.last.conversion,
          pasta.ingredients.last.conversion,
        );
        expect(r.ingredients.last.note, 'fein gehackt');
        expect(r.steps.map((s) => s.text), pasta.steps.map((s) => s.text));
        expect(r.steps.map((s) => s.timerSeconds), [null, 600, 900]);
        expect(r.tags, pasta.tags);
        // Schritt-Verweise zeigen auf die NEUEN Zutaten-IDs.
        final ids = r.ingredients.map((i) => i.id).toSet();
        for (final step in r.steps) {
          for (final use in step.uses) {
            expect(ids, contains(use.ingredientId));
          }
        }
      },
    );

    test('Rundreise komplett: Bild wird mit neuer ID übernommen', () {
      final bytes = exchange.export(
        [pasta],
        variant: ExchangeVariant.complete,
        images: base.images,
      );
      final result = exchange.parse(bytes);
      final r = result.recipes.single.recipe;
      expect(r.imageId, isNotNull);
      expect(r.imageId, isNot('img-r1'));
      expect(result.images.single.id, r.imageId);
      expect(result.images.single.bytes, image.bytes);
      expect(r.notes, pasta.notes);
      expect(r.favorite, isTrue);
    });

    test('mehrere Rezepte, GZip-Variante wird erkannt', () {
      final bytes = exchange.export(
        base.recipes,
        variant: ExchangeVariant.minimal,
      );
      final gz = Uint8List.fromList(gzip.encode(bytes));
      final result = exchange.parse(gz);
      expect(result.recipes.length, 2);
      expect(result.importable.length, 2);
    });

    test(
      'zweimal importieren erzeugt zwei voneinander unabhängige Rezepte',
      () {
        final bytes = exchange.export([
          pasta,
        ], variant: ExchangeVariant.minimal);
        final a = exchange.parse(bytes).recipes.single.recipe;
        final b = exchange.parse(bytes).recipes.single.recipe;
        expect(a.id, isNot(b.id));
        expect(a.ingredients.first.id, isNot(b.ingredients.first.id));
      },
    );
  });

  group('Validierung beim Import', () {
    Map<String, dynamic> docWith(
      void Function(Map<String, dynamic> recipe) edit,
    ) {
      final json =
          jsonDecode(
                utf8.decode(
                  exchange.export([pasta], variant: ExchangeVariant.minimal),
                ),
              )
              as Map<String, dynamic>;
      edit((json['recipes'] as List).first as Map<String, dynamic>);
      return json;
    }

    test('negative Menge macht das Rezept nicht importierbar', () {
      final doc = docWith(
        (r) => ((r['ingredients'] as List).first as Map)['amount'] = -1,
      );
      final result = exchange.parse(utf8.encode(jsonEncode(doc)));
      expect(result.recipes.single.isImportable, isFalse);
      expect(result.importable, isEmpty);
    });

    test('unbekannte Zutatenreferenz wird gemeldet, nicht repariert', () {
      final doc = docWith(
        (r) => ((r['steps'] as List).first as Map)['uses'] = [
          {'ingredient': 'x', 'amount': 1, 'unit': 'g'},
        ],
      );
      final result = exchange.parse(utf8.encode(jsonEncode(doc)));
      expect(result.recipes.single.isImportable, isFalse);
    });

    test('unvollständiger Zutatenverbrauch bleibt importierbar (Warnung)', () {
      final doc = docWith(
        (r) => ((r['steps'] as List).first as Map)['uses'] = <Object>[],
      );
      final result = exchange.parse(utf8.encode(jsonEncode(doc)));
      expect(result.recipes.single.isImportable, isTrue);
      expect(result.recipes.single.validation.isConsumptionComplete, isFalse);
    });

    test('fehlender Name', () {
      final doc = docWith((r) => r['name'] = '');
      expect(exchange.parse(utf8.encode(jsonEncode(doc))).importable, isEmpty);
    });

    test(
      'kaputter Eintrag wird abgelehnt, die übrigen bleiben importierbar',
      () {
        final json =
            jsonDecode(
                  utf8.decode(
                    exchange.export(
                      base.recipes,
                      variant: ExchangeVariant.minimal,
                    ),
                  ),
                )
                as Map<String, dynamic>;
        (json['recipes'] as List).insert(1, {
          'name': 'Kaputt',
          'yield': 'kein objekt',
        });
        final result = exchange.parse(utf8.encode(jsonEncode(json)));
        expect(result.rejected.length, 1);
        expect(result.rejected.single.name, 'Kaputt');
        expect(result.rejected.single.index, 1);
        expect(result.importable.length, 2);
      },
    );

    test('unbekannte Warengruppe wird zu "Sonstiges"', () {
      final doc = docWith(
        (r) =>
            ((r['ingredients'] as List).first as Map)['category'] = 'erfunden',
      );
      final result = exchange.parse(utf8.encode(jsonEncode(doc)));
      expect(
        result.recipes.single.recipe.ingredients.first.categoryId,
        'other',
      );
    });

    test('unbekannte Ernährungsform wird verworfen', () {
      final doc = docWith((r) => r['diets'] = ['vegan', 'erfunden']);
      final result = exchange.parse(utf8.encode(jsonEncode(doc)));
      expect(result.recipes.single.recipe.dietIds, ['vegan']);
    });
  });

  group('fehlerhafte Dateien', () {
    void expectCode(List<int> bytes, ExchangeErrorCode code) {
      try {
        exchange.parse(bytes);
        fail('ExchangeException erwartet');
      } on ExchangeException catch (e) {
        expect(e.code, code);
      }
    }

    test(
      'kein JSON',
      () => expectCode(utf8.encode('hallo'), ExchangeErrorCode.unreadable),
    );
    test(
      'anderes JSON',
      () =>
          expectCode(utf8.encode('{"a": 1}'), ExchangeErrorCode.notARecipeFile),
    );
    test(
      'Backup-Datei ist keine Rezeptdatei',
      () => expectCode(
        utf8.encode('{"format": "nexartcook-backup", "version": 1}'),
        ExchangeErrorCode.notARecipeFile,
      ),
    );
    test(
      'neuere Version',
      () => expectCode(
        utf8.encode(
          '{"format": "nexartcook-recipes", "version": 7, "recipes": []}',
        ),
        ExchangeErrorCode.unsupportedVersion,
      ),
    );
    test(
      'Rezepte kein Array',
      () => expectCode(
        utf8.encode(
          '{"format": "nexartcook-recipes", "version": 1, "recipes": 5}',
        ),
        ExchangeErrorCode.notARecipeFile,
      ),
    );
    test(
      'verschlüsselte Datei',
      () => expectCode(<int>[
        0x45,
        0x4E,
        0x43,
        1,
        2,
        3,
      ], ExchangeErrorCode.encrypted),
    );
    test(
      'defektes GZip',
      () => expectCode(<int>[
        0x1f,
        0x8b,
        8,
        0,
        9,
        9,
        9,
      ], ExchangeErrorCode.unreadable),
    );
  });
}
