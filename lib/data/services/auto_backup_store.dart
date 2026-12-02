import 'dart:convert';
import 'dart:io';

import '../../domain/backup/auto_backup.dart';

/// Merkt sich die Einstellungen der automatischen Sicherung, getrennt von der
/// Datenbank: sie gehören zum Gerät, nicht in Backups, und ein
/// Wiederherstellen ändert sie nicht.
abstract interface class AutoBackupStore {
  Future<AutoBackupState> load();

  Future<void> save(AutoBackupState state);
}

class FileAutoBackupStore implements AutoBackupStore {
  FileAutoBackupStore(this.file);

  final File file;

  @override
  Future<AutoBackupState> load() async {
    try {
      if (!await file.exists()) return const AutoBackupState();
      final json = jsonDecode(await file.readAsString());
      if (json is! Map) return const AutoBackupState();
      return AutoBackupState.fromJson(
        json.map((k, v) => MapEntry(k.toString(), v)),
      );
    } on Object {
      return const AutoBackupState();
    }
  }

  @override
  Future<void> save(AutoBackupState state) async {
    // Erst daneben schreiben, dann umbenennen: nie eine halbe Datei.
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(state.toJson()), flush: true);
    await temp.rename(file.path);
  }
}

class MemoryAutoBackupStore implements AutoBackupStore {
  AutoBackupState state = const AutoBackupState();

  @override
  Future<AutoBackupState> load() async => state;

  @override
  Future<void> save(AutoBackupState value) async => state = value;
}
