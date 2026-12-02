import '../../core/json_utils.dart';

enum TimerStatus { idle, running, paused, finished }

/// Zustand des Timers eines Zubereitungsschritts.
///
/// Der Timer speichert KEINE verstrichene Zeit, sondern den absoluten
/// Endzeitpunkt ([endsAtMs], Epoch-Millisekunden), solange er läuft. Die
/// Restzeit wird zu jedem Zeitpunkt daraus rekonstruiert. Dadurch überstehen
/// Widget-Rebuilds, Navigation, Hintergrund und sogar App-Neustarts ohne
/// Drift.
class StepTimer {
  const StepTimer({
    required this.stepIndex,
    required this.durationMs,
    this.status = TimerStatus.idle,
    this.endsAtMs,
    int? remainingMs,
    this.alertAcknowledged = false,
  }) : _remainingMs = remainingMs;

  final int stepIndex;
  final int durationMs;
  final TimerStatus status;

  /// Nur bei [TimerStatus.running] gesetzt.
  final int? endsAtMs;
  final int? _remainingMs;

  /// Nach Ablauf: Alarm wurde vom Benutzer quittiert.
  final bool alertAcknowledged;

  factory StepTimer.idle(int stepIndex, Duration duration) =>
      StepTimer(stepIndex: stepIndex, durationMs: duration.inMilliseconds);

  bool get isRunning => status == TimerStatus.running;
  bool get isPaused => status == TimerStatus.paused;
  bool get isFinished => status == TimerStatus.finished;
  bool get isIdle => status == TimerStatus.idle;

  /// Offener Alarm: abgelaufen, aber noch nicht quittiert.
  bool get needsAcknowledgement => isFinished && !alertAcknowledged;

  /// Verbleibende Zeit zum Zeitpunkt [nowMs].
  int remainingAt(int nowMs) {
    switch (status) {
      case TimerStatus.running:
        final left = (endsAtMs ?? nowMs) - nowMs;
        return left < 0 ? 0 : left;
      case TimerStatus.paused:
        return _remainingMs ?? durationMs;
      case TimerStatus.idle:
        return durationMs;
      case TimerStatus.finished:
        return 0;
    }
  }

  Duration remainingDurationAt(int nowMs) =>
      Duration(milliseconds: remainingAt(nowMs));

  /// 0.0 (gerade gestartet) bis 1.0 (abgelaufen).
  double progressAt(int nowMs) {
    if (durationMs <= 0) return 1;
    final done = durationMs - remainingAt(nowMs);
    return (done / durationMs).clamp(0.0, 1.0);
  }

  /// Läuft und ist zum Zeitpunkt [nowMs] fällig.
  bool isDueAt(int nowMs) =>
      status == TimerStatus.running && nowMs >= (endsAtMs ?? nowMs);

  StepTimer start(int nowMs) => StepTimer(
    stepIndex: stepIndex,
    durationMs: durationMs,
    status: TimerStatus.running,
    endsAtMs: nowMs + durationMs,
  );

  StepTimer pause(int nowMs) {
    if (!isRunning) return this;
    return StepTimer(
      stepIndex: stepIndex,
      durationMs: durationMs,
      status: TimerStatus.paused,
      remainingMs: remainingAt(nowMs),
    );
  }

  StepTimer resume(int nowMs) {
    if (!isPaused) return this;
    return StepTimer(
      stepIndex: stepIndex,
      durationMs: durationMs,
      status: TimerStatus.running,
      endsAtMs: nowMs + remainingAt(nowMs),
    );
  }

  /// Zurück auf die volle Dauer (nicht gestartet).
  StepTimer reset() => StepTimer(stepIndex: stepIndex, durationMs: durationMs);

  StepTimer finish() => StepTimer(
    stepIndex: stepIndex,
    durationMs: durationMs,
    status: TimerStatus.finished,
    remainingMs: 0,
  );

  StepTimer acknowledge() => StepTimer(
    stepIndex: stepIndex,
    durationMs: durationMs,
    status: status,
    endsAtMs: endsAtMs,
    remainingMs: _remainingMs,
    alertAcknowledged: true,
  );

  /// Verlängert einen laufenden oder pausierten Timer.
  StepTimer extend(int nowMs, Duration extra) {
    final add = extra.inMilliseconds;
    if (isRunning) {
      return StepTimer(
        stepIndex: stepIndex,
        durationMs: durationMs + add,
        status: TimerStatus.running,
        endsAtMs: (endsAtMs ?? nowMs) + add,
      );
    }
    if (isPaused) {
      return StepTimer(
        stepIndex: stepIndex,
        durationMs: durationMs + add,
        status: TimerStatus.paused,
        remainingMs: remainingAt(nowMs) + add,
      );
    }
    return StepTimer(
      stepIndex: stepIndex,
      durationMs: durationMs + add,
      status: status,
    );
  }

  JsonMap toJson() => <String, Object?>{
    'step': stepIndex,
    'durationMs': durationMs,
    'status': status.name,
    if (endsAtMs != null) 'endsAtMs': endsAtMs,
    if (_remainingMs != null) 'remainingMs': _remainingMs,
    'ack': alertAcknowledged,
  };

  factory StepTimer.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    final status = TimerStatus.values.firstWhere(
      (s) => s.name == map['status'],
      orElse: () => TimerStatus.idle,
    );
    return StepTimer(
      stepIndex: readInt(map, 'step', path),
      durationMs: readInt(map, 'durationMs', path),
      status: status,
      endsAtMs: readOptionalInt(map, 'endsAtMs', path),
      remainingMs: readOptionalInt(map, 'remainingMs', path),
      alertAcknowledged: readBool(map, 'ack', path, fallback: false),
    );
  }
}
