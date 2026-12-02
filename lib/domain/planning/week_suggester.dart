import 'dart:math';

import '../../core/week.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../recipes/ingredient_key.dart';
import 'recipe_availability.dart';

/// Eine freie Mahlzeit, für die ein Vorschlag gesucht wird.
class MealWish {
  const MealWish(this.date, this.slotId);

  final DateTime date;
  final String slotId;

  String get key => '${dateKey(date)}|$slotId';
}

/// Warum ein Rezept vorgeschlagen wird.
enum SuggestionReason { pantryFull, pantryPartial, favorite, quick, longAgo }

class MealSuggestion {
  const MealSuggestion({
    required this.wish,
    required this.recipe,
    this.reasons = const <SuggestionReason>[],
  });

  final MealWish wish;
  final Recipe recipe;
  final List<SuggestionReason> reasons;
}

/// Schlägt für freie Mahlzeiten einer Woche Rezepte vor: passend zur Mahlzeit,
/// mit Vorrang für das, was der Vorrat hergibt, für Favoriten und werktags für
/// Schnelles, und mit Abwechslung (nichts zweimal kurz hintereinander).
///
/// Die Auswahl nach Ernährungsformen der Personen geschieht vorher; hier zählt
/// nur, was übergeben wird. Bei gleichem [seed] ist das Ergebnis gleich.
class WeekSuggester {
  const WeekSuggester();

  static const Set<String> _breakfast = <String>{'fruhstuck', 'breakfast'};

  /// Mit diesen Tags ist ein Rezept keine Hauptmahlzeit.
  static const Set<String> _notMain = <String>{
    'fruhstuck',
    'breakfast',
    'dessert',
    'nachtisch',
    'kuchen',
    'geback',
    'snack',
    'getrank',
    'drink',
  };

  static const Set<String> _main = <String>{
    'mittag',
    'mittagessen',
    'lunch',
    'abendbrot',
    'abendessen',
    'dinner',
    'hauptgericht',
  };

  static const int _quickMinutes = 30;
  static const int _longAgoDays = 21;

  static Set<String> _tags(Recipe r) => <String>{
    for (final t in r.tags) IngredientKey.normalizeText(t),
  };

  /// Ob [recipe] zur Mahlzeit [slotId] passt. Zum Frühstück nur Rezepte mit
  /// dem Tag "frühstück"; mittags und abends nichts, was nur Frühstück,
  /// Nachtisch oder Snack ist.
  static bool fitsSlot(Recipe recipe, String slotId) {
    final tags = _tags(recipe);
    if (slotId == MealSlot.breakfast) return tags.any(_breakfast.contains);
    return tags.any(_main.contains) || !tags.any(_notMain.contains);
  }

