import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/features/settings/settings_screen.dart';

import '../../support/test_app.dart';
import 'settings_host.dart';

void main() {
  testWidgets('Produktsuche ohne Rückfrage lässt sich ein- und ausschalten', (
    tester,
  ) async {
    final env = await TestEnv.create();
    final state = await pumpReactiveApp(
      tester,
      env.services,
      const SettingsScreen(),
      size: const Size(420, 6000),
    );
    final tile = find.byKey(const ValueKey<String>('settings-product-consent'));
    expect(tile, findsOneWidget);
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);

    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(state.settings.productLookupConsent, isTrue);
    expect(
      await env.store.settings.loadAll().then((m) => m['productLookupConsent']),
      isTrue,
    );

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(state.settings.productLookupConsent, isFalse);
  });

  testWidgets('Datenschutz nennt Open Food Facts und den Scanner', (
    tester,
  ) async {
    final env = await TestEnv.create();
    await pumpReactiveApp(
      tester,
      env.services,
      const SettingsScreen(),
      size: const Size(420, 6000),
    );
    expect(find.textContaining('Open Food Facts'), findsWidgets);
    expect(find.textContaining('keine Kamera-Berechtigung'), findsOneWidget);
    expect(find.textContaining('Strichcode'), findsWidgets);
  });
}
