import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/shopping.dart';
import '../recipes/ingredient_key.dart';
import 'expiry.dart';
import 'pantry_consumer.dart';
import 'stock_planner.dart';

/// Wie gut ein Rezept mit dem noch freien Vorrat zubereitet werden kann.
enum AvailabilityLevel { full, partial, none }

/// Bewertung eines Rezepts gegen den freien Vorrat (siehe
/// [AvailabilityPlanner]).
class RecipeAvailability {
  const RecipeAvailability({
    required this.level,
    required this.available,
    required this.total,
    this.missing = const <String>[],
  });

  static const RecipeAvailability none = RecipeAvailability(
    level: AvailabilityLevel.none,
    available: 0,
    total: 0,
  );

  final AvailabilityLevel level;

  /// Zutaten, die vollständig aus dem freien Vorrat kommen.
  final int available;

  /// Zutaten des Rezepts (mit Menge).
  final int total;

  /// Namen der Zutaten, die nicht (ganz) vorhanden sind.
  final List<String> missing;

  /// Anteil der vorhandenen Zutaten (0 bis 1).
  double get share => total == 0 ? 0 : available / total;
}

/// Schlägt Rezepte nach Vorrat vor: zuerst die, für die alles da ist, danach
/// teilweise machbare, dann der Rest.
///
/// "Frei" ist der Vorrat, den die bereits geplanten Mahlzeiten (ab heute)
/// nicht schon verbrauchen: die Planung wird chronologisch durchgerechnet und
/// zieht ihren Bedarf vom Vorrat ab, nur was übrig bleibt, steht für neue
/// Gerichte zur Verfügung.
class AvailabilityPlanner {
  const AvailabilityPlanner({
    this.consumer = const PantryConsumer(),
    this.stockPlanner = const StockPlanner(),
  });

  final PantryConsumer consumer;
  final StockPlanner stockPlanner;

  /// Vorrat nach Abzug des Bedarfs aller Einträge ab [from] (Tag, ohne
  /// Uhrzeit). Was an diesem Tag schon abgelaufen ist, zählt nicht mit.
  List<PantryItem> freePantry({
    required Iterable<PantryItem> pantry,
    required Iterable<PlannedMealEntry> entries,
    required Map<String, Recipe> recipes,
    required Map<String, int> slotOrder,
    required DateTime from,
  }) {
    final day = DateTime(from.year, from.month, from.day);
    final simulation = stockPlanner.simulate(
      entries: entries.where((e) => !e.date.isBefore(day)),
      recipes: recipes,
      slotOrder: slotOrder,
    );
    var current = <PantryItem>[
      for (final item in pantry)
        if (Expiry.usableOn(item, day)) item,
    ];
    for (final consumption in simulation.entries) {
      if (!consumption.needsPurchase) continue;
      final recipe = recipes[consumption.entry.recipeId];
      if (recipe == null) continue;
      final usage = consumer.consume(
        pantry: current,
        ingredients: <Ingredient>[
          for (final i in recipe.ingredients)
            i.copyWith(amount: i.amount * consumption.batches),
        ],
      );
      if (!usage.isEmpty) current = usage.applyTo(current);
    }
    return current;
  }

  /// Bewertet [recipe] (eine Portionsmenge laut Rezept) gegen [free].
  RecipeAvailability assess(Recipe recipe, Iterable<PantryItem> free) {
    var total = 0;
    var available = 0;
    var touched = 0;
    final missing = <String>[];
    for (final ingredient in recipe.ingredients) {
      if (ingredient.amount <= 0 || IngredientKey.of(ingredient.name).isEmpty) {
        continue;
      }
      total++;
      final share = consumer.covered(free, ingredient);
      if (share >= 0.999) {
        available++;
        touched++;
      } else {
        if (share > 0.001) touched++;
        missing.add(ingredient.name.trim());
      }
    }
    if (total == 0) return RecipeAvailability.none;
    final level = available == total
        ? AvailabilityLevel.full
        : touched > 0
        ? AvailabilityLevel.partial
        : AvailabilityLevel.none;
    return RecipeAvailability(
      level: level,
      available: available,
      total: total,
      missing: missing,
    );
  }

  /// Bewertung für alle [recipes] in einem Zug (Schlüssel = Rezept-ID).
  Map<String, RecipeAvailability> assessAll({
    required Iterable<Recipe> recipes,
    required Iterable<PantryItem> pantry,
    required Iterable<PlannedMealEntry> entries,
    required Map<String, Recipe> recipeMap,
    required Map<String, int> slotOrder,
    required DateTime today,
  }) {
    final free = freePantry(
      pantry: pantry,
      entries: entries,
      recipes: recipeMap,
      slotOrder: slotOrder,
      from: today,
    );
    return <String, RecipeAvailability>{
      for (final r in recipes) r.id: assess(r, free),
    };
  }

  /// Ordnet [recipes] (in der Reihenfolge der Suche) um: erst alles da, dann
  /// teilweise (mehr Vorhandenes zuerst), dann der Rest. Innerhalb einer Stufe
  /// bleibt die Reihenfolge der Suche.
  static List<Recipe> rank(
    Iterable<Recipe> recipes,
    Map<String, RecipeAvailability> availability,
  ) {
    RecipeAvailability of(Recipe r) =>
        availability[r.id] ?? RecipeAvailability.none;
    final list = recipes.toList();
    final indexed = <(int, Recipe)>[
      for (var i = 0; i < list.length; i++) (i, list[i]),
    ];
    indexed.sort((a, b) {
      final la = of(a.$2);
      final lb = of(b.$2);
      final byLevel = la.level.index.compareTo(lb.level.index);
      if (byLevel != 0) return byLevel;
      if (la.level == AvailabilityLevel.partial) {
        final byShare = lb.share.compareTo(la.share);
        if (byShare != 0) return byShare;
      }
      return a.$1.compareTo(b.$1);
    });
    return <Recipe>[for (final e in indexed) e.$2];
  }
}
