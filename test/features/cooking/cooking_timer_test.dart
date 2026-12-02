import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/cooking/cooking_session.dart';
import 'package:nexart_cook/domain/cooking/step_timer.dart';

import 'cooking_test_support.dart';

/// Timer im Kochmodus: Start/Pause/Fortsetzen, Restzeit, mehrere Timer, Erhalt
/// beim Schrittwechsel, Alarm (visuell, haptisch, Reduce Motion), Wiederaufnahme.
void main() {
  Finder status(String text) =>
      find.descendant(of: byKeyName('timer-panel'), matching: find.text(text));

  group('Timersteuerung', () {
    cookingTest('Timer starten: Countdown läuft über die FakeClock', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await settle(tester);
      expect(find.text('02:00'), findsOneWidget);
      expect(status('Bereit'), findsOneWidget);
      expect(byKeyName('timer-start'), findsOneWidget);

      await tapKey(tester, 'timer-start');
      expect(status('Läuft'), findsOneWidget);
      expect(find.text('02:00'), findsOneWidget);
      expect(h.cooking.timerFor(1)!.isRunning, isTrue);

      await elapse(tester, h, const Duration(seconds: 30));
      expect(find.text('01:30'), findsOneWidget);
      await elapse(tester, h, const Duration(seconds: 45));
      expect(find.text('00:45'), findsOneWidget);
      // Der Fortschrittsbalken des Timers läuft mit (nicht der Schrittfortschritt).
      expect(
        h.cooking.timerFor(1)!.progressAt(h.cooking.nowMs),
        closeTo(0.625, 1e-9),
      );
    });

    cookingTest('Pause hält den Timer an, Fortsetzen lässt ihn weiterlaufen', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await settle(tester);
      await tapKey(tester, 'timer-start');
      await elapse(tester, h, const Duration(seconds: 30));
      expect(find.text('01:30'), findsOneWidget);

      await tapKey(tester, 'timer-pause');
      expect(status('Pausiert'), findsOneWidget);
      expect(byKeyName('timer-resume'), findsOneWidget);
      await elapse(tester, h, const Duration(minutes: 10));
      expect(find.text('01:30'), findsOneWidget);
      expect(h.cooking.pendingAlerts, isEmpty);

      await tapKey(tester, 'timer-resume');
      expect(status('Läuft'), findsOneWidget);
      await elapse(tester, h, const Duration(seconds: 20));
      expect(find.text('01:10'), findsOneWidget);
      expect(h.cooking.timerFor(1)!.remainingAt(h.cooking.nowMs), 70000);
    });

    cookingTest(
      '+1 Min. verlängert, Zurücksetzen stellt die volle Dauer wieder her',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await settle(tester);
        await tapKey(tester, 'timer-start');
        await elapse(tester, h, const Duration(seconds: 50));
        expect(find.text('01:10'), findsOneWidget);

        await tapKey(tester, 'timer-plus');
        await elapse(tester, h, const Duration(seconds: 1));
        expect(find.text('02:09'), findsOneWidget);

        // Neuer Timer: zurücksetzen ohne Verlängerung.
        await h.cooking.goToStep(3);
        await settle(tester);
        await tapKey(tester, 'timer-start');
        await elapse(tester, h, const Duration(seconds: 100));
        expect(find.text('03:20'), findsOneWidget);
        await tapKey(tester, 'timer-reset');
        expect(find.text('05:00'), findsOneWidget);
        expect(status('Bereit'), findsOneWidget);
        expect(h.cooking.timerFor(3)!.isIdle, isTrue);
      },
    );

    cookingTest('Schritte ohne Timer zeigen keinen Timer-Bereich', (
      tester,
    ) async {
      await pumpCooking(tester);
      expect(byKeyName('timer-panel'), findsNothing);
      expect(byKeyName('timer-start'), findsNothing);
    });

    cookingTest('Schrittwechsel 3 → 4 → 3 erhält den laufenden Timer', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(2);
      await settle(tester);
      await tapKey(tester, 'timer-start');
      await elapse(tester, h, const Duration(seconds: 60));
      expect(find.text('Schritt 3 von 5'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);

      await tapKey(tester, 'cooking-next');
      expect(find.text('Schritt 4 von 5'), findsOneWidget);
      expect(find.text('05:00'), findsOneWidget);
      expect(status('Bereit'), findsOneWidget);
      await elapse(tester, h, const Duration(seconds: 60));

      await tapKey(tester, 'cooking-back');
      expect(find.text('Schritt 3 von 5'), findsOneWidget);
      expect(find.text('08:00'), findsOneWidget);
      expect(status('Läuft'), findsOneWidget);
      expect(h.cooking.timerFor(2)!.isRunning, isTrue);
      expect(h.cooking.timerFor(2)!.remainingAt(h.cooking.nowMs), 480000);
    });

    cookingTest('Timer überstehen Schließen und Wiederöffnen des Kochmodus', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(2);
      await settle(tester);
      await tapKey(tester, 'timer-start');
      await tapKey(tester, 'cooking-minimize');
      h.env.clock.advance(const Duration(minutes: 4));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(byKeyName('launch-open'));
      await settle(tester);
      expect(find.text('Schritt 3 von 5'), findsOneWidget);
      expect(find.text('06:00'), findsOneWidget);
      expect(status('Läuft'), findsOneWidget);
    });
  });

  group('mehrere Timer', () {
    cookingTest(
      'mehrere aktive Timer laufen gleichzeitig und stehen in der Leiste',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await settle(tester);
        await tapKey(tester, 'timer-start');
        await elapse(tester, h, const Duration(seconds: 10));
        await tapKey(tester, 'cooking-next');
        await tapKey(tester, 'timer-start');
        await elapse(tester, h, const Duration(seconds: 20));
        await tapKey(tester, 'cooking-next');
        await tapKey(tester, 'timer-start');
        await elapse(tester, h, const Duration(seconds: 30));

        expect(find.text('Schritt 4 von 5'), findsOneWidget);
        // Im Panel: der Timer des aktuellen Schritts.
        expect(find.text('04:30'), findsOneWidget);
        // In der Leiste: die Timer der anderen Schritte.
        expect(byKeyName('timer-bar'), findsOneWidget);
        expect(find.text('Schritt 2 · 01:00'), findsOneWidget);
        expect(find.text('Schritt 3 · 09:10'), findsOneWidget);
        expect(h.cooking.activeTimers.map((t) => t.stepIndex), <int>[1, 2, 3]);

        // Antippen springt zum Schritt, dort steht dessen Restzeit.
        await tapKey(tester, 'timer-chip-1');
        expect(find.text('Schritt 2 von 5'), findsOneWidget);
        expect(find.text('01:00'), findsWidgets);
        expect(h.cooking.stepIndex, 1);
        // Jetzt stehen Schritt 3 und 4 in der Leiste.
        expect(find.text('Schritt 3 · 09:10'), findsOneWidget);
        expect(find.text('Schritt 4 · 04:30'), findsOneWidget);
        expect(byKeyName('timer-chip-1'), findsNothing);
      },
    );

    cookingTest('pausierte Timer stehen mit Text „Pausiert“ in der Leiste', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await h.cooking.pauseTimer(1);
      await h.cooking.goToStep(2);
      await settle(tester);
      expect(find.text('Schritt 2 · 02:00 · Pausiert'), findsOneWidget);
    });

    cookingTest('mehrere abgelaufene Timer: nacheinander bestätigen', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.startTimer(0 + 1);
      await h.cooking.goToStep(2);
      await h.cooking.startTimer(2);
      await settle(tester);
      await elapse(tester, h, const Duration(minutes: 11));

      expect(byKeyName('alert-overlay'), findsOneWidget);
      expect(
        tester.widget<Text>(byKeyName('alert-step')).data,
        'Schritt 2 von 5',
      );
      expect(
        find.text('1 weiterer Timer wartet auf Bestätigung'),
        findsOneWidget,
      );
      await tapKey(tester, 'alert-ack');
      expect(byKeyName('alert-overlay'), findsOneWidget);
      expect(
        tester.widget<Text>(byKeyName('alert-step')).data,
        'Schritt 3 von 5',
      );
      expect(find.textContaining('weitere'), findsNothing);
      await tapKey(tester, 'alert-ack');
      expect(byKeyName('alert-overlay'), findsNothing);
      expect(h.cooking.pendingAlerts, isEmpty);
    });
  });

  group('Timer-Alarm', () {
    cookingTest('Ablauf zeigt den Alarm mit Haptik; Bestätigen schließt ihn', (
      tester,
    ) async {
      final log = PlatformLog(tester);
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await settle(tester);
      await tapKey(tester, 'timer-start');
      expect(byKeyName('alert-overlay'), findsNothing);

      await elapse(tester, h, const Duration(seconds: 121));
      await settle(tester);
      expect(byKeyName('alert-overlay'), findsOneWidget);
      expect(find.text('Timer abgelaufen!'), findsOneWidget);
      expect(find.text('Schritt 2 von 5'), findsWidgets);
      expect(find.text('Knoblauch in Olivenöl anbraten.'), findsWidgets);
      expect(h.cooking.pendingAlerts, hasLength(1));
      expect(log.count('heavyImpact'), greaterThanOrEqualTo(1));

      await tapKey(tester, 'alert-ack');
      expect(byKeyName('alert-overlay'), findsNothing);
      expect(h.cooking.pendingAlerts, isEmpty);
      // Der Timer bleibt als „abgelaufen“ sichtbar, Neu starten ist möglich.
      expect(status('Abgelaufen'), findsOneWidget);
      expect(find.text('00:00'), findsOneWidget);
      expect(byKeyName('timer-restart'), findsOneWidget);
    });

    cookingTest('das Haptikmuster ist begrenzt und endet mit der Bestätigung', (
      tester,
    ) async {
      final log = PlatformLog(tester);
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      h.env.clock.advance(const Duration(seconds: 121));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 1500));
      final early = log.count('heavyImpact');
      expect(early, inInclusiveRange(2, 3));
      await tapKey(tester, 'alert-ack');
      final afterAck = log.count('heavyImpact');
      await tester.pump(const Duration(seconds: 10));
      expect(log.count('heavyImpact'), afterAck);

      // Ohne Bestätigung endet das Muster nach spätestens vier Impulsen.
      await h.cooking.goToStep(3);
      await h.cooking.startTimer(3);
      log.haptics.clear();
      h.env.clock.advance(const Duration(minutes: 6));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 30));
      expect(log.count('heavyImpact'), 4);
    });

    cookingTest('Alarm: +1 Min. lässt den Timer neu laufen', (tester) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      await elapse(tester, h, const Duration(seconds: 125));
      expect(byKeyName('alert-overlay'), findsOneWidget);

      await tapKey(tester, 'alert-plus');
      expect(byKeyName('alert-overlay'), findsNothing);
      expect(h.cooking.timerFor(1)!.isRunning, isTrue);
      expect(find.text('01:00'), findsOneWidget);
      expect(h.cooking.pendingAlerts, isEmpty);

      // …und meldet sich nach der zusätzlichen Minute erneut.
      await elapse(tester, h, const Duration(seconds: 61));
      expect(byKeyName('alert-overlay'), findsOneWidget);
    });

    cookingTest('Alarm: Neu starten setzt den Timer auf die volle Dauer', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      await elapse(tester, h, const Duration(seconds: 125));
      await tapKey(tester, 'alert-restart');
      expect(byKeyName('alert-overlay'), findsNothing);
      expect(h.cooking.timerFor(1)!.isRunning, isTrue);
      expect(find.text('02:00'), findsOneWidget);
    });

    cookingTest('der Alarm blockiert die Bedienung dahinter', (tester) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      await elapse(tester, h, const Duration(seconds: 125));
      await tester.tap(byKeyName('cooking-next'), warnIfMissed: false);
      await settle(tester);
      expect(h.cooking.stepIndex, 1);
    });

    cookingTest(
      'Alarm ist für Screenreader eine Live-Region mit Schrittbezug',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);
        await elapse(tester, h, const Duration(seconds: 125));

        final node = tester.getSemantics(
          find.bySemanticsLabel(
            RegExp('Timer abgelaufen. Schritt 2: Knoblauch'),
          ),
        );
        expect(node.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
        semantics.dispose();
      },
    );

    cookingTest(
      'Alarm schließt darüberliegende Sheets, damit er nicht verdeckt wird',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);
        await openMenu(tester, 'Portionen ändern');
        expect(find.text('Menge anpassen'), findsOneWidget);

        await elapse(tester, h, const Duration(seconds: 125));
        await settle(tester);
        expect(find.text('Menge anpassen'), findsNothing);
        expect(byKeyName('alert-overlay'), findsOneWidget);
      },
    );

    cookingTest('Haptik aus: der Alarm vibriert nicht, bleibt aber sichtbar', (
      tester,
    ) async {
      final log = PlatformLog(tester);
      final h = await pumpCooking(tester);
      await h.settings.setHapticsEnabled(false);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      await elapse(tester, h, const Duration(seconds: 125));
      await tester.pump(const Duration(seconds: 5));
      expect(byKeyName('alert-overlay'), findsOneWidget);
      expect(log.haptics, isEmpty);
    });

    cookingTest('fehlende Haptik des Geräts bringt nichts zum Absturz', (
      tester,
    ) async {
      final log = PlatformLog(tester)..failHaptics = true;
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      await elapse(tester, h, const Duration(seconds: 125));
      await tester.pump(const Duration(seconds: 5));
      expect(byKeyName('alert-overlay'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(log.haptics, isEmpty);
    });
  });

  group('visualAlertEnabled = false', () {
    cookingTest(
      'kein Overlay; Timer steht als „Abgelaufen – bestätigen“ in der Leiste',
      (tester) async {
        final log = PlatformLog(tester);
        final h = await pumpCooking(tester);
        await h.settings.setVisualAlertEnabled(false);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await h.cooking.goToStep(2);
        await settle(tester);

        await elapse(tester, h, const Duration(seconds: 125));
        await settle(tester);
        expect(byKeyName('alert-overlay'), findsNothing);
        expect(find.text('Timer abgelaufen!'), findsNothing);
        expect(find.text('Abgelaufen – bestätigen'), findsOneWidget);
        expect(h.cooking.pendingAlerts, hasLength(1));
        // Haptik bleibt.
        expect(log.count('heavyImpact'), greaterThanOrEqualTo(1));

        await tapKey(tester, 'timer-chip-ack-1');
        expect(find.text('Abgelaufen – bestätigen'), findsNothing);
        expect(h.cooking.pendingAlerts, isEmpty);
        expect(byKeyName('timer-bar'), findsNothing);
      },
    );

    cookingTest(
      'abgelaufener Timer des aktuellen Schritts: Hinweis im Timer-Bereich',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.settings.setVisualAlertEnabled(false);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);
        await elapse(tester, h, const Duration(seconds: 125));
        await settle(tester);

        expect(byKeyName('alert-overlay'), findsNothing);
        expect(status('Abgelaufen'), findsOneWidget);
        expect(
          find.widgetWithText(FilledButton, 'Abgelaufen – bestätigen'),
          findsOneWidget,
        );
        await tapKey(tester, 'timer-ack');
        expect(find.text('Abgelaufen – bestätigen'), findsNothing);
        expect(h.cooking.pendingAlerts, isEmpty);
      },
    );

    cookingTest('der Alarm ist per Einstellung auch zur Laufzeit abschaltbar', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      await elapse(tester, h, const Duration(seconds: 125));
      expect(byKeyName('alert-overlay'), findsOneWidget);
      await h.settings.setVisualAlertEnabled(false);
      await settle(tester);
      expect(byKeyName('alert-overlay'), findsNothing);
      expect(h.cooking.pendingAlerts, hasLength(1));
    });
  });

  group('Reduce Motion', () {
    cookingTest('mit Bewegung wechseln Korall und Petrol per Animation', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      await elapse(tester, h, const Duration(seconds: 125));
      await settle(tester);
      expect(byKeyName('alert-animated'), findsOneWidget);
      expect(byKeyName('alert-static'), findsNothing);
      expect(tester.hasRunningAnimations, isTrue);
    });

    cookingTest(
      'mit Reduce Motion: statisch zweifarbig, ohne Animation, mit Text und Symbol',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.settings.setReduceMotion(true);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);
        await elapse(tester, h, const Duration(seconds: 125));
        await settle(tester);

        expect(byKeyName('alert-static'), findsOneWidget);
        expect(byKeyName('alert-animated'), findsNothing);
        expect(tester.hasRunningAnimations, isFalse);
        expect(find.text('Timer abgelaufen!'), findsOneWidget);
        expect(find.byIcon(Icons.alarm_on), findsWidgets);
        await tester.pump(const Duration(seconds: 3));
        expect(tester.hasRunningAnimations, isFalse);
      },
    );

    cookingTest(
      'auch die Systemeinstellung „Animationen entfernen“ wird beachtet',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);
        await elapse(tester, h, const Duration(seconds: 125));
        await settle(tester);
        expect(byKeyName('alert-static'), findsOneWidget);
        expect(tester.hasRunningAnimations, isFalse);
      },
    );

    cookingTest('Umschalten zur Laufzeit stoppt die Animation', (tester) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester);
      await elapse(tester, h, const Duration(seconds: 125));
      expect(byKeyName('alert-animated'), findsOneWidget);
      await h.settings.setReduceMotion(true);
      await settle(tester);
      expect(byKeyName('alert-static'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    cookingTest('Reduce Motion: Seitenwechsel ohne Übergangsanimation', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.settings.setReduceMotion(true);
      await tester.tap(byKeyName('cooking-next'));
      await tester.pump();
      await tester.pump();
      expect(h.cooking.stepIndex, 1);
      // Schon nach einem Frame steht nur noch die neue Seite da.
      expect(find.text('Knoblauch in Olivenöl anbraten.'), findsOneWidget);
      expect(find.text('Wasser aufsetzen und salzen.'), findsNothing);
    });

    cookingTest('mit Bewegung gleiten die Seiten beim Wechsel', (tester) async {
      await pumpCooking(tester);
      await tester.tap(byKeyName('cooking-next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Wasser aufsetzen und salzen.'), findsOneWidget);
      expect(find.text('Knoblauch in Olivenöl anbraten.'), findsOneWidget);
      await settle(tester);
      expect(find.text('Wasser aufsetzen und salzen.'), findsNothing);
    });
  });

  group('Wiederaufnahme und Hintergrund', () {
    CookingSession stored(
      CookingHarnessClock clock, {
      required Map<int, StepTimer> timers,
      int step = 1,
    }) => CookingSession(
      id: 'resume',
      recipeId: 'spag',
      servings: 4,
      stepIndex: step,
      startedAtMs: clock.nowMs - 600000,
      updatedAtMs: clock.nowMs - 1000,
      timers: timers,
    );

    cookingTest(
      'gespeicherte Sitzung: Schritt, Menge und laufender Timer stimmen',
      (tester) async {
        final clock = CookingHarnessClock();
        final session = stored(
          clock,
          timers: <int, StepTimer>{
            2: StepTimer(
              stepIndex: 2,
              durationMs: 600000,
              status: TimerStatus.running,
              endsAtMs: clock.nowMs + 95000,
            ),
          },
          step: 2,
        );
        final h = await pumpCooking(tester, session: session);
        expect(find.text('Schritt 3 von 5'), findsOneWidget);
        expect(find.text('01:35'), findsOneWidget);
        expect(
          find.text('400 g'),
          findsOneWidget,
        ); // 200 g × 2 (4 statt 2 Portionen)
        expect(h.cooking.session!.servings, 4);
        expect(byKeyName('alert-overlay'), findsNothing);

        await elapse(tester, h, const Duration(seconds: 35));
        expect(find.text('01:00'), findsOneWidget);
      },
    );

    cookingTest(
      'Timer, die beim Schließen der App abgelaufen sind, lösen beim Öffnen den Alarm aus',
      (tester) async {
        final log = PlatformLog(tester);
        final clock = CookingHarnessClock();
        final session = stored(
          clock,
          timers: <int, StepTimer>{
            1: StepTimer(
              stepIndex: 1,
              durationMs: 120000,
              status: TimerStatus.running,
              endsAtMs: clock.nowMs - 30000,
            ),
          },
        );
        final h = await pumpCooking(tester, session: session);
        expect(h.cooking.pendingAlerts, hasLength(1));
        expect(byKeyName('alert-overlay'), findsOneWidget);
        expect(find.text('Timer abgelaufen!'), findsOneWidget);
        expect(log.count('heavyImpact'), greaterThanOrEqualTo(1));
        await tapKey(tester, 'alert-ack');
        expect(byKeyName('alert-overlay'), findsNothing);
      },
    );

    cookingTest(
      'Hintergrund: abgelaufene Timer lösen nach onAppResumed den Alarm aus',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(2);
        await h.cooking.startTimer(2);
        await settle(tester);
        expect(byKeyName('alert-overlay'), findsNothing);

        // App im Hintergrund: die Zeit vergeht ohne Sekundentakt.
        h.env.clock.advance(const Duration(minutes: 12));
        await h.cooking.onAppResumed();
        await settle(tester);
        expect(byKeyName('alert-overlay'), findsOneWidget);
        expect(find.text('Schritt 3 von 5'), findsWidgets);
        expect(h.cooking.pendingAlerts.single.stepIndex, 2);
      },
    );

    cookingTest(
      'Hintergrund bei geschlossenem Kochmodus: Alarm beim erneuten Öffnen',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);
        await tapKey(tester, 'cooking-minimize');
        h.env.clock.advance(const Duration(minutes: 5));
        await tester.pump(const Duration(seconds: 1));
        await h.cooking.onAppResumed();
        await tester.pump();
        expect(h.cooking.pendingAlerts, hasLength(1));

        await tester.tap(byKeyName('launch-open'));
        await settle(tester);
        expect(byKeyName('alert-overlay'), findsOneWidget);
        await tapKey(tester, 'alert-ack');
        expect(byKeyName('alert-overlay'), findsNothing);
      },
    );
  });
}

/// Zeitquelle für gespeicherte Sitzungen (gleiche Startzeit wie die Testumgebung).
class CookingHarnessClock {
  final int nowMs = DateTime(2026, 10, 7, 10).millisecondsSinceEpoch;
}
