import '../../core/week.dart';
import '../models/catalog.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/shopping.dart';
import '../recipes/ingredient_key.dart';
import '../units/conversion_info.dart';
import '../units/quantity.dart';
import '../units/unit_converter.dart';
import 'expiry.dart';
import 'stock_planner.dart';

/// Ein einzelner Bedarf einer Zutat (aus einem Rezept-Ansatz).
class IngredientDemand {
  const IngredientDemand({
    required this.name,
    required this.quantity,
    required this.categoryId,
    this.conversion,
  });

  final String name;
  final Quantity quantity;
  final String categoryId;
  final ConversionInfo? conversion;
}

/// Aggregierter Bedarf einer Zutat in einer kompatiblen Einheit.
class AggregatedNeed {
  const AggregatedNeed({
    required this.key,
    required this.name,
    required this.quantity,
    required this.categoryId,
    required this.conversion,
  });

  /// `ingredientKey|unitId`
  final String key;
  final String name;
  final Quantity quantity;
  final String categoryId;
  final ConversionInfo? conversion;
}

class _Bucket {
  _Bucket(
    this.ingredientKey,
    this.name,
    this.categoryId,
    Quantity first,
    ConversionInfo? info,
  ) : unitId = first.unitId,
      amount = first.amount,
      conversion = info;

  final String ingredientKey;
  final String name;
  final String categoryId;
  String unitId;
  double amount;
  ConversionInfo? conversion;
  bool mixed = false;
}

/// Ergebnis der Einkaufslistenberechnung.
class ShoppingListResult {
  const ShoppingListResult({required this.lines});

  final List<ShoppingLine> lines;

  Map<String, List<ShoppingLine>> get byCategory {
    final result = <String, List<ShoppingLine>>{};
    for (final line in lines) {
      result.putIfAbsent(line.categoryId, () => <ShoppingLine>[]).add(line);
    }
    return result;
  }

  int get openCount => lines.where((l) => !l.checked).length;
}

/// Aggregiert Zutatenbedarf, berücksichtigt Bestände und bildet Warengruppen.
class ShoppingCalculator {
  const ShoppingCalculator({
    this.converter = const UnitConverter(),
    this.stockPlanner = const StockPlanner(),
  });

  final UnitConverter converter;
  final StockPlanner stockPlanner;

  /// Fasst Bedarfe gleicher Zutaten zusammen. Nur fachlich kompatible
  /// Einheiten werden addiert (g + kg, EL + ml, Zehe + Zehe); alles andere
  /// bleibt getrennt.
  List<AggregatedNeed> aggregate(Iterable<IngredientDemand> demands) {
    final buckets = <_Bucket>[];
    for (final demand in demands) {
      final key = IngredientKey.of(demand.name);
      if (key.isEmpty || demand.quantity.amount <= 0) continue;
      _Bucket? target;
      for (final b in buckets) {
        if (b.ingredientKey != key) continue;
        final info = _mergeInfo(b.conversion, demand.conversion);
        if (b.unitId == demand.quantity.unitId ||
            converter.areCompatible(
              demand.quantity.unitId,
              b.unitId,
              info: info,
            )) {
          target = b;
          break;
        }
      }
      if (target == null) {
        buckets.add(
          _Bucket(
            key,
            demand.name.trim(),
            demand.categoryId,
            demand.quantity,
            demand.conversion,
          ),
        );
        continue;
      }
      final info = _mergeInfo(target.conversion, demand.conversion);
      target.conversion = info;
      if (target.unitId == demand.quantity.unitId && !target.mixed) {
        target.amount += demand.quantity.amount;
      } else {
        final baseUnit = converter.baseUnitOf(target.unitId);
        if (!target.mixed && target.unitId != baseUnit) {
          target.amount =
              converter.convert(
                target.amount,
                target.unitId,
                baseUnit,
                info: info,
              ) ??
              target.amount;
          target.unitId = baseUnit;
        }
        target.mixed = true;
        final converted = converter.convert(
          demand.quantity.amount,
          demand.quantity.unitId,
          target.unitId,
          info: info,
        );
        target.amount += converted ?? 0;
      }
    }

    final needs = <AggregatedNeed>[];
    for (final b in buckets) {
      final raw = Quantity(roundAmount(b.amount), b.unitId);
      final q = converter.humanize(raw);
      needs.add(
        AggregatedNeed(
          key: '${b.ingredientKey}|${b.unitId}',
          name: b.name,
          quantity: q,
          categoryId: b.categoryId,
          conversion: b.conversion,
        ),
      );
    }
    return needs;
  }

