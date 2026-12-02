import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/home/home_hero.dart';
import 'package:nexart_cook/features/home/home_screen.dart';
import 'package:nexart_cook/features/plan/week_suggestion_screen.dart';
import 'package:nexart_cook/features/shopping/pantry_screen.dart';
import 'package:nexart_cook/features/shopping/shopping_mode_screen.dart';

import '../../support/test_app.dart';
import '../plan/plan_test_support.dart';

Key _key(String value) => ValueKey<String>(value);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('am Wochenende wird die nächste Woche geplant', () {
    // 7.10.2026 ist ein Mittwoch, 10.10. ein Samstag.
    expect(HomeHero.weekToPlan(DateTime(2026, 10, 7)), DateTime(2026, 10, 7));
    expect(HomeHero.weekToPlan(DateTime(2026, 10, 10)), DateTime(2026, 10, 17));
  });

  testWidgets('Kopf zeigt Kennzahlen und führt zu Vorschlag und Einkauf', (
    tester,
  ) async {
    final env = await sampleEnv();
    final state = await pumpScreen(
      tester,
      env,
      const HomeScreen(),
      size: const Size(420, 2400),
    );
    expect(find.byKey(_key('home-hero')), findsOneWidget);
    expect(find.bySemanticsLabel('Mahlzeiten: 2/21'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Einkauf: ${state.shopping.result.openCount} offen',
      ),
      findsOneWidget,
    );
    for (final number in <int>[1, 2, 3, 4, 5]) {
      expect(find.text('[$number]'), findsOneWidget);
    }

    await _tap(tester, find.byKey(_key('home-suggest')));
    expect(find.byType(WeekSuggestionScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(_key('home-shop')));
    expect(find.byType(ShoppingModeScreen), findsOneWidget);
  });

  testWidgets('Bald Fälliges steht oben und führt zum Vorrat', (tester) async {
    final env = await sampleEnv();
    final state = await pumpScreen(
      tester,
      env,
      const HomeScreen(),
      size: const Size(420, 2400),
    );
    expect(find.byKey(_key('home-expiring')), findsNothing);
    await state.shopping.savePantryItem(
      name: 'Joghurt',
      quantity: const Quantity(500, 'g'),
      expiresOn: DateTime(2026, 10, 8),
    );
    await tester.pumpAndSettle();
    expect(find.text('Vorrat prüfen: Joghurt'), findsOneWidget);
    await _tap(tester, find.byKey(_key('home-expiring')));
    expect(find.byType(PantryScreen), findsOneWidget);
  });

  testWidgets('Hell und Dunkel mit einem Tipp', (tester) async {
    final env = await sampleEnv();
    final state = await pumpScreen(tester, env, const HomeScreen());
    await _tap(tester, find.byKey(_key('home-theme')));
    expect(state.settings.themeMode, ThemeMode.dark);
  });
}
