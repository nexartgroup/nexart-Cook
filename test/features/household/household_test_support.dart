import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/features/household/household_screen.dart';
import 'package:nexart_cook/state/household_controller.dart';

import '../../support/test_app.dart';
import '../plan/plan_test_support.dart';

export '../plan/plan_test_support.dart'
    show sampleEnv, tinyPng, smallPhone, tallScreen;

Finder key(String key) =>
    find.byKey(ValueKey<String>(key), skipOffstage: false);

Future<void> pumpHousehold(
  WidgetTester tester,
  TestEnv env, {
  Size size = const Size(420, 900),
  Locale locale = const Locale('de'),
  double? textScale,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  if (textScale != null) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await pumpScreen(
    tester,
    env,
    const HouseholdScreen(),
    size: size,
    locale: locale,
    themeMode: themeMode,
  );
  await tester.pump();
}

HouseholdController householdOf(TestEnv env) => env.state!.household;

/// Ein Foto, das die Dateiauswahl-Attrappe als Nächstes "auswählt".
PickedFile fakePhoto() => PickedFile(name: 'foto.jpg', bytes: tinyPng);

/// Baut [finder] bei Bedarf durch Scrollen der obersten Liste auf. Eine
/// `ListView` erzeugt Kinder außerhalb des Zwischenspeichers erst beim
/// Scrollen.
Future<void> revealByScrolling(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }
}

/// Scrollt [finder] in den sichtbaren Bereich und tippt es an.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await revealByScrolling(tester, finder);
  // Erst ausstehende Änderungen (z. B. nach enterText) in das Layout bringen,
  // sonst scrollt ensureVisible auf Basis veralteter Positionen.
  await tester.pump();
  await tester.ensureVisible(finder);
  // Schrumpft der Inhalt, gleicht die Liste ihre Position per Ballistik aus und
  // ignoriert währenddessen Eingaben; daher bis zur Ruhe pumpen.
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
