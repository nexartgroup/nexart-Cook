import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../core/ids.dart';
import '../data/repositories/repositories.dart';
import '../domain/cooking/cooking_session.dart';
import '../domain/cooking/step_timer.dart';
import '../domain/models/recipe.dart';
import '../domain/recipes/recipe_scaler.dart';
import 'recipe_controller.dart';

/// Steuert den Kochmodus: Schritt, Portionsskalierung, Timer und Pause. Der
/// Zustand liegt in einer persistenten [CookingSession]; Timer speichern nur
/// Endzeitpunkte und werden bei jedem Tick (und beim Wiederöffnen der App)
/// daraus rekonstruiert – sie hängen nicht an der Lebensdauer eines Widgets.
class CookingController extends ChangeNotifier {
  CookingController({
    required CookingSessionRepository repository,
    required RecipeController recipes,
    Clock clock = const SystemClock(),
    this.tickInterval = const Duration(seconds: 1),
    this.onCooked,
  }) : _repository = repository,
       _recipes = recipes,
       _clock = clock {
    _recipes.addListener(_onRecipesChanged);
  }

  final CookingSessionRepository _repository;
  final RecipeController _recipes;
  final Clock _clock;
  final Duration tickInterval;

  /// Wird beim Abschluss mit dem auf die gekochten Portionen umgerechneten
  /// Rezept aufgerufen (der Vorrat zieht dort die Zutaten ab). Fehler daraus
  /// verhindern den Abschluss nicht.
  final Future<void> Function(Recipe cooked)? onCooked;

  CookingSession? _session;
  Timer? _ticker;
  int _viewCount = 0;
  bool _disposed = false;
  Recipe? _scaledCache;
  double? _scaledFor;
  final StreamController<int> _finished = StreamController<int>.broadcast();

  /// Aktuelle Zeit in Millisekunden; ändert sich im Sekundentakt solange
  /// Timer laufen oder der Kochmodus sichtbar ist (für Countdown-Anzeigen).
  final ValueNotifier<int> ticks = ValueNotifier<int>(0);

  /// Meldet den Schritt-Index jedes Timers genau einmal, wenn er abläuft
  /// (auch beim Wiederöffnen der App für zwischenzeitlich abgelaufene Timer).
  Stream<int> get timerFinished => _finished.stream;

  CookingSession? get session => _session;
  bool get isActive => _session != null && recipe != null;
  int get nowMs => _clock.nowMs;

  /// Rezept der laufenden Sitzung (unskaliert).
  Recipe? get recipe {
    final s = _session;
    return s == null ? null : _recipes.byId(s.recipeId);
  }

  /// Rezept mit auf [CookingSession.servings] umgerechneten Mengen.
  Recipe? get scaledRecipe {
    final s = _session;
    final base = recipe;
    if (s == null || base == null) return null;
    if (_scaledCache != null &&
        _scaledFor == s.servings &&
        _scaledCache!.id == base.id) {
      return _scaledCache;
    }
    _scaledFor = s.servings;
    return _scaledCache = RecipeScaler.scale(base, s.servings);
  }

  int get stepCount => recipe?.steps.length ?? 0;
  int get stepIndex => _session?.stepIndex ?? 0;
  bool get isFirstStep => stepIndex <= 0;
  bool get isLastStep => stepIndex >= stepCount - 1;
  bool get isPaused => _session?.paused ?? false;
  double get progress => _session?.progress(stepCount) ?? 0;

  /// Timer, die laufen, pausiert sind oder auf Bestätigung warten.
  List<StepTimer> get activeTimers =>
      _session?.activeTimers() ?? const <StepTimer>[];

  /// Abgelaufene Timer, die der Benutzer noch nicht bestätigt hat.
  List<StepTimer> get pendingAlerts =>
      activeTimers.where((t) => t.needsAcknowledgement).toList(growable: false);

  StepTimer? timerFor(int stepIndex) {
    final s = _session;
    final r = recipe;
    if (s == null || r == null) return null;
    return s.timerFor(r, stepIndex);
  }

  // --- Lebenszyklus ------------------------------------------------------

