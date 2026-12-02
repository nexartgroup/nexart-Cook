import '../../domain/backup/backup_data.dart';
import '../../domain/cooking/cooking_session.dart';
import '../../domain/models/catalog.dart';
import '../../domain/models/household.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/shopping.dart';
import '../repositories/repositories.dart';

/// Speicher im Arbeitsspeicher mit denselben Regeln wie die SQLite-Variante
/// (inkl. Kaskaden beim Löschen von Rezepten und Personen). Wird für Tests
/// und Oberflächen-Vorschauen eingesetzt; die App selbst nutzt SQLite.
class InMemoryStore {
  InMemoryStore() {
    recipes = _Recipes(this);
    household = _Household(this);
    plan = _Plan(this);
    shopping = _Shopping(this);
    settings = _Settings(this);
    cooking = _Cooking(this);
    data = _Data(this);
  }

  late final RecipeRepository recipes;
  late final HouseholdRepository household;
  late final PlanRepository plan;
  late final ShoppingRepository shopping;
  late final SettingsRepository settings;
  late final CookingSessionRepository cooking;
  late final DataStore data;

  Household? _household;
  final Map<String, Person> _persons = <String, Person>{};
  final Map<String, Recipe> _recipes = <String, Recipe>{};
  final Map<String, PlannedMealEntry> _entries = <String, PlannedMealEntry>{};
  final Map<String, ManualShoppingItem> _manual =
      <String, ManualShoppingItem>{};
  final Set<ShoppingCheck> _checks = <ShoppingCheck>{};
  final Map<String, PantryItem> _pantry = <String, PantryItem>{};
  final Map<String, FoodCategory> _categories = <String, FoodCategory>{};
  final Map<String, Object?> _settings = <String, Object?>{};
  CookingSession? _session;

  /// Für Tests: Anzahl der Schreibzugriffe.
  int writeCount = 0;

  /// Für Tests: erzwingt Fehler bei Schreibzugriffen.
  Object? failWith;

  void _write() {
    final error = failWith;
    if (error != null) throw error;
    writeCount++;
  }

  Repositories asRepositories() => Repositories(
    recipes: recipes,
    household: household,
    plan: plan,
    shopping: shopping,
    settings: settings,
    cooking: cooking,
    data: data,
  );
}

class _Recipes implements RecipeRepository {
  _Recipes(this._s);
  final InMemoryStore _s;

  @override
  Future<List<Recipe>> loadAll() async =>
      _s._recipes.values.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  Future<void> save(Recipe recipe) async {
    _s._write();
    _s._recipes[recipe.id] = recipe;
  }

  @override
  Future<void> saveAll(List<Recipe> recipes) async {
    for (final r in recipes) {
      await save(r);
    }
  }

  @override
  Future<void> delete(String id) async {
    _s._write();
    if (_s._recipes.remove(id) != null) {
      _s._entries.removeWhere((_, e) => e.recipeId == id);
    }
  }
}

class _Household implements HouseholdRepository {
  _Household(this._s);
  final InMemoryStore _s;

  @override
  Future<Household?> loadHousehold() async => _s._household;

  @override
  Future<void> saveHousehold(Household household) async {
    _s._write();
    _s._household = household;
  }

