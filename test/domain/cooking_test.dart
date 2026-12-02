import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/cooking/cooking_session.dart';
import 'package:nexart_cook/domain/cooking/step_timer.dart';
import 'package:nexart_cook/domain/models/recipe.dart';

import '../support/builders.dart';

void main() {
  final cooking = recipe(
    id: 'c',
    steps: <RecipeStep>[
      step('s1', 'Hacken'),
      step('s2', 'Anbraten', timer: 120),
      step('s3', 'Köcheln', timer: 600),
      step('s4', 'Servieren'),
    ],
  );

  CookingSession fresh() => const CookingSession(
    id: 'sess',
    recipeId: 'c',
    servings: 4,
    stepIndex: 0,
    startedAtMs: 0,
    updatedAtMs: 0,
  );

  const t0 = 1000000;

  group('StepTimer (Restzeit aus Zeitpunkten rekonstruiert)', () {
    final idle = StepTimer.idle(1, const Duration(minutes: 2));

    test('Start, Restzeit, Ablauf', () {
      final running = idle.start(t0);
      expect(running.isRunning, isTrue);
      expect(running.remainingAt(t0), 120000);
      expect(running.remainingAt(t0 + 30000), 90000);
      expect(running.remainingAt(t0 + 120000), 0);
      expect(running.remainingAt(t0 + 999999), 0);
      expect(running.isDueAt(t0 + 119999), isFalse);
      expect(running.isDueAt(t0 + 120000), isTrue);
      expect(running.progressAt(t0 + 60000), closeTo(0.5, 1e-9));
    });

    test('Pause und Resume behalten die Restzeit', () {
      final running = idle.start(t0);
      final paused = running.pause(t0 + 45000);
      expect(paused.isPaused, isTrue);
      expect(paused.remainingAt(t0 + 45000), 75000);
      // Beliebig lange Pause verändert die Restzeit nicht.
      expect(paused.remainingAt(t0 + 99999999), 75000);
      final resumed = paused.resume(t0 + 100000);
      expect(resumed.isRunning, isTrue);
      expect(resumed.remainingAt(t0 + 100000), 75000);
      expect(resumed.remainingAt(t0 + 130000), 45000);
    });

    test('Reset und Wiederholung nach Ablauf', () {
      final done = idle.start(t0).finish();
      expect(done.isFinished, isTrue);
      expect(done.remainingAt(t0), 0);
      expect(done.needsAcknowledgement, isTrue);
      expect(done.acknowledge().needsAcknowledgement, isFalse);
      expect(done.reset().isIdle, isTrue);
      expect(done.reset().remainingAt(t0), 120000);
    });

    test('Verlängern eines laufenden Timers', () {
      final extended = idle
          .start(t0)
          .extend(t0 + 10000, const Duration(minutes: 1));
      expect(extended.remainingAt(t0 + 10000), 170000);
    });

    test('Pause eines nicht laufenden Timers ändert nichts', () {
      expect(idle.pause(t0), same(idle));
      expect(idle.resume(t0), same(idle));
    });

    test('JSON-Rundreise für alle Zustände', () {
      for (final timer in <StepTimer>[
        idle,
        idle.start(t0),
        idle.start(t0).pause(t0 + 5000),
        idle.start(t0).finish().acknowledge(),
      ]) {
        final restored = StepTimer.fromJson(
          jsonDecode(jsonEncode(timer.toJson())),
          'timer',
        );
        expect(restored.status, timer.status);
        expect(restored.remainingAt(t0 + 7000), timer.remainingAt(t0 + 7000));
        expect(restored.alertAcknowledged, timer.alertAcknowledged);
      }
    });
  });

  group('CookingSession', () {
    test('Schrittnavigation bleibt in den Grenzen', () {
      var s = fresh();
      s = s.goToStep(cooking, 2, t0);
      expect(s.stepIndex, 2);
      expect(s.goToStep(cooking, 99, t0).stepIndex, 3);
      expect(s.goToStep(cooking, -5, t0).stepIndex, 0);
      expect(s.progress(4), 0.75);
    });

    test('Timer ist nur bei Schritten mit Timer vorhanden', () {
      final s = fresh();
      expect(s.timerFor(cooking, 0), isNull);
      expect(s.timerFor(cooking, 1)!.durationMs, 120000);
      expect(s.timerFor(cooking, 99), isNull);
      expect(s.allTimers(cooking).length, 2);
    });

    test(
      'REGEL 8: Timer geht beim Schrittwechsel 3 → 4 → 3 nicht verloren',
      () {
        var s = fresh().goToStep(cooking, 2, t0);
        s = s.startTimer(cooking, 2, t0);
        expect(s.timerFor(cooking, 2)!.isRunning, isTrue);

        // Schritt 4 (Index 3), 90 Sekunden später zurück zu Schritt 3.
        s = s.goToStep(cooking, 3, t0 + 20000);
        s = s.goToStep(cooking, 2, t0 + 90000);
        final timer = s.timerFor(cooking, 2)!;
        expect(timer.isRunning, isTrue);
        expect(timer.remainingAt(t0 + 90000), 510000);
        expect(timer.remainingAt(t0 + 100000), 500000);
      },
    );

    test('Timer überlebt App-Neustart (Persistenz + Rekonstruktion)', () {
      final s = fresh().goToStep(cooking, 1, t0).startTimer(cooking, 1, t0);
      final stored = jsonEncode(s.toJson());
      // Eine Minute später: App wird neu gestartet und liest den Zustand.
      final restored = CookingSession.fromJson(jsonDecode(stored), 'session');
      expect(restored.stepIndex, 1);
      expect(restored.timerFor(cooking, 1)!.remainingAt(t0 + 60000), 60000);
      expect(restored.hasRunningTimers, isTrue);
    });

    test('mehrere aktive Timer laufen unabhängig', () {
      final s = fresh()
          .startTimer(cooking, 1, t0)
          .startTimer(cooking, 2, t0 + 30000);
      expect(s.activeTimers().map((t) => t.stepIndex), [1, 2]);
      final later = t0 + 120000;
      expect(s.timerFor(cooking, 1)!.remainingAt(later), 0);
      expect(s.timerFor(cooking, 2)!.remainingAt(later), 510000);
      final expired = s.expireDueTimers(later);
      expect(expired.newlyFinished, [1]);
      expect(expired.session.timerFor(cooking, 1)!.isFinished, isTrue);
      expect(expired.session.timerFor(cooking, 2)!.isRunning, isTrue);
      // Zweiter Aufruf meldet nichts erneut (Alarm genau einmal).
      expect(expired.session.expireDueTimers(later).newlyFinished, isEmpty);
    });

    test(
      'Timer läuft im Hintergrund ab und wird bei Wiederaufnahme erkannt',
      () {
        final s = fresh().startTimer(cooking, 1, t0);
        // App war 10 Minuten im Hintergrund.
        final result = s.expireDueTimers(t0 + 600000);
        expect(result.newlyFinished, [1]);
        expect(
          result.session.activeTimers().single.needsAcknowledgement,
          isTrue,
        );
      },
    );

    test('Pause/Resume einzelner Timer', () {
      var s = fresh().startTimer(cooking, 2, t0);
      s = s.pauseTimer(cooking, 2, t0 + 100000);
      expect(s.timerFor(cooking, 2)!.remainingAt(t0 + 500000), 500000);
      s = s.resumeTimer(cooking, 2, t0 + 500000);
      expect(s.timerFor(cooking, 2)!.remainingAt(t0 + 530000), 470000);
    });

    test('Sitzungspause hält alle laufenden Timer an und setzt sie fort', () {
      var s = fresh().startTimer(cooking, 1, t0).startTimer(cooking, 2, t0);
      s = s.pauseSession(t0 + 60000);
      expect(s.paused, isTrue);
      expect(s.timerFor(cooking, 1)!.isPaused, isTrue);
      expect(s.timerFor(cooking, 1)!.remainingAt(t0 + 999999), 60000);
      expect(s.timerFor(cooking, 2)!.remainingAt(t0 + 999999), 540000);
      s = s.resumeSession(t0 + 1000000);
      expect(s.paused, isFalse);
      expect(s.timerFor(cooking, 1)!.isRunning, isTrue);
      expect(s.timerFor(cooking, 1)!.remainingAt(t0 + 1030000), 30000);
    });

    test(
      'Sitzungspause setzt manuell pausierte Timer nicht automatisch fort',
      () {
        var s = fresh().startTimer(cooking, 1, t0).startTimer(cooking, 2, t0);
        s = s.pauseTimer(cooking, 2, t0 + 1000);
        s = s.pauseSession(t0 + 2000).resumeSession(t0 + 3000);
        expect(s.timerFor(cooking, 1)!.isRunning, isTrue);
        expect(s.timerFor(cooking, 2)!.isPaused, isTrue);
      },
    );

    test(
      'Kochfortschritt: Rezept, Schritt, Timer, Pause, Fortschritt bleiben erhalten',
      () {
        final s = fresh()
            .goToStep(cooking, 2, t0)
            .startTimer(cooking, 2, t0)
            .startTimer(cooking, 1, t0)
            .pauseSession(t0 + 10000);
        final restored = CookingSession.fromJson(
          jsonDecode(jsonEncode(s.toJson())),
          'session',
        );
        expect(restored.recipeId, 'c');
        expect(restored.servings, 4);
        expect(restored.stepIndex, 2);
        expect(restored.paused, isTrue);
        expect(restored.timers.length, 2);
        expect(restored.pausedBySession, {1, 2});
        expect(restored.timerFor(cooking, 2)!.remainingAt(t0 + 99999), 590000);
        expect(restored.progress(4), 0.75);
      },
    );

    test('Timer zurücksetzen und neu starten', () {
      var s = fresh().startTimer(cooking, 1, t0);
      s = s.expireDueTimers(t0 + 200000).session;
      s = s.acknowledgeTimer(1, t0 + 200000);
      expect(s.timerFor(cooking, 1)!.alertAcknowledged, isTrue);
      s = s.startTimer(cooking, 1, t0 + 300000);
      expect(s.timerFor(cooking, 1)!.isRunning, isTrue);
      expect(s.timerFor(cooking, 1)!.remainingAt(t0 + 300000), 120000);
    });
  });
}
