import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../domain/localized_text.dart';
import '../../domain/models/catalog.dart';
import '../database/app_database.dart';
import '../repositories/repositories.dart';
import 'sql_utils.dart';

class SqliteSettingsRepository implements SettingsRepository {
  SqliteSettingsRepository(this._db);

  final Database _db;

  @override
  Future<Map<String, Object?>> loadAll() =>
      guardStorage(() => readSettings(_db));

  static Future<Map<String, Object?>> readSettings(DatabaseExecutor db) async {
    final rows = await db.query('settings');
    final result = <String, Object?>{};
    for (final row in rows) {
      try {
        result[row['key']! as String] = jsonDecode(
          row['value_json']! as String,
        );
      } on FormatException {
        // Beschädigter Wert: Standard verwenden.
      }
    }
    return result;
  }

  @override
  Future<void> set(String key, Object? value) => guardStorage(() async {
    if (value == null) {
      await _db.delete('settings', where: 'key = ?', whereArgs: <Object?>[key]);
      return;
    }
    await _db.insert('settings', <String, Object?>{
      'key': key,
      'value_json': jsonEncode(value),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });

  @override
  Future<List<FoodCategory>> loadCustomCategories() => guardStorage(() async {
    final rows = await _db.query(
      'custom_categories',
      orderBy: 'sort_order, id',
    );
    return rows.map(categoryFromRow).toList(growable: false);
  });

  static FoodCategory categoryFromRow(Map<String, Object?> row) => FoodCategory(
    id: row['id']! as String,
    names: LocalizedText.fromJson(decodeJsonMap(row['names_json'])),
    sortOrder: (row['sort_order'] as num?)?.toInt() ?? 100,
    isSystem: false,
  );

  static Map<String, Object?> categoryToRow(FoodCategory c) =>
      <String, Object?>{
        'id': c.id,
        'names_json': encodeJsonMap(c.names.toJson()),
        'sort_order': c.sortOrder,
      };

  @override
  Future<void> saveCustomCategory(FoodCategory category) => guardStorage(
    () => _db.insert(
      'custom_categories',
      categoryToRow(category),
      conflictAlgorithm: ConflictAlgorithm.replace,
    ),
  );

  @override
  Future<void> deleteCustomCategory(String id) => guardStorage(
    () => _db.delete(
      'custom_categories',
      where: 'id = ?',
      whereArgs: <Object?>[id],
    ),
  );
}
