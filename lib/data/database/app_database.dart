import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../storage_exception.dart';
import 'migrations.dart';

/// Öffnet die lokale SQLite-Datenbank, richtet Fremdschlüssel ein und führt
/// Migrationen aus.
///
/// Migrationen laufen innerhalb einer Transaktion: scheitert ein Schritt,
/// bleibt die Datenbank unverändert in der alten Version. Eine Datenbank aus
/// einer NEUEREN App-Version wird nie geöffnet (kein stilles Downgrade).
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const String fileName = 'nexartcook.db';

  /// Öffnet (und erstellt/migriert) die Datenbank unter [path].
  ///
  /// [factory] erlaubt Tests den Einsatz von `sqflite_common_ffi`,
  /// [migrations] das Testen von Upgrades mit zusätzlichen Schritten.
  static Future<AppDatabase> open(
    String path, {
    DatabaseFactory? factory,
    List<DbMigration>? migrations,
    bool singleInstance = true,
  }) async {
    final steps = migrations ?? AppMigrations.all;
    final dbFactory = factory ?? databaseFactory;
    try {
      final db = await dbFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: steps.length,
          singleInstance: singleInstance,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: (db, version) => _apply(db, steps, 0, version),
          onUpgrade: (db, oldVersion, newVersion) =>
              _apply(db, steps, oldVersion, newVersion),
          onDowngrade: (db, oldVersion, newVersion) {
            throw const StorageException(StorageErrorCode.databaseTooNew);
          },
        ),
      );
      return AppDatabase._(db);
    } on StorageException {
      rethrow;
    } on Object catch (e) {
      throw StorageException(StorageErrorCode.openFailed, details: '$e');
    }
  }

  static Future<void> _apply(
    DatabaseExecutor db,
    List<DbMigration> steps,
    int from,
    int to,
  ) async {
    for (var version = from + 1; version <= to; version++) {
      await steps[version - 1](db);
    }
  }

  Future<void> close() => db.close();
}

/// Führt [action] aus und übersetzt Datenbankfehler in [StorageException].
Future<T> guardStorage<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on StorageException {
    rethrow;
  } on DatabaseException catch (e) {
    final text = e.toString();
    final full = text.contains('SQLITE_FULL') || text.contains('disk is full');
    throw StorageException(
      full ? StorageErrorCode.diskFull : StorageErrorCode.operationFailed,
      details: text,
    );
  } on Object catch (e) {
    throw StorageException(StorageErrorCode.operationFailed, details: '$e');
  }
}
