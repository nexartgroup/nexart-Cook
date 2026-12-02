import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/cooking/cooking_session.dart';
import 'package:nexart_cook/domain/cooking/step_timer.dart';
import 'package:nexart_cook/state/cooking_controller.dart';

import '../../support/test_app.dart';
import 'cooking_test_support.dart';

/// Kochmodus in der kompletten App (HomeShell): automatisches Öffnen eines
/// unterbrochenen Kochvorgangs, Fortsetzen-Leiste und Rückkehr aus dem
/// Hintergrund.
void main() {
  final startMs = DateTime(2026, 10, 7, 10).millisecondsSinceEpoch;

  /// Wie `testWidgets`, beendet am Ende den Kochvorgang der App (offene Timer).
  void appTest(
    String description,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(description, (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      try {
        await body(tester);
      } finally {
        CookingController? cooking;
        try {
          cooking = cookingOf(tester);
        } on Object {
          cooking = null;
        }
        await cooking?.cancel();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      }
    });
  }

  CookingSession runningSession({
    int step = 1,
    int remainingMs = 90000,
    TimerStatus status = TimerStatus.running,
    String recipeId = 'r-pasta',
  }) => CookingSession(
    id: 'resume-app',
    recipeId: recipeId,
    servings: 2,
    stepIndex: step,
    startedAtMs: startMs - 600000,
    updatedAtMs: startMs - 1000,
    timers: <int, StepTimer>{
      1: StepTimer(
        stepIndex: 1,
        durationMs: 600000,
        status: status,
        endsAtMs: status == TimerStatus.running ? startMs + remainingMs : null,
        remainingMs: status == TimerStatus.paused ? remainingMs : null,
      ),
    },
  );

  Future<TestEnv> envWith(CookingSession? session) async {
    final env = await TestEnv.withSampleData(now: DateTime(2026, 10, 7, 10));
    if (session == null) {
      await env.store.cooking.clear();
    } else {
      await env.store.cooking.save(session);
    }
    return env;
  }

  appTest(
    'ohne Kochvorgang öffnet die App den Kochmodus nicht und zeigt keine Fortsetzen-Leiste',
    (tester) async {
      final env = await envWith(null);
      await pumpApp(tester, env);
      await settle(tester);
      expect(byKeyName('cooking-pages'), findsNothing);
      expect(byKeyName('resume-cooking'), findsNothing);
      expect(find.text('Kochen fortsetzen'), findsNothing);
    },
  );

  appTest(
    'unterbrochener Kochvorgang: Kochmodus öffnet automatisch mit Schritt, Timer und Menge',
    (tester) async {
      final env = await envWith(runningSession());
      await pumpApp(tester, env);
      await settle(tester, times: 12);

      expect(byKeyName('cooking-pages'), findsOneWidget);
      expect(find.text('Schritt 2 von 3'), findsOneWidget);
      expect(find.text('Nudeln kochen'), findsWidgets);
      expect(find.text('Pasta mit Tomatensoße'), findsWidgets);
      expect(find.text('01:30'), findsOneWidget);
      expect(byKeyName('alert-overlay'), findsNothing);
      final cooking = cookingOf(tester);
      expect(cooking.isActive, isTrue);
      expect(cooking.timerFor(1)!.isRunning, isTrue);
      expect(cooking.pendingAlerts, isEmpty);
    },
  );

  appTest(
    'Beispielbestand: der abgelaufene Timer löst beim Öffnen den Alarm aus',
    (tester) async {
      final env = await TestEnv.withSampleData(now: DateTime(2026, 10, 7, 10));
      await pumpApp(tester, env);
      await settle(tester, times: 12);

      expect(byKeyName('cooking-pages'), findsOneWidget);
      expect(find.text('Schritt 2 von 3'), findsWidgets);
      expect(byKeyName('alert-overlay'), findsOneWidget);
      expect(find.text('Timer abgelaufen!'), findsOneWidget);
      final cooking = cookingOf(tester);
      expect(cooking.pendingAlerts, hasLength(1));

      await tapKey(tester, 'alert-ack');
      expect(byKeyName('alert-overlay'), findsNothing);
      expect(cooking.pendingAlerts, isEmpty);
      // Bestätigt = nicht mehr offen, auch nach einem Neustart.
      expect(cooking.timerFor(1)!.isFinished, isTrue);
    },
  );

  appTest(
    'Minimieren führt zur App mit „Kochen fortsetzen“; Tippen öffnet den Kochmodus wieder',
    (tester) async {
      final env = await envWith(runningSession());
      await pumpApp(tester, env);
      await settle(tester, times: 12);
      expect(byKeyName('cooking-pages'), findsOneWidget);

      await tapKey(tester, 'cooking-minimize');
      await settle(tester, times: 6);
      expect(byKeyName('cooking-pages'), findsNothing);
      expect(byKeyName('resume-cooking'), findsOneWidget);
      expect(find.text('Kochen fortsetzen'), findsOneWidget);
      expect(
        find.descendant(
          of: byKeyName('resume-cooking'),
          matching: find.text('Pasta mit Tomatensoße · Schritt 2 von 3'),
        ),
        findsOneWidget,
      );
      // Der Kochvorgang läuft weiter (nicht abgebrochen).
      final cooking = cookingOf(tester);
      expect(cooking.isActive, isTrue);
      expect(cooking.timerFor(1)!.isRunning, isTrue);
      expect(await env.store.cooking.load(), isNotNull);

      await tapKey(tester, 'resume-cooking');
      expect(byKeyName('cooking-pages'), findsOneWidget);
      expect(find.text('Schritt 2 von 3'), findsOneWidget);
      expect(byKeyName('resume-cooking'), findsNothing);
    },
  );

  appTest(
    'Fortsetzen-Leiste: Zeit vergeht im Hintergrund, beim Öffnen steht der Alarm bereit',
    (tester) async {
      final env = await envWith(runningSession(remainingMs: 60000));
      await pumpApp(tester, env);
      await settle(tester, times: 12);
      await tapKey(tester, 'cooking-minimize');
      await settle(tester, times: 6);
      expect(byKeyName('resume-cooking'), findsOneWidget);

      env.clock.advance(const Duration(minutes: 2));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      // Die Leiste meldet den abgelaufenen Timer (Icon wechselt, Kochmodus ist zu).
      expect(cookingOf(tester).pendingAlerts, hasLength(1));
      Finder barIcon(IconData icon) => find.descendant(
        of: byKeyName('resume-cooking'),
        matching: find.byIcon(icon),
      );
      expect(barIcon(Icons.alarm_on), findsOneWidget);

      await tapKey(tester, 'resume-cooking');
      expect(byKeyName('alert-overlay'), findsOneWidget);
      await tapKey(tester, 'alert-ack');
      expect(byKeyName('alert-overlay'), findsNothing);
      await tapKey(tester, 'cooking-minimize');
      await settle(tester, times: 6);
      expect(barIcon(Icons.alarm_on), findsNothing);
      expect(barIcon(Icons.restaurant), findsOneWidget);
    },
  );

  appTest(
    'App-Lifecycle: paused → resumed rechnet abgelaufene Timer nach und löst den Alarm aus',
    (tester) async {
      final env = await envWith(runningSession(remainingMs: 300000));
      await pumpApp(tester, env);
      await settle(tester, times: 12);
      expect(find.text('05:00'), findsOneWidget);
      expect(byKeyName('alert-overlay'), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      env.clock.advance(const Duration(minutes: 8)); // App war im Hintergrund
      await tester.pump(const Duration(milliseconds: 200));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester, times: 4);

      expect(byKeyName('alert-overlay'), findsOneWidget);
      expect(find.text('Timer abgelaufen!'), findsOneWidget);
      expect(cookingOf(tester).pendingAlerts, hasLength(1));

      // Der Alarm wird nur einmal ausgelöst: weiteres Resume ändert nichts.
      for (final state in <AppLifecycleState>[
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester, times: 2);
      expect(cookingOf(tester).pendingAlerts, hasLength(1));
      await tapKey(tester, 'alert-ack');
      expect(byKeyName('alert-overlay'), findsNothing);
    },
  );

  appTest(
    'pausierter Kochvorgang: nach dem Neustart ist die Pause sichtbar, Fortsetzen hebt sie auf',
    (tester) async {
      final env = await envWith(
        runningSession(
          remainingMs: 80000,
          status: TimerStatus.paused,
        ).copyWith(paused: true, pausedBySession: <int>{1}),
      );
      await pumpApp(tester, env);
      await settle(tester, times: 12);

      expect(byKeyName('pause-overlay'), findsOneWidget);
      expect(find.text('Kochvorgang pausiert'), findsOneWidget);
      await tapKey(tester, 'pause-resume');
      expect(byKeyName('pause-overlay'), findsNothing);
      expect(cookingOf(tester).isPaused, isFalse);
    },
  );

  appTest(
    'Kochvorgang beenden über das Menü: Leiste verschwindet, nichts wird neu geöffnet',
    (tester) async {
      final env = await envWith(runningSession());
      await pumpApp(tester, env);
      await settle(tester, times: 12);
      await openMenu(tester, 'Kochvorgang beenden');
      await tester.tap(find.widgetWithText(FilledButton, 'Beenden'));
      await settle(tester, times: 12);

      expect(byKeyName('cooking-pages'), findsNothing);
      expect(byKeyName('resume-cooking'), findsNothing);
      expect(await env.store.cooking.load(), isNull);
    },
  );

  appTest(
    'Sitzung eines gelöschten Rezepts wird beim Start verworfen, es öffnet sich nichts',
    (tester) async {
      final env = await envWith(runningSession(recipeId: 'gibt-es-nicht'));
      await pumpApp(tester, env);
      await settle(tester, times: 12);
      expect(byKeyName('cooking-pages'), findsNothing);
      expect(byKeyName('resume-cooking'), findsNothing);
      expect(cookingOf(tester).isActive, isFalse);
      expect(await env.store.cooking.load(), isNull);
    },
  );
}
