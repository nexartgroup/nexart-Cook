import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/cooking/voice_commands.dart';

VoiceCommand? _de(String text) =>
    VoiceCommands.parse(<String>[text], languageCode: 'de');

void main() {
  test('deutsche Zurufe', () {
    const expected = <String, VoiceCommand>{
      'Weiter': VoiceCommand.next,
      'nächster Schritt': VoiceCommand.next,
      'okay weiter': VoiceCommand.next,
      'zurück': VoiceCommand.back,
      'einen Schritt zurück bitte': VoiceCommand.back,
      'Timer starten': VoiceCommand.startTimer,
      'Pause': VoiceCommand.pauseTimer,
      'Timer weiter': VoiceCommand.resumeTimer,
      'noch eine Minute': VoiceCommand.addMinute,
      'Alarm aus!': VoiceCommand.stopAlarm,
    };
    for (final e in expected.entries) {
      expect(_de(e.key), e.value, reason: e.key);
    }
  });

  test('Gespräche und Unbekanntes lösen nichts aus', () {
    expect(_de('ich komme gleich weiter mit dem Salat'), isNull);
    expect(_de('weiterhin'), isNull);
    expect(_de('Salz fehlt'), isNull);
    expect(_de(''), isNull);
  });

  test('die erste verständliche Lesart zählt', () {
    expect(
      VoiceCommands.parse(<String>['weiher', 'weiter'], languageCode: 'de'),
      VoiceCommand.next,
    );
  });

  test('englische Zurufe', () {
    VoiceCommand? en(String text) =>
        VoiceCommands.parse(<String>[text], languageCode: 'en');
    expect(en('next step'), VoiceCommand.next);
    expect(en('go back'), VoiceCommand.back);
    expect(en('stop alarm'), VoiceCommand.stopAlarm);
    expect(en('resume timer'), VoiceCommand.resumeTimer);
    expect(en('one more minute'), VoiceCommand.addMinute);
    expect(en('weiter'), isNull);
  });
}
