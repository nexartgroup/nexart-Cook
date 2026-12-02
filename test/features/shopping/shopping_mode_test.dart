import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/domain/models/catalog.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/domain/units/unit_def.dart';
import 'package:nexart_cook/features/shopping/aisle_order_screen.dart';
import 'package:nexart_cook/features/shopping/shopping_mode_screen.dart';
import 'package:nexart_cook/features/shopping/shopping_screen.dart';

import '../../support/test_app.dart';

Key _key(String value) => ValueKey<String>(value);

Future<(TestEnv, AppState)> _pump(
  WidgetTester tester,
  Widget screen, {
  bool sample = true,
  Size size = const Size(420, 1600),
}) async {
  final env = sample ? await TestEnv.withSampleData() : await TestEnv.create();
  final state = await pumpScreen(tester, env, screen, size: size);
  return (env, state);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Schnelleingabe ergänzt mehrere Artikel, mit Rückgängig', (
    tester,
  ) async {
    final (_, state) = await _pump(
      tester,
      const ShoppingScreen(),
      sample: false,
    );
    await tester.enterText(
      find.byKey(_key('shopping-quick-add')),
      '2 l Milch, Brot',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    final items = state.shopping.manualItems;
    expect(items.map((i) => i.name).toSet(), <String>{'Milch', 'Brot'});
    expect(
      items.firstWhere((i) => i.name == 'Milch').quantity,
      const Quantity(2, UnitIds.l),
    );
    expect(
      tester
          .widget<TextField>(find.byKey(_key('shopping-quick-add')))
          .controller!
          .text,
      isEmpty,
    );
    expect(find.text('2 Artikel hinzugefügt.'), findsOneWidget);
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(state.shopping.manualItems, isEmpty);
  });

  testWidgets('Einkaufsmodus: antippen legt in den Wagen, am Ende aufräumen', (
    tester,
  ) async {
    final (_, state) = await _pump(tester, const ShoppingScreen());
    await _tap(tester, find.byKey(_key('shopping-start')));
    expect(find.byType(ShoppingModeScreen), findsOneWidget);
    final total = state.shopping.result.lines.length;
    final already = state.shopping.result.lines.where((l) => l.checked).length;
    expect(find.text('$already von $total im Wagen'), findsOneWidget);

    for (final line in state.shopping.result.lines.where((l) => !l.checked)) {
      await _tap(tester, find.byKey(_key('mode-line-${line.key}')));
    }
    expect(find.byKey(_key('mode-all-done')), findsOneWidget);
    await _tap(tester, find.byKey(_key('mode-clear')));
    expect(find.byType(ShoppingModeScreen), findsNothing);
    expect(state.shopping.result.lines.where((l) => l.checked), isEmpty);
  });

  testWidgets('Frisches: Haltbarkeit nach dem Einkauf antippen', (
    tester,
  ) async {
    final (_, state) = await _pump(tester, const ShoppingModeScreen());
    for (final line in state.shopping.result.lines.where((l) => !l.checked)) {
      await _tap(tester, find.byKey(_key('mode-line-${line.key}')));
    }
    await _tap(tester, find.byKey(_key('mode-shelf-life')));
    expect(find.text('Wie lange ist das haltbar?'), findsOneWidget);
    // Obst und Gemüse ja, Nudeln und Zahnpasta nicht.
    expect(find.byKey(_key('shelf-Tomaten-7')), findsOneWidget);
    expect(find.byKey(_key('shelf-Nudeln-7')), findsNothing);
    await _tap(tester, find.byKey(_key('shelf-Tomaten-7')));
    await _tap(tester, find.byKey(_key('shelf-done')));
    expect(
      state.shopping.pantry.firstWhere((p) => p.name == 'Tomaten').expiresOn,
      DateTime(2026, 10, 14),
    );
  });

  testWidgets('nach „Abgehakte entfernen“ führt die Meldung zur Haltbarkeit', (
    tester,
  ) async {
    final (_, state) = await _pump(tester, const ShoppingScreen());
    await _tap(tester, find.text('Tomaten'));
    await tester.tap(find.byTooltip('Mehr'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abgehakte entfernen'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Entfernen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Haltbarkeit'));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(_key('shelf-Tomaten-3')));
    expect(
      state.shopping.pantry.firstWhere((p) => p.name == 'Tomaten').expiresOn,
      DateTime(2026, 10, 10),
    );
  });

  testWidgets('Reihenfolge im Laden gilt für Liste und Modus', (tester) async {
    final (env, state) = await _pump(tester, const AisleOrderScreen());
    expect(state.catalog.categories.first.id, FoodCategory.produce);
    await _tap(tester, find.byKey(_key('aisle-up-${FoodCategory.dairy}')));
    await _tap(tester, find.byKey(_key('aisle-up-${FoodCategory.dairy}')));
    expect(state.catalog.categories.first.id, FoodCategory.dairy);
    expect(state.catalog.categoryOrder[FoodCategory.dairy], 0);

    // Bleibt gespeichert.
    final stored = await env.store.settings.loadAll();
    expect(
      (stored['categoryOrder']! as List<Object?>).first,
      FoodCategory.dairy,
    );

    await _tap(tester, find.byKey(_key('aisle-reset')));
    expect(state.catalog.categories.first.id, FoodCategory.produce);
    expect(find.byKey(_key('aisle-reset')), findsNothing);
  });
}
