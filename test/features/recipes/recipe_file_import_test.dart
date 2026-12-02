import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/domain/exchange/recipe_exchange.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/features/recipes/recipes_screen.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import 'recipes_test_helpers.dart';

Uint8List _export(
  List<Recipe> recipes, {
  ExchangeVariant variant = ExchangeVariant.minimal,
  List<BackupImage> images = const <BackupImage>[],
}) => const RecipeExchange().export(
  recipes,
  variant: variant,
  images: images,
  createdAt: testNow,
);

Uint8List _fileWith(List<Object?> recipes) => Uint8List.fromList(
  utf8.encode(
    jsonEncode(<String, Object?>{
      'format': 'nexartcook-recipes',
      'version': 1,
      'variant': 'minimal',
      'recipes': recipes,
    }),
  ),
);

Future<void> _startImport(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('add-recipe')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey<String>('add-file')));
  await tester.pumpAndSettle();
}

Recipe _overusing() => recipe(
  id: 'bad',
  name: 'Zu viel Mehl',
  ingredients: <Ingredient>[ing('i1', 'Mehl', 500, 'g')],
  steps: <RecipeStep>[
    step(
      's1',
      'Mehl verkneten',
      uses: <StepIngredientUse>[use('i1', 600, 'g')],
    ),
  ],
);

