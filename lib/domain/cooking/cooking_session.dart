import '../../core/json_utils.dart';
import '../models/recipe.dart';
import 'step_timer.dart';

/// Persistenter Kochvorgang (Rezept, Schritt, Timer, Pause, Fortschritt).
class CookingSession {
  const CookingSession({
    required this.id,
    required this.recipeId,
    required this.servings,
    required this.stepIndex,
    required this.startedAtMs,
    required this.updatedAtMs,
    this.paused = false,
    this.timers = const <int, StepTimer>{},
    this.pausedBySession = const <int>{},
  });

  final String id;
  final String recipeId;

  /// Zielmenge der Portionsskalierung (in Einheiten der Rezeptmenge).
  final double servings;
  final int stepIndex;
  final int startedAtMs;
  final int updatedAtMs;

  /// Der Kochvorgang ist pausiert (alle laufenden Timer stehen).
  final bool paused;

  /// Nur Timer, die bereits berührt wurden; alle anderen sind implizit idle.
  final Map<int, StepTimer> timers;

  /// Timer, die durch die Sitzungspause angehalten wurden und beim
  /// Fortsetzen wieder starten.
  final Set<int> pausedBySession;

  CookingSession copyWith({
    double? servings,
    int? stepIndex,
    int? updatedAtMs,
    bool? paused,
    Map<int, StepTimer>? timers,
    Set<int>? pausedBySession,
  }) => CookingSession(
    id: id,
    recipeId: recipeId,
    servings: servings ?? this.servings,
    stepIndex: stepIndex ?? this.stepIndex,
    startedAtMs: startedAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    paused: paused ?? this.paused,
    timers: timers ?? this.timers,
    pausedBySession: pausedBySession ?? this.pausedBySession,
  );

  /// Timer eines Schritts oder `null`, wenn der Schritt keinen Timer hat.
  StepTimer? timerFor(Recipe recipe, int index) {
    if (index < 0 || index >= recipe.steps.length) return null;
    final existing = timers[index];
    if (existing != null) return existing;
    final duration = recipe.steps[index].timer;
    if (duration == null || duration.inMilliseconds <= 0) return null;
    return StepTimer.idle(index, duration);
  }

  /// Alle Timer des Rezepts (auch noch nicht gestartete).
  List<StepTimer> allTimers(Recipe recipe) => <StepTimer>[
    for (var i = 0; i < recipe.steps.length; i++)
      if (timerFor(recipe, i) != null) timerFor(recipe, i)!,
  ];

  List<StepTimer> activeTimers() =>
      timers.values
          .where((t) => t.isRunning || t.isPaused || t.needsAcknowledgement)
          .toList()
        ..sort((a, b) => a.stepIndex.compareTo(b.stepIndex));

  bool get hasRunningTimers => timers.values.any((t) => t.isRunning);

  /// Fortschritt 0..1 anhand des aktuellen Schritts.
  double progress(int stepCount) =>
      stepCount <= 0 ? 0 : ((stepIndex + 1) / stepCount).clamp(0.0, 1.0);

  // ---- Zustandsänderungen (liefern neue Sitzungen) ----

  CookingSession goToStep(Recipe recipe, int index, int nowMs) {
    if (recipe.steps.isEmpty) return this;
    final clamped = index.clamp(0, recipe.steps.length - 1);
    return copyWith(stepIndex: clamped, updatedAtMs: nowMs);
  }

  CookingSession _withTimer(StepTimer timer, int nowMs) => copyWith(
    timers: <int, StepTimer>{...timers, timer.stepIndex: timer},
    updatedAtMs: nowMs,
  );

  CookingSession startTimer(Recipe recipe, int index, int nowMs) {
    final timer = timerFor(recipe, index);
    if (timer == null) return this;
    if (timer.isRunning) return this;
    final base = timer.isPaused
        ? timer.resume(nowMs)
        : timer.reset().start(nowMs);
    return _withTimer(base, nowMs);
  }

  CookingSession pauseTimer(Recipe recipe, int index, int nowMs) {
    final timer = timerFor(recipe, index);
    if (timer == null || !timer.isRunning) return this;
    return _withTimer(timer.pause(nowMs), nowMs);
  }

