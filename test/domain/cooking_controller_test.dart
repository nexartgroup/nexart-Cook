import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/clock.dart';
import 'package:nexart_cook/data/images/image_store.dart';
import 'package:nexart_cook/data/memory/in_memory_store.dart';
import 'package:nexart_cook/domain/cooking/cooking_session.dart';
import 'package:nexart_cook/domain/cooking/step_timer.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/state/cooking_controller.dart';
import 'package:nexart_cook/state/recipe_controller.dart';

import '../support/builders.dart';

/// Controller-Tests des Kochmodus (ohne Oberfläche): Persistenz, Wiederaufnahme,
/// Timer-Alarm genau einmal, Rezeptlöschung und der Sekundentakt.
void main() {
  late InMemoryStore store;
  late FakeClock clock;
  late RecipeController recipes;
  late CookingController cooking;

  final soup = recipe(
    id: 'soup',
    name: 'Suppe',
    yieldQuantity: const Quantity(2, 'portion'),
    ingredients: <Ingredient>[ing('i1', 'Wasser', 500, 'ml')],
    steps: <RecipeStep>[
      step(
        'a',
        'Wasser aufsetzen',
        uses: <StepIngredientUse>[use('i1', 500, 'ml')],
      ),
      step('b', 'Köcheln', timer: 120),
      step('c', 'Ziehen lassen', timer: 600),
      step('d', 'Servieren'),
    ],
  );

  Future<CookingController> build({
    List<Recipe>? seed,
    CookingSession? session,
    Duration tick = const Duration(seconds: 1),
  }) async {
    store = InMemoryStore();
    clock = FakeClock(DateTime(2026, 10, 7, 10));
    for (final r in seed ?? <Recipe>[soup]) {
      await store.recipes.save(r);
    }
    if (session != null) await store.cooking.save(session);
    recipes = RecipeController(
      repository: store.recipes,
      images: MemoryImageStore(),
      clock: clock,
    );
    await recipes.load();
    cooking = CookingController(
      repository: store.cooking,
      recipes: recipes,
      clock: clock,
      tickInterval: tick,
    );
    addTearDown(() {
      cooking.dispose();
      recipes.dispose();
    });
    return cooking;
  }

  /// Lässt asynchrone, nicht abgewartete Folgearbeiten (Speichern) auslaufen.
  Future<void> settle() => pumpEventQueue();

  group('Persistenz', () {
    test('jede Änderung wird sofort gespeichert', () async {
      await build();
      await cooking.start(soup, servings: 4);
      var stored = await store.cooking.load();
      expect(stored, isNotNull);
      expect(stored!.recipeId, 'soup');
      expect(stored.servings, 4);
      expect(stored.stepIndex, 0);

      await cooking.nextStep();
      stored = await store.cooking.load();
      expect(stored!.stepIndex, 1);

      await cooking.startTimer(1);
      stored = await store.cooking.load();
      expect(stored!.timers[1]!.isRunning, isTrue);
      expect(stored.timers[1]!.endsAtMs, clock.nowMs + 120000);

      await cooking.setServings(6);
      stored = await store.cooking.load();
      expect(stored!.servings, 6);

      await cooking.pauseSession();
      stored = await store.cooking.load();
      expect(stored!.paused, isTrue);
      expect(stored.timers[1]!.isPaused, isTrue);

      await cooking.resumeSession();
      stored = await store.cooking.load();
      expect(stored!.paused, isFalse);
      expect(stored.timers[1]!.isRunning, isTrue);

      await cooking.goToStep(3);
      stored = await store.cooking.load();
      expect(stored!.stepIndex, 3);
    });

    test(
      'Standardmenge ist die Rezeptmenge; ungültige Mengen werden ignoriert',
      () async {
        await build();
        await cooking.start(soup);
        expect(cooking.session!.servings, 2);
        await cooking.setServings(0);
        await cooking.setServings(double.nan);
        await cooking.setServings(-3);
        expect(cooking.session!.servings, 2);
        await cooking.start(soup, servings: -1);
        expect(cooking.session!.servings, 2);
      },
    );

    test('ein Rezept ohne Schritte startet keinen Kochvorgang', () async {
      final empty = recipe(id: 'empty', name: 'Leer');
      await build(seed: <Recipe>[empty]);
      await cooking.start(empty);
      expect(cooking.isActive, isFalse);
      expect(await store.cooking.load(), isNull);
    });

    test('Schrittwechsel bleibt innerhalb der Schritte', () async {
      await build();
      await cooking.start(soup);
      await cooking.previousStep();
      expect(cooking.stepIndex, 0);
      expect(cooking.isFirstStep, isTrue);
      await cooking.goToStep(99);
      expect(cooking.stepIndex, 3);
      expect(cooking.isLastStep, isTrue);
      await cooking.nextStep();
      expect(cooking.stepIndex, 3);
    });

    test('Skalierung rechnet Zutaten um, Timer bleiben unverändert', () async {
      await build();
      await cooking.start(soup, servings: 6);
      final scaled = cooking.scaledRecipe!;
      expect(scaled.ingredients.single.amount, 1500);
      expect(scaled.steps[0].uses.single.amount, 1500);
      expect(scaled.steps[1].timerSeconds, 120);
      expect(cooking.recipe!.ingredients.single.amount, 500);
    });
  });

  group('Wiederaufnahme (restore)', () {
    test('stellt Schritt, Menge und laufenden Timer wieder her', () async {
      final now = DateTime(2026, 10, 7, 10).millisecondsSinceEpoch;
      final stored = CookingSession(
        id: 's1',
        recipeId: 'soup',
        servings: 4,
        stepIndex: 2,
        startedAtMs: now - 60000,
        updatedAtMs: now - 1000,
        timers: <int, StepTimer>{
          2: StepTimer(
            stepIndex: 2,
            durationMs: 600000,
            status: TimerStatus.running,
            endsAtMs: now + 90000,
          ),
        },
      );
      await build(session: stored);
      await cooking.restore();
      expect(cooking.isActive, isTrue);
      expect(cooking.stepIndex, 2);
      expect(cooking.session!.servings, 4);
      expect(cooking.timerFor(2)!.remainingAt(cooking.nowMs), 90000);
      expect(cooking.pendingAlerts, isEmpty);
    });

    test('verwirft Sitzungen zu gelöschten Rezepten', () async {
      final stored = CookingSession(
        id: 's1',
        recipeId: 'gibt-es-nicht',
        servings: 2,
        stepIndex: 0,
        startedAtMs: 0,
        updatedAtMs: 0,
      );
      await build(session: stored);
      await cooking.restore();
      expect(cooking.isActive, isFalse);
      expect(cooking.session, isNull);
      expect(await store.cooking.load(), isNull);
    });

    test('verwirft Sitzungen zu Rezepten ohne Schritte', () async {
      final empty = recipe(id: 'empty', name: 'Leer');
      final stored = CookingSession(
        id: 's1',
        recipeId: 'empty',
        servings: 2,
        stepIndex: 0,
        startedAtMs: 0,
        updatedAtMs: 0,
      );
      await build(seed: <Recipe>[empty], session: stored);
      await cooking.restore();
      expect(cooking.isActive, isFalse);
      expect(await store.cooking.load(), isNull);
    });

    test(
      'korrigiert Schritt und Timer, wenn das Rezept kürzer wurde',
      () async {
        final stored = CookingSession(
          id: 's1',
          recipeId: 'soup',
          servings: 2,
          stepIndex: 9,
          startedAtMs: 0,
          updatedAtMs: 0,
          timers: const <int, StepTimer>{
            9: StepTimer(
              stepIndex: 9,
              durationMs: 1000,
              status: TimerStatus.paused,
              remainingMs: 500,
            ),
          },
        );
        await build(session: stored);
        await cooking.restore();
        expect(cooking.stepIndex, 3);
        expect(cooking.session!.timers, isEmpty);
      },
    );

    test(
      'erkennt zwischenzeitlich abgelaufene Timer und meldet sie genau einmal',
      () async {
        final now = DateTime(2026, 10, 7, 10).millisecondsSinceEpoch;
        final stored = CookingSession(
          id: 's1',
          recipeId: 'soup',
          servings: 2,
          stepIndex: 1,
          startedAtMs: now - 900000,
          updatedAtMs: now - 800000,
          timers: <int, StepTimer>{
            1: StepTimer(
              stepIndex: 1,
              durationMs: 120000,
              status: TimerStatus.running,
              endsAtMs: now - 5000,
            ),
          },
        );
        await build(session: stored);
        final events = <int>[];
        final sub = cooking.timerFinished.listen(events.add);
        addTearDown(sub.cancel);
        await cooking.restore();
        await settle();
        expect(events, <int>[1]);
        expect(cooking.pendingAlerts.map((t) => t.stepIndex), <int>[1]);
        // erneutes Prüfen (z. B. App-Wiederaufnahme) meldet nichts mehr
        await cooking.onAppResumed();
        await cooking.onAppResumed();
        await settle();
        expect(events, <int>[1]);
        // und der unbestätigte Alarm bleibt gespeichert
        final persisted = await store.cooking.load();
        expect(persisted!.timers[1]!.needsAcknowledgement, isTrue);
      },
    );
  });

  group('Timer-Alarm', () {
    test('timerFinished meldet jeden Timer genau einmal', () async {
      await build();
      await cooking.start(soup);
      await cooking.startTimer(1);
      await cooking.startTimer(2);
      final events = <int>[];
      final sub = cooking.timerFinished.listen(events.add);
      addTearDown(sub.cancel);

      clock.advance(const Duration(seconds: 119));
      await cooking.onAppResumed();
      await settle();
      expect(events, isEmpty);

      clock.advance(const Duration(seconds: 2));
      await cooking.onAppResumed();
      await settle();
      expect(events, <int>[1]);

      clock.advance(const Duration(minutes: 20));
      await cooking.onAppResumed();
      await cooking.onAppResumed();
      await settle();
      expect(events, <int>[1, 2]);
      expect(cooking.pendingAlerts.map((t) => t.stepIndex), <int>[1, 2]);
    });

    test(
      'Bestätigen entfernt den Alarm, der Timer bleibt abgelaufen',
      () async {
        await build();
        await cooking.start(soup);
        await cooking.startTimer(1);
        clock.advance(const Duration(minutes: 3));
        await cooking.onAppResumed();
        expect(cooking.pendingAlerts, hasLength(1));
        expect(cooking.activeTimers, hasLength(1));

        await cooking.acknowledgeTimer(1);
        expect(cooking.pendingAlerts, isEmpty);
        expect(cooking.activeTimers, isEmpty);
        expect(cooking.timerFor(1)!.isFinished, isTrue);
        final persisted = await store.cooking.load();
        expect(persisted!.timers[1]!.alertAcknowledged, isTrue);
      },
    );

    test(
      '+1 Min. startet einen abgelaufenen Timer mit einer Minute neu und meldet erneut',
      () async {
        await build();
        await cooking.start(soup);
        await cooking.startTimer(1);
        final events = <int>[];
        final sub = cooking.timerFinished.listen(events.add);
        addTearDown(sub.cancel);
        clock.advance(const Duration(minutes: 3));
        await cooking.onAppResumed();
        await settle();
        expect(events, <int>[1]);

        await cooking.extendTimer(1, const Duration(minutes: 1));
        final timer = cooking.timerFor(1)!;
        expect(timer.isRunning, isTrue);
        expect(timer.remainingAt(cooking.nowMs), 60000);
        expect(cooking.pendingAlerts, isEmpty);

        clock.advance(const Duration(seconds: 61));
        await cooking.onAppResumed();
        await settle();
        expect(events, <int>[1, 1]);
        expect(cooking.pendingAlerts, hasLength(1));
      },
    );

    test('Verlängern eines laufenden Timers addiert die Zeit', () async {
      await build();
      await cooking.start(soup);
      await cooking.startTimer(1);
      clock.advance(const Duration(seconds: 20));
      await cooking.extendTimer(1, const Duration(minutes: 1));
      expect(cooking.timerFor(1)!.remainingAt(cooking.nowMs), 160000);
    });

    test(
      'Pausieren und Fortsetzen erhält die Restzeit; Pause verhindert Ablauf',
      () async {
        await build();
        await cooking.start(soup);
        await cooking.startTimer(2);
        clock.advance(const Duration(minutes: 4));
        await cooking.pauseSession();
        expect(cooking.isPaused, isTrue);
        expect(cooking.timerFor(2)!.remainingAt(cooking.nowMs), 360000);

        clock.advance(const Duration(hours: 2));
        await cooking.onAppResumed();
        expect(cooking.pendingAlerts, isEmpty);
        expect(cooking.timerFor(2)!.remainingAt(cooking.nowMs), 360000);

        await cooking.resumeSession();
        expect(cooking.timerFor(2)!.isRunning, isTrue);
        expect(cooking.timerFor(2)!.remainingAt(cooking.nowMs), 360000);
      },
    );

    test(
      'mehrere Timer laufen unabhängig; Schrittwechsel ändert sie nicht',
      () async {
        await build();
        await cooking.start(soup);
        await cooking.goToStep(1);
        await cooking.startTimer(1);
        clock.advance(const Duration(seconds: 30));
        await cooking.goToStep(2);
        await cooking.startTimer(2);
        clock.advance(const Duration(seconds: 30));
        await cooking.goToStep(3);
        await cooking.goToStep(1);
        expect(cooking.timerFor(1)!.remainingAt(cooking.nowMs), 60000);
        expect(cooking.timerFor(2)!.remainingAt(cooking.nowMs), 570000);
        expect(cooking.activeTimers.map((t) => t.stepIndex), <int>[1, 2]);
      },
    );
  });

  group('Rezeptänderungen und Abschluss', () {
    test(
      'Löschen des Rezepts bricht die Sitzung ab und räumt den Speicher auf',
      () async {
        await build();
        await cooking.start(soup);
        await cooking.startTimer(1);
        expect(cooking.isActive, isTrue);

        await recipes.delete('soup');
        await settle();
        expect(cooking.isActive, isFalse);
        expect(cooking.session, isNull);
        expect(await store.cooking.load(), isNull);
      },
    );

    test('finish beendet die Sitzung und setzt lastCookedAt', () async {
      await build();
      await cooking.start(soup);
      expect(recipes.byId('soup')!.lastCookedAt, isNull);
      final id = await cooking.finish();
      expect(id, 'soup');
      expect(cooking.isActive, isFalse);
      expect(await store.cooking.load(), isNull);
      expect(recipes.byId('soup')!.lastCookedAt, clock.now());
    });

    test(
      'cancel verwirft alles, ohne das Rezept als gekocht zu markieren',
      () async {
        await build();
        await cooking.start(soup);
        await cooking.startTimer(1);
        await cooking.cancel();
        expect(cooking.isActive, isFalse);
        expect(await store.cooking.load(), isNull);
        expect(recipes.byId('soup')!.lastCookedAt, isNull);
      },
    );

    test('ein neuer Start ersetzt die laufende Sitzung samt Timern', () async {
      final other = recipe(
        id: 'other',
        name: 'Anderes',
        steps: <RecipeStep>[step('x', 'Los', timer: 30)],
      );
      await build(seed: <Recipe>[soup, other]);
      await cooking.start(soup);
      await cooking.startTimer(1);
      await cooking.start(other);
      expect(cooking.session!.recipeId, 'other');
      expect(cooking.session!.timers, isEmpty);
      expect((await store.cooking.load())!.recipeId, 'other');
    });
  });

  group('Speicherfehler', () {
    test(
      'die Anzeige bleibt aktuell, der Fehler wird weitergereicht',
      () async {
        await build();
        await cooking.start(soup);
        var notified = 0;
        cooking.addListener(() => notified++);
        store.failWith = StateError('Speicher voll');

        await expectLater(cooking.nextStep(), throwsStateError);
        expect(cooking.stepIndex, 1);
        expect(notified, greaterThan(0));
        store.failWith = null;
        await cooking.nextStep();
        expect(cooking.stepIndex, 2);
        expect((await store.cooking.load())!.stepIndex, 2);
      },
    );

    testWidgets('ein abgelaufener Timer wird trotz Speicherfehler gemeldet', (
      tester,
    ) async {
      await build();
      await cooking.start(soup);
      await cooking.startTimer(1);
      final events = <int>[];
      final sub = cooking.timerFinished.listen(events.add);
      addTearDown(sub.cancel);

      store.failWith = StateError('Speicher voll');
      clock.advance(const Duration(seconds: 125));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(events, <int>[1]);
      expect(cooking.pendingAlerts, hasLength(1));
      store.failWith = null;
      await cooking.cancel();
    });

    test(
      'Fertig wiederholt sich, wenn das Rezept nicht gespeichert werden konnte',
      () async {
        await build();
        await cooking.start(soup);
        store.failWith = StateError('Speicher voll');
        await expectLater(cooking.finish(), throwsStateError);
        expect(cooking.isActive, isTrue);

        store.failWith = null;
        expect(await cooking.finish(), 'soup');
        expect(cooking.isActive, isFalse);
        expect(recipes.byId('soup')!.lastCookedAt, isNotNull);
      },
    );
  });

  group('Sekundentakt', () {
    testWidgets('läuft nur bei sichtbarer Ansicht oder laufenden Timern', (
      tester,
    ) async {
      await build();
      await cooking.start(soup);
      var count = 0;
      cooking.ticks.addListener(() => count++);

      // Sitzung ohne Ansicht und ohne laufenden Timer: kein Takt.
      clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 3));
      expect(count, 0);

      // Sichtbare Ansicht: Takt läuft.
      cooking.attachView();
      clock.advance(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(count, greaterThan(0));

      // Ansicht weg: Takt stoppt wieder.
      cooking.detachView();
      count = 0;
      clock.advance(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 3));
      expect(count, 0);

      // Laufender Timer: Takt auch ohne Ansicht.
      await cooking.goToStep(1);
      await cooking.startTimer(1);
      count = 0;
      clock.advance(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(count, greaterThan(0));

      // Nach Ablauf und ohne Ansicht ist der Takt wieder aus.
      clock.advance(const Duration(minutes: 3));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(cooking.timerFor(1)!.isFinished, isTrue);
      count = 0;
      clock.advance(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 3));
      expect(count, 0);
    });

    testWidgets('der Takt meldet abgelaufene Timer genau einmal', (
      tester,
    ) async {
      await build();
      await cooking.start(soup);
      await cooking.startTimer(1);
      await cooking.startTimer(2);
      final events = <int>[];
      final sub = cooking.timerFinished.listen(events.add);
      addTearDown(sub.cancel);

      clock.advance(const Duration(seconds: 121));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(events, <int>[1]);

      clock.advance(const Duration(minutes: 10));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(events, <int>[1, 2]);
      await cooking.cancel();
    });

    test('attachView und detachView benachrichtigen keine Zuhörer', () async {
      await build();
      await cooking.start(soup);
      var notified = 0;
      cooking.addListener(() => notified++);
      cooking.attachView();
      cooking.detachView();
      expect(notified, 0);
    });
  });
}
