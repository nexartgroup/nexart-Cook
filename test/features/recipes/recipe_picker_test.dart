import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/recipes/recipe_search.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/recipes/recipe_picker.dart';
import 'package:nexart_cook/state/household_controller.dart';
import 'package:provider/provider.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import 'recipes_test_helpers.dart';

/// Ergebnis des Pickers (der Aufruf selbst liefert `null` bei Abbruch).
class _PickResult {
  Recipe? recipe;
  bool done = false;
}

/// Startbildschirm, dessen Knopf [pickRecipe] öffnet. Die Personen werden zur
/// Laufzeit aus dem Haushalt gelesen.
class _Host extends StatelessWidget {
  const _Host({required this.result, this.withPersons = false, this.title});

  final _PickResult result;
  final bool withPersons;
  final String? title;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ElevatedButton(
        key: const ValueKey<String>('open-picker'),
        onPressed: () async {
          final persons = withPersons
              ? context.read<HouseholdController>().activePersons
              : const <Person>[];
          final picked = await pickRecipe(
            context,
            forPersons: persons,
            title: title,
          );
          result
            ..recipe = picked
            ..done = true;
        },
        child: const Text('Auswählen'),
      ),
    ),
  );
}

Future<_PickResult> _open(
  WidgetTester tester,
  TestEnv env, {
  bool withPersons = false,
  String? title,
  Size? size,
  Locale locale = const Locale('de'),
}) async {
  final result = _PickResult();
  await pumpScreen(
    tester,
    env,
    _Host(result: result, withPersons: withPersons, title: title),
    size: size,
    locale: locale,
  );
  await tester.tap(find.byKey(const ValueKey<String>('open-picker')));
  await tester.pumpAndSettle();
  return result;
}

Finder _row(String id) => find.byKey(ValueKey<String>('picker-$id'));

