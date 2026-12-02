/// Was man beim Kochen zurufen kann.
enum VoiceCommand {
  next,
  back,
  startTimer,
  pauseTimer,
  resumeTimer,
  addMinute,
  stopAlarm,
}

/// Erkennt Befehle in dem, was die Spracherkennung gehört hat. Nur kurze
/// Äußerungen zählen, damit Küchengespräche nichts auslösen.
class VoiceCommands {
  const VoiceCommands._();

  static const int _maxWords = 5;

  /// Die genaueren Wendungen stehen vorn ("timer weiter" vor "weiter").
  static const List<(VoiceCommand, List<String>)> _german =
      <(VoiceCommand, List<String>)>[
        (
          VoiceCommand.stopAlarm,
          <String>['alarm aus', 'alarm stoppen', 'alarm stopp', 'timer aus'],
        ),
        (
          VoiceCommand.addMinute,
          <String>[
            'plus eine minute',
            'eine minute mehr',
            'noch eine minute',
            'eine minute länger',
          ],
        ),
        (
          VoiceCommand.startTimer,
          <String>['timer starten', 'timer start', 'starte timer', 'timer los'],
        ),
        (
          VoiceCommand.resumeTimer,
          <String>['timer weiter', 'timer fortsetzen', 'fortsetzen'],
        ),
        (
          VoiceCommand.pauseTimer,
          <String>['pause', 'timer anhalten', 'timer stoppen', 'anhalten'],
        ),
        (
          VoiceCommand.back,
          <String>['zurück', 'vorheriger schritt', 'voriger schritt'],
        ),
        (
          VoiceCommand.next,
          <String>['weiter', 'nächster schritt', 'nächste schritt', 'nächster'],
        ),
      ];

  static const List<(VoiceCommand, List<String>)> _english =
      <(VoiceCommand, List<String>)>[
        (VoiceCommand.stopAlarm, <String>['stop alarm', 'alarm off']),
        (
          VoiceCommand.addMinute,
          <String>['add a minute', 'one more minute', 'plus one minute'],
        ),
        (VoiceCommand.startTimer, <String>['start timer', 'start the timer']),
        (
          VoiceCommand.resumeTimer,
          <String>['resume timer', 'resume', 'continue timer'],
        ),
        (VoiceCommand.pauseTimer, <String>['pause', 'stop timer']),
        (VoiceCommand.back, <String>['back', 'previous']),
        (VoiceCommand.next, <String>['next', 'continue']),
      ];

  /// Der erste Befehl in den [candidates] (die wahrscheinlichste Lesart
  /// zuerst).
  static VoiceCommand? parse(
    Iterable<String> candidates, {
    required String languageCode,
  }) {
    final table = languageCode == 'de' ? _german : _english;
    for (final candidate in candidates) {
      final words = candidate
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-zäöüß0-9 ]'), ' ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();
      if (words.isEmpty || words.length > _maxWords) continue;
      final text = ' ${words.join(' ')} ';
      for (final (command, phrases) in table) {
        if (phrases.any((p) => text.contains(' $p '))) return command;
      }
    }
    return null;
  }
}
