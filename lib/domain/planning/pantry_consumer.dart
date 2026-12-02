import '../models/recipe.dart';
import '../models/shopping.dart';
import '../recipes/ingredient_key.dart';
import '../units/conversion_info.dart';
import '../units/quantity.dart';
import '../units/unit_converter.dart';

/// Änderung eines Vorratseintrags durch das Kochen.
class PantryChange {
  const PantryChange({required this.before, required this.after});

  final PantryItem before;

  /// `null`, wenn der Eintrag aufgebraucht ist und entfällt.
  final PantryItem? after;
}

/// Was beim Kochen aus dem Vorrat verbraucht wurde.
class PantryUsage {
  const PantryUsage(this.changes);

  static const PantryUsage none = PantryUsage(<PantryChange>[]);

  final List<PantryChange> changes;

  bool get isEmpty => changes.isEmpty;

  /// Anzahl der betroffenen Vorratseinträge.
  int get count => changes.length;

  /// Namen der betroffenen Einträge (für Hinweise).
  List<String> get names => <String>[for (final c in changes) c.before.name];

  /// Der Vorrat [pantry] nach diesen Änderungen (aufgebrauchte Einträge fehlen).
  List<PantryItem> applyTo(Iterable<PantryItem> pantry) {
    final byId = <String, PantryChange>{
      for (final c in changes) c.before.id: c,
    };
    return <PantryItem>[
      for (final item in pantry)
        if (!byId.containsKey(item.id))
          item
        else if (byId[item.id]!.after != null)
          byId[item.id]!.after!,
    ];
  }
}

/// Zieht die Zutaten eines gekochten Gerichts vom Vorrat ab.
///
/// Zutat und Eintrag gehören zusammen, wenn der Zutatenschlüssel gleich ist
/// ([IngredientKey]) und die Einheiten ineinander umgerechnet werden können
/// (g und kg, nicht Stück und g). Reicht der Vorrat nicht, wird er aufgebraucht;
/// was darüber hinausgeht, fehlt eben (der Vorrat wird nie negativ).
class PantryConsumer {
  const PantryConsumer({this.converter = const UnitConverter()});

  final UnitConverter converter;

  /// Berechnet die Änderungen, ohne etwas zu speichern. [ingredients] sind die
  /// bereits auf die gekochte Menge umgerechneten Zutaten.
  PantryUsage consume({
    required Iterable<PantryItem> pantry,
    required Iterable<Ingredient> ingredients,
  }) {
    final current = <String, PantryItem>{for (final p in pantry) p.id: p};
    final before = <String, PantryItem>{};
    for (final ingredient in ingredients) {
      _take(current, ingredient, before);
    }
    return PantryUsage(<PantryChange>[
      for (final entry in before.entries)
        PantryChange(before: entry.value, after: current[entry.key]),
    ]);
  }

  /// Welcher Anteil (0 bis 1) der Menge von [ingredient] aus [pantry] gedeckt
  /// wäre. Der Vorrat bleibt unverändert.
  double covered(Iterable<PantryItem> pantry, Ingredient ingredient) {
    if (!ingredient.amount.isFinite || ingredient.amount <= 0) return 0;
    final current = <String, PantryItem>{for (final p in pantry) p.id: p};
    final missing = _take(current, ingredient, <String, PantryItem>{});
    final share = 1 - missing / ingredient.amount;
    return share.clamp(0.0, 1.0);
  }

  /// Zieht [ingredient] aus [current] ab (verändert die Map) und liefert die
  /// Menge, die nicht gedeckt war. [before] merkt sich den ersten Stand jedes
  /// berührten Eintrags.
  double _take(
    Map<String, PantryItem> current,
    Ingredient ingredient,
    Map<String, PantryItem> before,
  ) {
    if (!ingredient.amount.isFinite || ingredient.amount <= 0) return 0;
    final key = IngredientKey.of(ingredient.name);
    if (key.isEmpty) return 0;
    var remaining = ingredient.amount; // in der Einheit der Zutat
    // Was zuerst verdirbt, wird zuerst verbraucht.
    for (final id in _oldestFirst(current)) {
      if (remaining <= 1e-9) break;
      final item = current[id]!;
      if (IngredientKey.of(item.name) != key) continue;
      final info = _mergeInfo(ingredient.conversion, item.conversion);
      final available = converter.convert(
        item.quantity.amount,
        item.quantity.unitId,
        ingredient.unitId,
        info: info,
      );
      if (available == null || available <= 1e-9) continue;
      final used = available < remaining ? available : remaining;
      remaining -= used;
      final usedInPantryUnit =
          converter.convert(
            used,
            ingredient.unitId,
            item.quantity.unitId,
            info: info,
          ) ??
          item.quantity.amount;
      final left = item.quantity.amount - usedInPantryUnit;
      before.putIfAbsent(id, () => item);
      if (left <= 1e-9) {
        current.remove(id);
      } else {
        current[id] = item.copyWith(
          quantity: Quantity(roundAmount(left), item.quantity.unitId),
        );
      }
    }
    return remaining < 1e-9 ? 0 : remaining;
  }

  /// Einträge mit der nächsten Haltbarkeit zuerst, ohne Angabe zuletzt, sonst
  /// in der bisherigen Reihenfolge.
  static List<String> _oldestFirst(Map<String, PantryItem> items) {
    final indexed = <(int, PantryItem)>[
      for (final (i, item) in items.values.indexed) (i, item),
    ];
    indexed.sort((a, b) {
      final x = a.$2.expiresOn;
      final y = b.$2.expiresOn;
      if (x != null && y != null && x != y) return x.compareTo(y);
      if (x == null && y != null) return 1;
      if (x != null && y == null) return -1;
      return a.$1 - b.$1;
    });
    return <String>[for (final e in indexed) e.$2.id];
  }

  ConversionInfo? _mergeInfo(ConversionInfo? a, ConversionInfo? b) {
    if (a == null || a.isEmpty) return b;
    return a.merge(b);
  }
}
