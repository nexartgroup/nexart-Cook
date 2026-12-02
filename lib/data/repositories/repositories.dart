import '../../domain/backup/backup_data.dart';
import '../../domain/cooking/cooking_session.dart';
import '../../domain/models/catalog.dart';
import '../../domain/models/household.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/shopping.dart';

/// Rezepte inklusive Zutaten und Schritten. Ein Rezept wird immer als Ganzes
/// geschrieben (atomar); Schritte können nur Zutaten desselben Rezepts nutzen.
abstract interface class RecipeRepository {
  Future<List<Recipe>> loadAll();

  /// Legt das Rezept an oder ersetzt es vollständig.
  Future<void> save(Recipe recipe);

  Future<void> saveAll(List<Recipe> recipes);

  /// Löscht das Rezept samt Zutaten, Schritten und Wochenplan-Einträgen.
  Future<void> delete(String id);
}

abstract interface class HouseholdRepository {
  /// Liefert den (einzigen) Haushalt oder `null`, wenn noch keiner existiert.
  Future<Household?> loadHousehold();

  Future<void> saveHousehold(Household household);

  Future<List<Person>> loadPersons();

  Future<void> savePerson(Person person);

  /// Löscht die Person und entfernt sie aus allen geplanten Mahlzeiten.
  Future<void> deletePerson(String id);
}

abstract interface class PlanRepository {
  Future<List<PlannedMealEntry>> loadAll();

  Future<void> save(PlannedMealEntry entry);

  Future<void> saveAll(List<PlannedMealEntry> entries);

  Future<void> delete(String id);

  Future<void> deleteMany(Iterable<String> ids);
}

abstract interface class ShoppingRepository {
  Future<List<ManualShoppingItem>> loadManualItems();

  Future<void> saveManualItem(ManualShoppingItem item);

  Future<void> deleteManualItem(String id);

  Future<Set<ShoppingCheck>> loadChecks();

  Future<void> setCheck(ShoppingCheck check, {required bool checked});

  Future<void> clearChecks({String? weekKey});

  Future<List<PantryItem>> loadPantry();

  Future<void> savePantryItem(PantryItem item);

  Future<void> deletePantryItem(String id);
}

abstract interface class SettingsRepository {
  Future<Map<String, Object?>> loadAll();

  /// Schreibt einen Wert; `null` entfernt den Schlüssel.
  Future<void> set(String key, Object? value);

  Future<List<FoodCategory>> loadCustomCategories();

  Future<void> saveCustomCategory(FoodCategory category);

  Future<void> deleteCustomCategory(String id);
}

abstract interface class CookingSessionRepository {
  Future<CookingSession?> load();

  Future<void> save(CookingSession session);

  Future<void> clear();
}

/// Gesamtzugriff für Backup und Wiederherstellung. [replaceAll] ist atomar:
/// bei einem Fehler bleibt der bisherige Bestand unverändert.
abstract interface class DataStore {
  /// Alle Daten ohne Bilder (Bilder liefert der `ImageStore`).
  Future<BackupData> exportAll();

  Future<void> replaceAll(BackupData data);
}

/// Bündelt alle Repositories für die Oberfläche.
class Repositories {
  const Repositories({
    required this.recipes,
    required this.household,
    required this.plan,
    required this.shopping,
    required this.settings,
    required this.cooking,
    required this.data,
  });

  final RecipeRepository recipes;
  final HouseholdRepository household;
  final PlanRepository plan;
  final ShoppingRepository shopping;
  final SettingsRepository settings;
  final CookingSessionRepository cooking;
  final DataStore data;
}
