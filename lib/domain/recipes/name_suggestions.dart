import '../models/recipe.dart';
import '../models/shopping.dart';
import 'ingredient_key.dart';

/// Woher ein Vorschlag stammt (bestimmt die Reihenfolge und das Symbol).
enum SuggestionKind { ingredient, earlier, recipe }

/// Ein Namensvorschlag für Vorrat und Einkaufsartikel.
class NameSuggestion {
  const NameSuggestion({
    required this.name,
    required this.kind,
    this.unitId,
    this.categoryId,
    this.weight = 1,
  });

  final String name;
  final SuggestionKind kind;

  /// Üblicherweise verwendete Einheit (aus den Rezepten bzw. früheren Einträgen).
  final String? unitId;

  /// Üblicherweise verwendete Warengruppe.
  final String? categoryId;

  /// Wie oft der Name vorkommt (häufige Namen zuerst).
  final int weight;
}

class _Candidate {
  _Candidate(this.name, this.kind);

  final String name;
  SuggestionKind kind;
  int weight = 0;
  final Map<String, int> units = <String, int>{};
  final Map<String, int> categories = <String, int>{};

  void add({String? unitId, String? categoryId}) {
    weight++;
    if (unitId != null) units.update(unitId, (v) => v + 1, ifAbsent: () => 1);
    if (categoryId != null) {
      categories.update(categoryId, (v) => v + 1, ifAbsent: () => 1);
    }
  }

  static String? _top(Map<String, int> counts) {
    String? best;
    var bestCount = 0;
    counts.forEach((key, count) {
      if (count > bestCount) {
        best = key;
        bestCount = count;
      }
    });
    return best;
  }

  NameSuggestion toSuggestion() => NameSuggestion(
    name: name,
    kind: kind,
    unitId: _top(units),
    categoryId: _top(categories),
    weight: weight,
  );
}

/// Sammelt Namensvorschläge aus den Zutaten der Rezepte, früheren Einträgen
/// (Vorrat, manuelle Artikel) und den Rezeptnamen und findet passende zur
/// Eingabe. Gleiche Zutaten in anderer Schreibweise ("Zwiebel", "Zwiebeln")
/// zählen als ein Vorschlag.
abstract final class NameSuggestions {
  static List<NameSuggestion> build({
    required Iterable<Recipe> recipes,
    Iterable<PantryItem> pantry = const <PantryItem>[],
    Iterable<ManualShoppingItem> manualItems = const <ManualShoppingItem>[],
  }) {
    final byKey = <String, _Candidate>{};
    _Candidate? take(String name, SuggestionKind kind) {
      final trimmed = name.trim();
      final key = IngredientKey.of(trimmed);
      if (key.isEmpty) return null;
      final existing = byKey[key];
      if (existing != null) {
        if (kind.index < existing.kind.index) existing.kind = kind;
        return existing;
      }
      return byKey[key] = _Candidate(trimmed, kind);
    }

    for (final recipe in recipes) {
      for (final ingredient in recipe.ingredients) {
        take(
          ingredient.name,
          SuggestionKind.ingredient,
        )?.add(unitId: ingredient.unitId, categoryId: ingredient.categoryId);
      }
    }
    for (final item in pantry) {
      take(
        item.name,
        SuggestionKind.earlier,
      )?.add(unitId: item.quantity.unitId);
    }
    for (final item in manualItems) {
      take(
        item.name,
        SuggestionKind.earlier,
      )?.add(unitId: item.quantity?.unitId, categoryId: item.categoryId);
    }
    for (final recipe in recipes) {
      take(recipe.name, SuggestionKind.recipe)?.weight++;
    }
    return <NameSuggestion>[for (final c in byKey.values) c.toSuggestion()];
  }

  /// Passende Vorschläge zur Eingabe [query], beste zuerst: Name beginnt mit der
  /// Eingabe, dann ein Wort im Namen, dann irgendwo enthalten. Innerhalb davon
  /// Zutaten vor früheren Einträgen vor Rezeptnamen, dann häufige zuerst. Eine
  /// Eingabe, die dem Namen schon entspricht, bringt keinen Vorschlag.
  static List<NameSuggestion> match(
    Iterable<NameSuggestion> all,
    String query, {
    int limit = 6,
  }) {
    final q = IngredientKey.normalizeText(query);
    if (q.isEmpty) return const <NameSuggestion>[];
    final scored = <(int, NameSuggestion)>[];
    for (final suggestion in all) {
      final n = IngredientKey.normalizeText(suggestion.name);
      if (n == q) continue;
      final int score;
      if (n.startsWith(q)) {
        score = 0;
      } else if (n.split(' ').any((w) => w.startsWith(q))) {
        score = 1;
      } else if (n.contains(q)) {
        score = 2;
      } else {
        continue;
      }
      scored.add((score, suggestion));
    }
    scored.sort((a, b) {
      final byScore = a.$1.compareTo(b.$1);
      if (byScore != 0) return byScore;
      final byKind = a.$2.kind.index.compareTo(b.$2.kind.index);
      if (byKind != 0) return byKind;
      final byWeight = b.$2.weight.compareTo(a.$2.weight);
      if (byWeight != 0) return byWeight;
      return IngredientKey.normalizeText(
        a.$2.name,
      ).compareTo(IngredientKey.normalizeText(b.$2.name));
    });
    return <NameSuggestion>[for (final s in scored.take(limit)) s.$2];
  }
}
