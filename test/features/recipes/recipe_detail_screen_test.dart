import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/exchange/recipe_exchange.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/recipes/recipe_detail_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import 'recipes_test_helpers.dart';

const Size _tall = Size(700, 3000);

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _menu(WidgetTester tester, String item) async {
  await tester.tap(find.byKey(const ValueKey<String>('detail-menu')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

String _servings(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey<String>('servings-value')))
    .data!;

void main() {
  testWidgets(
    'zeigt Kopf, Zutaten, Schritte mit verwendeten Zutaten und Timern',
    (tester) async {
      final env = await recipesEnv();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'r-pasta'),
        size: _tall,
      );

      expect(find.text('Pasta mit Tomatensoße'), findsOneWidget);
      expect(find.text('Menge: 2 Portionen'), findsOneWidget);
      expect(find.text('25 Min.'), findsOneWidget);
      expect(find.text('Vegan'), findsOneWidget);
      expect(find.text('Pasta'), findsOneWidget);
      expect(find.text('schnell'), findsOneWidget);
      expect(find.text('Klassiker'), findsOneWidget); // Beschreibung
      expect(find.text('Oma'), findsOneWidget); // Quelle
      // Skalierungsmodus wird erklärt.
      expect(find.textContaining('Ganze Ansätze:'), findsOneWidget);

      // Zutaten
      expect(find.text('250 g'), findsWidgets);
      expect(find.text('Nudeln'), findsOneWidget);
      expect(find.text('2 Zehen'), findsWidgets);
      expect(find.text('fein gehackt'), findsOneWidget);
      // Schritte mit verwendeten Zutaten
      expect(find.text('Knoblauch hacken'), findsOneWidget);
      expect(find.text('2 Zehen Knoblauch'), findsOneWidget);
      expect(find.text('250 g Nudeln'), findsOneWidget);
      expect(find.text('10 Min.'), findsOneWidget); // Timer-Chip
      expect(find.text('15 Min.'), findsOneWidget);
      // Aktionen
      expect(find.byKey(const ValueKey<String>('detail-cook')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('detail-plan')), findsOneWidget);
      // Vollständig verbraucht: kein Hinweis.
      expect(
        find.byKey(const ValueKey<String>('consumption-notice')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Skalierung ändert die angezeigten Mengen, aber nicht Timer und gespeicherte Daten',
    (tester) async {
      final env = await recipesEnv();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'r-pasta'),
        size: _tall,
      );
      expect(_servings(tester), '2 Portionen');

      await _tapKey(tester, 'servings-increase');
      expect(_servings(tester), '3 Portionen');
      expect(find.text('375 g'), findsWidgets); // Nudeln 250 g * 1,5
      expect(find.text('600 g'), findsWidgets); // Tomaten 400 g * 1,5
      expect(find.text('3 Zehen'), findsWidgets);
      expect(find.text('375 g Nudeln'), findsOneWidget);
      expect(find.text('3 Zehen Knoblauch'), findsOneWidget);
      // Timer werden nicht skaliert.
      expect(find.text('10 Min.'), findsOneWidget);
      expect(find.text('15 Min.'), findsOneWidget);
      // Gespeichertes Rezept bleibt unverändert.
      expect(env.state!.recipes.byId('r-pasta')!.ingredients.first.amount, 250);

      await _tapKey(tester, 'servings-increase');
      expect(_servings(tester), '4 Portionen');
      expect(find.text('500 g'), findsWidgets);

      await _tapKey(tester, 'servings-reset');
      expect(_servings(tester), '2 Portionen');
      expect(find.text('250 g'), findsWidgets);
      expect(
        find.byKey(const ValueKey<String>('servings-reset')),
        findsNothing,
      );
    },
  );

  testWidgets('die Menge lässt sich nicht unter eine Einheit verringern', (
    tester,
  ) async {
    final env = await recipesEnv();
    await launchRoute(
      tester,
      env,
      (_) => const RecipeDetailScreen(recipeId: 'pizza'),
      size: _tall,
    );
    expect(_servings(tester), '2 Stück');
    await _tapKey(tester, 'servings-decrease');
    expect(_servings(tester), '1 Stück');
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey<String>('servings-decrease')),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('½ Packung'), findsWidgets); // Pizza-Packung halbiert
  });

  testWidgets(
    'Löschen fragt nach, warnt vor entfernten Mahlzeiten und löscht erst nach Bestätigung',
    (tester) async {
      final env = await recipesEnv();
      final result = await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'r-pasta'),
        size: _tall,
      );
      expect(
        env.state!.plan.entries.any((e) => e.recipeId == 'r-pasta'),
        isTrue,
      );

      await _menu(tester, 'Löschen');
      expect(find.text('Rezept löschen?'), findsOneWidget);
      expect(
        find.textContaining(
          'Geplante Mahlzeiten mit diesem Rezept werden aus dem Wochenplan entfernt.',
        ),
        findsOneWidget,
      );

      // Abbrechen: nichts passiert.
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(env.state!.recipes.byId('r-pasta'), isNotNull);
      expect(result.popped, isFalse);

      // Bestätigen: Rezept und geplante Mahlzeiten sind weg.
      await _menu(tester, 'Löschen');
      await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
      await tester.pumpAndSettle();
      expect(env.state!.recipes.byId('r-pasta'), isNull);
      expect(
        env.state!.plan.entries.any((e) => e.recipeId == 'r-pasta'),
        isFalse,
      );
      expect(result.popped, isTrue);
      expect(find.byType(RecipeDetailScreen), findsNothing);
      expect(find.text('Rezept gelöscht.'), findsOneWidget);
    },
  );

  testWidgets('Favorit lässt sich im Detail umschalten', (tester) async {
    final env = await recipesEnv();
    await launchRoute(
      tester,
      env,
      (_) => const RecipeDetailScreen(recipeId: 'pizza'),
      size: _tall,
    );
    await tester.tap(find.byKey(const ValueKey<String>('detail-favorite')));
    await tester.pumpAndSettle();
    expect(env.state!.recipes.byId('pizza')!.favorite, isTrue);
    expect(find.byTooltip('Favorit entfernen'), findsOneWidget);
  });

  group('Als gekocht markieren', () {
    Future<TestEnv> launch(
      WidgetTester tester, {
      List<PantryItem> pantry = const <PantryItem>[],
    }) async {
      final env = await recipesEnv();
      for (final item in pantry) {
        await env.store.shopping.savePantryItem(item);
      }
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'r-pasta'),
        size: _tall,
      );
      return env;
    }

    testWidgets(
      'vermerkt das Rezept und zieht den Vorrat ab; Rückgängig stellt ihn her',
      (tester) async {
        final env = await launch(
          tester,
          pantry: const <PantryItem>[
            PantryItem(id: 'pn', name: 'Nudeln', quantity: Quantity(1000, 'g')),
          ],
        );
        expect(env.state!.recipes.byId('r-pasta')!.lastCookedAt, isNull);
        await _menu(tester, 'Als gekocht markieren');

        expect(env.state!.recipes.byId('r-pasta')!.lastCookedAt, isNotNull);
        expect(
          find.textContaining('„Pasta mit Tomatensoße“ als gekocht vermerkt.'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Vorrat angepasst: 1 Zutat abgezogen.'),
          findsOneWidget,
        );
        PantryItem nudeln() =>
            env.state!.shopping.pantry.firstWhere((p) => p.id == 'pn');
        expect(nudeln().quantity, const Quantity(750, 'g'));

        await tester.tap(find.text('Vorrat zurücksetzen'));
        await tester.pumpAndSettle();
        expect(nudeln().quantity, const Quantity(1000, 'g'));
      },
    );

    testWidgets('die gewählte Menge zählt (4 statt 2 Portionen)', (
      tester,
    ) async {
      final env = await launch(
        tester,
        pantry: const <PantryItem>[
          PantryItem(id: 'pn', name: 'Nudeln', quantity: Quantity(1000, 'g')),
        ],
      );
      // 2 Portionen sind 250 g Nudeln; mit 2 Portionen mehr (4) werden es 500 g.
      await _tapKey(tester, 'servings-increase');
      await _tapKey(tester, 'servings-increase');
      expect(_servings(tester), '4 Portionen');
      await _menu(tester, 'Als gekocht markieren');
      expect(
        env.state!.shopping.pantry.single.quantity,
        const Quantity(500, 'g'),
      );
    });

    testWidgets('ohne passenden Vorrat nur der Vermerk, keine Vorratsmeldung', (
      tester,
    ) async {
      final env = await launch(tester);
      await _menu(tester, 'Als gekocht markieren');
      expect(env.state!.recipes.byId('r-pasta')!.lastCookedAt, isNotNull);
      expect(find.textContaining('als gekocht vermerkt.'), findsOneWidget);
      expect(find.textContaining('Vorrat angepasst'), findsNothing);
      expect(find.text('Vorrat zurücksetzen'), findsNothing);
    });
  });

  testWidgets('Duplizieren legt eine Kopie mit Namenssuffix an und zeigt sie', (
    tester,
  ) async {
    final env = await recipesEnv();
    await launchRoute(
      tester,
      env,
      (_) => const RecipeDetailScreen(recipeId: 'pizza'),
      size: _tall,
    );
    await _menu(tester, 'Duplizieren');

    final copies = env.state!.recipes.recipes
        .where((r) => r.name == 'TK-Pizza (Kopie)')
        .toList();
    expect(copies, hasLength(1));
    expect(copies.single.id, isNot('pizza'));
    expect(find.text('TK-Pizza (Kopie)'), findsOneWidget);
    expect(find.text('Rezept dupliziert.'), findsOneWidget);
  });

  testWidgets(
    'Teilen/Exportieren bietet minimal und vollständig und übergibt die Datei an das Teilen',
    (tester) async {
      final env = await recipesEnv();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'r-pasta'),
        size: _tall,
      );
      await _menu(tester, 'Teilen und exportieren');
      expect(find.text('Rezept exportieren'), findsOneWidget);
      expect(find.text('Minimal'), findsOneWidget);
      expect(find.text('Vollständig'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('export-complete')));
      await tester.pumpAndSettle();
      expect(env.share.sharedFiles, hasLength(1));
      final parsed = const RecipeExchange().parse(
        env.share.sharedFiles.single.bytes,
      );
      expect(parsed.variant, ExchangeVariant.complete);
      expect(parsed.recipes.single.recipe.name, 'Pasta mit Tomatensoße');
      expect(
        parsed.recipes.single.recipe.favorite,
        isTrue,
      ); // vollständige Metadaten
    },
  );

  testWidgets('Export "Minimal" lässt persönliche Metadaten weg', (
    tester,
  ) async {
    final env = await recipesEnv();
    await launchRoute(
      tester,
      env,
      (_) => const RecipeDetailScreen(recipeId: 'r-pasta'),
      size: _tall,
    );
    await _menu(tester, 'Teilen und exportieren');
    await tester.tap(find.byKey(const ValueKey<String>('export-minimal')));
    await tester.pumpAndSettle();
    final parsed = const RecipeExchange().parse(
      env.share.sharedFiles.single.bytes,
    );
    expect(parsed.variant, ExchangeVariant.minimal);
    expect(parsed.recipes.single.recipe.favorite, isFalse);
  });

  testWidgets('Abbrechen im Exportdialog teilt nichts', (tester) async {
    final env = await recipesEnv();
    await launchRoute(
      tester,
      env,
      (_) => const RecipeDetailScreen(recipeId: 'r-pasta'),
      size: _tall,
    );
    await _menu(tester, 'Teilen und exportieren');
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(env.share.sharedFiles, isEmpty);
  });

  testWidgets(
    'Unvollständiger Zutatenverbrauch wird mit Hinweis und Betroffenen gezeigt',
    (tester) async {
      final env = await recipesEnv();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'r-pancake'),
        size: _tall,
      );
      expect(
        find.byKey(const ValueKey<String>('consumption-notice')),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Nicht alle Zutaten werden in den Schritten vollständig verbraucht',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Betroffen: Mehl'), findsOneWidget);

      await tester.tap(find.text('Prüfen'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeEditorScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Bearbeiten öffnet den Editor und Änderungen erscheinen im Detail',
    (tester) async {
      final env = await recipesEnv();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'pizza'),
        size: _tall,
      );
      await tester.tap(find.byKey(const ValueKey<String>('detail-edit')));
      await tester.pumpAndSettle();
      expect(find.text('Rezept bearbeiten'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('editor-name')),
        'Pizza Margherita',
      );
      await tester.pump();
      await _tapKey(tester, 'editor-save');
      expect(find.byType(RecipeEditorScreen), findsNothing);
      expect(find.text('Pizza Margherita'), findsOneWidget);
    },
  );

  testWidgets(
    'Ein Rezept ohne Schritte hat keinen Kochen-Knopf, aber Zum Wochenplan',
    (tester) async {
      final env = await recipesEnv(
        recipes: <Recipe>[
          recipe(
            id: 'leer',
            name: 'Nur Idee',
            ingredients: <Ingredient>[ing('i', 'Salz', 1, 'pinch')],
          ),
        ],
      );
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'leer'),
        size: _tall,
      );
      expect(find.byKey(const ValueKey<String>('detail-cook')), findsNothing);
      expect(find.byKey(const ValueKey<String>('detail-plan')), findsOneWidget);
      expect(
        find.text('Keine Zubereitungsschritte angegeben.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Ein nicht (mehr) vorhandenes Rezept zeigt eine verständliche Meldung',
    (tester) async {
      final env = await recipesEnv();
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'gibt-es-nicht'),
      );
      expect(find.text('Dieses Rezept gibt es nicht mehr.'), findsOneWidget);
    },
  );

  testWidgets(
    'Die Detailansicht läuft bei 360×640 und Textskalierung 1,3 ohne Überlauf',
    (tester) async {
      setTextScale(tester, 1.3);
      final env = await recipesEnv(
        recipes: <Recipe>[
          recipe(
            id: 'lang',
            name:
                'Ein sehr langer Rezeptname für die schmale Ansicht mit Dinkelvollkornmehl',
            tags: <String>[
              'Abendessen',
              'Herbstgemüse',
              'Vegetarisch',
              'Schnell',
            ],
            dietIds: <String>['vegan', 'gluten_free'],
            ingredients: <Ingredient>[
              ing(
                'i1',
                'Dinkelvollkornmehl Type 1050 aus regionalem Anbau',
                500,
                'g',
              ),
              ing('i2', 'Rapsöl', 2, 'tbsp'),
            ],
            steps: <RecipeStep>[
              step(
                's1',
                'Mehl und Öl zu einem glatten Teig verrühren und danach lange ruhen lassen',
                uses: <StepIngredientUse>[
                  use('i1', 500, 'g'),
                  use('i2', 2, 'tbsp'),
                ],
                timer: 5430,
              ),
            ],
          ).copyWith(
            description:
                'Eine längere Beschreibung, die über mehrere Zeilen laufen muss, damit der Test sie prüft.',
            notes: 'Notiz mit viel Text, die ebenfalls umbrechen muss.',
            source:
                'https://example.org/ein/sehr/langer/pfad/zum/rezept/mit/vielen/teilen',
          ),
        ],
      );
      await launchRoute(
        tester,
        env,
        (_) => const RecipeDetailScreen(recipeId: 'lang'),
        size: const Size(360, 640),
      );
      final scrollable = find.byType(Scrollable).first;
      for (var i = 0; i < 20; i++) {
        await tester.drag(scrollable, const Offset(0, -300));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Timer werden als Minuten und Sekunden angezeigt', (
    tester,
  ) async {
    final env = await recipesEnv(
      recipes: <Recipe>[
        recipe(
          id: 'timer',
          name: 'Timer',
          ingredients: <Ingredient>[ing('i1', 'Wasser', 1, 'l')],
          steps: <RecipeStep>[
            step(
              's1',
              'Kurz',
              uses: <StepIngredientUse>[use('i1', 1, 'l')],
              timer: 45,
            ),
            step('s2', 'Mittel', timer: 150),
            step('s3', 'Lang', timer: 5400),
          ],
        ),
      ],
    );
    await launchRoute(
      tester,
      env,
      (_) => const RecipeDetailScreen(recipeId: 'timer'),
      size: _tall,
    );
    expect(find.text('45 Sek.'), findsOneWidget);
    expect(find.text('2 Min. 30 Sek.'), findsOneWidget);
    expect(find.text('1 Std. 30 Min.'), findsWidgets);
  });

  testWidgets('im dunklen Design läuft die Detailansicht ohne Fehler', (
    tester,
  ) async {
    final env = await recipesEnv();
    await launchRoute(
      tester,
      env,
      (_) => const RecipeDetailScreen(recipeId: 'r-pancake'),
      size: const Size(360, 640),
      themeMode: ThemeMode.dark,
    );
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < 10; i++) {
      await tester.drag(scrollable, const Offset(0, -300));
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey<String>('detail-plan')), findsOneWidget);
  });
}
