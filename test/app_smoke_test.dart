import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/features/plan/plan_screen.dart';

import 'support/test_app.dart';

void main() {
  testWidgets('App startet, zeigt die Navigation und lässt sich umschalten', (
    tester,
  ) async {
    final env = await TestEnv.create();
    await pumpApp(tester, env);
    for (final label in <String>[
      'Start',
      'Rezepte',
      'Plan',
      'Einkauf',
      'Mehr',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.byType(PlanScreen), findsNothing);
    await tester.tap(find.text('Plan'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PlanScreen), findsOneWidget);
    // Haushalt wurde beim ersten Start angelegt.
    expect(await env.store.household.loadHousehold(), isNotNull);
  });

  testWidgets(
    'Navigationsleiste: Beschriftungen wachsen höchstens auf 130 % der Systemschrift',
    (tester) async {
      // Bei sehr großer Systemschrift (hier 150 %) bricht eine lange Beschriftung sonst
      // mitten im Wort um. Der Seiteninhalt bleibt davon unberührt und skaliert voll.
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(411, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final env = await TestEnv.create();
      await pumpApp(tester, env);
      final nav = tester.element(find.byType(NavigationBar));
      expect(MediaQuery.textScalerOf(nav).scale(10), closeTo(13, 0.001));
      final body = tester.element(find.byType(PlanScreen, skipOffstage: false));
      expect(MediaQuery.textScalerOf(body).scale(10), closeTo(15, 0.001));
    },
  );
}
