import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cooking_test_support.dart';

/// Quick Tap: ein einfacher Tap auf den Schritttext geht zum nächsten Schritt
/// (mit Haptik), ohne mit Buttons, Timer-Steuerung, Menü oder Zutaten zu
/// kollidieren; auf dem letzten Schritt wird nie versehentlich beendet.
void main() {
  Finder stepText(String text) => find.text(text);

  cookingTest('Quick Tap auf den Schritttext: nächster Schritt mit Haptik', (
    tester,
  ) async {
    final log = PlatformLog(tester);
    final h = await pumpCooking(tester);
    expect(h.cooking.stepIndex, 0);

    await tester.tap(stepText('Wasser aufsetzen und salzen.'));
    await settle(tester);
    expect(h.cooking.stepIndex, 1);
    expect(find.text('Schritt 2 von 5'), findsOneWidget);
    expect(log.count('mediumImpact'), 1);

    await tester.tap(byKeyName('cooking-step-text'));
    await settle(tester);
    expect(h.cooking.stepIndex, 2);
    expect(log.count('mediumImpact'), 2);
  });

  cookingTest('Quick Tap ohne Haptik, wenn sie deaktiviert ist', (
    tester,
  ) async {
    final log = PlatformLog(tester);
    final h = await pumpCooking(tester);
    await h.settings.setHapticsEnabled(false);
    await tester.tap(byKeyName('cooking-step-text'));
    await settle(tester);
    expect(h.cooking.stepIndex, 1);
    expect(log.haptics, isEmpty);
  });

  cookingTest('Geräte ohne Haptik: Quick Tap funktioniert trotzdem', (
    tester,
  ) async {
    final log = PlatformLog(tester)..failHaptics = true;
    final h = await pumpCooking(tester);
    await tester.tap(byKeyName('cooking-step-text'));
    await settle(tester);
    expect(h.cooking.stepIndex, 1);
    expect(tester.takeException(), isNull);
    expect(log.haptics, isEmpty);
  });

  cookingTest(
    'Timer-Steuerung kollidiert nicht: Start, Pause, +1 Min., Zurücksetzen bleiben im Schritt',
    (tester) async {
      final log = PlatformLog(tester);
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await settle(tester);

      await tapKey(tester, 'timer-start');
      expect(h.cooking.stepIndex, 1);
      expect(h.cooking.timerFor(1)!.isRunning, isTrue);

      await tapKey(tester, 'timer-pause');
      expect(h.cooking.stepIndex, 1);
      expect(h.cooking.timerFor(1)!.isPaused, isTrue);

      await tapKey(tester, 'timer-resume');
      await tapKey(tester, 'timer-plus');
      expect(h.cooking.stepIndex, 1);
      await tapKey(tester, 'timer-reset');
      expect(h.cooking.stepIndex, 1);
      expect(h.cooking.timerFor(1)!.isIdle, isTrue);
      expect(log.count('mediumImpact'), 0);
      expect(find.text('Schritt 2 von 5'), findsOneWidget);
    },
  );

  cookingTest('Tap auf die Zutatenliste löst keinen Quick Tap aus', (
    tester,
  ) async {
    final h = await pumpCooking(tester);
    await h.cooking.goToStep(1);
    await settle(tester);
    await tester.tap(find.text('Knoblauch'));
    await settle(tester);
    await tester.tap(find.text('Zutaten für diesen Schritt'));
    await settle(tester);
    expect(h.cooking.stepIndex, 1);
  });

  cookingTest(
    'Tap auf Kopfzeile, Fortschritt und Menü löst keinen Quick Tap aus',
    (tester) async {
      final h = await pumpCooking(tester);
      await tester.tap(find.text('Spaghetti Aglio'));
      await settle(tester);
      await tester.tap(byKeyName('cooking-progress'));
      await settle(tester);
      await tester.tap(byKeyName('cooking-menu'));
      await settle(tester);
      expect(find.text('Portionen ändern'), findsOneWidget);
      await tester.tapAt(const Offset(20, 300)); // Menü schließen
      await settle(tester);
      expect(h.cooking.stepIndex, 0);
    },
  );

  cookingTest(
    'Tap auf einen Timer-Chip springt (Absicht), löst aber keinen zusätzlichen Schritt aus',
    (tester) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await h.cooking.goToStep(3);
      await settle(tester);
      await tapKey(tester, 'timer-chip-1');
      expect(h.cooking.stepIndex, 1);
      expect(find.text('Schritt 2 von 5'), findsOneWidget);
    },
  );

  cookingTest('Zurück und Weiter: ein Tap = ein Schritt', (tester) async {
    final h = await pumpCooking(tester);
    await tapKey(tester, 'cooking-next');
    expect(h.cooking.stepIndex, 1);
    await tapKey(tester, 'cooking-back');
    expect(h.cooking.stepIndex, 0);
  });

  cookingTest(
    'Quick Tap auf dem letzten Schritt beendet NICHT, sondern gibt nur einen Hinweis',
    (tester) async {
      final log = PlatformLog(tester);
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(4);
      await settle(tester);
      expect(h.cooking.isLastStep, isTrue);
      expect(byKeyName('cooking-done'), findsOneWidget);
      expect(
        find.text(
          'Letzter Schritt – tippe unten auf „Fertig“, um abzuschließen.',
        ),
        findsOneWidget,
      );
      TextStyle? hintStyle() =>
          tester.widget<Text>(byKeyName('cooking-step-hint')).style;
      expect(hintStyle()?.fontWeight, isNot(FontWeight.w700));

      await tester.tap(byKeyName('cooking-step-text'));
      await tester.pump();
      // dezente Rückmeldung: hervorgehobener Hinweis + leichter Impuls
      expect(hintStyle()?.fontWeight, FontWeight.w700);
      expect(log.count('lightImpact'), 1);
      expect(log.count('mediumImpact'), 0);
      // …aber nichts wurde beendet.
      expect(h.cooking.isActive, isTrue);
      expect(h.cooking.stepIndex, 4);
      expect(find.text('Guten Appetit!'), findsNothing);
      expect(await h.env.store.cooking.load(), isNotNull);
      expect(h.state.recipes.byId('spag')!.lastCookedAt, isNull);

      // Die Hervorhebung klingt nach kurzer Zeit wieder ab.
      await tester.pump(const Duration(seconds: 4));
      expect(hintStyle()?.fontWeight, isNot(FontWeight.w700));
      expect(h.cooking.isActive, isTrue);

      // Mehrfaches Tippen bleibt folgenlos.
      for (var i = 0; i < 5; i++) {
        await tester.tap(byKeyName('cooking-step-text'));
        await tester.pump();
      }
      expect(h.cooking.isActive, isTrue);
      expect(find.text('Guten Appetit!'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    },
  );

  cookingTest('Quick Tap hat eine klare Fläche mit Hinweis für Screenreader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpCooking(tester);
    expect(find.text('Tippen für den nächsten Schritt'), findsOneWidget);
    final node = tester.getSemantics(byKeyName('cooking-step-text'));
    final data = node.getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(data.label, contains('Wasser aufsetzen und salzen.'));
    expect(node.hintOverrides?.onTapHint, 'Zum nächsten Schritt');
    semantics.dispose();
  });

  cookingTest('der Quick-Tap-Bereich ist groß genug (≥ 48 dp)', (tester) async {
    await pumpCooking(tester);
    final size = tester.getSize(byKeyName('cooking-step-text'));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
  });
}
