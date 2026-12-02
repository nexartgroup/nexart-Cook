import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/domain/importing/recipe_draft.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/conversion_info.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';
import 'package:nexart_cook/state/recipe_controller.dart';
import 'package:provider/provider.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import 'recipes_test_helpers.dart';

const Size _tall = Size(700, 4200);

Future<void> _enter(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Wählt im Dropdown mit [key] den Eintrag mit dem Text [label].
Future<void> _selectDropdown(
  WidgetTester tester,
  Finder dropdown,
  String label,
) async {
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Neues Rezept mit Zutat und Schritt wird gespeichert', (
    tester,
  ) async {
    final env = await TestEnv.create();
    final result = await launchRoute(
      tester,
      env,
      (_) => const RecipeEditorScreen(),
      size: _tall,
    );

    expect(find.text('Neues Rezept'), findsWidgets);
    await _enter(
      tester,
      find.byKey(const ValueKey<String>('editor-name')),
      'Spaghetti Aglio',
    );

    await _tapKey(tester, 'add-ingredient');
    await _enter(tester, byKeyPrefix('ingredient-name-'), 'Spaghetti');
    await _enter(tester, byKeyPrefix('ingredient-amount-'), '250');

    await _tapKey(tester, 'add-step');
    await _enter(tester, byKeyPrefix('step-text-'), 'Spaghetti kochen');
    await _enter(tester, byKeyPrefix('step-minutes-'), '9');

    // Zutat über die Auswahl (nur Rezeptzutaten) dem Schritt zuordnen.
    await tester.tap(byKeyPrefix('step-add-use-'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spaghetti').last);
    await tester.pumpAndSettle();

    // Der Vorschlag ist der noch offene Rest (250 g): alles verbraucht.
    expect(find.text('Vollständig verbraucht'), findsOneWidget);
    expect(find.text('Alles in Ordnung'), findsOneWidget);

    await _tapKey(tester, 'editor-save');

    final recipes = env.state!.recipes.recipes;
    expect(recipes, hasLength(1));
    final saved = recipes.single;
    expect(saved.name, 'Spaghetti Aglio');
    expect(saved.ingredients.single.name, 'Spaghetti');
    expect(saved.ingredients.single.amount, 250);
    expect(saved.steps.single.timerSeconds, 540);
    expect(saved.steps.single.uses.single.amount, 250);
    expect(
      saved.steps.single.uses.single.ingredientId,
      saved.ingredients.single.id,
    );
    expect(result.popped, isTrue);
    expect((result.value! as Recipe).id, saved.id);
    expect(find.text('Rezept „Spaghetti Aglio“ gespeichert.'), findsOneWidget);
  });

  testWidgets(
    'Überverbrauch blockiert das Speichern mit verständlicher Meldung',
    (tester) async {
      final env = await TestEnv.create();
      final over = recipe(
        id: 'over',
        name: 'Brot',
        ingredients: <Ingredient>[ing('i1', 'Mehl', 500, 'g')],
        steps: <RecipeStep>[
          step(
            's1',
            'Mehl verkneten',
            uses: <StepIngredientUse>[use('i1', 600, 'g')],
          ),
        ],
      );
      final result = await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: over),
        size: _tall,
      );

      // Live-Anzeige: zu viel verbraucht, mit Soll und Ist.
      expect(find.text('Zu viel verbraucht'), findsOneWidget);
      expect(find.text('Soll 500 g · Ist 600 g'), findsOneWidget);
      expect(find.text('1 Fehler'), findsOneWidget);
      expect(
        find.text('Diese Fehler verhindern das Speichern:'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          '„Mehl“: In den Schritten werden 600 g verbraucht, im Rezept sind aber nur 500 g angegeben.',
        ),
        findsOneWidget,
      );

      await _tapKey(tester, 'editor-save');

      expect(env.state!.recipes.byId('over'), isNull);
      expect(result.popped, isFalse);
      expect(
        find.text('Speichern nicht möglich: Bitte behebe zuerst den Fehler.'),
        findsOneWidget,
      );
      expect(find.byType(RecipeEditorScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Die Zutatenauswahl im Schritt bietet nur Zutaten des Rezepts an',
    (tester) async {
      final env = await TestEnv.create();
      final base = recipe(
        id: 'sel',
        name: 'Salat',
        ingredients: <Ingredient>[
          ing('i1', 'Gurke', 1, 'piece'),
          ing('i2', 'Tomate', 2, 'piece'),
          ing('i3', 'Olivenöl', 2, 'tbsp'),
        ],
        steps: <RecipeStep>[
          step(
            's1',
            'Gemüse schneiden',
            uses: <StepIngredientUse>[use('i1', 1, 'piece')],
          ),
        ],
      );
      await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: base),
        size: _tall,
      );

      await tester.tap(byKeyPrefix('step-add-use-'));
      await tester.pumpAndSettle();

      // Auswahl zeigt die noch nicht im Schritt vorhandenen Rezeptzutaten …
      expect(byKeyPrefix('pick-'), findsNWidgets(2));
      expect(
        find.descendant(
          of: byKeyPrefix('pick-'),
          matching: find.text('Tomate'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: byKeyPrefix('pick-'),
          matching: find.text('Olivenöl'),
        ),
        findsOneWidget,
      );
      // … und bietet keine freie Texteingabe für neue Zutaten.
      expect(
        find.text('Zur Auswahl stehen nur die Zutaten dieses Rezepts.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Unterverbrauch ist nur eine Warnung und das Rezept lässt sich speichern',
    (tester) async {
      final env = await TestEnv.create();
      final under = recipe(
        id: 'under',
        name: 'Pfannkuchen',
        ingredients: <Ingredient>[
          ing('i1', 'Mehl', 500, 'g'),
          ing('i2', 'Salz', 1, 'pinch'),
        ],
        steps: <RecipeStep>[
          step(
            's1',
            'Teig rühren',
            uses: <StepIngredientUse>[use('i1', 400, 'g')],
          ),
        ],
      );
      final result = await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: under),
        size: _tall,
      );

      expect(find.text('Zu wenig verbraucht'), findsOneWidget);
      expect(find.text('Soll 500 g · Ist 400 g'), findsOneWidget);
      expect(find.text('Nicht verwendet'), findsOneWidget);
      expect(find.text('2 Hinweise'), findsOneWidget);
      expect(
        find.textContaining('Das Rezept kann trotzdem gespeichert werden'),
        findsOneWidget,
      );
      expect(find.text('Diese Fehler verhindern das Speichern:'), findsNothing);

      await _tapKey(tester, 'editor-save');

      expect(env.state!.recipes.byId('under'), isNotNull);
      expect(result.popped, isTrue);
    },
  );

  testWidgets(
    'Alle vier Verbrauchszustände werden mit Symbol und Text angezeigt',
    (tester) async {
      final env = await TestEnv.create();
      final mixed = recipe(
        id: 'mixed',
        name: 'Mix',
        ingredients: <Ingredient>[
          ing('a', 'Exakt', 100, 'g'),
          ing('b', 'Wenig', 100, 'g'),
          ing('c', 'Viel', 100, 'g'),
          ing('d', 'Unbenutzt', 100, 'g'),
        ],
        steps: <RecipeStep>[
          step(
            's1',
            'Alles vermengen',
            uses: <StepIngredientUse>[
              use('a', 100, 'g'),
              use('b', 40, 'g'),
              use('c', 150, 'g'),
            ],
          ),
        ],
      );
      await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: mixed),
        size: _tall,
      );

      expect(find.byKey(const ValueKey<String>('status-a')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('status-a')))
            .data,
        'Vollständig verbraucht',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('status-b')))
            .data,
        'Zu wenig verbraucht',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('status-c')))
            .data,
        'Zu viel verbraucht',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey<String>('status-d')))
            .data,
        'Nicht verwendet',
      );
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.byIcon(Icons.trending_down), findsOneWidget);
      expect(find.byIcon(Icons.trending_up), findsOneWidget);
      expect(find.byIcon(Icons.do_not_disturb_on_outlined), findsOneWidget);
    },
  );

  testWidgets(
    'Ungespeicherte Änderungen führen beim Zurückgehen zu einer Rückfrage',
    (tester) async {
      final env = await TestEnv.create();
      final result = await launchRoute(
        tester,
        env,
        (_) => const RecipeEditorScreen(),
        size: _tall,
      );

      // Ohne Änderung darf man direkt zurück.
      final back = find.byType(BackButton);
      expect(back, findsOneWidget);

      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-name')),
        'Halbfertig',
      );
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('Änderungen verwerfen?'), findsOneWidget);

      // Weiter bearbeiten: bleibt im Editor, Eingabe bleibt erhalten.
      await tester.tap(find.text('Weiter bearbeiten'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeEditorScreen), findsOneWidget);
      expect(find.text('Halbfertig'), findsOneWidget);

      await tester.tap(back);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verwerfen'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeEditorScreen), findsNothing);
      expect(result.popped, isTrue);
      expect(env.state!.recipes.recipes, isEmpty);
    },
  );

  testWidgets('Ohne Änderung schließt Zurück den Editor ohne Rückfrage', (
    tester,
  ) async {
    final env = await TestEnv.create();
    final result = await launchRoute(
      tester,
      env,
      (_) => const RecipeEditorScreen(),
      size: _tall,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Änderungen verwerfen?'), findsNothing);
    expect(result.popped, isTrue);
  });

  testWidgets(
    'Importhinweise werden angezeigt und Zutaten ohne Menge hervorgehoben',
    (tester) async {
      final env = await TestEnv.create();
      final draft = const RecipeDraft(
        name: 'Importiert',
        yieldAmount: null,
        ingredients: <DraftIngredient>[
          DraftIngredient(
            name: 'Salz',
            amount: 0,
            unitId: 'none',
            amountDetected: false,
          ),
          DraftIngredient(name: 'Mehl', amount: 200, unitId: 'g'),
        ],
        steps: <DraftStep>[DraftStep(text: 'Salz und Mehl mischen')],
      );
      final imported = draft.toRecipe(now: testNow);
      final result = await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(
          recipe: imported,
          importWarnings: const <ImportWarning>[
            ImportWarning(ImportWarningCode.yieldNotFound),
            ImportWarning(ImportWarningCode.amountMissing, detail: 'Salz'),
            ImportWarning(ImportWarningCode.partialExtraction),
          ],
        ),
        size: _tall,
      );

      expect(
        find.byKey(const ValueKey<String>('import-notice')),
        findsOneWidget,
      );
      expect(find.text('Bitte prüfen'), findsOneWidget);
      expect(
        find.textContaining('Die Menge wurde nicht erkannt'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Bei „Salz“ wurde keine Menge erkannt'),
        findsOneWidget,
      );
      expect(find.textContaining('nur teilweise erkannt'), findsOneWidget);
      // Nur die Zutat ohne erkannte Menge ist markiert.
      expect(
        find.text('Menge prüfen: Beim Import wurde keine Menge erkannt.'),
        findsOneWidget,
      );

      // Importierte Entwürfe sind "neu" und gehen beim Verlassen nicht still verloren.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Änderungen verwerfen?'), findsOneWidget);
      await tester.tap(find.text('Verwerfen'));
      await tester.pumpAndSettle();
      expect(result.popped, isTrue);
      expect(env.state!.recipes.recipes, isEmpty);
    },
  );

  testWidgets(
    'Ein importierter Entwurf wird beim Speichern als neues Rezept angelegt',
    (tester) async {
      final env = await TestEnv.create();
      final imported = const RecipeDraft(
        name: 'Gulasch',
        yieldAmount: 4,
        ingredients: <DraftIngredient>[
          DraftIngredient(name: 'Rindfleisch', amount: 500, unitId: 'g'),
        ],
        steps: <DraftStep>[
          DraftStep(text: 'Rindfleisch anbraten', timerSeconds: 600),
        ],
      ).toRecipe(now: testNow);
      final result = await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: imported),
        size: _tall,
      );

      expect(find.text('Neues Rezept'), findsWidgets);
      await _tapKey(tester, 'editor-save');
      final saved = env.state!.recipes.byId(imported.id);
      expect(saved, isNotNull);
      expect(saved!.name, 'Gulasch');
      expect(saved.ingredients.single.name, 'Rindfleisch');
      expect(result.popped, isTrue);
    },
  );

  testWidgets(
    'Automatisch zuordnen schlägt den fehlenden Verbrauch vor und lässt sich rückgängig machen',
    (tester) async {
      final env = await TestEnv.create();
      final open = recipe(
        id: 'auto',
        name: 'Nudeln',
        ingredients: <Ingredient>[
          ing('i1', 'Nudeln', 250, 'g'),
          ing('i2', 'Salz', 1, 'pinch'),
        ],
        steps: <RecipeStep>[
          step('s1', 'Wasser salzen und Salz zugeben'),
          step('s2', 'Nudeln kochen'),
        ],
      );
      await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: open),
        size: _tall,
      );

      expect(find.text('Nicht verwendet'), findsNWidgets(2));
      await _tapKey(tester, 'auto-assign');
      expect(find.text('Vollständig verbraucht'), findsNWidgets(2));
      expect(
        find.text('Zuordnung vorgeschlagen. Bitte prüfe die Schritte.'),
        findsOneWidget,
      );

      // Rückgängig stellt den Zustand davor wieder her.
      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(find.text('Nicht verwendet'), findsNWidgets(2));
    },
  );

  testWidgets(
    'Beim Löschen einer Zutat verschwindet auch ihre Verwendung in Schritten',
    (tester) async {
      final env = await TestEnv.create();
      final base = recipe(
        id: 'del',
        name: 'Suppe',
        ingredients: <Ingredient>[
          ing('i1', 'Wasser', 1, 'l'),
          ing('i2', 'Salz', 1, 'pinch'),
        ],
        steps: <RecipeStep>[
          step(
            's1',
            'Alles kochen',
            uses: <StepIngredientUse>[use('i1', 1, 'l'), use('i2', 1, 'pinch')],
          ),
        ],
      );
      await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: base),
        size: _tall,
      );
      expect(byKeyPrefix('use-amount-'), findsNWidgets(2));

      await tester.tap(find.byTooltip('Aktionen für Zutat 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zutat löschen'));
      await tester.pumpAndSettle();

      expect(byKeyPrefix('ingredient-name-'), findsOneWidget);
      expect(byKeyPrefix('use-amount-'), findsOneWidget);
      expect(find.text('Zutat „Salz“ gelöscht.'), findsOneWidget);

      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(byKeyPrefix('ingredient-name-'), findsNWidgets(2));
      expect(byKeyPrefix('use-amount-'), findsNWidgets(2));
    },
  );

  testWidgets('Zutaten und Schritte lassen sich umsortieren', (tester) async {
    final env = await TestEnv.create();
    final base = recipe(
      id: 'order',
      name: 'Reihenfolge',
      ingredients: <Ingredient>[
        ing('i1', 'Erste', 1, 'g'),
        ing('i2', 'Zweite', 1, 'g'),
      ],
    );
    await launchRoute(
      tester,
      env,
      (_) => RecipeEditorScreen(recipe: base),
      size: _tall,
    );

    await tester.tap(find.byTooltip('Aktionen für Zutat 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nach oben'));
    await tester.pumpAndSettle();

    await _tapKey(tester, 'editor-save');
    final saved = env.state!.recipes.byId('order')!;
    expect(saved.ingredients.map((i) => i.name), <String>['Zweite', 'Erste']);
  });

  testWidgets(
    'Einheiten im Schritt sind auf kompatible Einheiten der Zutat beschränkt',
    (tester) async {
      final env = await TestEnv.create();
      final base = recipe(
        id: 'units',
        name: 'Einheiten',
        ingredients: <Ingredient>[ing('i1', 'Mehl', 500, 'g')],
        steps: <RecipeStep>[
          step(
            's1',
            'Mehl wiegen',
            uses: <StepIngredientUse>[use('i1', 500, 'g')],
          ),
        ],
      );
      await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: base),
        size: _tall,
      );

      final dropdown = byKeyPrefix('use-unit-');
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      // Masseneinheiten ja, Volumen/Stück/Zehe nein.
      expect(find.text('kg · Kilogramm'), findsWidgets);
      expect(find.text('mg · Milligramm'), findsWidgets);
      expect(find.text('ml · Milliliter'), findsNothing);
      expect(find.text('Zehe'), findsNothing);
      expect(find.text('Stück'), findsNothing);
    },
  );

  testWidgets(
    'Mit hinterlegter Umrechnung wird auch die Einheit Zehe angeboten',
    (tester) async {
      final env = await TestEnv.create();
      final base = recipe(
        id: 'conv',
        name: 'Knoblauch',
        ingredients: <Ingredient>[
          ing('i1', 'Knoblauch', 10, 'g').copyWith(
            conversion: const ConversionInfo(<String, double>{'clove': 5}),
          ),
        ],
        steps: <RecipeStep>[
          step(
            's1',
            'Knoblauch hacken',
            uses: <StepIngredientUse>[use('i1', 10, 'g')],
          ),
        ],
      );
      await launchRoute(
        tester,
        env,
        (_) => RecipeEditorScreen(recipe: base),
        size: _tall,
      );
      final dropdown = byKeyPrefix('use-unit-');
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      expect(find.text('Zehe'), findsWidgets);
    },
  );

  testWidgets(
    'Bild aus der Galerie wird übernommen, gespeichert und lässt sich entfernen',
    (tester) async {
      final env = await TestEnv.create();
      env.files.images.add(PickedFile(name: 'foto.png', bytes: tinyPng()));
      await launchRoute(
        tester,
        env,
        (_) => const RecipeEditorScreen(),
        size: _tall,
      );

      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-name')),
        'Mit Bild',
      );
      expect(find.text('Noch kein Bild'), findsOneWidget);
      await _tapKey(tester, 'image-gallery');
      expect(find.text('Noch kein Bild'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('image-remove')),
        findsOneWidget,
      );

      await _tapKey(tester, 'editor-save');
      final saved = env.state!.recipes.recipes.single;
      expect(saved.imageId, isNotNull);
      expect(env.images.files.containsKey(saved.imageId), isTrue);
    },
  );

  testWidgets('Bildauswahl per Datei nutzt nur Bildformate', (tester) async {
    final env = await TestEnv.create();
    env.files.files.add(PickedFile(name: 'bild.png', bytes: tinyPng()));
    await launchRoute(
      tester,
      env,
      (_) => const RecipeEditorScreen(),
      size: _tall,
    );
    await _tapKey(tester, 'image-file');
    expect(find.byKey(const ValueKey<String>('image-remove')), findsOneWidget);
  });

  testWidgets('Ein Fehler bei der Bildauswahl wird verständlich gemeldet', (
    tester,
  ) async {
    final env = await TestEnv.create();
    env.files.throwOnPick = Exception('kaputt: /data/user/0/secret');
    await launchRoute(
      tester,
      env,
      (_) => const RecipeEditorScreen(),
      size: _tall,
    );
    await _tapKey(tester, 'image-camera');
    expect(
      find.text('Etwas ist schiefgelaufen. Bitte versuche es noch einmal.'),
      findsOneWidget,
    );
    expect(find.textContaining('secret'), findsNothing);
  });

  testWidgets('Vorhandenes Bild wird beim Bearbeiten entfernt', (tester) async {
    final base = recipe(
      id: 'img',
      name: 'Mit altem Bild',
    ).copyWith(imageId: 'img-alt');
    final env = await recipesEnv(
      recipes: <Recipe>[base],
      images: <BackupImage>[
        BackupImage(id: 'img-alt', mimeType: 'image/png', bytes: tinyPng()),
      ],
    );
    await launchRoute(
      tester,
      env,
      (context) => RecipeEditorScreen(
        recipe: context.read<RecipeController>().byId('img'),
      ),
      size: _tall,
    );
    await _tapKey(tester, 'image-remove');
    expect(find.text('Noch kein Bild'), findsOneWidget);
    await _tapKey(tester, 'editor-save');
    expect(env.state!.recipes.byId('img')!.imageId, isNull);
    expect(env.images.files.containsKey('img-alt'), isFalse);
  });

  testWidgets(
    'Tags per Chip-Eingabe, Vorschläge und Ernährungsformen werden gespeichert',
    (tester) async {
      final env = await recipesEnv();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeEditorScreen(),
        size: _tall,
      );

      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-name')),
        'Tag-Test',
      );
      await _enter(
        tester,
        find.byKey(const ValueKey<String>('tag-input')),
        'Herzhaft, Blitz',
      );
      expect(
        find.byKey(const ValueKey<String>('tag-Herzhaft')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('tag-Blitz')), findsOneWidget);
      // Vorschläge stammen aus vorhandenen Tags.
      await _tapKey(tester, 'tag-suggestion-pasta');
      expect(find.byKey(const ValueKey<String>('tag-pasta')), findsOneWidget);
      await _enter(
        tester,
        find.byKey(const ValueKey<String>('tag-input')),
        'Noch offen',
      );
      await _tapKey(tester, 'diet-vegan');

      await _tapKey(tester, 'editor-save');
      final saved = env.state!.recipes.recipes.firstWhere(
        (r) => r.name == 'Tag-Test',
      );
      expect(
        saved.tags,
        containsAll(<String>['Herzhaft', 'Blitz', 'pasta', 'Noch offen']),
      );
      expect(saved.dietIds, <String>['vegan']);
    },
  );

  testWidgets(
    'Menge und Einheit des Rezepts (TK-Pizza: 2 Stück) sowie Skalierungsart werden übernommen',
    (tester) async {
      final env = await TestEnv.create();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeEditorScreen(),
        size: _tall,
      );

      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-name')),
        'TK-Pizza',
      );
      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-yield-amount')),
        '2',
      );
      await _selectDropdown(
        tester,
        find.byKey(const ValueKey<String>('editor-yield-unit')),
        'Stück',
      );
      await _tapKey(tester, 'scaling-proportional');
      expect(
        find.textContaining('Zutaten werden anteilig berechnet'),
        findsWidgets,
      );
      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-duration')),
        '15',
      );

      await _tapKey(tester, 'editor-save');
      final saved = env.state!.recipes.recipes.single;
      expect(saved.yieldQuantity, const Quantity(2, 'piece'));
      expect(saved.scalingMode, ScalingMode.proportional);
      expect(saved.durationMinutes, 15);
    },
  );

  testWidgets(
    'Bearbeiten ändert ein vorhandenes Rezept und behält Umrechnung und Notiz',
    (tester) async {
      final env = await recipesEnv();
      final result = await launchRoute(
        tester,
        env,
        (context) => RecipeEditorScreen(
          recipe: context.read<RecipeController>().byId('r-pasta'),
        ),
        size: _tall,
      );

      expect(find.text('Rezept bearbeiten'), findsOneWidget);
      expect(find.text('Pasta mit Tomatensoße'), findsOneWidget);

      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-name')),
        'Pasta Pomodoro',
      );
      await _tapKey(tester, 'editor-save');

      final saved = env.state!.recipes.byId('r-pasta')!;
      expect(saved.name, 'Pasta Pomodoro');
      expect(saved.ingredients, hasLength(3));
      final garlic = saved.ingredients.last;
      expect(
        garlic.conversion,
        const ConversionInfo(<String, double>{'clove': 5}),
      );
      expect(garlic.note, 'fein gehackt');
      expect(saved.steps.map((s) => s.uses.length), <int>[1, 1, 1]);
      expect(saved.favorite, isTrue);
      expect(result.popped, isTrue);
    },
  );

  testWidgets(
    'Ein unverändertes vorhandenes Rezept lässt sich ohne Rückfrage verlassen',
    (tester) async {
      final env = await recipesEnv();
      final result = await launchRoute(
        tester,
        env,
        (context) => RecipeEditorScreen(
          recipe: context.read<RecipeController>().byId('r-pasta'),
        ),
        size: _tall,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Änderungen verwerfen?'), findsNothing);
      expect(result.popped, isTrue);
    },
  );

  testWidgets(
    'Umrechnung "1 Zehe = x g" lässt sich im aufklappbaren Bereich anlegen',
    (tester) async {
      final env = await TestEnv.create();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeEditorScreen(),
        size: _tall,
      );
      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-name')),
        'Umrechnung',
      );
      await _tapKey(tester, 'add-ingredient');
      await _enter(tester, byKeyPrefix('ingredient-name-'), 'Knoblauch');
      await _enter(tester, byKeyPrefix('ingredient-amount-'), '10');

      await tester.tap(byKeyPrefix('ingredient-more-'));
      await tester.pumpAndSettle();
      await tester.tap(byKeyPrefix('ingredient-conversion-add-'));
      await tester.pumpAndSettle();
      await _selectDropdown(tester, find.text('Stück').last, 'Zehe');
      await _enter(tester, find.widgetWithText(TextField, 'Gramm'), '5');

      await _tapKey(tester, 'editor-save');
      final saved = env.state!.recipes.recipes.single;
      expect(
        saved.ingredients.single.conversion,
        const ConversionInfo(<String, double>{'clove': 5}),
      );
    },
  );

  testWidgets(
    'Die Warengruppe wird aus dem Namen vorgeschlagen und lässt sich ändern',
    (tester) async {
      final env = await TestEnv.create();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeEditorScreen(),
        size: _tall,
      );
      await _enter(
        tester,
        find.byKey(const ValueKey<String>('editor-name')),
        'Kategorie',
      );
      await _tapKey(tester, 'add-ingredient');
      await _enter(tester, byKeyPrefix('ingredient-name-'), 'Zwiebel');
      await _enter(tester, byKeyPrefix('ingredient-amount-'), '2');
      await tester.tap(byKeyPrefix('ingredient-more-'));
      await tester.pumpAndSettle();
      expect(find.text('Obst & Gemüse'), findsWidgets);
      await _selectDropdown(
        tester,
        byKeyPrefix('ingredient-category-'),
        'Tiefkühl',
      );
      await _enter(tester, byKeyPrefix('ingredient-name-'), 'Zwiebeln');
      // Manuell gewählte Gruppe bleibt erhalten.
      expect(find.text('Tiefkühl'), findsWidgets);
      await _tapKey(tester, 'editor-save');
      expect(
        env.state!.recipes.recipes.single.ingredients.single.categoryId,
        'frozen',
      );
    },
  );

  testWidgets('Pflichtfelder werden nach einem Speicherversuch markiert', (
    tester,
  ) async {
    final env = await TestEnv.create();
    await launchRoute(
      tester,
      env,
      (_) => const RecipeEditorScreen(),
      size: _tall,
    );
    await _tapKey(tester, 'add-ingredient');
    await _tapKey(tester, 'add-step');
    await _tapKey(tester, 'editor-save');
    expect(find.text('Bitte gib einen Namen ein.'), findsOneWidget);
    expect(find.text('Pflichtfeld'), findsWidgets);
    expect(
      find.textContaining('Das Rezept braucht einen Namen.'),
      findsOneWidget,
    );
    expect(find.textContaining('Eine Zutat hat keinen Namen.'), findsOneWidget);
    expect(find.textContaining('Schritt 1 hat keinen Text.'), findsOneWidget);
    expect(env.state!.recipes.recipes, isEmpty);
  });

  group('Layout', () {
    testWidgets('Editor läuft bei 360×640 und Textskalierung 1,3 ohne Überlauf', (
      tester,
    ) async {
      setTextScale(tester, 1.3);
      final env = await recipesEnv();
      await launchRoute(
        tester,
        env,
        (context) => RecipeEditorScreen(
          recipe: context.read<RecipeController>().byId('r-pasta'),
        ),
        size: const Size(360, 640),
      );
      // Das ganze Formular durchscrollen: jede Zeile muss ohne Überlauf aufbaubar sein.
      final scrollable = find.byType(Scrollable).first;
      for (var i = 0; i < 40; i++) {
        await tester.drag(scrollable, const Offset(0, -300));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      expect(find.text('Zutatenverbrauch'), findsOneWidget);
    });

    testWidgets(
      'Editor mit Fehlern und aufgeklappten Zutatenfeldern läuft bei 1,3 ohne Überlauf',
      (tester) async {
        setTextScale(tester, 1.3);
        final env = await TestEnv.create();
        final base = recipe(
          id: 'lay',
          name:
              'Ein sehr langer Rezeptname, der in der schmalen Ansicht mehrere Zeilen braucht',
          yieldQuantity: const Quantity(2, 'piece'),
          ingredients: <Ingredient>[
            ing(
              'i1',
              'Dinkelvollkornmehl Type 1050 aus regionalem Anbau',
              500,
              'g',
            ),
            ing('i2', 'Milch', 300, 'ml'),
          ],
          steps: <RecipeStep>[
            step(
              's1',
              'Mehl und Milch zu einem glatten Teig verrühren und ruhen lassen',
              uses: <StepIngredientUse>[
                use('i1', 700, 'g'),
                use('i2', 100, 'ml'),
              ],
              timer: 5400,
            ),
          ],
        );
        await launchRoute(
          tester,
          env,
          (_) => RecipeEditorScreen(recipe: base),
          size: const Size(360, 640),
        );
        for (final more in byKeyPrefix(
          'ingredient-more-',
        ).evaluate().toList()) {
          await tester.tap(find.byWidget(more.widget));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(const ValueKey<String>('editor-save')));
        await tester.pumpAndSettle();
        final scrollable = find.byType(Scrollable).first;
        for (var i = 0; i < 40; i++) {
          await tester.drag(scrollable, const Offset(0, -300));
          await tester.pump();
        }
        expect(tester.takeException(), isNull);
      },
    );
  });
}