  /// Lädt eine gespeicherte Sitzung (App-Start). Sitzungen zu gelöschten
  /// Rezepten werden verworfen; abgelaufene Timer werden erkannt.
  Future<void> restore() async {
    final stored = await _repository.load();
    if (stored == null) {
      _session = null;
      notifyListeners();
      return;
    }
    final r = _recipes.byId(stored.recipeId);
    if (r == null || r.steps.isEmpty) {
      await _repository.clear();
      _session = null;
      notifyListeners();
      return;
    }
    _session = _sanitize(stored, r);
    _afterChange();
    await _expire();
  }

  CookingSession _sanitize(CookingSession s, Recipe r) {
    final timers = <int, StepTimer>{
      for (final e in s.timers.entries)
        if (e.key >= 0 && e.key < r.steps.length) e.key: e.value,
    };
    return s.copyWith(
      stepIndex: s.stepIndex.clamp(0, r.steps.length - 1),
      timers: timers,
    );
  }

  /// Startet einen neuen Kochvorgang (ersetzt eine bestehende Sitzung).
  Future<void> start(Recipe recipe, {double? servings}) async {
    if (recipe.steps.isEmpty) return;
    final now = _clock.nowMs;
    final session = CookingSession(
      id: generateId(),
      recipeId: recipe.id,
      servings: servings != null && servings > 0
          ? servings
          : recipe.yieldAmount,
      stepIndex: 0,
      startedAtMs: now,
      updatedAtMs: now,
    );
    _scaledCache = null;
    await _commit(session);
  }

  /// Bricht den Kochvorgang ab; Fortschritt und Timer werden verworfen.
  Future<void> cancel() async {
    _session = null;
    _scaledCache = null;
    _afterChange();
    await _repository.clear();
  }

  /// Schließt den Kochvorgang ab und vermerkt das Rezept als gekocht.
  ///
  /// Zuerst wird das Rezept vermerkt, dann die Sitzung beendet: scheitert das
  /// Speichern, läuft der Kochvorgang weiter und „Fertig“ kann wiederholt werden.
  Future<String?> finish() async {
    final id = _session?.recipeId;
    final cooked = scaledRecipe;
    if (id != null) await _recipes.markCooked(id);
    final callback = onCooked;
    if (cooked != null && callback != null) {
      try {
        await callback(cooked);
      } on Object {
        // Der Vorrat ist Nebensache: gekocht ist gekocht.
      }
    }
    await cancel();
    return id;
  }

  // --- Navigation ----------------------------------------------------------

  Future<void> goToStep(int index) async {
    final s = _session;
    final r = recipe;
    if (s == null || r == null) return;
    await _commit(s.goToStep(r, index, _clock.nowMs));
  }

  Future<void> nextStep() => goToStep(stepIndex + 1);

  Future<void> previousStep() => goToStep(stepIndex - 1);

  /// Ändert die Zielmenge (Portionsskalierung). Timer bleiben unverändert.
  Future<void> setServings(double servings) async {
    final s = _session;
    if (s == null || servings <= 0 || !servings.isFinite) return;
    _scaledCache = null;
    await _commit(s.copyWith(servings: servings, updatedAtMs: _clock.nowMs));
  }

  // --- Timer -----------------------------------------------------------------

  Future<void> startTimer(int index) =>
      _mutate((s, r, now) => s.startTimer(r, index, now));

  Future<void> pauseTimer(int index) =>
      _mutate((s, r, now) => s.pauseTimer(r, index, now));

  Future<void> resumeTimer(int index) =>
      _mutate((s, r, now) => s.resumeTimer(r, index, now));

  Future<void> resetTimer(int index) =>
      _mutate((s, r, now) => s.resetTimer(r, index, now));

  /// Verlängert einen Timer. Ein bereits abgelaufener Timer läuft dafür mit
  /// der zusätzlichen Zeit neu an („+1 Min“ im Alarm) und meldet sich nach
  /// Ablauf erneut über [timerFinished].
  Future<void> extendTimer(int index, Duration extra) => _mutate((s, r, now) {
    final timer = s.timerFor(r, index);
    if (timer != null && timer.isFinished && extra > Duration.zero) {
      final restarted = StepTimer(
        stepIndex: index,
        durationMs: timer.durationMs + extra.inMilliseconds,
        status: TimerStatus.running,
        endsAtMs: now + extra.inMilliseconds,
      );
      return s.copyWith(
        timers: <int, StepTimer>{...s.timers, index: restarted},
        updatedAtMs: now,
      );
    }
    return s.extendTimer(r, index, now, extra);
  });

