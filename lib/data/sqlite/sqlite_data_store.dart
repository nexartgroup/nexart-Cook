import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../domain/backup/backup_data.dart';
import '../../domain/cooking/cooking_session.dart';
import '../../domain/models/household.dart';
import '../../domain/models/shopping.dart';
import '../database/app_database.dart';
import '../repositories/repositories.dart';
import 'sqlite_household_repository.dart';
import 'sqlite_plan_repository.dart';
import 'sqlite_recipe_repository.dart';
import 'sqlite_settings_repository.dart';
import 'sqlite_shopping_repository.dart';

/// Konsistenter Gesamtzugriff für Backup/Restore. Das Wiederherstellen
/// ersetzt den kompletten Bestand in EINER Transaktion – bei einem Fehler
/// bleiben die bisherigen Daten unverändert.
class SqliteDataStore implements DataStore {
  SqliteDataStore(this._db);

  final Database _db;

  static const String fallbackHouseholdId = 'household';

  @override
  Future<BackupData> exportAll() => guardStorage(
    () => _db.transaction((txn) async {
      final householdRows = await txn.query('households', limit: 1);
      final household = householdRows.isEmpty
          ? const Household(id: fallbackHouseholdId, name: 'Household')
          : SqliteHouseholdRepository.householdFromRow(householdRows.first);
      final personRows = await txn.query(
        'persons',
        orderBy: 'sort_order, name COLLATE NOCASE',
      );
      final manualRows = await txn.query(
        'manual_shopping_items',
        orderBy: 'created_at, id',
      );
      final checkRows = await txn.query('shopping_checks');
      final pantryRows = await txn.query(
        'pantry_items',
        orderBy: 'name COLLATE NOCASE',
      );
      final categoryRows = await txn.query(
        'custom_categories',
        orderBy: 'sort_order, id',
      );
      final settings = await SqliteSettingsRepository.readSettings(txn);
      final sessionRows = await txn.query('cooking_session', limit: 1);

      CookingSession? session;
      if (sessionRows.isNotEmpty) {
        try {
          session = CookingSession.fromJson(
            jsonDecode(sessionRows.first['json']! as String),
            'cookingSession',
          );
        } on Object {
          session = null;
        }
      }

      return BackupData(
        household: household,
        persons: personRows
            .map(SqliteHouseholdRepository.personFromRow)
            .toList(),
        recipes: await SqliteRecipeRepository.loadRecipes(txn),
        mealPlan: await SqlitePlanRepository.loadEntries(txn),
        manualShoppingItems: manualRows
            .map(SqliteShoppingRepository.manualFromRow)
            .toList(),
        shoppingChecks: <ShoppingCheck>[
          for (final row in checkRows)
            ShoppingCheck(
              weekKey: row['week_key']! as String,
              itemKey: row['item_key']! as String,
            ),
        ],
        pantry: pantryRows.map(SqliteShoppingRepository.pantryFromRow).toList(),
        customCategories: categoryRows
            .map(SqliteSettingsRepository.categoryFromRow)
            .toList(),
        settings: settings,
        cookingSession: session,
      );
    }),
  );

  @override
  Future<void> replaceAll(BackupData data) => guardStorage(
    () => _db.transaction((txn) async {
      for (final table in const <String>[
        'shopping_checks',
        'manual_shopping_items',
        'pantry_items',
        'custom_categories',
        'cooking_session',
        'settings',
        'meal_entries',
        'recipes',
        'persons',
        'households',
      ]) {
        await txn.delete(table);
      }

      await txn.insert(
        'households',
        SqliteHouseholdRepository.householdToRow(data.household),
      );
      for (final person in data.persons) {
        await txn.insert(
          'persons',
          SqliteHouseholdRepository.personToRow(person),
        );
      }
      for (final recipe in data.recipes) {
        await SqliteRecipeRepository.writeRecipe(txn, recipe);
      }
      for (final entry in data.mealPlan) {
        await SqlitePlanRepository.writeEntry(txn, entry);
      }
      for (final item in data.manualShoppingItems) {
        await txn.insert(
          'manual_shopping_items',
          SqliteShoppingRepository.manualToRow(item),
        );
      }
      for (final check in data.shoppingChecks) {
        await txn.insert('shopping_checks', <String, Object?>{
          'week_key': check.weekKey,
          'item_key': check.itemKey,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      for (final item in data.pantry) {
        await txn.insert(
          'pantry_items',
          SqliteShoppingRepository.pantryToRow(item),
        );
      }
      for (final category in data.customCategories) {
        await txn.insert(
          'custom_categories',
          SqliteSettingsRepository.categoryToRow(category),
        );
      }
      for (final entry in data.settings.entries) {
        if (entry.value == null) continue;
        await txn.insert('settings', <String, Object?>{
          'key': entry.key,
          'value_json': jsonEncode(entry.value),
        });
      }
      final session = data.cookingSession;
      if (session != null) {
        await txn.insert('cooking_session', <String, Object?>{
          'id': session.id,
          'json': jsonEncode(session.toJson()),
        });
      }
    }),
  );
}
