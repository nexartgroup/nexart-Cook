import '../models/catalog.dart';
import '../models/household.dart';
import '../models/recipe.dart';
import 'ingredient_key.dart';

enum RecipeSort { name, recentlyUpdated, recentlyCooked }

/// Kombinierbare Filter für die Rezeptsuche.
class RecipeFilter {
  const RecipeFilter({
    this.tags = const <String>{},
    this.dietIds = const <String>{},
    this.profiles = const <Person>[],
    this.favoritesOnly = false,
    this.maxMinutes,
  });

  static const RecipeFilter none = RecipeFilter();

  /// Rezept muss ALLE diese Tags tragen.
  final Set<String> tags;

  /// Rezept muss ALLE diese Ernährungsformen erfüllen.
  final Set<String> dietIds;

  /// Aktive Profilfilter: Das Rezept muss für ALLE Personen geeignet sein
  /// (deren Ernährungsformen erfüllen und keine Einschränkung enthalten).
  final List<Person> profiles;
  final bool favoritesOnly;
  final int? maxMinutes;

  bool get isEmpty =>
      tags.isEmpty &&
      dietIds.isEmpty &&
      profiles.isEmpty &&
      !favoritesOnly &&
      maxMinutes == null;

  RecipeFilter copyWith({
    Set<String>? tags,
    Set<String>? dietIds,
    List<Person>? profiles,
    bool? favoritesOnly,
    int? maxMinutes,
    bool clearMaxMinutes = false,
  }) => RecipeFilter(
    tags: tags ?? this.tags,
    dietIds: dietIds ?? this.dietIds,
    profiles: profiles ?? this.profiles,
    favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    maxMinutes: clearMaxMinutes ? null : (maxMinutes ?? this.maxMinutes),
  );
}

class _Entry {
  _Entry(Recipe r)
    : id = r.id,
      name = IngredientKey.normalizeText(r.name),
      displayName = r.name.toLowerCase(),
      ingredients = <String>[
        for (final i in r.ingredients) IngredientKey.normalizeText(i.name),
      ],
      tags = <String>[for (final t in r.tags) IngredientKey.normalizeText(t)],
      tagSet = r.tags.map((t) => t.toLowerCase()).toSet(),
      dietIds = r.dietIds,
      text = IngredientKey.normalizeText(
        <String>[
          r.description ?? '',
          r.source ?? '',
          r.notes ?? '',
          for (final s in r.steps) s.text,
        ].join(' '),
      ),
      favorite = r.favorite,
      minutes = r.totalMinutes,
      updatedAt = r.updatedAt,
      lastCookedAt = r.lastCookedAt;

  final String id;
  final String name;
  final String displayName;
  final List<String> ingredients;
  final List<String> tags;
  final Set<String> tagSet;
  final List<String> dietIds;
  final String text;
  final bool favorite;
  final int? minutes;
  final DateTime updatedAt;
  final DateTime? lastCookedAt;
}

/// Schneller lokaler Suchindex im Speicher (Name, Zutaten, Tags, Freitext).
///
/// Wird einmal aufgebaut und bei Rezeptänderungen neu erzeugt; die Suche
/// selbst läuft ohne Datenbankzugriff und ist auch bei tausenden Rezepten
/// schnell.
class RecipeSearchIndex {
  RecipeSearchIndex(Iterable<Recipe> recipes)
    : _entries = recipes.map(_Entry.new).toList(growable: false);

  final List<_Entry> _entries;

  int get length => _entries.length;

  /// Alle Tags des Bestands mit Häufigkeit (für Tag-Filter).
  Map<String, int> get tagCounts {
    final counts = <String, int>{};
    for (final e in _entries) {
      for (final t in e.tagSet) {
        counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    return counts;
  }

  /// Liefert Rezept-IDs in Ergebnisreihenfolge.
  List<String> search(
    String query, {
    RecipeFilter filter = RecipeFilter.none,
    RecipeSort sort = RecipeSort.name,
  }) {
    final tokens = IngredientKey.normalizeText(
      query,
    ).split(' ').where((t) => t.isNotEmpty).toList();
    final scored = <MapEntry<_Entry, int>>[];
    for (final entry in _entries) {
      if (!_matchesFilter(entry, filter)) continue;
      final score = _score(entry, tokens);
      if (score == null) continue;
      scored.add(MapEntry<_Entry, int>(entry, score));
    }
    scored.sort((a, b) {
      if (tokens.isNotEmpty) {
        final byScore = b.value.compareTo(a.value);
        if (byScore != 0) return byScore;
      }
      switch (sort) {
        case RecipeSort.name:
          break;
        case RecipeSort.recentlyUpdated:
          final byDate = b.key.updatedAt.compareTo(a.key.updatedAt);
          if (byDate != 0) return byDate;
        case RecipeSort.recentlyCooked:
          final aDate = a.key.lastCookedAt;
          final bDate = b.key.lastCookedAt;
          if (aDate != null || bDate != null) {
            if (aDate == null) return 1;
            if (bDate == null) return -1;
            final byDate = bDate.compareTo(aDate);
            if (byDate != 0) return byDate;
          }
      }
      return a.key.name.compareTo(b.key.name);
    });
    return <String>[for (final e in scored) e.key.id];
  }

  int? _score(_Entry e, List<String> tokens) {
    if (tokens.isEmpty) return 0;
    var total = 0;
    for (final token in tokens) {
      var best = 0;
      if (e.name.startsWith(token)) {
        best = 100;
      } else if (e.name.contains(token)) {
        best = 70;
      }
      if (best < 50 && e.ingredients.any((i) => i.contains(token))) best = 50;
      if (best < 40 && e.tags.any((t) => t.contains(token))) best = 40;
      if (best < 10 && e.text.contains(token)) best = 10;
      if (best == 0) return null; // jedes Suchwort muss irgendwo vorkommen
      total += best;
    }
    return total;
  }

  bool _matchesFilter(_Entry e, RecipeFilter f) {
    if (f.favoritesOnly && !e.favorite) return false;
    if (f.maxMinutes != null) {
      final m = e.minutes;
      if (m == null || m > f.maxMinutes!) return false;
    }
    for (final tag in f.tags) {
      if (!e.tagSet.contains(tag.toLowerCase())) return false;
    }
    for (final diet in f.dietIds) {
      if (!DietCatalog.satisfies(e.dietIds, diet)) return false;
    }
    for (final person in f.profiles) {
      for (final diet in person.dietIds) {
        if (!DietCatalog.satisfies(e.dietIds, diet)) return false;
      }
      for (final restriction in person.restrictions) {
        final key = IngredientKey.of(restriction);
        if (key.isEmpty) continue;
        if (e.name.contains(key)) return false;
        if (e.ingredients.any((i) => i.contains(key))) return false;
        if (e.tags.any((t) => t.contains(key))) return false;
      }
    }
    return true;
  }
}