  @override
  Future<List<Person>> loadPersons() async => _s._persons.values.toList()
    ..sort((a, b) {
      final c = a.sortOrder.compareTo(b.sortOrder);
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

  @override
  Future<void> savePerson(Person person) async {
    _s._write();
    _s._persons[person.id] = person;
  }

  @override
  Future<void> deletePerson(String id) async {
    _s._write();
    if (_s._persons.remove(id) == null) return;
    for (final entry in _s._entries.values.toList()) {
      if (entry.personIds.contains(id)) {
        _s._entries[entry.id] = entry.copyWith(
          personIds: entry.personIds.where((p) => p != id).toList(),
        );
      }
    }
  }
}

class _Plan implements PlanRepository {
  _Plan(this._s);
  final InMemoryStore _s;

  @override
  Future<List<PlannedMealEntry>> loadAll() async =>
      _s._entries.values.toList()..sort((a, b) {
        var c = a.date.compareTo(b.date);
        if (c != 0) return c;
        c = a.slotId.compareTo(b.slotId);
        return c != 0 ? c : a.position.compareTo(b.position);
      });

  @override
  Future<void> save(PlannedMealEntry entry) async {
    _s._write();
    _s._entries[entry.id] = entry;
  }

  @override
  Future<void> saveAll(List<PlannedMealEntry> entries) async {
    for (final e in entries) {
      await save(e);
    }
  }

  @override
  Future<void> delete(String id) async {
    _s._write();
    _s._entries.remove(id);
  }

  @override
  Future<void> deleteMany(Iterable<String> ids) async {
    _s._write();
    ids.forEach(_s._entries.remove);
  }
}

class _Shopping implements ShoppingRepository {
  _Shopping(this._s);
  final InMemoryStore _s;

  @override
  Future<List<ManualShoppingItem>> loadManualItems() async =>
      _s._manual.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<void> saveManualItem(ManualShoppingItem item) async {
    _s._write();
    _s._manual[item.id] = item;
  }

  @override
  Future<void> deleteManualItem(String id) async {
    _s._write();
    _s._manual.remove(id);
  }

  @override
  Future<Set<ShoppingCheck>> loadChecks() async =>
      Set<ShoppingCheck>.of(_s._checks);

  @override
  Future<void> setCheck(ShoppingCheck check, {required bool checked}) async {
    _s._write();
    if (checked) {
      _s._checks.add(check);
    } else {
      _s._checks.remove(check);
    }
  }

  @override
  Future<void> clearChecks({String? weekKey}) async {
    _s._write();
    if (weekKey == null) {
      _s._checks.clear();
    } else {
      _s._checks.removeWhere((c) => c.weekKey == weekKey);
    }
  }

  @override
  Future<List<PantryItem>> loadPantry() async =>
      _s._pantry.values.toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  Future<void> savePantryItem(PantryItem item) async {
    _s._write();
    _s._pantry[item.id] = item;
  }

  @override
  Future<void> deletePantryItem(String id) async {
    _s._write();
    _s._pantry.remove(id);
  }
}

class _Settings implements SettingsRepository {
  _Settings(this._s);
  final InMemoryStore _s;

  @override
  Future<Map<String, Object?>> loadAll() async =>
      Map<String, Object?>.of(_s._settings);

  @override
  Future<void> set(String key, Object? value) async {
    _s._write();
    if (value == null) {
      _s._settings.remove(key);
    } else {
      _s._settings[key] = value;
    }
  }

  @override
  Future<List<FoodCategory>> loadCustomCategories() async =>
      _s._categories.values.toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  @override
  Future<void> saveCustomCategory(FoodCategory category) async {
    _s._write();
    _s._categories[category.id] = category;
  }

  @override
  Future<void> deleteCustomCategory(String id) async {
    _s._write();
    _s._categories.remove(id);
  }
}

class _Cooking implements CookingSessionRepository {
  _Cooking(this._s);
  final InMemoryStore _s;

  @override
  Future<CookingSession?> load() async => _s._session;

  @override
  Future<void> save(CookingSession session) async {
    _s._write();
    _s._session = session;
  }

  @override
  Future<void> clear() async {
    _s._write();
    _s._session = null;
  }
}

class _Data implements DataStore {
  _Data(this._s);
  final InMemoryStore _s;

  @override
  Future<BackupData> exportAll() async => BackupData(
    household:
        _s._household ?? const Household(id: 'household', name: 'Household'),
    persons: await _s.household.loadPersons(),
    recipes: await _s.recipes.loadAll(),
    mealPlan: await _s.plan.loadAll(),
    manualShoppingItems: await _s.shopping.loadManualItems(),
    shoppingChecks: _s._checks.toList(),
    pantry: await _s.shopping.loadPantry(),
    customCategories: await _s.settings.loadCustomCategories(),
    settings: Map<String, Object?>.of(_s._settings),
    cookingSession: _s._session,
  );

  @override
  Future<void> replaceAll(BackupData data) async {
    _s._write();
    _s._household = data.household;
    _s._persons
      ..clear()
      ..addEntries(data.persons.map((p) => MapEntry(p.id, p)));
    _s._recipes
      ..clear()
      ..addEntries(data.recipes.map((r) => MapEntry(r.id, r)));
    _s._entries
      ..clear()
      ..addEntries(data.mealPlan.map((e) => MapEntry(e.id, e)));
    _s._manual
      ..clear()
      ..addEntries(data.manualShoppingItems.map((i) => MapEntry(i.id, i)));
    _s._checks
      ..clear()
      ..addAll(data.shoppingChecks);
    _s._pantry
      ..clear()
      ..addEntries(data.pantry.map((i) => MapEntry(i.id, i)));
    _s._categories
      ..clear()
      ..addEntries(data.customCategories.map((c) => MapEntry(c.id, c)));
    _s._settings
      ..clear()
      ..addAll(data.settings);
    _s._session = data.cookingSession;
  }
}