  CookingSession resumeTimer(Recipe recipe, int index, int nowMs) {
    final timer = timerFor(recipe, index);
    if (timer == null || !timer.isPaused) return this;
    return _withTimer(timer.resume(nowMs), nowMs);
  }

  CookingSession resetTimer(Recipe recipe, int index, int nowMs) {
    final timer = timerFor(recipe, index);
    if (timer == null) return this;
    return _withTimer(timer.reset(), nowMs);
  }

  CookingSession extendTimer(
    Recipe recipe,
    int index,
    int nowMs,
    Duration extra,
  ) {
    final timer = timerFor(recipe, index);
    if (timer == null) return this;
    return _withTimer(timer.extend(nowMs, extra), nowMs);
  }

  CookingSession acknowledgeTimer(int index, int nowMs) {
    final timer = timers[index];
    if (timer == null || !timer.isFinished) return this;
    return _withTimer(timer.acknowledge(), nowMs);
  }

  /// Markiert abgelaufene Timer als beendet. Liefert die neu abgelaufenen
  /// Timer-Schritte zurück, damit die Oberfläche genau einmal alarmiert.
  ({CookingSession session, List<int> newlyFinished}) expireDueTimers(
    int nowMs,
  ) {
    final updated = <int, StepTimer>{...timers};
    final finished = <int>[];
    for (final entry in timers.entries) {
      if (entry.value.isDueAt(nowMs)) {
        updated[entry.key] = entry.value.finish();
        finished.add(entry.key);
      }
    }
    if (finished.isEmpty) return (session: this, newlyFinished: const <int>[]);
    finished.sort();
    return (
      session: copyWith(timers: updated, updatedAtMs: nowMs),
      newlyFinished: finished,
    );
  }

  /// Hält den Kochvorgang an: laufende Timer pausieren.
  CookingSession pauseSession(int nowMs) {
    if (paused) return this;
    final updated = <int, StepTimer>{...timers};
    final held = <int>{};
    for (final entry in timers.entries) {
      if (entry.value.isRunning) {
        updated[entry.key] = entry.value.pause(nowMs);
        held.add(entry.key);
      }
    }
    return copyWith(
      paused: true,
      timers: updated,
      pausedBySession: held,
      updatedAtMs: nowMs,
    );
  }

  CookingSession resumeSession(int nowMs) {
    if (!paused) return this;
    final updated = <int, StepTimer>{...timers};
    for (final index in pausedBySession) {
      final timer = updated[index];
      if (timer != null && timer.isPaused) updated[index] = timer.resume(nowMs);
    }
    return copyWith(
      paused: false,
      timers: updated,
      pausedBySession: const <int>{},
      updatedAtMs: nowMs,
    );
  }

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'recipe': recipeId,
    'servings': servings,
    'step': stepIndex,
    'startedAtMs': startedAtMs,
    'updatedAtMs': updatedAtMs,
    'paused': paused,
    'timers': timers.values.map((t) => t.toJson()).toList(),
    'pausedBySession': pausedBySession.toList()..sort(),
  };

  factory CookingSession.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    final rawTimers = map['timers'] == null
        ? const <Object?>[]
        : asList(map['timers'], '$path.timers');
    final timers = <int, StepTimer>{};
    for (var i = 0; i < rawTimers.length; i++) {
      final timer = StepTimer.fromJson(rawTimers[i], '$path.timers[$i]');
      timers[timer.stepIndex] = timer;
    }
    final held = map['pausedBySession'];
    return CookingSession(
      id: readString(map, 'id', path),
      recipeId: readString(map, 'recipe', path),
      servings: readDouble(map, 'servings', path),
      stepIndex: readInt(map, 'step', path),
      startedAtMs: readInt(map, 'startedAtMs', path),
      updatedAtMs: readInt(map, 'updatedAtMs', path),
      paused: readBool(map, 'paused', path, fallback: false),
      timers: timers,
      pausedBySession: held is List
          ? held.whereType<num>().map((n) => n.toInt()).toSet()
          : const <int>{},
    );
  }
}
