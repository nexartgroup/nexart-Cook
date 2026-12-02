import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/exchange/recipe_exchange.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/features/import/import_hub_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_card.dart';
import 'package:nexart_cook/features/recipes/recipe_detail_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';
import 'package:nexart_cook/features/recipes/recipes_screen.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import 'recipes_test_helpers.dart';

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(
    find.byKey(const ValueKey<String>('recipe-search')),
    text,
  );
  await tester.pump();
}

Future<void> _openFilter(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('filter-button')));
  await tester.pumpAndSettle();
}

/// Scrollt das Filter-Sheet (nach unten, sonst nach oben), bis [finder] gebaut
/// und sichtbar ist.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  final scrollable = find
      .descendant(
        of: find.byType(DraggableScrollableSheet),
        matching: find.byType(Scrollable),
      )
      .first;
  for (final delta in <double>[200, -200]) {
    if (finder.evaluate().isNotEmpty) break;
    try {
      await tester.scrollUntilVisible(
        finder,
        delta,
        scrollable: scrollable,
        maxScrolls: 40,
      );
    } on StateError {
      // andere Richtung versuchen
    }
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _closeFilter(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('filter-done')));
  await tester.pumpAndSettle();
}

void main() {
  group('Anzeige', () {
    testWidgets(
      'zeigt Rezeptkarten mit Name, Dauer, Menge und Tags in Namensreihenfolge',
      (tester) async {
        final env = await recipesEnv();
        await pumpScreen(tester, env, const RecipesScreen());

        expect(find.text('Rezepte'), findsOneWidget);
        expect(find.text('3 Rezepte'), findsOneWidget);
        final names = tester
            .widgetList<RecipeCard>(find.byType(RecipeCard))
            .map((c) => c.recipe.name)
            .toList();
        expect(names, <String>[
          'Pasta mit Tomatensoße',
          'Pfannkuchen',
          'TK-Pizza',
        ]);

        expect(find.text('25 Min.'), findsOneWidget); // Timer 10 + 15 Minuten
        expect(find.text('12 Min.'), findsOneWidget);
        expect(find.text('2 Portionen'), findsOneWidget);
        expect(find.text('2 Stück'), findsOneWidget);
        expect(find.text('Pasta'), findsOneWidget);
        expect(find.text('schnell'), findsOneWidget);
        expect(find.text('Frühstück'), findsOneWidget);
      },
    );

    testWidgets(
      'markiert Rezepte mit unvollständigem Zutatenverbrauch mit einem Hinweis-Icon',
      (tester) async {
        final env = await recipesEnv();
        await pumpScreen(tester, env, const RecipesScreen());
        expect(
          find.byKey(const ValueKey<String>('hint-r-pancake')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('hint-r-pasta')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey<String>('hint-pizza')), findsNothing);
      },
    );

    testWidgets('Antippen öffnet die Detailansicht', (tester) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await tester.tap(find.text('TK-Pizza'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailScreen), findsOneWidget);
    });

    testWidgets('Favorit lässt sich per Stern umschalten', (tester) async {
      final env = await recipesEnv();
      final state = await pumpScreen(tester, env, const RecipesScreen());
      expect(state.recipes.byId('r-pancake')!.favorite, isFalse);

      await tester.tap(
        find.byKey(const ValueKey<String>('favorite-r-pancake')),
      );
      await tester.pumpAndSettle();
      expect(state.recipes.byId('r-pancake')!.favorite, isTrue);
      expect(
        find.byTooltip('Favorit entfernen'),
        findsNWidgets(2),
      ); // Pasta + Pfannkuchen

      await tester.tap(
        find.byKey(const ValueKey<String>('favorite-r-pancake')),
      );
      await tester.pumpAndSettle();
      expect(state.recipes.byId('r-pancake')!.favorite, isFalse);
    });
  });

  group('Suche', () {
    testWidgets('findet nach Name', (tester) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await _search(tester, 'pizza');
      expect(find.byType(RecipeCard), findsOneWidget);
      expect(find.text('TK-Pizza'), findsOneWidget);
      expect(find.text('1 von 3 Rezepten'), findsOneWidget);
    });

    testWidgets('findet nach Zutat', (tester) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await _search(tester, 'Mehl');
      expect(find.text('Pfannkuchen'), findsOneWidget);
      expect(find.byType(RecipeCard), findsOneWidget);
    });

    testWidgets('findet nach Tag, auch ohne Umlaute', (tester) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await _search(tester, 'frühstück');
      expect(find.text('Pfannkuchen'), findsOneWidget);
      expect(find.byType(RecipeCard), findsOneWidget);
    });

    testWidgets('wirkt live auf den globalen Zustand und lässt sich leeren', (
      tester,
    ) async {
      final env = await recipesEnv();
      final state = await pumpScreen(tester, env, const RecipesScreen());
      await _search(tester, 'nudeln');
      expect(state.recipes.query, 'nudeln');
      expect(find.byType(RecipeCard), findsOneWidget);

      await tester.tap(find.byTooltip('Suche leeren'));
      await tester.pump();
      expect(state.recipes.query, '');
      expect(find.byType(RecipeCard), findsNWidgets(3));
    });

    testWidgets(
      'ohne Treffer erscheint ein Leerzustand mit Filter zurücksetzen',
      (tester) async {
        final env = await recipesEnv();
        final state = await pumpScreen(tester, env, const RecipesScreen());
        await _search(tester, 'xyzxyz');
        expect(find.text('Keine passenden Rezepte'), findsOneWidget);
        expect(find.byType(RecipeCard), findsNothing);

        await tester.tap(find.byKey(const ValueKey<String>('reset-filters')));
        await tester.pump();
        expect(state.recipes.query, '');
        expect(find.byType(RecipeCard), findsNWidgets(3));
        // Das Suchfeld wurde ebenfalls geleert.
        expect(
          tester
              .widget<TextField>(
                find.byKey(const ValueKey<String>('recipe-search')),
              )
              .controller!
              .text,
          '',
        );
      },
    );
  });

  group('Filter', () {
    testWidgets('Nur Favoriten zeigt einen entfernbaren Chip', (tester) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await _openFilter(tester);
      await _reveal(
        tester,
        find.byKey(const ValueKey<String>('filter-favorites')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('filter-favorites')));
      await tester.pumpAndSettle();
      expect(find.text('1 Rezept anzeigen'), findsOneWidget);
      await _closeFilter(tester);

      expect(find.byType(RecipeCard), findsOneWidget);
      expect(find.text('Pasta mit Tomatensoße'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('chip-favorites')),
        findsOneWidget,
      );

      // Chip entfernen
      await tester.tap(find.byTooltip('Filter entfernen: Nur Favoriten'));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeCard), findsNWidgets(3));
      expect(
        find.byKey(const ValueKey<String>('chip-favorites')),
        findsNothing,
      );
    });

    testWidgets('maximale Dauer 15 Minuten', (tester) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await _openFilter(tester);
      await _reveal(tester, find.byKey(const ValueKey<String>('duration-15')));
      await tester.tap(find.byKey(const ValueKey<String>('duration-15')));
      await tester.pumpAndSettle();
      await _closeFilter(tester);
      expect(
        tester
            .widgetList<RecipeCard>(find.byType(RecipeCard))
            .map((c) => c.recipe.name),
        <String>['Pfannkuchen', 'TK-Pizza'],
      );
      expect(find.text('bis 15 Min.'), findsOneWidget);
    });

    testWidgets('Tag-Filter aus den vorhandenen Tags mit Häufigkeit', (
      tester,
    ) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await _openFilter(tester);
      await _reveal(tester, find.text('süß (1)'));
      expect(find.text('süß (1)'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('filter-tag-süß')));
      await tester.pumpAndSettle();
      await _closeFilter(tester);
      expect(find.byType(RecipeCard), findsOneWidget);
      expect(find.text('Pfannkuchen'), findsWidgets);
    });

    testWidgets('Ernährungsform und Personenprofil sind kombinierbar', (
      tester,
    ) async {
      final env = await recipesEnv();
      final state = await pumpScreen(tester, env, const RecipesScreen());
      await _openFilter(tester);

      // Nur aktive Personen stehen zur Auswahl (Ben ist inaktiv).
      await _reveal(
        tester,
        find.byKey(const ValueKey<String>('filter-person-p1')),
      );
      expect(
        find.byKey(const ValueKey<String>('filter-person-p1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('filter-person-p2')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('filter-person-p1')),
      ); // Anna: vegetarisch
      await tester.pumpAndSettle();
      expect(state.recipes.filter.profiles.map((p) => p.id), <String>['p1']);
      expect(find.text('1 Rezept anzeigen'), findsOneWidget);

      // zusätzlich Vegan: passt weiterhin zu Pasta
      await _reveal(
        tester,
        find.byKey(const ValueKey<String>('filter-diet-vegan')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('filter-diet-vegan')));
      await tester.pumpAndSettle();
      expect(find.text('1 Rezept anzeigen'), findsOneWidget);

      // und maximal 15 Minuten: Pasta dauert 25 Minuten -> kein Treffer
      await _reveal(tester, find.byKey(const ValueKey<String>('duration-15')));
      await tester.tap(find.byKey(const ValueKey<String>('duration-15')));
      await tester.pumpAndSettle();
      expect(find.text('Keine Rezepte anzeigen'), findsOneWidget);
      await _closeFilter(tester);

      expect(find.text('Keine passenden Rezepte'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('chip-person-p1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('chip-diet-vegan')),
        findsOneWidget,
      );
      expect(find.text('Anna'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('reset-filters')));
      await tester.pumpAndSettle();
      expect(state.recipes.filter.isEmpty, isTrue);
      expect(find.byType(RecipeCard), findsNWidgets(3));
    });

    testWidgets('Zurücksetzen neben den Chips entfernt alle Filter', (
      tester,
    ) async {
      final env = await recipesEnv();
      final state = await pumpScreen(tester, env, const RecipesScreen());
      await _openFilter(tester);
      await _reveal(
        tester,
        find.byKey(const ValueKey<String>('filter-favorites')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('filter-favorites')));
      await tester.pumpAndSettle();
      await _reveal(tester, find.byKey(const ValueKey<String>('duration-60')));
      await tester.tap(find.byKey(const ValueKey<String>('duration-60')));
      await tester.pumpAndSettle();
      await _closeFilter(tester);
      expect(find.byKey(const ValueKey<String>('chips-reset')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('chips-reset')));
      await tester.pumpAndSettle();
      expect(state.recipes.filter.isEmpty, isTrue);
      expect(find.byType(RecipeCard), findsNWidgets(3));
    });

    testWidgets(
      'Sortierung "Zuletzt gekocht" stellt gekochte Rezepte nach vorn',
      (tester) async {
        final env = await recipesEnv();
        final state = await pumpScreen(tester, env, const RecipesScreen());
        await state.recipes.markCooked('pizza');
        await tester.pump();
        await _openFilter(tester);
        await tester.tap(
          find.byKey(const ValueKey<String>('sort-recentlyCooked')),
        );
        await tester.pumpAndSettle();
        await _closeFilter(tester);
        expect(
          tester
              .widgetList<RecipeCard>(find.byType(RecipeCard))
              .first
              .recipe
              .id,
          'pizza',
        );
      },
    );
  });

  group('Leerzustand und Anlegen', () {
    testWidgets('ohne Rezepte werden Neues Rezept und Importieren angeboten', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const RecipesScreen());
      expect(find.text('Noch keine Rezepte'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('empty-new')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('empty-import')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey<String>('empty-file')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('empty-import')));
      await tester.pumpAndSettle();
      expect(find.byType(ImportHubScreen), findsOneWidget);
    });

    testWidgets('Neues Rezept aus dem Leerzustand öffnet den Editor', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const RecipesScreen());
      await tester.tap(find.byKey(const ValueKey<String>('empty-new')));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeEditorScreen), findsOneWidget);
    });

    testWidgets('das Hinzufügen-Menü bietet drei Wege', (tester) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await tester.tap(find.byKey(const ValueKey<String>('add-recipe')));
      await tester.pumpAndSettle();
      expect(find.text('Neues Rezept'), findsOneWidget);
      expect(find.text('Rezept importieren'), findsOneWidget);
      expect(find.text('Rezeptdatei importieren'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('add-new')));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeEditorScreen), findsOneWidget);
    });

    testWidgets('Rezept importieren öffnet die Importübersicht', (
      tester,
    ) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await tester.tap(find.byKey(const ValueKey<String>('add-recipe')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('add-import')));
      await tester.pumpAndSettle();
      expect(find.byType(ImportHubScreen), findsOneWidget);
    });
  });

  group('Auswahlmodus', () {
    testWidgets('langes Drücken wählt Rezepte aus und exportiert sie', (
      tester,
    ) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await tester.longPress(find.text('Pasta mit Tomatensoße'));
      await tester.pumpAndSettle();
      expect(find.text('1 ausgewählt'), findsOneWidget);
      expect(find.byType(Checkbox), findsNWidgets(3));

      await tester.tap(find.text('TK-Pizza'));
      await tester.pumpAndSettle();
      expect(find.text('2 ausgewählt'), findsOneWidget);
      // Im Auswahlmodus öffnet Antippen kein Detail.
      expect(find.byType(RecipeDetailScreen), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('export-selected')));
      await tester.pumpAndSettle();
      expect(find.text('2 Rezepte exportieren'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('export-minimal')));
      await tester.pumpAndSettle();

      expect(env.share.sharedFiles, hasLength(1));
      final shared = env.share.sharedFiles.single;
      expect(shared.fileName, 'nexartcook-recipes.json');
      final parsed = const RecipeExchange().parse(shared.bytes);
      expect(parsed.recipes.map((r) => r.recipe.name).toSet(), <String>{
        'Pasta mit Tomatensoße',
        'TK-Pizza',
      });
      expect(parsed.variant, ExchangeVariant.minimal);
      // Auswahlmodus ist danach beendet.
      expect(find.text('Rezepte'), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
    });

    testWidgets('Auswahl über die Werkzeugleiste, Alle auswählen und Beenden', (
      tester,
    ) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await tester.tap(find.byKey(const ValueKey<String>('select-mode')));
      await tester.pumpAndSettle();
      expect(find.text('0 ausgewählt'), findsOneWidget);
      // Ohne Auswahl lässt sich nichts exportieren.
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey<String>('export-selected')),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const ValueKey<String>('select-all')));
      await tester.pumpAndSettle();
      expect(find.text('3 ausgewählt'), findsOneWidget);

      await tester.tap(find.byTooltip('Auswahl beenden'));
      await tester.pumpAndSettle();
      expect(find.byType(Checkbox), findsNothing);
      expect(find.text('Rezepte'), findsOneWidget);
    });

    testWidgets('Zurück beendet den Auswahlmodus', (tester) async {
      final env = await recipesEnv();
      await pumpScreen(tester, env, const RecipesScreen());
      await tester.longPress(find.text('TK-Pizza'));
      await tester.pumpAndSettle();
      expect(find.byType(Checkbox), findsNWidgets(3));
      final dynamic widgetsAppState = tester.state(find.byType(WidgetsApp));
      await widgetsAppState.didPopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(Checkbox), findsNothing);
    });
  });

  group('Größe und Leistung', () {
    testWidgets('bei 360×640 und Textskalierung 1,3 gibt es keinen Überlauf', (
      tester,
    ) async {
      setTextScale(tester, 1.3);
      final longName = recipe(
        id: 'lang',
        name:
            'Ein außergewöhnlich langer Rezeptname mit Dinkelvollkornmehl und Kürbiskernen',
        tags: <String>[
          'Abendessen',
          'Herbstgemüse',
          'Vegetarisch',
          'Schnell',
          'Einfach',
        ],
        ingredients: <Ingredient>[ing('i', 'Mehl', 500, 'g')],
        steps: <RecipeStep>[
          step(
            's',
            'Backen',
            uses: <StepIngredientUse>[use('i', 100, 'g')],
            timer: 4500,
          ),
        ],
      );
      final env = await recipesEnv(
        recipes: <Recipe>[
          ...sampleBackupData(withImages: false).recipes,
          pancakeRecipe(),
          longName,
        ],
      );
      await pumpScreen(
        tester,
        env,
        const RecipesScreen(),
        size: const Size(360, 640),
      );
      expect(find.byType(RecipeCard), findsWidgets);

      // Filterchips, Filter-Sheet und Auswahlmodus ebenfalls ohne Überlauf.
      await _openFilter(tester);
      await _reveal(
        tester,
        find.byKey(const ValueKey<String>('filter-favorites')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('filter-favorites')));
      await _reveal(tester, find.byKey(const ValueKey<String>('duration-60')));
      await tester.tap(find.byKey(const ValueKey<String>('duration-60')));
      await tester.pumpAndSettle();
      for (var i = 0; i < 12; i++) {
        await tester.drag(
          find
              .descendant(
                of: find.byType(DraggableScrollableSheet),
                matching: find.byType(Scrollable),
              )
              .first,
          const Offset(0, -300),
        );
        await tester.pump();
      }
      await _closeFilter(tester);
      await tester.tap(find.byKey(const ValueKey<String>('chips-reset')));
      await tester.pumpAndSettle();
      await tester.longPress(find.byType(RecipeCard).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Leerzustand ohne Rezepte läuft bei 360×640 und Skalierung 1,3 ohne Überlauf',
      (tester) async {
        setTextScale(tester, 1.3);
        final env = await TestEnv.create();
        await pumpScreen(
          tester,
          env,
          const RecipesScreen(),
          size: const Size(360, 640),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Noch keine Rezepte'), findsOneWidget);
      },
    );

    testWidgets(
      'eine Liste mit 400 Rezepten wird nur träge aufgebaut und scrollt',
      (tester) async {
        final many = <Recipe>[
          for (var i = 0; i < 400; i++)
            recipe(
              id: 'r$i',
              name: 'Rezept ${i.toString().padLeft(3, '0')}',
              tags: <String>['Tag${i % 7}'],
              ingredients: <Ingredient>[ing('i$i', 'Zutat $i', 100, 'g')],
              steps: <RecipeStep>[
                step(
                  's$i',
                  'Zubereiten',
                  uses: <StepIngredientUse>[use('i$i', 100, 'g')],
                  timer: 60 * (i % 50 + 1),
                ),
              ],
            ),
        ];
        final env = await recipesEnv(recipes: many);
        await pumpScreen(
          tester,
          env,
          const RecipesScreen(),
          size: const Size(360, 640),
        );
        expect(find.text('400 Rezepte'), findsOneWidget);
        expect(find.byType(RecipeCard).evaluate().length, lessThan(20));

        await tester.fling(
          find.byType(Scrollable).last,
          const Offset(0, -8000),
          6000,
        );
        await tester.pumpAndSettle();
        expect(find.byType(RecipeCard).evaluate().length, lessThan(20));
        expect(find.text('Rezept 000'), findsNothing);

        await _search(tester, 'Rezept 399');
        expect(find.byType(RecipeCard), findsOneWidget);
      },
    );
  });

  testWidgets('englische Oberfläche zeigt englische Texte', (tester) async {
    final env = await recipesEnv();
    await pumpScreen(
      tester,
      env,
      const RecipesScreen(),
      locale: const Locale('en'),
    );
    expect(find.text('Recipes'), findsOneWidget);
    expect(find.text('3 recipes'), findsOneWidget);
    expect(find.text('Search recipes, ingredients or tags'), findsOneWidget);
    expect(find.text('2 portions'), findsOneWidget);
  });
}
