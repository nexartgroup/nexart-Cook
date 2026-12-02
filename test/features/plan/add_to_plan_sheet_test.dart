import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/features/plan/add_to_plan_sheet.dart';
import 'package:nexart_cook/state/plan_controller.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import 'plan_test_support.dart';

Finder _key(String key) =>
    find.byKey(ValueKey<String>(key), skipOffstage: false);

/// Zeigt eine Seite mit einem Knopf, der das Sheet für [recipe] öffnet.
Future<void> _pumpHost(
  WidgetTester tester,
  TestEnv env,
  Recipe recipe, {
  Size size = tallScreen,
  Locale locale = const Locale('de'),
  double? textScale,
}) async {
  if (textScale != null) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await pumpScreen(
    tester,
    env,
    Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: FilledButton(
            key: const ValueKey<String>('open-sheet'),
            onPressed: () => showAddToPlanSheet(context, recipe: recipe),
            child: const Text('Öffnen'),
          ),
        ),
      ),
    ),
    size: size,
    locale: locale,
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(_key('open-sheet'));
  await tester.pumpAndSettle();
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.ensureVisible(_key('add-to-plan-confirm'));
  await tester.pump();
  await tester.tap(_key('add-to-plan-confirm'));
  await tester.pumpAndSettle();
}

PlanController _plan(TestEnv env) => env.state!.plan;

bool _chipSelected(WidgetTester tester, String key) =>
    tester.widget<ChoiceChip>(_key(key)).selected;

