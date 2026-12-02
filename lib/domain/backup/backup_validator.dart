import '../models/catalog.dart';
import '../models/meal_plan.dart';
import '../recipes/recipe_validation.dart';
import '../units/unit_catalog.dart';
import 'backup_data.dart';

/// Prüft die Konsistenz eines gelesenen Backups, bevor irgendetwas in die
/// Datenbank geschrieben wird (Datenintegrität hat höchste Priorität).
class BackupValidator {
  const BackupValidator({
    RecipeValidator recipeValidator = const RecipeValidator(),
  }) : _recipeValidator = recipeValidator;

  final RecipeValidator _recipeValidator;

  /// Liefert eine Liste verständlicher Probleme; leer = konsistent.
  List<String> validate(BackupData data) {
    final issues = <String>[];

    if (data.household.id.isEmpty) issues.add('Haushalt ohne ID');

    void unique(String label, Iterable<String> ids) {
      final seen = <String>{};
      for (final id in ids) {
        if (id.isEmpty) issues.add('$label: leere ID');
        if (!seen.add(id)) issues.add('$label: doppelte ID "$id"');
      }
    }

    unique('Personen', data.persons.map((p) => p.id));
    unique('Rezepte', data.recipes.map((r) => r.id));
    unique('Wochenplan', data.mealPlan.map((e) => e.id));
    unique('Einkaufsliste', data.manualShoppingItems.map((i) => i.id));
    unique('Vorrat', data.pantry.map((i) => i.id));

    final personIds = data.persons.map((p) => p.id).toSet();
    final recipeIds = data.recipes.map((r) => r.id).toSet();
    final slotIds = MealSlot.defaults.map((s) => s.id).toSet();

    for (final person in data.persons) {
      if (person.householdId != data.household.id) {
        issues.add(
          'Person "${person.name}" gehört zu einem unbekannten Haushalt',
        );
      }
      if (person.name.trim().isEmpty) issues.add('Person ohne Namen');
    }

    for (var i = 0; i < data.recipes.length; i++) {
      final recipe = data.recipes[i];
      final result = _recipeValidator.validate(recipe);
      for (final error in result.errors) {
        issues.add(
          'Rezept "${recipe.name}" (Nr. ${i + 1}): ${error.code.name}'
          '${error.stepIndex != null ? ' in Schritt ${error.stepIndex! + 1}' : ''}',
        );
      }
    }

    for (final entry in data.mealPlan) {
      if (!recipeIds.contains(entry.recipeId)) {
        issues.add(
          'Wochenplan verweist auf unbekanntes Rezept "${entry.recipeId}"',
        );
      }
      if (!slotIds.contains(entry.slotId)) {
        issues.add(
          'Wochenplan verweist auf unbekannte Mahlzeit "${entry.slotId}"',
        );
      }
      for (final personId in entry.personIds) {
        if (!personIds.contains(personId)) {
          issues.add('Wochenplan verweist auf unbekannte Person "$personId"');
        }
      }
      if (!entry.quantity.isFinite || entry.quantity <= 0) {
        issues.add('Wochenplan enthält eine ungültige Menge');
      }
    }

    for (final item in data.manualShoppingItems) {
      if (item.name.trim().isEmpty) issues.add('Einkaufsartikel ohne Namen');
      final q = item.quantity;
      if (q != null &&
          (!q.amount.isFinite ||
              q.amount <= 0 ||
              !UnitCatalog.isValid(q.unitId))) {
        issues.add('Einkaufsartikel "${item.name}" hat eine ungültige Menge');
      }
    }

    for (final item in data.pantry) {
      if (item.name.trim().isEmpty) issues.add('Vorratsartikel ohne Namen');
      final q = item.quantity;
      if (!q.amount.isFinite ||
          q.amount <= 0 ||
          !UnitCatalog.isValid(q.unitId)) {
        issues.add('Vorratsartikel "${item.name}" hat eine ungültige Menge');
      }
    }
    return issues;
  }

  /// Bereinigt weiche Referenzen (fehlende Bilder, unbekannte Warengruppen,
  /// Kochvorgang eines nicht vorhandenen Rezepts), ohne Daten zu erfinden.
  BackupData normalize(BackupData data) {
    final imageIds = data.images.map((i) => i.id).toSet();
    final categoryIds = <String>{
      ...FoodCategory.defaults.map((c) => c.id),
      ...data.customCategories.map((c) => c.id),
    };
    final recipeById = {for (final r in data.recipes) r.id: r};

    final recipes = data.recipes
        .map((r) {
          final hasImage = r.imageId != null && imageIds.contains(r.imageId);
          final ingredients = r.ingredients
              .map(
                (i) => categoryIds.contains(i.categoryId)
                    ? i
                    : i.copyWith(categoryId: FoodCategory.other),
              )
              .toList(growable: false);
          return r.copyWith(
            clearImage: r.imageId != null && !hasImage,
            ingredients: ingredients,
          );
        })
        .toList(growable: false);

    final persons = data.persons
        .map(
          (p) => p.imageId != null && !imageIds.contains(p.imageId)
              ? p.copyWith(clearImage: true)
              : p,
        )
        .toList(growable: false);

    final manual = data.manualShoppingItems
        .map(
          (i) => categoryIds.contains(i.categoryId)
              ? i
              : i.copyWith(categoryId: FoodCategory.other),
        )
        .toList(growable: false);

    final session = data.cookingSession;
    final keepSession =
        session != null &&
        recipeById[session.recipeId] != null &&
        session.stepIndex >= 0 &&
        session.stepIndex < recipeById[session.recipeId]!.steps.length;

    return BackupData(
      household: data.household,
      persons: persons,
      recipes: recipes,
      mealPlan: data.mealPlan,
      manualShoppingItems: manual,
      shoppingChecks: data.shoppingChecks,
      pantry: data.pantry,
      customCategories: data.customCategories,
      settings: data.settings,
      cookingSession: keepSession ? session : null,
      images: data.images,
    );
  }
}
