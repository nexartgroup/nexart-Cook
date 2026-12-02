/// Abstraktion der Systemzeit, damit Zeitlogik (Timer, Wochen) testbar bleibt.
abstract class Clock {
  const Clock();

  DateTime now();

  int get nowMs => now().millisecondsSinceEpoch;
}

class SystemClock extends Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// Manuell steuerbare Uhr für Tests.
class FakeClock extends Clock {
  FakeClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration duration) => _now = _now.add(duration);

  void set(DateTime value) => _now = value;
}