  /// Zieht vorhandenen Vorrat vom Bedarf ab.
  List<AggregatedNeed> applyPantry(
    List<AggregatedNeed> needs,
    Iterable<PantryItem> pantry,
  ) {
    final remainingPantry = <PantryItem>[...pantry];
    final result = <AggregatedNeed>[];
    for (final need in needs) {
      final key = need.key.split('|').first;
      var amount = need.quantity.amount;
      for (var i = 0; i < remainingPantry.length && amount > 1e-9; i++) {
        final item = remainingPantry[i];
        if (IngredientKey.of(item.name) != key) continue;
        final info = _mergeInfo(need.conversion, item.conversion);
        final available = converter.convert(
          item.quantity.amount,
          item.quantity.unitId,
          need.quantity.unitId,
          info: info,
        );
        if (available == null || available <= 0) continue;
        final used = available < amount ? available : amount;
        amount -= used;
        // Verbrauchter Vorrat wird für weitere Zeilen nicht erneut genutzt.
        final usedInPantryUnit =
            converter.convert(
              used,
              need.quantity.unitId,
              item.quantity.unitId,
              info: info,
            ) ??
            item.quantity.amount;
        final left = item.quantity.amount - usedInPantryUnit;
        if (left <= 1e-9) {
          remainingPantry.removeAt(i);
          i--;
        } else {
          remainingPantry[i] = item.copyWith(
            quantity: Quantity(left, item.quantity.unitId),
          );
        }
      }
      if (amount <= 1e-9) continue;
      result.add(
        AggregatedNeed(
          key: need.key,
          name: need.name,
          quantity: converter.humanize(
            Quantity(roundAmount(amount), need.quantity.unitId),
          ),
          categoryId: need.categoryId,
          conversion: need.conversion,
        ),
      );
    }
    return result;
  }

  /// Berechnet die Einkaufsliste für die Woche ab [targetWeekStart].
  ///
  /// Die Bestandsfortschreibung beginnt mit der aktuellen Woche, damit Reste
  /// aus früheren Mahlzeiten (z. B. die zweite Pizza einer Packung) nicht
  /// verloren gehen.
  ShoppingListResult compute({
    required DateTime targetWeekStart,
    required DateTime today,
    required Iterable<PlannedMealEntry> entries,
    required Map<String, Recipe> recipes,
    required Map<String, int> slotOrder,
    Iterable<PantryItem> pantry = const <PantryItem>[],
    Iterable<ManualShoppingItem> manualItems = const <ManualShoppingItem>[],
    Set<ShoppingCheck> checks = const <ShoppingCheck>{},
    Map<String, int> categoryOrder = const <String, int>{},
  }) {
    final weekStart = startOfWeek(targetWeekStart);
    final weekEnd = endOfWeek(weekStart);
    final currentWeek = startOfWeek(today);
    final simulationStart = currentWeek.isBefore(weekStart)
        ? currentWeek
        : weekStart;

    final relevant = entries.where(
      (e) => !e.date.isBefore(simulationStart) && !e.date.isAfter(weekEnd),
    );
    final simulation = stockPlanner.simulate(
      entries: relevant,
      recipes: recipes,
      slotOrder: slotOrder,
    );

    final demands = <IngredientDemand>[];
    for (final consumption in simulation.entries) {
      final date = consumption.entry.date;
      if (date.isBefore(weekStart) || date.isAfter(weekEnd)) continue;
      if (!consumption.needsPurchase) continue;
      final recipe = recipes[consumption.entry.recipeId]!;
      for (final ingredient in recipe.ingredients) {
        demands.add(
          IngredientDemand(
            name: ingredient.name,
            quantity: Quantity(
              ingredient.amount * consumption.batches,
              ingredient.unitId,
            ),
            categoryId: ingredient.categoryId,
            conversion: ingredient.conversion,
          ),
        );
      }
    }

    // Was bis zum ersten Tag der Zielwoche (frühestens heute) abgelaufen ist,
    // deckt keinen Bedarf mehr.
    final usableFrom = weekStart.isAfter(today) ? weekStart : dateOnly(today);
    final needs = applyPantry(
      aggregate(demands),
      pantry.where((p) => Expiry.usableOn(p, usableFrom)),
    );
    final weekKey = dateKey(weekStart);
    final lines = <ShoppingLine>[
      for (final need in needs)
        ShoppingLine(
          key: need.key,
          name: need.name,
          quantity: need.quantity,
          categoryId: need.categoryId,
          source: ShoppingSource.auto,
          checked: checks.contains(
            ShoppingCheck(weekKey: weekKey, itemKey: need.key),
          ),
        ),
      for (final item in manualItems)
        ShoppingLine(
          key: 'manual:${item.id}',
          name: item.name,
          quantity: item.quantity,
          categoryId: item.categoryId,
          source: ShoppingSource.manual,
          checked: item.checked,
          manualId: item.id,
        ),
    ];

    lines.sort((a, b) {
      final byCategory = (categoryOrder[a.categoryId] ?? 999).compareTo(
        categoryOrder[b.categoryId] ?? 999,
      );
      if (byCategory != 0) return byCategory;
      if (a.source != b.source) {
        return a.source == ShoppingSource.auto ? -1 : 1;
      }
      return IngredientKey.normalizeText(
        a.name,
      ).compareTo(IngredientKey.normalizeText(b.name));
    });
    return ShoppingListResult(lines: lines);
  }

  ConversionInfo? _mergeInfo(ConversionInfo? a, ConversionInfo? b) {
    if (a == null || a.isEmpty) return b;
    return a.merge(b);
  }
}

/// Kategorie-Reihenfolge aus einer Liste von Warengruppen.
Map<String, int> categoryOrderOf(Iterable<FoodCategory> categories) =>
    <String, int>{for (final c in categories) c.id: c.sortOrder};

/// Slot-Reihenfolge aus einer Liste von Mahlzeitenslots.
Map<String, int> slotOrderOf(Iterable<MealSlot> slots) => <String, int>{
  for (final s in slots) s.id: s.sortOrder,
};
