import '../../core/week.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/shopping.dart';
import '../recipes/ingredient_key.dart';
import 'expiry.dart';
import 'recipe_availability.dart';

/// Ein Rezept, mit dem sich bald Fälliges verbrauchen lässt.
class LeftoverIdea {
  const LeftoverIdea({required this.recipe, required this.uses});

  final Recipe recipe;

  /// Die bald fälligen Einträge, die es verbraucht, das Dringendste zuerst.
  final List<PantryItem> uses;
}

/// Findet, was vom Vorrat zu verfallen droht, und Rezepte, die es verbrauchen.
class LeftoverPlanner {
  const LeftoverPlanner({this.planner = const AvailabilityPlanner()});

  final AvailabilityPlanner planner;

  /// Ob [recipe] die Zutat des Eintrags [item] enthält. Menge und Einheit
  /// zählen hier nicht: "1 Packung Sahne" passt auch zu "200 ml Sahne".
  static bool uses(Recipe recipe, PantryItem item) {
    final key = IngredientKey.of(item.name);
    if (key.isEmpty) return false;
    return recipe.ingredients.any((i) => IngredientKey.of(i.name) == key);
  }

  /// Bald fällige, noch gute Einträge, die von den bis zu ihrem Datum geplanten
  /// Mahlzeiten nicht aufgebraucht werden; die Menge ist der Rest. Das
  /// Dringendste zuerst.
  List<PantryItem> atRisk({
    required Iterable<PantryItem> pantry,
    required Iterable<PlannedMealEntry> entries,
    required Map<String, Recipe> recipes,
    required Map<String, int> slotOrder,
    required DateTime today,
  }) {
    final day = dateOnly(today);
    final result = <PantryItem>[];
    for (final item in Expiry.due(pantry, day)) {
      if (!Expiry.usableOn(item, day)) continue;
      final until = <PlannedMealEntry>[
        for (final e in entries)
          if (!e.date.isBefore(day) && !e.date.isAfter(item.expiresOn!)) e,
      ];
      if (_plannedInOtherUnit(item, until, recipes)) continue;
      final free = planner.freePantry(
        pantry: pantry,
        entries: until,
        recipes: recipes,
        slotOrder: slotOrder,
        from: day,
      );
      for (final rest in free) {
        if (rest.id == item.id) result.add(rest);
      }
    }
    return result;
  }

  /// Ob eine der Mahlzeiten die Zutat in einer Einheit braucht, die sich nicht
  /// verrechnen lässt (Packung und ml). Dann gilt der Eintrag als eingeplant.
  bool _plannedInOtherUnit(
    PantryItem item,
    List<PlannedMealEntry> entries,
    Map<String, Recipe> recipes,
  ) {
    final key = IngredientKey.of(item.name);
    for (final entry in entries) {
      for (final i in recipes[entry.recipeId]?.ingredients ?? <Ingredient>[]) {
        if (i.amount <= 0 || IngredientKey.of(i.name) != key) continue;
        if (planner.consumer.covered(<PantryItem>[item], i) <= 0) return true;
      }
    }
    return false;
  }

  /// Bis zu [limit] Rezepte, die möglichst viel und möglichst Dringendes aus
  /// [atRisk] verbrauchen; bei Gleichstand zählt, wie viel sonst schon da ist,
  /// dann Favoriten, dann der Name.
  List<LeftoverIdea> ideas({
    required Iterable<Recipe> recipes,
    required List<PantryItem> atRisk,
    required Map<String, RecipeAvailability> availability,
    required DateTime today,
    int limit = 3,
  }) {
    final scored = <(double, LeftoverIdea)>[];
    for (final recipe in recipes) {
      final used = <PantryItem>[
        for (final item in atRisk)
          if (uses(recipe, item)) item,
      ];
      if (used.isEmpty) continue;
      var score = 0.0;
      for (final item in used) {
        score += Expiry.stateOf(item, today) == ExpiryState.urgent ? 15 : 10;
      }
      score += 5 * (availability[recipe.id]?.share ?? 0);
      if (recipe.favorite) score += 1;
      scored.add((score, LeftoverIdea(recipe: recipe, uses: used)));
    }
    scored.sort((a, b) {
      final byScore = b.$1.compareTo(a.$1);
      if (byScore != 0) return byScore;
      return a.$2.recipe.name.toLowerCase().compareTo(
        b.$2.recipe.name.toLowerCase(),
      );
    });
    return <LeftoverIdea>[for (final s in scored.take(limit)) s.$2];
  }
}
