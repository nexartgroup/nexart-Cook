import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/features/home/home_screen.dart';
import 'package:nexart_cook/features/home/more_screen.dart';
import 'package:nexart_cook/features/settings/settings_screen.dart';
import 'package:nexart_cook/shared/widgets/brand_logo.dart';

import '../support/test_app.dart';

void main() {
  const phone = Size(360, 1800);

  Finder logos() => find.byType(BrandLogo);

  group('App-Logo', () {
    testWidgets('Bilddatei ist als Asset eingetragen und ein gültiges PNG', (
      tester,
    ) async {
      final data = await rootBundle.load(BrandLogo.asset);
      final bytes = data.buffer.asUint8List();
      expect(bytes.length, greaterThan(1000));
      // PNG-Signatur.
      expect(bytes.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);
    });

    testWidgets('wird in der gewünschten Größe gezeichnet, ohne Semantik', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: BrandLogo(size: 40))),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(Image)), const Size(40, 40));
      // Dekorativ: kein Eintrag für Screenreader.
      expect(
        tester.widget<Image>(find.byType(Image)).excludeFromSemantics,
        true,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Startseite zeigt das Logo in der Kopfzeile', (tester) async {
      final env = await TestEnv.withSampleData();
      await pumpScreen(tester, env, const HomeScreen(), size: phone);
      final bar = find.ancestor(of: logos(), matching: find.byType(AppBar));
      expect(bar, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('leere Startseite: Logo auch in der Willkommenskarte', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const HomeScreen(), size: phone);
      final card = find.byKey(const ValueKey<String>('home-first-run'));
      expect(find.descendant(of: card, matching: logos()), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Kopfzeile ohne Überlauf bei Textskalierung 1,5', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final env = await TestEnv.withSampleData();
      await pumpScreen(
        tester,
        env,
        const HomeScreen(),
        size: const Size(360, 640),
      );
      expect(logos(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Einstellungen: Logo im Abschnitt "Über neXart cook"', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const SettingsScreen(), size: phone);
      await tester.scrollUntilVisible(
        logos(),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(logos(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Über-Dialog in "Mehr" trägt das Logo', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const MoreScreen(), size: phone);
      expect(logos(), findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('more-about')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(AboutDialog), matching: logos()),
        findsOneWidget,
      );
    });
  });
}
