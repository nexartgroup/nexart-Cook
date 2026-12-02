import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/data/services/folder_service.dart';
import 'package:nexart_cook/domain/backup/auto_backup.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/state/auto_backup_controller.dart';

import '../support/test_app.dart';

const String _uri = 'content://test/tree/Sicherungen';

Future<(TestEnv, AppState)> _start({bool enabled = true}) async {
  final env = await TestEnv.withSampleData();
  final state = AppState(env.services);
  await state.bootstrap();
  addTearDown(() async => state.dispose());
  if (enabled) {
    expect(await state.autoBackup.chooseFolder(), isTrue);
    await state.autoBackup.setEnabled(true);
  }
  return (env, state);
}

Future<void> _change(AppState state, String name) => state.shopping
    .savePantryItem(name: name, quantity: const Quantity(1, 'piece'));

void main() {
  test('ausgeschaltet passiert nichts', () async {
    final (env, state) = await _start(enabled: false);
    expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.skipped);
    expect(env.folders.folders, isEmpty);
  });

  test(
    'sichert lesbar und nur bei Änderung, höchstens einmal am Tag',
    () async {
      final (env, state) = await _start();
      expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.saved);
      final files = env.folders.filesIn(_uri);
      expect(files.keys.single, 'nexartcook-auto-2026-10-07_10-00-00.json.gz');
      final data = await env.services.backup.readBackup(files.values.single);
      expect(data.recipes, hasLength(2));
      expect(data.pantry.single.name, 'Mehl');

      await _change(state, 'Eier');
      expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.skipped);

      env.clock.advance(const Duration(days: 1));
      expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.saved);
      env.clock.advance(const Duration(days: 1));
      expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.unchanged);
      expect(files, hasLength(2));
      expect(state.autoBackup.files, hasLength(2));
      expect(state.autoBackup.files.first.name, contains('2026-10-08'));
      expect(env.autoBackupStore.state.checkedAt, env.clock.now());
    },
  );

  test('nur die letzten sieben bleiben, Fremdes auch', () async {
    final (env, state) = await _start();
    final files = env.folders.filesIn(_uri);
    files['Notizen.txt'] = Uint8List.fromList(<int>[1]);
    for (var i = 0; i < 10; i++) {
      await _change(state, 'Teil $i');
      expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.saved);
      env.clock.advance(const Duration(days: 1));
    }
    final own = files.keys.where((k) => k.startsWith('nexartcook-auto-'));
    expect(own, hasLength(AutoBackupFiles.keep));
    expect(own.where((k) => k.contains('2026-10-07')), isEmpty);
    expect(files.containsKey('Notizen.txt'), isTrue);
  });

  test('„Jetzt sichern“ schreibt auch ohne Änderung', () async {
    final (env, state) = await _start();
    await state.autoBackup.runNow();
    env.clock.advance(const Duration(seconds: 1));
    expect(await state.autoBackup.runNow(), AutoBackupOutcome.saved);
    expect(env.folders.filesIn(_uri), hasLength(2));
  });

  test('Ordner weg: gemeldet, nächstes Mal neuer Versuch', () async {
    final (env, state) = await _start();
    env.folders.failure = const FolderException(unavailable: true);
    expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.failed);
    expect(state.autoBackup.state.problem, AutoBackupProblem.folderUnavailable);
    env.folders.failure = null;
    expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.saved);
    expect(state.autoBackup.state.problem, isNull);
  });

  test(
    'anderer Ordner: alter Zugriff zurück, dort gleich neu sichern',
    () async {
      final (env, state) = await _start();
      await state.autoBackup.runIfDue();
      env.folders.choice = const BackupFolder(
        uri: 'content://neu',
        name: 'Neu',
      );
      expect(await state.autoBackup.chooseFolder(), isTrue);
      expect(env.folders.released, <String>[_uri]);
      expect(state.autoBackup.state.savedAt, isNull);
      expect(await state.autoBackup.runIfDue(), AutoBackupOutcome.saved);
      expect(env.folders.filesIn('content://neu'), hasLength(1));
    },
  );

  test('abgebrochene Auswahl ändert nichts', () async {
    final (env, state) = await _start(enabled: false);
    env.folders.choice = null;
    expect(await state.autoBackup.chooseFolder(), isFalse);
    expect(state.autoBackup.state.folder, isNull);
  });

  test('fällige Sicherung läuft beim Start', () async {
    final env = await TestEnv.withSampleData();
    env.autoBackupStore.state = const AutoBackupState(
      enabled: true,
      folder: BackupFolder(uri: _uri, name: 'Sicherungen'),
    );
    final state = AppState(env.services);
    await state.bootstrap();
    addTearDown(() async => state.dispose());
    for (var i = 0; i < 100 && state.autoBackup.state.savedAt == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(env.folders.filesIn(_uri), hasLength(1));
  });
}
