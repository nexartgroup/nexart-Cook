import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/features/settings/settings_screen.dart';

import '../../support/test_app.dart';
import 'settings_host.dart';

void main() {
  testWidgets('Weblink-Zustimmung lässt sich in den Einstellungen widerrufen', (
    tester,
  ) async {
    final env = await TestEnv.create();
    final state = await pumpReactiveApp(
      tester,
      env.services,
      const SettingsScreen(),
      size: const Size(420, 6000),
    );
    await state.settings.setWebImportConsent(true);
    await tester.pump();
    final tile = find.byKey(const ValueKey<String>('settings-web-consent'));
    expect(tile, findsOneWidget);
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);

    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(state.settings.webImportConsent, isFalse);
    expect(
      await env.store.settings.loadAll().then((m) => m['webImportConsent']),
      isFalse,
    );
  });
}
