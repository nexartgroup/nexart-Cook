import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/plan/week_suggestion_screen.dart';

import '../../support/builders.dart';
import 'plan_test_support.dart';

Key _key(String value) => ValueKey<String>(value);

Finder _cards() => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('suggestion-2026'),
);

void main() {
  testWidgets('schlägt die freien Abende ab heute vor und plant sie ein', (
    tester,
  ) async {
    final env = await envWithHousehold(
      entries: <PlannedMealEntry>[
        entry('m1', thursday, 'dinner', 'r-pasta', 2),
      ],
    );
    await pumpPlan(tester, env, picker: FakePicker());
    await tapVisible(tester, find.byKey(_key('plan-suggest')));
    expect(find.byType(WeekSuggestionScreen), findsOneWidget);
    // Mittwoch bis Sonntag ohne den schon geplanten Donnerstag.
    expect(_cards(), findsNWidgets(4));
    expect(find.text('4 Mahlzeiten übernehmen'), findsOneWidget);
    expect(env.state!.plan.entries, hasLength(1));

    await tapVisible(
      tester,
      find.byKey(_key('suggest-remove-2026-10-11|dinner')),
    );
    expect(_cards(), findsNWidgets(3));

    await tapVisible(tester, find.byKey(_key('suggest-apply')));
    final entries = env.state!.plan.entries;
    expect(entries, hasLength(4));
    expect(
      entries.where((e) => e.id != 'm1').map((e) => e.slotId).toSet(),
      <String>{'dinner'},
    );
    // Anna und Ben essen mit.
    expect(entries.where((e) => e.id != 'm1').first.personIds, <String>[
      'p1',
      'p2',
    ]);
    expect(find.text('3 Mahlzeiten geplant.'), findsOneWidget);

    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(env.state!.plan.entries.map((e) => e.id), <String>['m1']);
  });

  testWidgets('"Anderes Gericht" tauscht, weitere Mahlzeiten kommen dazu', (
    tester,
  ) async {
    final env = await envWithHousehold();
    await pumpPlan(tester, env, picker: FakePicker());
    await tapVisible(tester, find.byKey(_key('plan-suggest')));
    String nameOf(String key) => tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(_key('suggestion-$key')),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .elementAt(1)!;
    final before = nameOf('2026-10-07|dinner');
    await tapVisible(
      tester,
      find.byKey(_key('suggest-other-2026-10-07|dinner')),
    );
    expect(nameOf('2026-10-07|dinner'), isNot(before));

    await tapVisible(tester, find.byKey(_key('suggest-slot-lunch')));
    expect(_cards(), findsNWidgets(10));
    await tapVisible(tester, find.byKey(_key('suggest-slot-lunch')));
    await tapVisible(tester, find.byKey(_key('suggest-slot-dinner')));
    expect(find.byKey(_key('suggest-empty')), findsOneWidget);
    expect(find.text('Wähle mindestens eine Mahlzeit.'), findsOneWidget);
  });

  testWidgets('vergangene Wochen bekommen keinen Vorschlag', (tester) async {
    final env = await envWithHousehold();
    await pumpPlan(tester, env, picker: FakePicker());
    await tapVisible(tester, find.byKey(_key('plan-previous-week')));
    expect(find.byKey(_key('plan-suggest')), findsNothing);
  });

  testWidgets('bald Fälliges wird bevorzugt und benannt', (tester) async {
    final env = await envWithHousehold();
    await env.store.shopping.savePantryItem(
      PantryItem(
        id: 'k',
        name: 'Kartoffeln',
        quantity: const Quantity(1, 'kg'),
        expiresOn: thursday,
      ),
    );
    await pumpPlan(tester, env, picker: FakePicker());
    await tapVisible(tester, find.byKey(_key('plan-suggest')));
    expect(find.byKey(_key('suggest-leftovers')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(_key('suggestion-2026-10-07|dinner')),
        matching: find.text('Pommes'),
      ),
      findsOneWidget,
    );
    expect(find.text('verbraucht Kartoffeln'), findsOneWidget);
  });
}
