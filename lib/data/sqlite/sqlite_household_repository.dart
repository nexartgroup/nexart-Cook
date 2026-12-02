import 'package:sqflite/sqflite.dart';

import '../../domain/models/household.dart';
import '../database/app_database.dart';
import '../repositories/repositories.dart';
import 'sql_utils.dart';

class SqliteHouseholdRepository implements HouseholdRepository {
  SqliteHouseholdRepository(this._db);

  final Database _db;

  @override
  Future<Household?> loadHousehold() => guardStorage(() async {
    final rows = await _db.query('households', limit: 1);
    if (rows.isEmpty) return null;
    return householdFromRow(rows.first);
  });

  static Household householdFromRow(Map<String, Object?> row) => Household(
    id: row['id']! as String,
    name: row['name']! as String,
    settings: decodeJsonMap(row['settings_json']),
  );

  static Map<String, Object?> householdToRow(Household h) => <String, Object?>{
    'id': h.id,
    'name': h.name,
    'settings_json': encodeJsonMap(h.settings),
  };

  @override
  Future<void> saveHousehold(Household household) => guardStorage(() async {
    await _db.insert(
      'households',
      householdToRow(household),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    await _db.update(
      'households',
      <String, Object?>{
        'name': household.name,
        'settings_json': encodeJsonMap(household.settings),
      },
      where: 'id = ?',
      whereArgs: <Object?>[household.id],
    );
  });

  @override
  Future<List<Person>> loadPersons() => guardStorage(() async {
    final rows = await _db.query(
      'persons',
      orderBy: 'sort_order, name COLLATE NOCASE',
    );
    return rows.map(personFromRow).toList(growable: false);
  });

  static Person personFromRow(Map<String, Object?> row) => Person(
    id: row['id']! as String,
    householdId: row['household_id']! as String,
    name: row['name']! as String,
    imageId: row['image_id'] as String?,
    tags: decodeStringList(row['tags_json']),
    dietIds: decodeStringList(row['diets_json']),
    restrictions: decodeStringList(row['restrictions_json']),
    active: intToBool(row['active']),
    sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
  );

  static Map<String, Object?> personToRow(Person p) => <String, Object?>{
    'id': p.id,
    'household_id': p.householdId,
    'name': p.name,
    'image_id': p.imageId,
    'tags_json': encodeStringList(p.tags),
    'diets_json': encodeStringList(p.dietIds),
    'restrictions_json': encodeStringList(p.restrictions),
    'active': boolToInt(p.active),
    'sort_order': p.sortOrder,
  };

  @override
  Future<void> savePerson(Person person) => guardStorage(() async {
    await _db.insert(
      'persons',
      personToRow(person),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    final row = personToRow(person)..remove('id');
    await _db.update(
      'persons',
      row,
      where: 'id = ?',
      whereArgs: <Object?>[person.id],
    );
  });

  @override
  Future<void> deletePerson(String id) => guardStorage(
    () => _db.delete('persons', where: 'id = ?', whereArgs: <Object?>[id]),
  );
}
