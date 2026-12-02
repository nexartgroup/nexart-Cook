import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../data/services/auto_backup_store.dart';
import '../data/services/backup_service.dart';
import '../data/services/folder_service.dart';
import '../domain/backup/auto_backup.dart';

/// Ergebnis eines Sicherungslaufs.
enum AutoBackupOutcome { saved, unchanged, skipped, failed }

/// Automatische Sicherung in einen Ordner auf dem Gerät. Ohne
/// Hintergrunddienst: geprüft wird beim Öffnen und Verlassen der App; geschrieben
/// wird höchstens einmal je Zeitraum und nur, wenn sich etwas geändert hat. Die
/// letzten [AutoBackupFiles.keep] Dateien bleiben.
class AutoBackupController extends ChangeNotifier {
  AutoBackupController({
    required BackupService backup,
    required FolderService folders,
    required AutoBackupStore store,
    Clock clock = const SystemClock(),
  }) : _backup = backup,
       _folders = folders,
       _store = store,
       _clock = clock;

  final BackupService _backup;
  final FolderService _folders;
  final AutoBackupStore _store;
  final Clock _clock;

  AutoBackupState _state = const AutoBackupState();
  List<FolderFile> _files = const <FolderFile>[];
  Future<AutoBackupOutcome>? _running;
  bool _loaded = false;
  bool _disposed = false;

  AutoBackupState get state => _state;

  /// Sicherungen im Ordner, die neueste zuerst (nach [refreshFiles]).
  List<FolderFile> get files => _files;

  bool get busy => _running != null;

  Future<void> load() async {
    _state = await _store.load();
    _loaded = true;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _update(AutoBackupState next) async {
    _state = next;
    _notify();
    try {
      await _store.save(next);
    } on Object {
      // Die Einstellung gilt weiter bis zum nächsten Start.
    }
  }

  /// Fragt nach einem Ordner; `false`, wenn abgebrochen. Wirft
  /// [FolderException], wenn die Auswahl nicht möglich ist.
  Future<bool> chooseFolder() async {
    final folder = await _folders.pick();
    if (folder == null) return false;
    final old = _state.folder;
    final changed = old?.uri != folder.uri;
    await _update(
      _state.copyWith(
        folder: folder,
        clearHistory: changed,
        clearProblem: true,
      ),
    );
    if (old != null && changed) {
      try {
        await _folders.release(old.uri);
      } on FolderException {
        // Der alte Zugriff verfällt dann eben nicht.
      }
    }
    await refreshFiles();
    return true;
  }

  Future<void> setEnabled(bool enabled) =>
      _update(_state.copyWith(enabled: enabled, clearProblem: !enabled));

  Future<void> setInterval(AutoBackupInterval interval) =>
      _update(_state.copyWith(interval: interval));

  /// Sichert, wenn es an der Zeit ist. Wirft nie.
  Future<AutoBackupOutcome> runIfDue() async {
    if (!_loaded || busy || !_state.isDue(_clock.now())) {
      return AutoBackupOutcome.skipped;
    }
    return runNow(onlyIfChanged: true);
  }

  /// Sichert jetzt; mit [onlyIfChanged] nur, wenn sich seit der letzten Datei
  /// etwas geändert hat. Wirft nie.
  Future<AutoBackupOutcome> runNow({bool onlyIfChanged = false}) async {
    while (_running != null) {
      await _running;
    }
    final run = _run(onlyIfChanged);
    _running = run;
    _notify();
    try {
      return await run;
    } finally {
      _running = null;
      _notify();
    }
  }

  Future<AutoBackupOutcome> _run(bool onlyIfChanged) async {
    final folder = _state.folder;
    if (folder == null) return AutoBackupOutcome.skipped;
    try {
      final fingerprint = await _backup.fingerprint();
      final now = _clock.now();
      if (onlyIfChanged && fingerprint == _state.fingerprint) {
        await _update(_state.copyWith(checkedAt: now, clearProblem: true));
        return AutoBackupOutcome.unchanged;
      }
      final file = await _backup.createBackup();
      await _folders.write(folder.uri, AutoBackupFiles.name(now), file.bytes);
      await _update(
        _state.copyWith(
          checkedAt: now,
          savedAt: now,
          fingerprint: fingerprint,
          clearProblem: true,
        ),
      );
      await _prune(folder.uri);
      return AutoBackupOutcome.saved;
    } on FolderException catch (e) {
      await _update(
        _state.copyWith(
          problem: e.unavailable
              ? AutoBackupProblem.folderUnavailable
              : AutoBackupProblem.failed,
        ),
      );
      return AutoBackupOutcome.failed;
    } on Object {
      await _update(_state.copyWith(problem: AutoBackupProblem.failed));
      return AutoBackupOutcome.failed;
    }
  }

  Future<void> _prune(String folder) async {
    try {
      final own = AutoBackupFiles.own(await _folders.list(folder));
      for (final old in own.skip(AutoBackupFiles.keep)) {
        await _folders.delete(folder, old.id);
      }
    } on FolderException {
      // Alte Sicherungen bleiben dann liegen; die neue ist geschrieben.
    }
    await refreshFiles();
  }

  /// Liest die Liste der Sicherungen im Ordner neu.
  Future<void> refreshFiles() async {
    final folder = _state.folder;
    if (folder == null) {
      _files = const <FolderFile>[];
      _notify();
      return;
    }
    try {
      _files = AutoBackupFiles.own(await _folders.list(folder.uri));
      _notify();
    } on FolderException catch (e) {
      _files = const <FolderFile>[];
      if (e.unavailable) {
        await _update(
          _state.copyWith(problem: AutoBackupProblem.folderUnavailable),
        );
      } else {
        _notify();
      }
    }
  }

  /// Inhalt einer Sicherung aus dem Ordner.
  Future<Uint8List> read(FolderFile file) async {
    final folder = _state.folder;
    if (folder == null) throw const FolderException(unavailable: true);
    return _folders.read(folder.uri, file.id);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
