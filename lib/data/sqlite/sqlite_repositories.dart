import '../database/app_database.dart';
import '../repositories/repositories.dart';
import 'sqlite_cooking_repository.dart';
import 'sqlite_data_store.dart';
import 'sqlite_household_repository.dart';
import 'sqlite_plan_repository.dart';
import 'sqlite_recipe_repository.dart';
import 'sqlite_settings_repository.dart';
import 'sqlite_shopping_repository.dart';

/// Baut alle SQLite-Repositories für eine geöffnete Datenbank.
Repositories createSqliteRepositories(AppDatabase database) {
  final db = database.db;
  return Repositories(
    recipes: SqliteRecipeRepository(db),
    household: SqliteHouseholdRepository(db),
    plan: SqlitePlanRepository(db),
    shopping: SqliteShoppingRepository(db),
    settings: SqliteSettingsRepository(db),
    cooking: SqliteCookingSessionRepository(db),
    data: SqliteDataStore(db),
  );
}
