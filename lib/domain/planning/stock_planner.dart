import '../models/meal_plan.dart';
import '../models/recipe.dart';

/// Ergebnis der Bestandsberechnung für einen geplanten Eintrag.
class EntryConsumption {
  const EntryConsumption({
    required this.entry,
    required this.unitsRequested,
    required this.unitsFromStock,
    required this.batches,
    required this.stockBefore,
    required this.stockAfter,
  });

  final PlannedMealEntry entry;

  /// Geplante Verbrauchsmenge (in Einheiten der Rezeptmenge).
  final double unitsRequested;

  /// Aus vorhandenem Bestand gedeckter Teil.
  final double unitsFromStock;

  /// Neu zu beschaffende bzw. zuzubereitende Ansätze des Rezepts
  /// (im Modus `proportional` auch gebrochen).
  final double batches;

  final double stockBefore;
  final double stockAfter;

  bool get needsPurchase => batches > 1e-9;
}

class StockSimulation {
  const StockSimulation({required this.entries, required this.finalStock});

  /// In chronologischer Reihenfolge.
  final List<EntryConsumption> entries;

  /// Restbestand je Rezept am Ende der Simulation.
  final Map<String, double> finalStock;

  EntryConsumption? forEntry(String entryId) {
    for (final e in entries) {
      if (e.entry.id == entryId) return e;
    }
    return null;
  }
}

/// Kernlogik der Bestandsfortschreibung (Anforderung 18):
///
///   Einkaufsbedarf = geplanter Bedarf − verfügbarer Bestand
///
/// Ein Rezept liefert pro Ansatz `yieldAmount` Einheiten (TK-Pizza: 1 Packung
/// = 2 Pizzen). Wird eine Einheit verbraucht, bleibt der Rest als Bestand für
/// spätere Mahlzeiten erhalten. Erst wenn der Bestand nicht mehr reicht, wird
/// ein weiterer Ansatz fällig – der Einkauf entsteht also NICHT durch bloßes
/// Aufsummieren aller geplanten Mengen.
class StockPlanner {
  const StockPlanner();

  static const double _epsilon = 1e-9;

  /// Sortiert Einträge chronologisch: Datum, Slot-Reihenfolge, Position.
  static List<PlannedMealEntry> sortEntries(
    Iterable<PlannedMealEntry> entries,
    Map<String, int> slotOrder,
  ) {
    final list = entries.toList();
    list.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      final bySlot = (slotOrder[a.slotId] ?? 999).compareTo(
        slotOrder[b.slotId] ?? 999,
      );
      if (bySlot != 0) return bySlot;
      final byPos = a.position.compareTo(b.position);
      if (byPos != 0) return byPos;
      return a.id.compareTo(b.id);
    });
    return list;
  }

  StockSimulation simulate({
    required Iterable<PlannedMealEntry> entries,
    required Map<String, Recipe> recipes,
    required Map<String, int> slotOrder,
  }) {
    final stock = <String, double>{};
    final results = <EntryConsumption>[];

    for (final entry in sortEntries(entries, slotOrder)) {
      final recipe = recipes[entry.recipeId];
      if (recipe == null) continue;
      final quantity = entry.quantity.isFinite && entry.quantity > 0
          ? entry.quantity
          : 0.0;
      final yieldAmount = recipe.yieldAmount > 0 ? recipe.yieldAmount : 1.0;
      final before = stock[recipe.id] ?? 0.0;

      if (recipe.scalingMode == ScalingMode.proportional) {
        results.add(
          EntryConsumption(
            entry: entry,
            unitsRequested: quantity,
            unitsFromStock: 0,
            batches: quantity / yieldAmount,
            stockBefore: 0,
            stockAfter: 0,
          ),
        );
        continue;
      }

      double fromStock;
      double batches;
      double after;
      if (before + _epsilon >= quantity) {
        fromStock = quantity;
        batches = 0;
        after = (before - quantity).clamp(0.0, double.infinity);
      } else {
        fromStock = before;
        final need = quantity - before;
        batches = (need / yieldAmount - _epsilon).ceilToDouble();
        if (batches < 1) batches = 1;
        after = batches * yieldAmount - need;
        if (after < _epsilon) after = 0;
      }
      stock[recipe.id] = after;
      results.add(
        EntryConsumption(
          entry: entry,
          unitsRequested: quantity,
          unitsFromStock: fromStock,
          batches: batches,
          stockBefore: before,
          stockAfter: after,
        ),
      );
    }
    return StockSimulation(entries: results, finalStock: stock);
  }
}