void main() {
  group('Standardwerte', () {
    testWidgets(
      'Das Sheet zeigt Titel, Rezept, Tag, Mahlzeit, Menge und Personen',
      (tester) async {
        final env = await envWithHousehold();
        await _pumpHost(tester, env, pastaRecipe());
        await _open(tester);

        expect(find.text('Zum Wochenplan hinzufügen'), findsOneWidget);
        expect(find.text('Pasta mit Tomatensoße'), findsOneWidget);
        expect(find.text('KW 41 · 5.–11. Okt. 2026'), findsOneWidget);
        // Standard: heute (Mittwoch), Abendbrot.
        expect(_chipSelected(tester, 'day-chip-2026-10-07'), isTrue);
        expect(_chipSelected(tester, 'day-chip-2026-10-05'), isFalse);
        expect(_chipSelected(tester, 'slot-chip-dinner'), isTrue);
        // Menge = eine Einheit je aktiver Person (Anna und Ben), Einheit der Rezeptmenge.
        expect(
          tester.widget<TextField>(_key('quantity-field')).controller!.text,
          '2',
        );
        expect(find.text('Portionen'), findsOneWidget);
        // Aktive Personen vorgewählt, inaktive nicht.
        expect(
          tester.widget<FilterChip>(_key('person-chip-p1')).selected,
          isTrue,
        );
        expect(
          tester.widget<FilterChip>(_key('person-chip-p2')).selected,
          isTrue,
        );
        expect(
          tester.widget<FilterChip>(_key('person-chip-p3')).selected,
          isFalse,
        );
        expect(find.text('Cora (inaktiv)'), findsOneWidget);
      },
    );

    testWidgets('Die Tagesauswahl beginnt am Montag und markiert heute', (
      tester,
    ) async {
      final env = await envWithHousehold();
      await _pumpHost(tester, env, pastaRecipe());
      await _open(tester);
      final chips = <String>[
        for (var d = 5; d <= 11; d++)
          'day-chip-2026-10-${d.toString().padLeft(2, '0')}',
      ];
      final xs = <double>[
        for (final c in chips)
          tester.getTopLeft(_key(c)).dx + tester.getTopLeft(_key(c)).dy * 1000,
      ];
      expect(xs, orderedEquals(<double>[...xs]..sort()));
      expect(find.text('Mo. 5'), findsOneWidget);
      expect(find.text('So. 11'), findsOneWidget);
    });

    testWidgets(
      'Zeigt die gerade angezeigte Woche des Plans an, nicht die aktuelle',
      (tester) async {
        final env = await envWithHousehold();
        await _pumpHost(tester, env, pastaRecipe());
        env.state!.plan.goToWeekOf(DateTime(2026, 11, 3));
        await tester.pump();
        await _open(tester);
        expect(find.text('KW 45 · 2.–8. Nov. 2026'), findsOneWidget);
        // Heute liegt nicht in dieser Woche: es beginnt am Montag.
        expect(_chipSelected(tester, 'day-chip-2026-11-02'), isTrue);
      },
    );

    testWidgets(
      'Ohne Haushaltspersonen fragt das Sheet nicht nach Personen, plant aber ein',
      (tester) async {
        final env = await TestEnv.create();
        await env.store.recipes.save(pastaRecipe());
        await _pumpHost(tester, env, pastaRecipe());
        await _open(tester);
        expect(
          find.textContaining('noch keine Personen angelegt'),
          findsOneWidget,
        );
        expect(
          tester.widget<TextField>(_key('quantity-field')).controller!.text,
          '1',
        );
        await _confirm(tester);
        expect(_plan(env).entries.single.personIds, isEmpty);
        expect(_plan(env).entries.single.quantity, 1);
      },
    );
  });

  group('Hinzufügen', () {
    testWidgets(
      'Bestätigen plant Tag, Mahlzeit, Menge und Personen ein und zeigt "Rückgängig"',
      (tester) async {
        final env = await envWithHousehold();
        await _pumpHost(tester, env, pastaRecipe());
        await _open(tester);

        await tester.tap(_key('day-chip-2026-10-09'));
        await tester.pump();
        await tester.tap(_key('slot-chip-lunch'));
        await tester.pump();
        await tester.tap(_key('quantity-increase'));
        await tester.pump();
        await tester.tap(_key('person-chip-p2')); // Ben abwählen
        await tester.pump();
        await tester.tap(_key('person-chip-p3')); // Cora dazuwählen
        await tester.pump();
        await _confirm(tester);

        final added = _plan(env).entries.single;
        expect(added.date, DateTime(2026, 10, 9));
        expect(added.slotId, 'lunch');
        expect(added.recipeId, 'r-pasta');
        expect(added.quantity, 3);
        expect(added.personIds, <String>['p1', 'p3']);
        // Sheet geschlossen, SnackBar mit Rückgängig.
        expect(find.text('Zum Wochenplan hinzufügen'), findsNothing);
        expect(
          find.textContaining(
            '„Pasta mit Tomatensoße“ geplant: Freitag 9. Oktober, Mittag.',
          ),
          findsOneWidget,
        );
        expect(find.text('Rückgängig'), findsOneWidget);

        await tester.tap(find.text('Rückgängig'));
        await tester.pumpAndSettle();
        expect(_plan(env).entries, isEmpty);
      },
    );

    testWidgets(
      'Das Hinzufügen funktioniert in einer künftigen Woche (Wochenpfeil)',
      (tester) async {
        final env = await envWithHousehold();
        await _pumpHost(tester, env, pastaRecipe());
        await _open(tester);
        await tester.tap(_key('day-selector-next-week'));
        await tester.pump();
        await tester.tap(_key('day-selector-next-week'));
        await tester.pump();
        expect(find.text('KW 43 · 19.–25. Okt. 2026'), findsOneWidget);
        // Der gewählte Tag springt mit (Mittwoch der Woche), der Montag ist wählbar.
        await tester.tap(_key('day-chip-2026-10-19'));
        await tester.pump();
        await _confirm(tester);
        expect(_plan(env).entries.single.date, DateTime(2026, 10, 19));
        // Die angezeigte Woche des Plans ändert sich dadurch nicht.
        expect(_plan(env).isCurrentWeek, isTrue);
      },
    );

    testWidgets('Ein beliebiges Datum lässt sich über den Kalender wählen', (
      tester,
    ) async {
      final env = await envWithHousehold();
      await _pumpHost(tester, env, pastaRecipe());
      await _open(tester);
      await tester.tap(_key('day-selector-other-date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('30'));
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('KW 44 · 26. Okt.–1. Nov. 2026'), findsOneWidget);
      expect(_chipSelected(tester, 'day-chip-2026-10-30'), isTrue);
      await _confirm(tester);
      expect(_plan(env).entries.single.date, DateTime(2026, 10, 30));
    });

    testWidgets(
      'Mehrere Rezepte in dieselbe Mahlzeit: Hinweis und beide bleiben erhalten',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry(
              'x',
              wednesday,
              'dinner',
              'r-pasta',
              2,
              persons: <String>['p1', 'p2'],
            ),
          ],
        );
        await _pumpHost(tester, env, fries());
        await _open(tester);
        expect(
          find.textContaining('In dieser Mahlzeit ist schon 1 Rezept geplant'),
          findsOneWidget,
        );
        // Pommes nur für Ben.
        await tester.tap(_key('person-chip-p1'));
        await tester.pump();
        await _confirm(tester);
        final meal = _plan(env).entriesFor(wednesday, 'dinner');
        expect(meal.map((e) => e.recipeId), <String>['r-pasta', 'r-fries']);
        expect(meal[0].personIds, <String>['p1', 'p2']);
        expect(meal[1].personIds, <String>['p2']);
        // Eine Mahlzeit, zwei Rezepte.
        expect(_plan(env).plannedSlotCount, 1);
      },
    );

    testWidgets(
      'Der Hinweis auf vorhandene Rezepte verschwindet in einem leeren Slot',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry('x', wednesday, 'dinner', 'r-pasta', 2),
          ],
        );
        await _pumpHost(tester, env, fries());
        await _open(tester);
        expect(find.textContaining('schon 1 Rezept geplant'), findsOneWidget);
        await tester.tap(_key('slot-chip-lunch'));
        await tester.pump();
        expect(find.textContaining('schon'), findsNothing);
      },
    );

    testWidgets(
      'Die Menge folgt der Personenzahl, solange sie nicht von Hand geändert wurde',
      (tester) async {
        final env = await envWithHousehold();
        await _pumpHost(tester, env, pastaRecipe());
        await _open(tester);
        String quantity() =>
            tester.widget<TextField>(_key('quantity-field')).controller!.text;
        expect(quantity(), '2');
        await tester.tap(_key('person-chip-p3'));
        await tester.pump();
        expect(quantity(), '3');
        await tester.tap(_key('person-chip-p1'));
        await tester.tap(_key('person-chip-p2'));
        await tester.pump();
        expect(quantity(), '1');
        // Von Hand gesetzt: bleibt, auch wenn Personen wechseln.
        await tester.tap(_key('quantity-increase'));
        await tester.pump();
        expect(quantity(), '2');
        await tester.tap(_key('person-chip-p1'));
        await tester.pump();
        expect(quantity(), '2');
      },
    );

    testWidgets(
      'Die eingetippte Menge wird auch ohne Bestätigen der Eingabe übernommen',
      (tester) async {
        final env = await envWithHousehold();
        await _pumpHost(tester, env, pastaRecipe());
        await _open(tester);
        await tester.enterText(_key('quantity-field'), '1,5');
        await _confirm(tester);
        expect(_plan(env).entries.single.quantity, 1.5);
      },
    );

    testWidgets('Eine ungültige Menge verhindert das Hinzufügen', (
      tester,
    ) async {
      final env = await envWithHousehold();
      await _pumpHost(tester, env, pastaRecipe());
      await _open(tester);
      await tester.enterText(_key('quantity-field'), '0');
      await _confirm(tester);
      expect(_plan(env).entries, isEmpty);
      expect(
        find.text('Bitte gib eine Menge größer als 0 ein.'),
        findsOneWidget,
      );
      expect(find.text('Zum Wochenplan hinzufügen'), findsOneWidget);
      // Korrigiert geht es.
      await tester.enterText(_key('quantity-field'), '3');
      await _confirm(tester);
      expect(_plan(env).entries.single.quantity, 3);
    });

    testWidgets('Abbrechen plant nichts ein', (tester) async {
      final env = await envWithHousehold();
      await _pumpHost(tester, env, pastaRecipe());
      await _open(tester);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(_plan(env).entries, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets(
      'Scheitert das Speichern, bleibt das Sheet offen und erklärt es verständlich',
      (tester) async {
        final env = await envWithHousehold();
        await _pumpHost(tester, env, pastaRecipe());
        await _open(tester);
        env.store.failWith = Exception('SQLITE_FULL');
        await _confirm(tester);
        expect(find.text('Zum Wochenplan hinzufügen'), findsOneWidget);
        expect(find.textContaining('SQLITE'), findsNothing);
        expect(find.textContaining('Etwas ist schiefgelaufen'), findsOneWidget);
        env.store.failWith = null;
        await _confirm(tester);
        expect(_plan(env).entries.length, 1);
      },
    );

    testWidgets(
      'Inaktive Personen sind nicht vorgewählt, nachdem sie im Haushalt umgeschaltet wurden',
      (tester) async {
        final env = await envWithHousehold();
        await _pumpHost(tester, env, pastaRecipe());
        await env.state!.household.setActive('p3', active: true);
        await env.state!.household.setActive('p2', active: false);
        await _open(tester);
        expect(
          tester.widget<FilterChip>(_key('person-chip-p1')).selected,
          isTrue,
        );
        expect(
          tester.widget<FilterChip>(_key('person-chip-p2')).selected,
          isFalse,
        );
        expect(
          tester.widget<FilterChip>(_key('person-chip-p3')).selected,
          isTrue,
        );
      },
    );
  });

  group('Sprache, Layout, Barrierefreiheit', () {
    testWidgets('Englische Oberfläche', (tester) async {
      final env = await envWithHousehold();
      await _pumpHost(tester, env, pastaRecipe(), locale: const Locale('en'));
      await _open(tester);
      expect(find.text('Add to meal plan'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('Week 41 · Oct 5–11, 2026'), findsOneWidget);
      await _confirm(tester);
      expect(
        find.textContaining(
          '“Pasta mit Tomatensoße” planned: Wednesday, October 7, Dinner.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Keine Overflows bei 360x640 dp und Textskalierung 1,3', (
      tester,
    ) async {
      final env = await envWithHousehold(
        entries: <PlannedMealEntry>[
          entry('x', wednesday, 'dinner', 'r-pasta', 2),
        ],
      );
      await _pumpHost(
        tester,
        env,
        pastaRecipe(),
        size: smallPhone,
        textScale: 1.3,
      );
      await _open(tester);
      expect(tester.takeException(), isNull);
      for (final key in <String>[
        'day-chip-2026-10-11',
        'day-selector-other-date',
        'slot-chip-dinner',
        'quantity-field',
        'person-chip-p3',
        'add-to-plan-confirm',
      ]) {
        await tester.ensureVisible(_key(key));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: key);
        expect(
          tester.getSize(_key(key)).height,
          greaterThanOrEqualTo(48),
          reason: key,
        );
      }
      await _confirm(tester);
      expect(_plan(env).entries.length, 2);
    });

    testWidgets('Tage haben Semantics-Labels mit Wochentag und Datum', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final env = await envWithHousehold();
      await _pumpHost(tester, env, pastaRecipe());
      await _open(tester);
      expect(
        find.bySemanticsLabel('Mittwoch 7. Oktober, Heute'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Montag 5. Oktober'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('Mit "Bewegung reduzieren" erscheint das Sheet ohne Übergang', (
      tester,
    ) async {
      final env = await envWithHousehold();
      await _pumpHost(tester, env, pastaRecipe(), size: smallPhone);
      await env.state!.settings.setReduceMotion(true);
      await tester.pump();
      await tester.tap(_key('open-sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        tester.getTopLeft(find.text('Zum Wochenplan hinzufügen')).dy,
        lessThan(640),
      );
    });
  });
}
