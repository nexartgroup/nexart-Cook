import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/plan/add_to_plan_sheet.dart';
import 'package:nexart_cook/state/plan_controller.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import 'plan_test_support.dart';

Key _key(String value) => ValueKey<String>(value);

/// Würzmischung: ein Ansatz ist eine Packung.
Recipe _mix() => recipe(
  id: 'r-mix',
  name: 'Fix Bolognese',
  yieldQuantity: const Quantity(1, 'pack'),
  ingredients: <Ingredient>[ing('i1', 'Fix', 1, 'pack')],
  steps: <RecipeStep>[
    step('s1', 'Einrühren', uses: <StepIngredientUse>[use('i1', 1, 'pack')]),
  ],
);

/// Haushalt mit zwei aktiven Personen; ein Tipp auf Mittwochmittag wählt
/// [pick] aus.
Future<TestEnv> _open(WidgetTester tester, Recipe pick) async {
  final env = await envWithHousehold();
  await env.store.recipes.save(pick);
  await pumpPlan(tester, env, picker: FakePicker(<Recipe?>[pick]));
  await tester.tap(find.byKey(_key('slot-add-2026-10-07-lunch')));
  await tester.pumpAndSettle();
  return env;
}

String _field(WidgetTester tester) => tester
    .widget<TextField>(find.byKey(_key('quantity-field')))
    .controller!
    .text;

void main() {
  group('Menge beim Einplanen', () {
    testWidgets('Pizza: vorbelegt für den Haushalt, eine reicht auch', (
      tester,
    ) async {
      final env = await _open(tester, pizzaRecipe());
      expect(find.text('Wie viel einplanen?'), findsOneWidget);
      expect(find.text('Ein Ansatz ergibt 2 Stück.'), findsOneWidget);
      expect(_field(tester), '2');
      // Schnellwahl: eine oder so viele wie Personen (zugleich ein Ansatz).
      expect(find.text('1 Stück'), findsOneWidget);
      expect(find.text('2 Stück · Haushalt'), findsOneWidget);
      expect(find.textContaining('Ansatz', findRichText: true), findsOneWidget);

      await tapVisible(tester, find.byKey(_key('quantity-choice-1.0')));
      expect(_field(tester), '1');
      await confirmQuantity(tester);

      final entry = env.state!.plan.entriesFor(wednesday, 'lunch').single;
      expect(entry.quantity, 1);
      expect(entry.personIds, <String>['p1', 'p2']);
    });

    testWidgets('eine Packung wird nicht mit den Personen multipliziert', (
      tester,
    ) async {
      final env = await _open(tester, _mix());
      expect(_field(tester), '1');
      expect(find.text('1 Packung · 1 Ansatz'), findsOneWidget);
      expect(find.text('2 Packungen · 2 Ansätze'), findsOneWidget);
      await confirmQuantity(tester);
      expect(
        env.state!.plan.entriesFor(wednesday, 'lunch').single.quantity,
        1,
      );
    });

    testWidgets('Vorschlag folgt den Personen, bis man selbst wählt', (
      tester,
    ) async {
      final env = await _open(tester, pastaRecipe());
      expect(_field(tester), '2');
      await tapVisible(tester, find.widgetWithText(FilterChip, 'Ben'));
      expect(_field(tester), '1');
      await tester.enterText(find.byKey(_key('quantity-field')), '5');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(FilterChip, 'Ben'));
      expect(_field(tester), '5');
      await confirmQuantity(tester);
      expect(
        env.state!.plan.entriesFor(wednesday, 'lunch').single.quantity,
        5,
      );
    });

    testWidgets('Abbrechen plant nichts ein', (tester) async {
      final env = await _open(tester, pizzaRecipe());
      await tapVisible(tester, find.text('Abbrechen'));
      expect(env.state!.plan.entries, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('auch beim Hinzufügen aus der Rezeptansicht', (tester) async {
      final env = await envWithHousehold();
      await pumpScreen(
        tester,
        env,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showAddToPlanSheet(context, recipe: pizzaRecipe()),
              child: const Text('x'),
            ),
          ),
        ),
        size: tallScreen,
      );
      await tester.tap(find.text('x'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(_key('quantity-choice-1.0')));
      await tapVisible(tester, find.byKey(_key('add-to-plan-confirm')));
      expect(env.state!.plan.entries.single.quantity, 1);
    });
  });

  testWidgets('Packungen: ab drei Personen auch eine je Person', (tester) async {
    final env = await envWithHousehold();
    await env.store.household.savePerson(
      const Person(id: 'p3', householdId: 'h1', name: 'Cora', sortOrder: 2),
    );
    await env.store.recipes.save(_mix());
    await pumpPlan(tester, env, picker: FakePicker(<Recipe?>[_mix()]));
    await tester.tap(find.byKey(_key('slot-add-2026-10-07-lunch')));
    await tester.pumpAndSettle();
    // Vorbelegt bleibt ein Ansatz.
    expect(_field(tester), '1');
    await tapVisible(tester, find.text('3 Packungen · Haushalt'));
    await confirmQuantity(tester);
    expect(env.state!.plan.entriesFor(wednesday, 'lunch').single.quantity, 3);
  });

  test('Portionen und Stück zählen je Person, anderes als ganzer Ansatz', () {
    expect(PlanController.countsPerPerson(pastaRecipe()), isTrue);
    expect(PlanController.countsPerPerson(pizzaRecipe()), isTrue);
    expect(PlanController.countsPerPerson(_mix()), isFalse);
  });
}
