import '../../core/ids.dart';
import '../../core/week.dart';
import '../models/household.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../recipes/ingredient_key.dart';
import 'recipe_exchange.dart';
import 'week_exchange.dart';

/// Eine Mahlzeit, wie sie übernommen würde.
class ImportedMeal {
  const ImportedMeal({
    required this.entry,
    required this.recipe,
    this.isNew = false,
  });

  final PlannedMealEntry entry;
  final Recipe recipe;

  /// Das Rezept kommt neu in die Sammlung.
  final bool isNew;
}

/// Was beim Übernehmen einer geteilten Woche geschieht.
class WeekImportPlan {
  const WeekImportPlan({
    required this.meals,
    required this.newRecipes,
    required this.removeEntryIds,
    required this.alreadyPlanned,
    required this.unreadable,
  });

  /// Neue Einträge, nach Tag und Mahlzeit.
  final List<ImportedMeal> meals;
  final List<ImportedRecipe> newRecipes;

  /// Einträge, die beim Ersetzen weichen.
  final List<String> removeEntryIds;

  /// Mahlzeiten, die schon genau so geplant sind.
  final int alreadyPlanned;

  /// Mahlzeiten, deren Rezept sich nicht übernehmen lässt.
  final int unreadable;
}

/// Plant das Übernehmen einer geteilten Woche, ohne etwas zu speichern.
class WeekImporter {
  const WeekImporter();

  /// Ein vorhandenes Rezept mit gleichem Namen, gleicher Menge und gleichen
  /// Zutaten (die Zubereitung darf sich unterscheiden).
  static Recipe? findSame(Recipe incoming, Iterable<Recipe> library) {
    final signature = _signature(incoming);
    for (final recipe in library) {
      if (_signature(recipe) == signature) return recipe;
    }
    return null;
  }

  static String _signature(Recipe r) {
    final ingredients = <String>[
      for (final i in r.ingredients)
        '${IngredientKey.of(i.name)}:${i.amount}:${i.unitId}',
    ]..sort();
    return '${IngredientKey.normalizeText(r.name)}|'
        '${r.yieldQuantity.amount}:${r.yieldQuantity.unitId}|'
        '${ingredients.join(',')}';
  }

  /// Verteilt die Mahlzeiten von [week] auf die Woche ab [targetWeek]. Mit
  /// [replace] weichen vorhandene Einträge der betroffenen Mahlzeiten, sonst
  /// kommen die geteilten dazu.
  WeekImportPlan plan({
    required SharedWeek week,
    required DateTime targetWeek,
    required Iterable<Recipe> library,
    required Iterable<PlannedMealEntry> existing,
    required Iterable<Person> persons,
    required Set<String> slotIds,
    bool replace = false,
  }) {
    final start = startOfWeek(targetWeek);
    final byName = <String, String>{
      for (final p in persons) IngredientKey.normalizeText(p.name): p.id,
    };
    final everyone = <String>[
      for (final p in persons)
        if (p.active) p.id,
    ];
    final libraryList = library.toList();
    final targets = <String, Recipe>{};
    final news = <String, ImportedRecipe>{};
    var unreadable = 0;

    final wanted = <(SharedMeal, DateTime, String, Recipe)>[];
    for (final meal in week.meals) {
      var recipe = targets[meal.recipeKey];
      if (recipe == null) {
        final shared = week.recipes[meal.recipeKey];
        if (shared == null) {
          unreadable++;
          continue;
        }
        final same = findSame(shared.recipe, libraryList);
        if (same == null && !shared.isImportable) {
          unreadable++;
          continue;
        }
        recipe = same ?? shared.recipe;
        if (same == null) news[meal.recipeKey] = shared;
        targets[meal.recipeKey] = recipe;
      }
      final slot = slotIds.contains(meal.slotId)
          ? meal.slotId
          : MealSlot.dinner;
      wanted.add((meal, addDays(start, meal.day), slot, recipe));
    }

    final slotsTouched = <String>{
      for (final w in wanted) '${dateKey(w.$2)}|${w.$3}',
    };
    final inSlots = <PlannedMealEntry>[
      for (final e in existing)
        if (slotsTouched.contains('${dateKey(e.date)}|${e.slotId}')) e,
    ];
    final kept = replace ? const <PlannedMealEntry>[] : inSlots;

    final result = <ImportedMeal>[];
    final usedNew = <String>{};
    var alreadyPlanned = 0;
    for (final (meal, date, slot, recipe) in wanted) {
      final same = kept.any(
        (e) =>
            isSameDay(e.date, date) &&
            e.slotId == slot &&
            e.recipeId == recipe.id,
      );
      if (same) {
        alreadyPlanned++;
        continue;
      }
      final positions = <int>[
        for (final e in kept)
          if (isSameDay(e.date, date) && e.slotId == slot) e.position,
        for (final m in result)
          if (isSameDay(m.entry.date, date) && m.entry.slotId == slot)
            m.entry.position,
      ];
      final matched = <String>[
        for (final name in meal.persons)
          ?byName[IngredientKey.normalizeText(name)],
      ];
      final isNew = news.containsKey(meal.recipeKey);
      if (isNew) usedNew.add(meal.recipeKey);
      result.add(
        ImportedMeal(
          recipe: recipe,
          isNew: isNew,
          entry: PlannedMealEntry(
            id: generateId(),
            date: date,
            slotId: slot,
            recipeId: recipe.id,
            quantity: meal.quantity,
            // Unbekannte Namen: dann essen alle aktiven mit.
            personIds: matched.isNotEmpty || meal.persons.isEmpty
                ? matched
                : everyone,
            position: positions.isEmpty
                ? 0
                : positions.reduce((a, b) => a > b ? a : b) + 1,
          ),
        ),
      );
    }
    result.sort((a, b) {
      final byDate = a.entry.date.compareTo(b.entry.date);
      if (byDate != 0) return byDate;
      return _slotRank(a.entry.slotId).compareTo(_slotRank(b.entry.slotId));
    });
    return WeekImportPlan(
      meals: result,
      newRecipes: <ImportedRecipe>[for (final key in usedNew) news[key]!],
      removeEntryIds: replace
          ? <String>[for (final e in inSlots) e.id]
          : const <String>[],
      alreadyPlanned: alreadyPlanned,
      unreadable: unreadable,
    );
  }

  static int _slotRank(String slot) {
    final i = MealSlot.defaults.indexWhere((s) => s.id == slot);
    return i < 0 ? MealSlot.defaults.length : i;
  }
}
