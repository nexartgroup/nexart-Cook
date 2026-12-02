import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:provider/provider.dart';

import 'test_app.dart';

/// Kritischer End-to-End-Fall (Anforderungen, Abschnitt 43), vollständig über
/// die Oberfläche der echten App:
///
/// Personen anlegen → Rezept "TK-Pizza" (2 Pizzen je Packung) erstellen →
/// Wochenplan (Person A und B essen je eine Pizza, verbraucht 2 Pizzen, Bestand 0) →
/// Einkaufsliste (Pizza; bei weiterer Pizza mehr Packungen) →
/// Kochmodus: Schritte durchlaufen, Timer starten, Schritt wechseln, zurück,
/// Timer läuft korrekt weiter → Rezept abschließen.
Future<void> runCriticalFlow(WidgetTester tester) async {
  // Hohes Fenster: lange Formulare werden ohne Scrollen vollständig aufgebaut.
  tester.view.physicalSize = const Size(800, 4200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  // Der Kochmodus ruft SystemChrome (Vollbild) auf.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );

  final env = await TestEnv.create(); // Mittwoch, 7.10.2026 10:00
  await pumpApp(tester, env);
  final state = Provider.of<AppState>(
    tester.element(find.byType(Scaffold).first),
    listen: false,
  );

  Finder key(String name) => find.byKey(ValueKey<String>(name));
  Finder prefix(String start) => find.byWidgetPredicate((w) {
    final k = w.key;
    return k is ValueKey<String> && k.value.startsWith(start);
  });

  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle();
  }

  Future<void> enter(Finder finder, String text) async {
    await tester.ensureVisible(finder);
    await tester.enterText(finder, text);
    await tester.pump();
  }

  Future<void> selectDropdown(Finder dropdown, String label) async {
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await settle();
    // Lange Auswahllisten (Einheiten) scrollen; das Menü ist das oberste Scrollable.
    final option = find.text(label);
    if (option.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        option,
        120,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.tap(option.last);
    await settle();
  }

  Future<void> tabTo(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await settle();
  }

  Future<void> goBack() async {
    await tester.tap(find.byTooltip('Zurück').last);
    await settle();
  }

  Future<void> elapse(Duration duration) async {
    env.clock.advance(duration);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
  }

  // --- 1. Personen anlegen (Haushalt) ---------------------------------------
  await tabTo('Mehr');
  await tap(key('more-household'));
  await tap(key('household-empty-add'));
  await enter(key('person-name'), 'Anna');
  await tap(key('person-save'));
  await tap(key('household-add-person'));
  await enter(key('person-name'), 'Ben');
  await tap(key('person-save'));
  expect(state.household.persons.map((p) => p.name), <String>['Anna', 'Ben']);
  await goBack();

  // --- 2. Rezept erstellen: TK-Pizza, 2 Pizzen pro Packung -----------------
  await tabTo('Rezepte');
  // Leere Rezeptliste: Leerzustand mit "Neues Rezept".
  await tap(key('empty-new'));
  await enter(key('editor-name'), 'TK-Pizza');
  await enter(key('editor-yield-amount'), '2');
  await selectDropdown(key('editor-yield-unit'), 'Stück');

  await tap(key('add-ingredient'));
  await enter(prefix('ingredient-name-'), 'Pizza');
  await enter(prefix('ingredient-amount-'), '1');
  await selectDropdown(prefix('ingredient-unit-'), 'Packung');
  await tap(prefix('ingredient-more-'));
  await selectDropdown(prefix('ingredient-category-'), 'Tiefkühl');

  for (var i = 0; i < 3; i++) {
    await tap(key('add-step'));
  }
  await enter(prefix('step-text-').at(0), 'Backofen auf 220 Grad vorheizen.');
  await enter(prefix('step-text-').at(1), 'Pizza auf dem Rost backen.');
  await enter(prefix('step-minutes-').at(1), '12');
  await enter(prefix('step-text-').at(2), 'Pizza schneiden und servieren.');
  // Die Pizza wird in Schritt 2 vollständig verbraucht (Regel 1 und 2).
  await tap(prefix('step-add-use-').at(1));
  await tester.tap(find.text('Pizza').last);
  await settle();
  expect(find.text('Vollständig verbraucht'), findsOneWidget);
  await tap(key('editor-save'));

  expect(state.recipes.recipes, hasLength(1));
  final pizza = state.recipes.recipes.single;
  expect(pizza.name, 'TK-Pizza');
  expect(pizza.yieldQuantity, const Quantity(2, 'piece'));
  expect(pizza.steps, hasLength(3));
  expect(pizza.steps[1].timerSeconds, 720);
  expect(pizza.steps[1].uses.single.ingredientId, pizza.ingredients.single.id);

  // --- 3. Wochenplanung: Anna und Ben essen je eine Pizza -------------------
  await tap(key('recipe-${pizza.id}'));
  await tap(key('detail-plan'));
  expect(
    tester.widget<FilterChip>(prefix('person-chip-').at(0)).selected,
    isTrue,
  );
  expect(
    tester.widget<FilterChip>(prefix('person-chip-').at(1)).selected,
    isTrue,
  );
  expect(tester.widget<TextField>(key('quantity-field')).controller!.text, '2');
  await tap(key('add-to-plan-confirm'));

  final entries = state.plan.entries;
  expect(entries, hasLength(1));
  final entry = entries.single;
  expect(entry.slotId, MealSlot.dinner);
  expect(entry.date, DateTime(2026, 10, 7));
  expect(entry.quantity, 2);
  expect(
    entry.personIds.toSet(),
    state.household.persons.map((p) => p.id).toSet(),
  );
  // 2 Pizzen verbrauchen die Packung vollständig: Bestand danach 0.
  final consumption = state.plan.consumptionFor(entry.id)!;
  expect(consumption.batches, 1);
  expect(consumption.unitsFromStock, 0);
  expect(consumption.stockAfter, 0);
  expect(state.plan.simulation.finalStock[pizza.id] ?? 0, 0);
  await goBack();

  // --- 4. Einkaufsliste enthält Pizza, bei weiterem Bedarf mehr -------------
  await tabTo('Einkauf');
  expect(find.text('Pizza'), findsOneWidget);
  expect(find.text('1 Packung'), findsWidgets);

  // Weitere Pizza (Anna, morgen Mittag): Bestand reicht nicht, zweite Packung.
  await state.plan.addEntry(
    date: DateTime(2026, 10, 8),
    slotId: MealSlot.lunch,
    recipeId: pizza.id,
    quantity: 1,
    personIds: <String>[state.household.persons.first.id],
  );
  await settle();
  expect(find.text('2 Packungen'), findsOneWidget);

  // --- 5. Kochmodus: Schritte, Timer, Schrittwechsel, zurück ----------------
  // Ab hier realistische Handygröße (der Kochmodus ist für Hand und Küche gebaut).
  tester.view.physicalSize = const Size(412, 915);
  // Meldungen (z. B. "Zum Wochenplan hinzugefügt") sind nach wenigen Sekunden weg.
  await tester.pump(const Duration(seconds: 8));
  await settle();
  await tabTo('Rezepte');
  await tap(key('recipe-${pizza.id}'));
  await tap(key('detail-cook'));
  // Menge bestätigen (2 Pizzen, wie im Rezept).
  await tap(key('servings-confirm'));
  expect(state.cooking.isActive, isTrue);
  expect(find.text('Schritt 1 von 3'), findsOneWidget);

  await tap(key('cooking-next'));
  expect(find.text('Schritt 2 von 3'), findsOneWidget);
  expect(find.text('12:00'), findsOneWidget);
  await tap(key('timer-start'));
  await elapse(const Duration(seconds: 60));
  expect(find.text('11:00'), findsOneWidget);

  // Zu einem anderen Schritt wechseln, Zeit vergeht, zurückgehen.
  await tap(key('cooking-next'));
  expect(find.text('Schritt 3 von 3'), findsOneWidget);
  await elapse(const Duration(seconds: 30));
  await tap(key('cooking-back'));
  expect(find.text('Schritt 2 von 3'), findsOneWidget);
  // Der Timer lief im Hintergrund weiter: 12:00 - 90 s = 10:30.
  expect(find.text('10:30'), findsOneWidget);
  expect(state.cooking.timerFor(1)!.isRunning, isTrue);

  // --- 6. Rezept abschließen -------------------------------------------------
  await tap(key('cooking-next'));
  await tap(key('cooking-done'));
  expect(find.byKey(const ValueKey<String>('finish-back')), findsOneWidget);
  await tap(key('finish-back'));

  expect(state.cooking.isActive, isFalse);
  expect(await env.store.cooking.load(), isNull);
  expect(state.recipes.byId(pizza.id)!.lastCookedAt, env.clock.now());

  // Aufräumen: keine offenen Timer oder Animationen.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}
