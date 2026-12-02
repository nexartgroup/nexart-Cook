import 'package:wakelock_plus/wakelock_plus.dart';

/// Hält den Bildschirm im Kochmodus an. Fehler (z. B. fehlendes Plugin in
/// Tests) sind unkritisch und werden verschluckt.
abstract interface class ScreenAwake {
  Future<void> enable();

  Future<void> disable();
}

class WakelockScreenAwake implements ScreenAwake {
  @override
  Future<void> enable() async {
    try {
      await WakelockPlus.enable();
    } on Object {
      // Bildschirm kann ausgehen; Kochen bleibt möglich.
    }
  }

  @override
  Future<void> disable() async {
    try {
      await WakelockPlus.disable();
    } on Object {
      // siehe oben
    }
  }
}

class NoopScreenAwake implements ScreenAwake {
  @override
  Future<void> enable() async {}

  @override
  Future<void> disable() async {}
}
