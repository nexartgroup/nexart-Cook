import 'package:sqflite/sqflite.dart';

import '../../core/week.dart';
import '../../domain/models/meal_plan.dart';
import '../database/app_database.dart';
import '../repositories/repositories.dart';

class SqlitePlanRepository implements PlanRepository {
  SqlitePlanRepository(this._db);

  final Database _db;

  @override
  Future<List<PlannedMealEntry>> loadAll() =>
      guardStorage(() => _db.transaction(loadEntries));

  static Future<List<PlannedMealEntry>> loadEntries(DatabaseExecutor db) async {
    final rows = await db.query(
      'meal_entries',
      orderBy: 'date, slot_id, position',
    );
    if (rows.isEmpty) return const <PlannedMealEntry>[];
    final personRows = await db.query(
      'meal_entry_persons',
      orderBy: 'entry_id, position',
    );
    final personsByEntry = <String, List<String>>{};
    for (final row in personRows) {
      personsByEntry
          .putIfAbsent(row['entry_id']! as String, () => <String>[])
          .add(row['person_id']! as String);
    }
    final result = <PlannedMealEntry>[];
    for (final row in rows) {
      final date = tryParseDateKey(row['date']! as String);
      if (date == null) continue;
      result.add(
        PlannedMealEntry(
          id: row['id']! as String,
          date: date,
          slotId: row['slot_id']! as String,
          recipeId: row['recipe_id']! as String,
          quantity: (row['quantity']! as num).toDouble(),
          position: (row['position'] as num?)?.toInt() ?? 0,
          personIds: personsByEntry[row['id']] ?? const <String>[],
        ),
      );
    }
    return result;
  }

  @override
  Future<void> save(PlannedMealEntry entry) =>
      guardStorage(() => _db.transaction((txn) => writeEntry(txn, entry)));

  @override
  Future<void> saveAll(List<PlannedMealEntry> entries) => guardStorage(
    () => _db.transaction((txn) async {
      for (final entry in entries) {
        await writeEntry(txn, entry);
      }
    }),
  );

  static Future<void> writeEntry(
    DatabaseExecutor txn,
    PlannedMealEntry entry,
  ) async {
    final values = <String, Object?>{
      'date': dateKey(entry.date),
      'slot_id': entry.slotId,
      'recipe_id': entry.recipeId,
      'quantity': entry.quantity,
      'position': entry.position,
    };
    await txn.insert('meal_entries', <String, Object?>{
      'id': entry.id,
      ...values,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await txn.update(
      'meal_entries',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[entry.id],
    );
    await txn.delete(
      'meal_entry_persons',
      where: 'entry_id = ?',
      whereArgs: <Object?>[entry.id],
    );
    final seen = <String>{};
    var position = 0;
    for (final personId in entry.personIds) {
      if (!seen.add(personId)) continue;
      await txn.insert('meal_entry_persons', <String, Object?>{
        'entry_id': entry.id,
        'person_id': personId,
        'position': position++,
      });
    }
  }

  @override
  Future<void> delete(String id) => deleteMany(<String>[id]);

  @override
  Future<void> deleteMany(Iterable<String> ids) => guardStorage(
    () => _db.transaction((txn) async {
      for (final id in ids) {
        await txn.delete(
          'meal_entries',
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
      }
    }),
  );
}
