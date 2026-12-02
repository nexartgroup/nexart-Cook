import 'dart:async';

import 'package:flutter/services.dart';

/// Haptische Rückmeldung im Kochmodus. Nur aktiv, wenn die Einstellung es
/// erlaubt; Fehler (Gerät ohne Vibration, fehlendes Plugin) bleiben unbemerkt.
class CookingHaptics {
  CookingHaptics({required bool Function() enabled}) : _enabled = enabled;

  final bool Function() _enabled;
  final List<Timer> _pending = <Timer>[];
  bool _disposed = false;

  /// Kurzer, deutlicher Impuls (Quick Tap: nächster Schritt).
  Future<void> tap() => _run(HapticFeedback.mediumImpact);

  /// Dezenter Impuls (Hinweis ohne Aktion).
  Future<void> nudge() => _run(HapticFeedback.lightImpact);

  /// Wiederholtes Alarmmuster (begrenzt auf [pulses] Impulse).
  void alarm({
    int pulses = 4,
    Duration gap = const Duration(milliseconds: 700),
  }) {
    stop();
    if (_disposed || !_enabled()) return;
    unawaited(_run(HapticFeedback.heavyImpact));
    for (var i = 1; i < pulses; i++) {
      _pending.add(
        Timer(gap * i, () => unawaited(_run(HapticFeedback.heavyImpact))),
      );
    }
  }

  /// Beendet ein laufendes Alarmmuster (z. B. nach Bestätigung).
  void stop() {
    for (final timer in _pending) {
      timer.cancel();
    }
    _pending.clear();
  }

  void dispose() {
    _disposed = true;
    stop();
  }

  Future<void> _run(Future<void> Function() impact) async {
    if (_disposed || !_enabled()) return;
    try {
      await impact();
    } on Object {
      // Haptik ist optional.
    }
  }
}
