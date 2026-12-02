import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/voice_input.dart';

import 'cooking_test_support.dart';

Future<CookingHarness> _listening(WidgetTester tester) async {
  final h = await pumpCooking(tester);
  await tapKey(tester, 'cooking-voice');
  return h;
}

Future<void> _say(WidgetTester tester, CookingHarness h, String text) async {
  h.env.voice.say(text);
  await settle(tester);
}

void main() {
  cookingTest('Mikrofon einschalten: hört auf Deutsch und merkt es sich', (
    tester,
  ) async {
    final h = await _listening(tester);
    expect(h.env.voice.started, <String>['de-DE']);
    expect(h.settings.voiceControl, isTrue);
    expect(byKeyName('cooking-voice-banner'), findsOneWidget);
    await tapKey(tester, 'cooking-voice');
    expect(h.env.voice.listening, isFalse);
    expect(h.settings.voiceControl, isFalse);
    expect(byKeyName('cooking-voice-banner'), findsNothing);
  });

  cookingTest('„weiter“, „zurück“ und die Timer des Schritts', (tester) async {
    final h = await _listening(tester);
    await _say(tester, h, 'weiter');
    expect(h.cooking.stepIndex, 1);
    expect(find.text('Verstanden: Weiter'), findsOneWidget);
    await _say(tester, h, 'Timer starten');
    expect(h.cooking.timerFor(1)!.isRunning, isTrue);
    await _say(tester, h, 'Pause');
    expect(h.cooking.timerFor(1)!.isPaused, isTrue);
    await _say(tester, h, 'fortsetzen');
    expect(h.cooking.timerFor(1)!.isRunning, isTrue);
    final before = h.cooking.timerFor(1)!.remainingAt(h.env.clock.nowMs);
    await _say(tester, h, 'noch eine Minute');
    expect(
      h.cooking.timerFor(1)!.remainingAt(h.env.clock.nowMs),
      before + 60000,
    );
    await _say(tester, h, 'zurück');
    expect(h.cooking.stepIndex, 0);
    // Am ersten Schritt bewirkt „zurück“ nichts.
    await _say(tester, h, 'zurück');
    expect(h.cooking.stepIndex, 0);
  });

  cookingTest('klingelt es, macht „weiter“ erst den Alarm aus', (tester) async {
    final h = await _listening(tester);
    await _say(tester, h, 'weiter');
    await _say(tester, h, 'Timer starten');
    await elapse(tester, h, const Duration(seconds: 121));
    expect(h.cooking.pendingAlerts, isNotEmpty);
    await _say(tester, h, 'weiter');
    expect(h.cooking.pendingAlerts, isEmpty);
    expect(h.cooking.stepIndex, 1);
  });

  cookingTest('der letzte Schritt wird per Zuruf nie beendet', (tester) async {
    final h = await _listening(tester);
    for (var i = 0; i < 7; i++) {
      await _say(tester, h, 'weiter');
    }
    expect(h.cooking.stepIndex, 4);
    expect(h.cooking.isActive, isTrue);
  });

  cookingTest('ohne Erlaubnis oder Erkennung: erklärt und aus', (tester) async {
    final h = await pumpCooking(tester);
    h.env.voice.permission = false;
    await tapKey(tester, 'cooking-voice');
    expect(find.textContaining('Ohne Mikrofon'), findsOneWidget);
    expect(h.env.voice.started, isEmpty);
    expect(h.settings.voiceControl, isFalse);
  });

  cookingTest('gibt die Erkennung auf, wird das gemeldet', (tester) async {
    final h = await _listening(tester);
    h.env.voice.giveUp(VoiceProblem.language);
    await settle(tester);
    expect(find.textContaining('Das Sprachpaket fehlt'), findsOneWidget);
    expect(byKeyName('cooking-voice-banner'), findsNothing);
    expect(h.settings.voiceControl, isFalse);
  });

  cookingTest('im Hintergrund bleibt das Mikrofon aus', (tester) async {
    final h = await _listening(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await settle(tester);
    expect(h.env.voice.listening, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(h.env.voice.listening, isTrue);
  });

  cookingTest('Kochmodus schließen schaltet das Mikrofon aus', (tester) async {
    final h = await _listening(tester);
    await tapKey(tester, 'cooking-minimize');
    expect(h.env.voice.listening, isFalse);
    // Beim nächsten Öffnen hört er wieder zu.
    await tapKey(tester, 'launch-open');
    expect(h.env.voice.listening, isTrue);
  });
}
