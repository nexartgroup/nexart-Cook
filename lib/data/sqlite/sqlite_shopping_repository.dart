import 'package:sqflite/sqflite.dart';

import '../../core/week.dart';
import '../../domain/models/shopping.dart';
import '../../domain/units/conversion_info.dart';
import '../../domain/units/quantity.dart';
import '../../domain/units/unit_def.dart';
import '../database/app_database.dart';
import '../repositories/repositories.dart';
import 'sql_utils.dart';

class SqliteShoppingRepository implements ShoppingRepository {
  SqliteShoppingRepository(this._db);

  final Database _db;

  @override
  Future<List<ManualShoppingItem>> loadManualItems() => guardStorage(() async {
    final rows = await _db.query(
      'manual_shopping_items',
      orderBy: 'created_at, id',
    );
    return rows.map(manualFromRow).toList(growable: false);
  });

  static ManualShoppingItem manualFromRow(Map<String, Object?> row) {
    final amount = (row['amount'] as num?)?.toDouble();
    return ManualShoppingItem(
      id: row['id']! as String,
      name: row['name']! as String,
      categoryId: row['category_id']! as String,
      quantity: amount == null
          ? null
          : Quantity(amount, (row['unit'] as String?) ?? UnitIds.none),
      checked: intToBool(row['checked']),
      createdAt: fromMs(row['created_at']),
    );
  }

  static Map<String, Object?> manualToRow(ManualShoppingItem item) =>
      <String, Object?>{
        'id': item.id,
        'name': item.name,
        'category_id': item.categoryId,
        'amount': item.quantity?.amount,
        'unit': item.quantity?.unitId,
        'checked': boolToInt(item.checked),
        'created_at': msOrNull(item.createdAt),
      };

  @override
  Future<void> saveManualItem(ManualShoppingItem item) => guardStorage(
    () => _db.insert(
      'manual_shopping_items',
      manualToRow(item),
      conflictAlgorithm: ConflictAlgorithm.replace,
    ),
  );

  @override
  Future<void> deleteManualItem(String id) => guardStorage(
    () => _db.delete(
      'manual_shopping_items',
      where: 'id = ?',
      whereArgs: <Object?>[id],
    ),
  );

  @override
  Future<Set<ShoppingCheck>> loadChecks() => guardStorage(() async {
    final rows = await _db.query('shopping_checks');
    return <ShoppingCheck>{
      for (final row in rows)
        ShoppingCheck(
          weekKey: row['week_key']! as String,
          itemKey: row['item_key']! as String,
        ),
    };
  });

  @override
  Future<void> setCheck(ShoppingCheck check, {required bool checked}) =>
      guardStorage(() async {
        if (checked) {
          await _db.insert('shopping_checks', <String, Object?>{
            'week_key': check.weekKey,
            'item_key': check.itemKey,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        } else {
          await _db.delete(
            'shopping_checks',
            where: 'week_key = ? AND item_key = ?',
            whereArgs: <Object?>[check.weekKey, check.itemKey],
          );
        }
      });

  @override
  Future<void> clearChecks({String? weekKey}) => guardStorage(
    () => weekKey == null
        ? _db.delete('shopping_checks')
        : _db.delete(
            'shopping_checks',
            where: 'week_key = ?',
            whereArgs: <Object?>[weekKey],
          ),
  );

  @override
  Future<List<PantryItem>> loadPantry() => guardStorage(() async {
    final rows = await _db.query(
      'pantry_items',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(pantryFromRow).toList(growable: false);
  });

  static PantryItem pantryFromRow(Map<String, Object?> row) => PantryItem(
    id: row['id']! as String,
    name: row['name']! as String,
    quantity: Quantity(
      (row['amount']! as num).toDouble(),
      row['unit']! as String,
    ),
    conversion: row['conversion_json'] == null
        ? null
        : ConversionInfo.fromJson(decodeJsonMap(row['conversion_json'])),
    expiresOn: tryParseDateKey(row['expires_on'] as String?),
  );

  static Map<String, Object?> pantryToRow(PantryItem item) => <String, Object?>{
    'id': item.id,
    'name': item.name,
    'amount': item.quantity.amount,
    'unit': item.quantity.unitId,
    'conversion_json': item.conversion == null || item.conversion!.isEmpty
        ? null
        : encodeJsonMap(item.conversion!.toJson()),
    'expires_on': item.expiresOn == null ? null : dateKey(item.expiresOn!),
  };

  @override
  Future<void> savePantryItem(PantryItem item) => guardStorage(
    () => _db.insert(
      'pantry_items',
      pantryToRow(item),
      conflictAlgorithm: ConflictAlgorithm.replace,
    ),
  );

  @override
  Future<void> deletePantryItem(String id) => guardStorage(
    () => _db.delete('pantry_items', where: 'id = ?', whereArgs: <Object?>[id]),
  );
}