  /// Je Wunsch höchstens ein Vorschlag, in der Reihenfolge der [wishes].
  ///
  /// [fixed] sind bereits gewählte Vorschläge (zählen für die Abwechslung);
  /// [rejected] schließt Paare `Wunsch-Schlüssel|Rezept-ID` aus.
  List<MealSuggestion> suggest({
    required List<MealWish> wishes,
    required Iterable<Recipe> recipes,
    required Iterable<PlannedMealEntry> planned,
    required Map<String, RecipeAvailability> availability,
    required int seed,
    List<MealSuggestion> fixed = const <MealSuggestion>[],
    Set<String> rejected = const <String>{},
  }) {
    final pool = recipes.toList()..sort((a, b) => a.id.compareTo(b.id));
    final uses = <String, List<DateTime>>{};
    for (final entry in planned) {
      uses.putIfAbsent(entry.recipeId, () => <DateTime>[]).add(entry.date);
    }
    final chosen = <String, List<DateTime>>{};
    for (final s in fixed) {
      chosen.putIfAbsent(s.recipe.id, () => <DateTime>[]).add(s.wish.date);
    }

    final result = <MealSuggestion>[];
    for (final wish in wishes) {
      final random = Random(seed ^ wish.key.hashCode);
      Recipe? best;
      var bestScore = double.negativeInfinity;
      for (final recipe in pool) {
        // Für jedes Rezept ziehen, damit ein Ausschluss die übrigen nicht
        // verschiebt.
        final jitter = random.nextDouble() * 1.2;
        if (!fitsSlot(recipe, wish.slotId)) continue;
        if (rejected.contains('${wish.key}|${recipe.id}')) continue;
        final score =
            jitter +
            _score(
              recipe,
              wish,
              availability[recipe.id] ?? RecipeAvailability.none,
              uses[recipe.id] ?? const <DateTime>[],
              chosen[recipe.id] ?? const <DateTime>[],
            );
        if (score > bestScore) {
          bestScore = score;
          best = recipe;
        }
      }
      if (best == null) continue;
      chosen.putIfAbsent(best.id, () => <DateTime>[]).add(wish.date);
      result.add(
        MealSuggestion(
          wish: wish,
          recipe: best,
          reasons: _reasons(
            best,
            wish,
            availability[best.id] ?? RecipeAvailability.none,
            uses[best.id] ?? const <DateTime>[],
          ),
        ),
      );
    }
    return result;
  }

  static double _score(
    Recipe recipe,
    MealWish wish,
    RecipeAvailability availability,
    List<DateTime> planned,
    List<DateTime> proposed,
  ) {
    var score = 0.0;
    if (recipe.favorite) score += 0.8;
    score += switch (availability.level) {
      AvailabilityLevel.full => 1.2,
      AvailabilityLevel.partial => 0.8 * availability.share,
      AvailabilityLevel.none => 0,
    };
    final minutes = recipe.totalMinutes;
    if (minutes != null) {
      final weekend = wish.date.weekday >= DateTime.saturday;
      if (!weekend && minutes <= _quickMinutes) score += 0.5;
      if (!weekend && minutes > 60) score -= 0.5;
      if (weekend && minutes > 45) score += 0.2;
    }
    // Abwechslung: kürzlich oder bald schon Geplantes und Gekochtes zurück.
    final nearest = _nearestUse(recipe, wish.date, planned);
    if (nearest != null) {
      if (nearest < 4) {
        score -= 3;
      } else if (nearest < 8) {
        score -= 1.5;
      } else if (nearest < 15) {
        score -= 0.5;
      }
    }
    for (final day in proposed) {
      score -= 4;
      if (_days(day, wish.date) <= 1) score -= 2;
    }
    return score;
  }

  /// Tage zum nächstgelegenen Planen oder letzten Kochen.
  static int? _nearestUse(Recipe recipe, DateTime date, List<DateTime> planned) {
    int? nearest;
    for (final day in <DateTime>[...planned, ?recipe.lastCookedAt]) {
      final distance = _days(day, date);
      if (nearest == null || distance < nearest) nearest = distance;
    }
    return nearest;
  }

  static int _days(DateTime a, DateTime b) => DateTime.utc(
    a.year,
    a.month,
    a.day,
  ).difference(DateTime.utc(b.year, b.month, b.day)).inDays.abs();

  static List<SuggestionReason> _reasons(
    Recipe recipe,
    MealWish wish,
    RecipeAvailability availability,
    List<DateTime> planned,
  ) {
    final minutes = recipe.totalMinutes;
    final nearest = _nearestUse(recipe, wish.date, planned);
    return <SuggestionReason>[
      if (availability.level == AvailabilityLevel.full)
        SuggestionReason.pantryFull,
      if (availability.level == AvailabilityLevel.partial)
        SuggestionReason.pantryPartial,
      if (recipe.favorite) SuggestionReason.favorite,
      if (minutes != null && minutes <= _quickMinutes) SuggestionReason.quick,
      if (nearest != null && nearest >= _longAgoDays) SuggestionReason.longAgo,
    ];
  }
}
