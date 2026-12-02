import 'dart:async';

import 'package:flutter/services.dart';

/// Warum die Sprachsteuerung nicht (weiter) zuhören kann.
enum VoiceProblem {
  /// Das Handy hat keine Erkennung, die ohne Internet arbeitet.
  unsupported,

  /// Das Mikrofon ist nicht erlaubt.
  permission,

  /// Das Sprachpaket fehlt noch (der Download ist angestoßen).
  language,
  failed,
}

sealed class VoiceEvent {
  const VoiceEvent();
}

/// Etwas wurde gehört; die wahrscheinlichste Lesart zuerst.
class VoiceHeard extends VoiceEvent {
  const VoiceHeard(this.candidates);

  final List<String> candidates;
}

/// Die Erkennung hat aufgegeben.
class VoiceStopped extends VoiceEvent {
  const VoiceStopped(this.problem);

  final VoiceProblem problem;
}

/// Spracherkennung ausschließlich auf dem Gerät; nichts geht ins Netz.
abstract interface class VoiceInput {
  Future<bool> isAvailable();

  /// Fragt, falls nötig, nach dem Mikrofon.
  Future<bool> requestPermission();

  Stream<VoiceEvent> get events;

  /// Hört fortlaufend zu, bis [stop].
  Future<void> start(String languageTag);

  Future<void> stop();
}

/// Androids Erkennung auf dem Gerät über `VoiceChannel.kt`.
class MethodChannelVoiceInput implements VoiceInput {
  MethodChannelVoiceInput() {
    _channel.setMethodCallHandler(_onCall);
  }

  static const MethodChannel _channel = MethodChannel(
    'de.nexart.nexart_cook/voice',
  );

  final StreamController<VoiceEvent> _events =
      StreamController<VoiceEvent>.broadcast();

  @override
  Stream<VoiceEvent> get events => _events.stream;

  Future<Object?> _onCall(MethodCall call) async {
    final arguments = call.arguments;
    if (call.method == 'heard' && arguments is List) {
      _events.add(VoiceHeard(arguments.whereType<String>().toList()));
    } else if (call.method == 'stopped') {
      _events.add(
        VoiceStopped(
          VoiceProblem.values.asNameMap()[arguments] ?? VoiceProblem.failed,
        ),
      );
    }
    return null;
  }

  Future<bool> _ask(String method) async {
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> isAvailable() => _ask('isAvailable');

  @override
  Future<bool> requestPermission() => _ask('requestPermission');

  @override
  Future<void> start(String languageTag) async {
    try {
      await _channel.invokeMethod<void>('start', <String, Object?>{
        'language': languageTag,
      });
    } on PlatformException {
      _events.add(const VoiceStopped(VoiceProblem.failed));
    } on MissingPluginException {
      _events.add(const VoiceStopped(VoiceProblem.unsupported));
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException {
      // Schon aus.
    } on MissingPluginException {
      // Ebenso.
    }
  }
}