void main() {
  testWidgets(
    'importiert eine exportierte Rezeptdatei nach Vorschau und Bestätigung',
    (tester) async {
      final env = await recipesEnv();
      final source = <Recipe>[
        recipe(
          id: 'x1',
          name: 'Linsensuppe',
          ingredients: <Ingredient>[ing('i1', 'Linsen', 200, 'g')],
          steps: <RecipeStep>[
            step(
              's1',
              'Linsen kochen',
              uses: <StepIngredientUse>[use('i1', 200, 'g')],
            ),
          ],
        ),
        pizzaRecipe(),
      ];
      env.files.files.add(
        PickedFile(name: 'rezepte.json', bytes: _export(source)),
      );
      final state = await pumpScreen(tester, env, const RecipesScreen());
      expect(state.recipes.count, 3);

      await _startImport(tester);
      expect(
        find.text('Rezeptdatei importieren'),
        findsOneWidget,
      ); // Dialogtitel
      expect(find.text('2 Rezepte können importiert werden.'), findsOneWidget);
      expect(find.text('Linsensuppe'), findsOneWidget);
      expect(find.text('TK-Pizza'), findsWidgets);
      expect(
        find.textContaining('Vorhandene Rezepte bleiben unverändert.'),
        findsOneWidget,
      );
      // Noch nichts übernommen.
      expect(state.recipes.count, 3);

      await tester.tap(find.byKey(const ValueKey<String>('import-confirm')));
      await tester.pumpAndSettle();
      expect(state.recipes.count, 5);
      expect(
        state.recipes.recipes.where((r) => r.name == 'Linsensuppe'),
        hasLength(1),
      );
      // Die vorhandene Pizza bleibt, die importierte bekommt eine neue ID.
      expect(
        state.recipes.recipes.where((r) => r.name == 'TK-Pizza'),
        hasLength(2),
      );
      expect(find.text('2 Rezepte importiert.'), findsOneWidget);
    },
  );

  testWidgets(
    'die Vorschau trennt importierbare und abgelehnte Rezepte und nennt verständliche Gründe',
    (tester) async {
      final env = await recipesEnv();
      final good = recipe(
        id: 'g',
        name: 'Gute Suppe',
        ingredients: <Ingredient>[ing('i1', 'Wasser', 1, 'l')],
        steps: <RecipeStep>[
          step('s1', 'Kochen', uses: <StepIngredientUse>[use('i1', 1, 'l')]),
        ],
      );
      env.files.files.add(
        PickedFile(
          name: 'gemischt.json',
          bytes: _fileWith(<Object?>[
            good.toJson(),
            _overusing().toJson(),
            <String, Object?>{'name': 'Kaputt'},
          ]),
        ),
      );
      final state = await pumpScreen(tester, env, const RecipesScreen());
      await _startImport(tester);

      expect(find.text('1 Rezept kann importiert werden.'), findsOneWidget);
      expect(find.text('Gute Suppe'), findsOneWidget);
      expect(find.text('2 Rezepte werden übersprungen'), findsOneWidget);
      // Strukturfehler (Überverbrauch) in normaler Sprache.
      expect(find.text('Zu viel Mehl'), findsOneWidget);
      expect(
        find.text(
          '„Mehl“: In den Schritten werden 600 g verbraucht, im Rezept sind aber nur 500 g angegeben.',
        ),
        findsOneWidget,
      );
      // Nicht lesbarer Eintrag: Name und allgemeiner Grund, nie technische Texte.
      expect(find.text('Kaputt'), findsOneWidget);
      expect(
        find.text('Die Angaben sind unvollständig oder beschädigt.'),
        findsOneWidget,
      );
      expect(find.textContaining('Exception'), findsNothing);
      expect(find.textContaining('recipes['), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('import-confirm')));
      await tester.pumpAndSettle();
      expect(state.recipes.count, 4);
      expect(state.recipes.recipes.any((r) => r.name == 'Gute Suppe'), isTrue);
      expect(
        state.recipes.recipes.any((r) => r.name == 'Zu viel Mehl'),
        isFalse,
      );
      expect(find.text('1 Rezept importiert.'), findsOneWidget);
    },
  );

  testWidgets('Abbrechen übernimmt nichts', (tester) async {
    final env = await recipesEnv();
    env.files.files.add(
      PickedFile(name: 'r.json', bytes: _export(<Recipe>[pizzaRecipe()])),
    );
    final state = await pumpScreen(tester, env, const RecipesScreen());
    await _startImport(tester);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(state.recipes.count, 3);
    expect(find.textContaining('importiert.'), findsNothing);
  });

  testWidgets('eine gzip-komprimierte Rezeptdatei wird ebenfalls gelesen', (
    tester,
  ) async {
    final env = await recipesEnv();
    final gz = Uint8List.fromList(
      gzip.encode(_export(<Recipe>[pizzaRecipe()])),
    );
    env.files.files.add(PickedFile(name: 'r.json.gz', bytes: gz));
    final state = await pumpScreen(tester, env, const RecipesScreen());
    await _startImport(tester);
    await tester.tap(find.byKey(const ValueKey<String>('import-confirm')));
    await tester.pumpAndSettle();
    expect(state.recipes.count, 4);
  });

  testWidgets('Bilder aus einer vollständigen Datei werden mit importiert', (
    tester,
  ) async {
    final env = await recipesEnv();
    final withImage = pizzaRecipe().copyWith(imageId: 'bild-1');
    final bytes = _export(
      <Recipe>[withImage],
      variant: ExchangeVariant.complete,
      images: <BackupImage>[
        BackupImage(id: 'bild-1', mimeType: 'image/png', bytes: tinyPng()),
      ],
    );
    env.files.files.add(PickedFile(name: 'komplett.json', bytes: bytes));
    final state = await pumpScreen(tester, env, const RecipesScreen());
    await _startImport(tester);
    await tester.tap(find.byKey(const ValueKey<String>('import-confirm')));
    await tester.pumpAndSettle();
    // Das Seed-Rezept besitzt bereits ein Bild; gesucht ist das neu importierte.
    final imported = state.recipes.recipes.firstWhere(
      (r) => r.imageId != null && r.imageId != 'img-r1',
    );
    expect(imported.imageId, isNot('bild-1'));
    expect(env.images.files[imported.imageId], tinyPng());
  });

  group('Fehlerfälle', () {
    testWidgets('eine unlesbare Datei ergibt eine verständliche Meldung', (
      tester,
    ) async {
      final env = await recipesEnv();
      env.files.files.add(
        PickedFile(
          name: 'kaputt.json',
          bytes: Uint8List.fromList(utf8.encode('{ das ist kein json')),
        ),
      );
      await pumpScreen(tester, env, const RecipesScreen());
      await _startImport(tester);
      expect(
        find.text('Die Rezeptdatei kann nicht gelesen werden.'),
        findsOneWidget,
      );
      expect(find.textContaining('FormatException'), findsNothing);
      expect(find.textContaining('Unexpected'), findsNothing);
    });

    testWidgets('eine fremde JSON-Datei wird als solche erkannt', (
      tester,
    ) async {
      final env = await recipesEnv();
      env.files.files.add(
        PickedFile(
          name: 'fremd.json',
          bytes: Uint8List.fromList(utf8.encode('{"hallo": 1}')),
        ),
      );
      await pumpScreen(tester, env, const RecipesScreen());
      await _startImport(tester);
      expect(
        find.text('Diese Datei enthält keine neXart-cook-Rezepte.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'eine Datei einer neueren Version wird verständlich abgelehnt',
      (tester) async {
        final env = await recipesEnv();
        final bytes = Uint8List.fromList(
          utf8.encode(
            jsonEncode(<String, Object?>{
              'format': 'nexartcook-recipes',
              'version': 99,
              'recipes': <Object?>[],
            }),
          ),
        );
        env.files.files.add(PickedFile(name: 'neu.json', bytes: bytes));
        await pumpScreen(tester, env, const RecipesScreen());
        await _startImport(tester);
        expect(
          find.text(
            'Diese Rezeptdatei stammt aus einer nicht unterstützten Version.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('eine Datei ohne Rezepte meldet das', (tester) async {
      final env = await recipesEnv();
      env.files.files.add(
        PickedFile(name: 'leer.json', bytes: _fileWith(<Object?>[])),
      );
      await pumpScreen(tester, env, const RecipesScreen());
      await _startImport(tester);
      expect(find.text('Die Datei enthält keine Rezepte.'), findsOneWidget);
    });

    testWidgets('sind alle Rezepte fehlerhaft, ist Importieren nicht möglich', (
      tester,
    ) async {
      final env = await recipesEnv();
      env.files.files.add(
        PickedFile(
          name: 'schlecht.json',
          bytes: _export(<Recipe>[_overusing()]),
        ),
      );
      final state = await pumpScreen(tester, env, const RecipesScreen());
      await _startImport(tester);
      expect(
        find.text('Aus dieser Datei kann kein Rezept importiert werden.'),
        findsOneWidget,
      );
      final button = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('import-confirm')),
      );
      expect(button.onPressed, isNull);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(state.recipes.count, 3);
    });

    testWidgets('Abbruch der Dateiauswahl tut nichts', (tester) async {
      final env = await recipesEnv();
      final state = await pumpScreen(tester, env, const RecipesScreen());
      await _startImport(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(state.recipes.count, 3);
    });

    testWidgets('ein Fehler der Dateiauswahl wird nicht roh angezeigt', (
      tester,
    ) async {
      final env = await recipesEnv();
      env.files.throwOnPick = const FileSystemException(
        'Permission denied',
        '/storage/emulated/0/geheim.json',
      );
      await pumpScreen(tester, env, const RecipesScreen());
      await _startImport(tester);
      expect(
        find.text('Die Datei konnte nicht gelesen werden.'),
        findsOneWidget,
      );
      expect(find.textContaining('geheim'), findsNothing);
      expect(find.textContaining('FileSystemException'), findsNothing);
    });

    testWidgets(
      'ein unbekannter Fehler zeigt die allgemeine Meldung ohne Details',
      (tester) async {
        final env = await recipesEnv();
        env.files.throwOnPick = StateError('interner Zustand 0x42');
        await pumpScreen(tester, env, const RecipesScreen());
        await _startImport(tester);
        expect(
          find.text('Etwas ist schiefgelaufen. Bitte versuche es noch einmal.'),
          findsOneWidget,
        );
        expect(find.textContaining('0x42'), findsNothing);
        expect(find.textContaining('StateError'), findsNothing);
      },
    );
  });

  testWidgets(
    'die Vorschau mit vielen Rezepten läuft bei 360×640 und Skalierung 1,3 ohne Überlauf',
    (tester) async {
      setTextScale(tester, 1.3);
      final env = await recipesEnv();
      final many = <Recipe>[
        for (var i = 0; i < 60; i++)
          recipe(
            id: 'm$i',
            name: 'Importiertes Rezept mit langem Namen Nummer $i',
          ),
        _overusing(),
      ];
      env.files.files.add(
        PickedFile(
          name: 'viele.json',
          bytes: _fileWith(<Object?>[
            for (final r in many) r.toJson(),
            <String, Object?>{'name': 'Kaputt'},
          ]),
        ),
      );
      await pumpScreen(
        tester,
        env,
        const RecipesScreen(),
        size: const Size(360, 640),
      );
      await _startImport(tester);
      expect(find.text('60 Rezepte können importiert werden.'), findsOneWidget);
      await tester.drag(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -3000),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey<String>('import-confirm')),
        findsOneWidget,
      );
    },
  );
}