/// Tippt einen Chip der (horizontal scrollenden) Chipleiste an; im Test mit
/// der breiten Ahem-Schrift passt nicht alles gleichzeitig auf den Schirm.
Future<void> _tapChip(WidgetTester tester, String key) async {
  final chip = find.byKey(ValueKey<String>(key));
  final row = find.byWidgetPredicate(
    (w) => w is ListView && w.scrollDirection == Axis.horizontal,
  );
  // Der erste Chip liegt links, die übrigen rechts davon.
  final direction = key == 'picker-fits' ? 80.0 : -80.0;
  for (var i = 0; i < 30 && chip.evaluate().isEmpty; i++) {
    await tester.drag(row, Offset(direction, 0));
    await tester.pump();
  }
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(
    find.byKey(const ValueKey<String>('picker-search')),
    text,
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Rezeptauswahl: Anzeige', () {
    testWidgets('zeigt Titel, Suchfeld und alle Rezepte', (tester) async {
      final env = await recipesEnv();
      await _open(tester, env);
      expect(find.text('Rezept auswählen'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('picker-search')),
        findsOneWidget,
      );
      expect(_row('r-pasta'), findsOneWidget);
      expect(_row('pizza'), findsOneWidget);
      expect(_row('r-pancake'), findsOneWidget);
      expect(find.text('Pasta mit Tomatensoße'), findsOneWidget);
    });

    testWidgets('ein eigener Titel ersetzt den Standardtitel', (tester) async {
      final env = await recipesEnv();
      await _open(tester, env, title: 'Rezept für Montag');
      expect(find.text('Rezept für Montag'), findsOneWidget);
      expect(find.text('Rezept auswählen'), findsNothing);
    });

    testWidgets('Zeile zeigt schon, wie viel vorgeschlagen wird', (
      tester,
    ) async {
      final env = await recipesEnv();
      await _open(tester, env);
      // Ohne Personen: eine Einheit der Rezeptmenge.
      expect(
        find.descendant(
          of: _row('r-pasta'),
          matching: find.text('Vorschlag: 1 Portion'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _row('pizza'),
          matching: find.text('Vorschlag: 1 Stück'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Zeile zeigt Dauer, Menge und Favoritenstern', (tester) async {
      final env = await recipesEnv();
      await _open(tester, env);
      // Pasta: 25 Min. (Schritt-Timer), 2 Portionen, Favorit.
      final pasta = find.descendant(
        of: _row('r-pasta'),
        matching: find.textContaining('25 Min.'),
      );
      expect(pasta, findsOneWidget);
      expect(
        find.descendant(of: _row('r-pasta'), matching: find.byIcon(Icons.star)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _row('pizza'), matching: find.byIcon(Icons.star)),
        findsNothing,
      );
    });

    testWidgets('ohne Rezepte erscheint ein verständlicher Leerzustand', (
      tester,
    ) async {
      final env = await recipesEnv(recipes: <Recipe>[]);
      await _open(tester, env);
      expect(find.text('Du hast noch keine Rezepte.'), findsOneWidget);
    });
  });

  group('Rezeptauswahl: Suche', () {
    testWidgets('Suche nach dem Namen', (tester) async {
      final env = await recipesEnv();
      await _open(tester, env);
      await _search(tester, 'pizza');
      expect(_row('pizza'), findsOneWidget);
      expect(_row('r-pasta'), findsNothing);
      expect(_row('r-pancake'), findsNothing);
    });

    testWidgets('Suche nach einer Zutat', (tester) async {
      final env = await recipesEnv();
      await _open(tester, env);
      await _search(tester, 'Milch');
      expect(_row('r-pancake'), findsOneWidget);
      expect(_row('r-pasta'), findsNothing);
    });

    testWidgets('Suche nach einem Tag', (tester) async {
      final env = await recipesEnv();
      await _open(tester, env);
      await _search(tester, 'schnell');
      expect(_row('r-pasta'), findsOneWidget);
      expect(_row('pizza'), findsNothing);
    });

    testWidgets(
      'ohne Treffer erscheint der Leerzustand, Leeren zeigt wieder alle',
      (tester) async {
        final env = await recipesEnv();
        await _open(tester, env);
        await _search(tester, 'Zzzzqx');
        expect(find.text('Keine passenden Rezepte'), findsOneWidget);
        expect(find.byType(ListView), findsOneWidget); // nur die Chipleiste
        await tester.tap(find.byTooltip('Suche leeren'));
        await tester.pumpAndSettle();
        expect(find.text('Keine passenden Rezepte'), findsNothing);
        expect(_row('r-pasta'), findsOneWidget);
        expect(_row('pizza'), findsOneWidget);
      },
    );
  });

  group('Rezeptauswahl: Filter', () {
    testWidgets('Favoriten zeigt nur Favoriten', (tester) async {
      final env = await recipesEnv();
      await _open(tester, env);
      await _tapChip(tester, 'picker-favorites');
      expect(_row('r-pasta'), findsOneWidget);
      expect(_row('pizza'), findsNothing);
      expect(_row('r-pancake'), findsNothing);
    });

    testWidgets('bis 30 Min. blendet längere Rezepte aus', (tester) async {
      final env = await recipesEnv(
        recipes: <Recipe>[
          recipe(
            id: 'kurz',
            name: 'Kurzes Gericht',
          ).copyWith(durationMinutes: 20),
          recipe(
            id: 'lang',
            name: 'Langer Braten',
          ).copyWith(durationMinutes: 120),
          recipe(id: 'ohne', name: 'Ohne Angabe'),
        ],
      );
      await _open(tester, env);
      expect(_row('lang'), findsOneWidget);
      await _tapChip(tester, 'picker-quick');
      expect(_row('kurz'), findsOneWidget);
      expect(_row('lang'), findsNothing);
      expect(_row('ohne'), findsNothing);
    });

    testWidgets(
      'ohne Personen gibt es keinen Chip "Passt für ausgewählte Personen"',
      (tester) async {
        final env = await recipesEnv();
        await _open(tester, env);
        expect(find.byKey(const ValueKey<String>('picker-fits')), findsNothing);
      },
    );

    testWidgets(
      'mit Personen ist der Chip vorgewählt und filtert nach dem Profil',
      (tester) async {
        final env = await recipesEnv();
        await _open(tester, env, withPersons: true);
        final chip = find.byKey(const ValueKey<String>('picker-fits'));
        expect(chip, findsOneWidget);
        expect(tester.widget<FilterChip>(chip).selected, isTrue);
        // Anna isst vegetarisch: nur die vegane Pasta passt.
        expect(_row('r-pasta'), findsOneWidget);
        expect(_row('pizza'), findsNothing);
        expect(_row('r-pancake'), findsNothing);

        // Chip abwählen: wieder alle Rezepte.
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(tester.widget<FilterChip>(chip).selected, isFalse);
        expect(_row('pizza'), findsOneWidget);
        expect(_row('r-pancake'), findsOneWidget);
      },
    );

    testWidgets('Suche und Chips lassen sich kombinieren', (tester) async {
      final env = await recipesEnv();
      await _open(tester, env);
      await _tapChip(tester, 'picker-favorites');
      await _search(tester, 'pizza');
      expect(find.text('Keine passenden Rezepte'), findsOneWidget);
      await _search(tester, 'pasta');
      expect(_row('r-pasta'), findsOneWidget);
    });
  });

  group('Rezeptauswahl: Ergebnis', () {
    testWidgets('Tippen auf ein Rezept liefert genau dieses Rezept', (
      tester,
    ) async {
      final env = await recipesEnv();
      final result = await _open(tester, env);
      await tester.tap(_row('pizza'));
      await tester.pumpAndSettle();
      expect(result.done, isTrue);
      expect(result.recipe?.id, 'pizza');
      expect(find.byKey(const ValueKey<String>('picker-search')), findsNothing);
    });

    testWidgets('Zurück schließt ohne Auswahl und liefert null', (
      tester,
    ) async {
      final env = await recipesEnv();
      final result = await _open(tester, env);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(result.done, isTrue);
      expect(result.recipe, isNull);
      expect(find.byKey(const ValueKey<String>('picker-search')), findsNothing);
    });

    testWidgets('ein Tipp außerhalb des Blatts schließt ohne Auswahl', (
      tester,
    ) async {
      final env = await recipesEnv();
      final result = await _open(tester, env);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(result.done, isTrue);
      expect(result.recipe, isNull);
    });

    testWidgets('ein gefiltertes Rezept lässt sich auswählen', (tester) async {
      final env = await recipesEnv();
      final result = await _open(tester, env);
      await _search(tester, 'Milch');
      await tester.tap(_row('r-pancake'));
      await tester.pumpAndSettle();
      expect(result.recipe?.id, 'r-pancake');
    });
  });

  group('Rezeptauswahl: globaler Zustand', () {
    testWidgets('Suche und Filter im Picker ändern den globalen Filter nicht', (
      tester,
    ) async {
      final env = await recipesEnv();
      final result = _PickResult();
      final state = await pumpScreen(
        tester,
        env,
        _Host(result: result, withPersons: true),
      );
      final controller = state.recipes;
      expect(controller.query, '');
      expect(controller.filter.isEmpty, isTrue);

      await tester.tap(find.byKey(const ValueKey<String>('open-picker')));
      await tester.pumpAndSettle();
      await _search(tester, 'pasta');
      await _tapChip(tester, 'picker-favorites');
      await _tapChip(tester, 'picker-quick');
      await _tapChip(tester, 'picker-fits');

      expect(controller.query, '');
      expect(controller.filter.isEmpty, isTrue);
      expect(controller.filter.profiles, isEmpty);
      expect(controller.sort, RecipeSort.name);
    });

    testWidgets(
      'ein aktiver globaler Filter schränkt den Picker nicht ein und bleibt erhalten',
      (tester) async {
        final env = await recipesEnv();
        final result = _PickResult();
        final state = await pumpScreen(tester, env, _Host(result: result));
        final controller = state.recipes;
        controller
          ..setQuery('pizza')
          ..setFilter(const RecipeFilter(favoritesOnly: true, maxMinutes: 5));

        await tester.tap(find.byKey(const ValueKey<String>('open-picker')));
        await tester.pumpAndSettle();
        // Der Picker beginnt mit allen Rezepten, unabhängig vom globalen Filter.
        expect(_row('r-pasta'), findsOneWidget);
        expect(_row('pizza'), findsOneWidget);
        expect(_row('r-pancake'), findsOneWidget);
        expect(
          (tester.widget<TextField>(
            find.byKey(const ValueKey<String>('picker-search')),
          )).controller?.text,
          '',
        );

        await tester.tap(_row('pizza'));
        await tester.pumpAndSettle();
        expect(controller.query, 'pizza');
        expect(controller.filter.favoritesOnly, isTrue);
        expect(controller.filter.maxMinutes, 5);
      },
    );
  });

  group('Rezeptauswahl: Qualität', () {
    testWidgets('bei 360×640 und Skalierung 1,3 gibt es keinen Überlauf', (
      tester,
    ) async {
      setTextScale(tester, 1.3);
      final env = await recipesEnv();
      await _open(
        tester,
        env,
        withPersons: true,
        title: 'Rezept für Donnerstag, Abendessen',
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      // Chipleiste scrollt horizontal; alle Chips erreichbar.
      await _tapChip(tester, 'picker-quick');
      expect(tester.takeException(), isNull);
      expect(
        tester
            .widget<FilterChip>(
              find.byKey(const ValueKey<String>('picker-quick')),
            )
            .selected,
        isTrue,
      );
    });

    testWidgets('lange Namen werden bei Skalierung 1,3 ohne Überlauf gekürzt', (
      tester,
    ) async {
      setTextScale(tester, 1.3);
      final env = await recipesEnv(
        recipes: <Recipe>[
          recipe(
            id: 'lang',
            name:
                'Überbackene Gemüselasagne mit Ricotta, Spinat, Walnüssen und gerösteten Tomaten',
          ).copyWith(favorite: true),
        ],
      );
      await _open(tester, env, size: const Size(360, 640));
      expect(_row('lang'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Touchfläche mindestens 48 dp hoch.
      expect(tester.getSize(_row('lang')).height, greaterThanOrEqualTo(48));
    });

    testWidgets('mit 400 Rezepten werden nur sichtbare Zeilen gebaut', (
      tester,
    ) async {
      final env = await recipesEnv(
        recipes: <Recipe>[
          for (var i = 0; i < 400; i++)
            recipe(id: 'm$i', name: 'Rezept ${i.toString().padLeft(3, '0')}'),
        ],
      );
      await _open(tester, env, size: const Size(360, 640));
      final built = byKeyPrefix('picker-m').evaluate().length;
      expect(built, greaterThan(0));
      expect(built, lessThan(40));
      // Suche nach einem späten Eintrag liefert genau ihn.
      await _search(tester, 'Rezept 399');
      expect(_row('m399'), findsOneWidget);
      expect(byKeyPrefix('picker-m').evaluate().length, 1);
    });

    testWidgets('englische Oberfläche: Titel und Suchfeld sind lokalisiert', (
      tester,
    ) async {
      final env = await recipesEnv();
      final result = _PickResult();
      await pumpScreen(
        tester,
        env,
        _Host(result: result),
        locale: const Locale('en'),
      );
      await tester.tap(find.byKey(const ValueKey<String>('open-picker')));
      await tester.pumpAndSettle();
      expect(find.text('Choose a recipe'), findsOneWidget);
      expect(find.text('Favorites only'), findsOneWidget);
    });

    testWidgets('Suchfeld und Chips sind für Screenreader beschriftet', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final env = await recipesEnv();
      await _open(tester, env, withPersons: true);
      expect(
        find.bySemanticsLabel('Rezepte, Zutaten oder Tags suchen'),
        findsWidgets,
      );
      expect(find.bySemanticsLabel('Nur Favoriten'), findsWidgets);
      expect(
        find.bySemanticsLabel(RegExp('Passt für ausgewählte Personen')),
        findsWidgets,
      );
      handle.dispose();
    });
  });

  group('Rezeptauswahl: Vorrat und Planung', () {
    Future<void> stock(TestEnv env, Map<String, (double, String)> items) async {
      var n = 0;
      for (final entry in items.entries) {
        await env.store.shopping.savePantryItem(
          PantryItem(
            id: 'p${n++}',
            name: entry.key,
            quantity: Quantity(entry.value.$1, entry.value.$2),
          ),
        );
      }
    }

    testWidgets('alles vorhanden: Rezept steht oben, Gruppen und "alles da"', (
      tester,
    ) async {
      final env = await recipesEnv();
      await stock(env, <String, (double, String)>{
        'Nudeln': (500, 'g'),
        'Tomaten': (1, 'kg'),
        'Knoblauch': (3, 'clove'),
      });
      await _open(tester, env);
      expect(find.text('Mit deinem Vorrat machbar'), findsOneWidget);
      expect(find.text('Weitere Rezepte'), findsOneWidget);
      expect(
        find.textContaining('Nach Planung und Vorrat sortiert'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _row('r-pasta'),
          matching: find.byKey(const ValueKey<String>('picker-all-available')),
        ),
        findsOneWidget,
      );
      expect(find.text('alles da'), findsOneWidget);
      // Pasta liegt über den anderen Rezepten.
      final pastaTop = tester.getTopLeft(_row('r-pasta')).dy;
      expect(pastaTop, lessThan(tester.getTopLeft(_row('pizza')).dy));
      expect(pastaTop, lessThan(tester.getTopLeft(_row('r-pancake')).dy));
    });

    testWidgets('teilweise vorhanden: Hinweis nennt Anzahl und Fehlendes', (
      tester,
    ) async {
      final env = await recipesEnv();
      await stock(env, <String, (double, String)>{'Nudeln': (250, 'g')});
      await _open(tester, env);
      expect(find.text('Teilweise machbar'), findsOneWidget);
      expect(find.text('Mit deinem Vorrat machbar'), findsNothing);
      expect(find.text('1 von 3 Zutaten da'), findsOneWidget);
      expect(find.text('Es fehlen: Tomaten, Knoblauch'), findsOneWidget);
    });

    testWidgets('mehr als drei fehlende Zutaten werden gekürzt', (
      tester,
    ) async {
      final many = recipe(
        id: 'many',
        name: 'Viele',
        ingredients: <Ingredient>[
          ing('1', 'Reis', 100, 'g'),
          ing('2', 'Erbsen', 100, 'g'),
          ing('3', 'Möhren', 100, 'g'),
          ing('4', 'Lauch', 100, 'g'),
          ing('5', 'Sellerie', 100, 'g'),
        ],
      );
      final env = await recipesEnv(recipes: <Recipe>[many]);
      await stock(env, <String, (double, String)>{'Reis': (500, 'g')});
      await _open(tester, env);
      expect(find.text('1 von 5 Zutaten da'), findsOneWidget);
      expect(
        find.text('Es fehlen: Erbsen, Möhren, Lauch und 1 weitere'),
        findsOneWidget,
      );
    });

    testWidgets('ohne passenden Vorrat bleibt die Liste ohne Gruppen', (
      tester,
    ) async {
      final env = await recipesEnv();
      await stock(env, <String, (double, String)>{'Zucker': (1, 'kg')});
      await _open(tester, env);
      expect(find.text('Weitere Rezepte'), findsNothing);
      expect(find.text('Teilweise machbar'), findsNothing);
      expect(find.text('alles da'), findsNothing);
      expect(
        find.textContaining('Nach Planung und Vorrat sortiert'),
        findsNothing,
      );
    });

    testWidgets('geplante Mahlzeiten verbrauchen den Vorrat zuerst', (
      tester,
    ) async {
      final env = await recipesEnv();
      await stock(env, <String, (double, String)>{
        'Nudeln': (250, 'g'),
        'Tomaten': (400, 'g'),
        'Knoblauch': (2, 'clove'),
      });
      // Pasta ist schon für übermorgen geplant: der Vorrat ist vergeben.
      await env.store.plan.save(
        entry('plan-1', DateTime(2026, 10, 9), 'dinner', 'r-pasta', 2),
      );
      await _open(tester, env);
      expect(find.text('Mit deinem Vorrat machbar'), findsNothing);
      expect(find.text('alles da'), findsNothing);
    });

    testWidgets('Reihenfolge bleibt beim Suchen erhalten', (tester) async {
      final env = await recipesEnv();
      await stock(env, <String, (double, String)>{
        'Nudeln': (500, 'g'),
        'Tomaten': (1, 'kg'),
        'Knoblauch': (3, 'clove'),
        'Pizza': (1, 'pack'),
      });
      await _open(tester, env);
      await _search(tester, 'p');
      // Pasta und Pizza passen zur Suche; beide sind komplett vorhanden.
      expect(find.text('Mit deinem Vorrat machbar'), findsOneWidget);
      expect(_row('r-pasta'), findsOneWidget);
      expect(_row('pizza'), findsOneWidget);
    });

    testWidgets('Englisch: Überschriften und Hinweise', (tester) async {
      final env = await recipesEnv();
      await stock(env, <String, (double, String)>{'Nudeln': (250, 'g')});
      await _open(tester, env, locale: const Locale('en'));
      expect(find.text('Partly possible'), findsOneWidget);
      expect(find.text('1 of 3 ingredients there'), findsOneWidget);
      expect(find.text('Missing: Tomaten, Knoblauch'), findsOneWidget);
    });

    testWidgets('keine Überläufe bei 360×640 und Textskalierung 1,3', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final env = await recipesEnv();
      await stock(env, <String, (double, String)>{
        'Nudeln': (250, 'g'),
        'Pizza': (1, 'pack'),
      });
      await _open(tester, env, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
    });
  });
}
