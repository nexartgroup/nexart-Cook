import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/backup/auto_backup.dart';

const BackupFolder _folder = BackupFolder(uri: 'content://x', name: 'X');

void main() {
  final noon = DateTime(2026, 10, 7, 12);

  group('Fälligkeit', () {
    test('nur eingeschaltet und mit Ordner', () {
      expect(const AutoBackupState().isDue(noon), isFalse);
      expect(const AutoBackupState(enabled: true).isDue(noon), isFalse);
      expect(
        const AutoBackupState(enabled: true, folder: _folder).isDue(noon),
        isTrue,
      );
    });

    test('täglich: einmal je Kalendertag', () {
      final state = AutoBackupState(
        enabled: true,
        folder: _folder,
        checkedAt: DateTime(2026, 10, 7, 23, 50),
      );
      expect(state.isDue(DateTime(2026, 10, 7, 23, 59)), isFalse);
      expect(state.isDue(DateTime(2026, 10, 8, 0, 5)), isTrue);
    });

    test('wöchentlich: nach sieben Tagen', () {
      final state = AutoBackupState(
        enabled: true,
        folder: _folder,
        interval: AutoBackupInterval.weekly,
        checkedAt: noon,
      );
      expect(state.isDue(DateTime(2026, 10, 13, 23)), isFalse);
      expect(state.isDue(DateTime(2026, 10, 14, 1)), isTrue);
    });

    test('zurückgestellte Uhr hält nicht auf', () {
      final state = AutoBackupState(
        enabled: true,
        folder: _folder,
        checkedAt: DateTime(2027),
      );
      expect(state.isDue(noon), isTrue);
    });
  });

  test('Einstellungen überstehen JSON, Unsinn wird übergangen', () {
    final state = AutoBackupState(
      enabled: true,
      interval: AutoBackupInterval.weekly,
      folder: _folder,
      checkedAt: noon,
      savedAt: noon,
      fingerprint: 'abc',
      problem: AutoBackupProblem.failed,
    );
    final copy = AutoBackupState.fromJson(state.toJson());
    expect(copy.toJson(), state.toJson());
    final broken = AutoBackupState.fromJson(<String, Object?>{
      'enabled': 'ja',
      'interval': 'stündlich',
      'folderUri': 7,
      'checkedAt': 'gestern',
    });
    expect(broken.enabled, isFalse);
    expect(broken.interval, AutoBackupInterval.daily);
    expect(broken.folder, isNull);
    expect(broken.checkedAt, isNull);
  });

  test('Dateinamen: sortierbar, fremde Dateien zählen nicht', () {
    final name = AutoBackupFiles.name(DateTime(2026, 1, 5, 7, 8, 9));
    expect(name, 'nexartcook-auto-2026-01-05_07-08-09.json.gz');
    expect(AutoBackupFiles.timeOf(name), DateTime(2026, 1, 5, 7, 8, 9));
    expect(AutoBackupFiles.timeOf('nexartcook-backup.json.gz'), isNull);
    expect(
      AutoBackupFiles.timeOf('nexartcook-auto-2026-13-05_07-08-09.json.gz'),
      isNull,
    );
    final own = AutoBackupFiles.own(<FolderFile>[
      const FolderFile(id: 'a', name: 'Urlaub.jpg'),
      FolderFile(id: 'b', name: AutoBackupFiles.name(DateTime(2026, 2, 1))),
      FolderFile(id: 'c', name: AutoBackupFiles.name(DateTime(2026, 3, 1))),
    ]);
    expect(own.map((f) => f.id), <String>['c', 'b']);
  });
}