  Future<void> acknowledgeTimer(int index) =>
      _mutate((s, r, now) => s.acknowledgeTimer(index, now));

  /// Pausiert den gesamten Kochvorgang (alle laufenden Timer halten an).
  Future<void> pauseSession() => _mutate((s, r, now) => s.pauseSession(now));

  Future<void> resumeSession() => _mutate((s, r, now) => s.resumeSession(now));

  Future<void> _mutate(
    CookingSession Function(CookingSession session, Recipe recipe, int nowMs)
    change,
  ) async {
    final s = _session;
    final r = recipe;
    if (s == null || r == null) return;
    await _commit(change(s, r, _clock.nowMs));
  }

  // --- Anzeige/Ticker ------------------------------------------------------------

  /// Der Kochmodus wird angezeigt (startet den Sekundentakt). Benachrichtigt
  /// bewusst keine Zuhörer, damit der Aufruf aus `initState`/`dispose` eines
  /// Widgets sicher ist.
  void attachView() {
    _viewCount++;
    _syncTicker();
  }

  void detachView() {
    if (_viewCount > 0) _viewCount--;
    _syncTicker();
  }

  /// Die App kommt in den Vordergrund: Timer aus Zeitstempeln neu bewerten.
  Future<void> onAppResumed() => _expire();

  /// Übernimmt die neue Sitzung sofort in die Anzeige und speichert sie dann.
  /// Scheitert das Speichern, bleibt die Anzeige trotzdem aktuell (Kochen
  /// geht weiter) und der Fehler wird an den Aufrufer weitergereicht.
  Future<void> _commit(CookingSession session) async {
    _session = session;
    _afterChange();
    await _repository.save(session);
    await _expire();
  }

  Future<void> _expire() async {
    final s = _session;
    if (s == null || _disposed) return;
    final result = s.expireDueTimers(_clock.nowMs);
    if (result.newlyFinished.isEmpty) {
      ticks.value = _clock.nowMs;
      return;
    }
    // Erst alarmieren und anzeigen, dann speichern: ein Speicherfehler darf
    // einen abgelaufenen Timer nicht verschlucken.
    _session = result.session;
    for (final index in result.newlyFinished) {
      if (!_finished.isClosed) _finished.add(index);
    }
    _afterChange();
    try {
      await _repository.save(result.session);
    } on Object {
      // Wird beim nächsten Schreibzugriff erneut versucht.
    }
  }

  /// Startet bzw. stoppt den Sekundentakt: nur solange der Kochmodus sichtbar
  /// ist oder Timer laufen.
  void _syncTicker() {
    if (_disposed) return;
    final s = _session;
    final needsTicker = s != null && (_viewCount > 0 || s.hasRunningTimers);
    if (needsTicker && _ticker == null) {
      _ticker = Timer.periodic(tickInterval, (_) => unawaited(_expire()));
    } else if (!needsTicker && _ticker != null) {
      _ticker!.cancel();
      _ticker = null;
    }
  }

  void _afterChange() {
    if (_disposed) return;
    _syncTicker();
    ticks.value = _clock.nowMs;
    notifyListeners();
  }

  void _onRecipesChanged() {
    final s = _session;
    if (s == null) return;
    final r = _recipes.byId(s.recipeId);
    if (r == null) {
      // Rezept wurde gelöscht.
      unawaited(cancel().catchError((Object _) {}));
      return;
    }
    _scaledCache = null;
    final cleaned = _sanitize(s, r);
    if (cleaned.stepIndex != s.stepIndex ||
        cleaned.timers.length != s.timers.length) {
      unawaited(_commit(cleaned).catchError((Object _) {}));
    } else {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _ticker = null;
    _recipes.removeListener(_onRecipesChanged);
    _finished.close();
    ticks.dispose();
    super.dispose();
  }
}
