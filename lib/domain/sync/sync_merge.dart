import 'dart:convert';

import '../../core/json_utils.dart';
import '../recipes/ingredient_key.dart';
import '../units/quantity.dart';
import 'sync_data.dart';

/// Führt zwei Bestände zusammen, anhand des Standes beim letzten Abgleich
/// ([base]):
///
/// * Hat nur eine Seite einen Datensatz geändert oder gelöscht, gilt das.
/// * Ändern gewinnt gegen Löschen.
/// * Haben beide geändert, gilt beim Rezept die neuere Fassung; sonst wird Feld
///   für Feld zusammengeführt (im Zweifel die lokale Seite). Beim Vorrat
///   addieren sich die Änderungen der Menge.
/// * Auf beiden Seiten neu Angelegtes, das dasselbe meint (gleiches Rezept,
///   gleiche Person, gleiche Mahlzeit …), wird zu einem Datensatz.
///
/// Ohne [base] (erster Abgleich) wird nichts gelöscht.
class SyncMerger {
  const SyncMerger();

  SyncData merge({
    required SyncData local,
    required SyncData remote,
    SyncData? base,
  }) {
    final aligned = _align(local, remote, base);
    final result = <SyncKind, Map<String, JsonMap>>{};
    for (final kind in SyncKind.values) {
      final l = local.of(kind);
      final r = aligned.of(kind);
      final b = base?.of(kind) ?? const <String, JsonMap>{};
      result[kind] = <String, JsonMap>{
        for (final id in <String>{...l.keys, ...r.keys})
          id: ?_record(kind, l[id], r[id], b[id]),
      };
    }
    _repairReferences(result, local, aligned);
    return SyncData(result);
  }

  /// Änderungen von [before] nach [after].
  static SyncChanges changes(SyncData before, SyncData after) {
    final added = <SyncKind, int>{};
    final changed = <SyncKind, int>{};
    final removed = <SyncKind, int>{};
    for (final kind in SyncKind.values) {
      final a = before.of(kind);
      final b = after.of(kind);
      added[kind] = b.keys.where((id) => !a.containsKey(id)).length;
      removed[kind] = a.keys.where((id) => !b.containsKey(id)).length;
      changed[kind] = b.keys
          .where((id) => a.containsKey(id) && !same(a[id], b[id]))
          .length;
    }
    return SyncChanges(added, changed, removed);
  }

  // --- Ein Datensatz -------------------------------------------------

  static JsonMap? _record(SyncKind kind, JsonMap? l, JsonMap? r, JsonMap? b) {
    if (same(l, r)) return l;
    if (b != null) {
      if (same(l, b)) return r;
      if (same(r, b)) return l;
    }
    // Eine Seite fehlt: neu angelegt oder gegen die Änderung gelöscht.
    if (l == null) return kind == SyncKind.pantry ? _usedUp(r!, b) : r;
    if (r == null) return kind == SyncKind.pantry ? _usedUp(l, b) : l;
    return switch (kind) {
      SyncKind.recipes => _newer(l, r),
      SyncKind.pantry => _pantry(l, r, b),
      _ => _fields(l, r, b),
    };
  }

  /// Auf einer Seite aufgebraucht, auf der anderen geändert: es bleibt nur,
  /// was dort seit dem letzten Abgleich dazugekommen ist.
  static JsonMap? _usedUp(JsonMap changed, JsonMap? base) {
    if (base == null || changed['unit'] != base['unit']) return changed;
    final gained = _amount(changed) - _amount(base);
    if (gained <= 1e-9) return null;
    return <String, Object?>{...changed, 'amount': roundAmount(gained)};
  }

  static JsonMap? _pantry(JsonMap l, JsonMap r, JsonMap? b) {
    final merged = _fields(l, r, b);
    if (b == null || l['unit'] != b['unit'] || r['unit'] != b['unit']) {
      return merged;
    }
    final amount = _amount(l) + _amount(r) - _amount(b);
    if (amount <= 1e-9) return null;
    return <String, Object?>{...merged, 'amount': roundAmount(amount)};
  }

  static double _amount(JsonMap record) {
    final value = record['amount'];
    return value is num ? value.toDouble() : 0;
  }

  static JsonMap _newer(JsonMap l, JsonMap r) {
    DateTime at(JsonMap m) =>
        DateTime.tryParse('${m['updatedAt']}') ?? DateTime(1970);
    return at(r).isAfter(at(l)) ? r : l;
  }

  static JsonMap _fields(JsonMap l, JsonMap r, JsonMap? b) {
    final result = <String, Object?>{};
    for (final key in <String>{...l.keys, ...r.keys}) {
      final takeRemote =
          b != null &&
          _equalValue(key, l[key], b[key]) &&
          !_equalValue(key, r[key], b[key]);
      final source = takeRemote ? r : l;
      if (source.containsKey(key)) result[key] = source[key];
    }
    return result;
  }

  // --- Gleichheit ----------------------------------------------------

  static const Set<String> _times = <String>{
    'createdAt',
    'updatedAt',
    'lastCookedAt',
  };

  /// Gleicher Inhalt, unabhängig von Reihenfolge der Felder, `2` oder `2.0`
  /// und Zeitangaben unterhalb der Millisekunde.
  static bool same(JsonMap? a, JsonMap? b) {
    if (a == null || b == null) return a == null && b == null;
    return jsonEncode(_canonical('', a)) == jsonEncode(_canonical('', b));
  }

  static bool _equalValue(String key, Object? a, Object? b) =>
      jsonEncode(_canonical(key, a)) == jsonEncode(_canonical(key, b));

  static Object? _canonical(String key, Object? value) {
    if (value is Map) {
      final keys = value.keys.map((k) => '$k').toList()..sort();
      return <String, Object?>{
        for (final k in keys) k: _canonical(k, value[k]),
      };
    }
    if (value is List) return value.map((v) => _canonical(key, v)).toList();
    if (value is num) return value.toDouble();
    if (value is String && _times.contains(key)) {
      return DateTime.tryParse(value)?.millisecondsSinceEpoch ?? value;
    }
    return value;
  }

  // --- Dasselbe unter verschiedenen IDs -------------------------------

  /// Benennt auf beiden Seiten neu Angelegtes mit gleicher Bedeutung in die
  /// lokale ID um und zieht die Verweise nach.
  SyncData _align(SyncData local, SyncData remote, SyncData? base) {
    final renamed = <SyncKind, Map<String, String>>{};
    final result = <SyncKind, Map<String, JsonMap>>{};
    for (final kind in SyncKind.values) {
      var records = <String, JsonMap>{
        for (final e in remote.of(kind).entries)
          e.key: _rewrite(kind, e.value, renamed),
      };
      if (kind != SyncKind.checks) {
        final known = base?.of(kind) ?? const <String, JsonMap>{};
        final candidates = <String, List<String>>{};
        for (final e in local.of(kind).entries) {
          if (records.containsKey(e.key) || known.containsKey(e.key)) continue;
          candidates
              .putIfAbsent(_meaning(kind, e.value), () => <String>[])
              .add(e.key);
        }
        final mapping = <String, String>{};
        for (final e in records.entries) {
          if (local.of(kind).containsKey(e.key) || known.containsKey(e.key)) {
            continue;
          }
          final matches = candidates[_meaning(kind, e.value)];
          if (matches != null && matches.isNotEmpty) {
            mapping[e.key] = matches.removeAt(0);
          }
        }
        if (mapping.isNotEmpty) {
          renamed[kind] = mapping;
          records = <String, JsonMap>{
            for (final e in records.entries)
              mapping[e.key] ?? e.key: <String, Object?>{
                ...e.value,
                'id': mapping[e.key] ?? e.key,
              },
          };
        }
      }
      result[kind] = records;
    }
    return SyncData(result);
  }

  static JsonMap _rewrite(
    SyncKind kind,
    JsonMap record,
    Map<SyncKind, Map<String, String>> renamed,
  ) {
    Object? map(SyncKind of, Object? id) => renamed[of]?[id] ?? id;
    switch (kind) {
      case SyncKind.recipes:
        final ingredients = record['ingredients'];
        if (renamed[SyncKind.categories] == null || ingredients is! List) {
          return record;
        }
        return <String, Object?>{
          ...record,
          'ingredients': <Object?>[
            for (final i in ingredients)
              if (i is Map)
                <String, Object?>{
                  ...i.cast<String, Object?>(),
                  'category': map(SyncKind.categories, i['category']),
                }
              else
                i,
          ],
        };
      case SyncKind.meals:
        final persons = record['persons'];
        return <String, Object?>{
          ...record,
          'recipe': map(SyncKind.recipes, record['recipe']),
          if (persons is List)
            'persons': <Object?>[
              for (final p in persons) map(SyncKind.persons, p),
            ],
        };
      case SyncKind.manualItems:
        return <String, Object?>{
          ...record,
          'category': map(SyncKind.categories, record['category']),
        };
      case SyncKind.categories ||
          SyncKind.persons ||
          SyncKind.checks ||
          SyncKind.pantry:
        return record;
    }
  }

  static String _meaning(SyncKind kind, JsonMap r) {
    String text(Object? value) => IngredientKey.normalizeText('${value ?? ''}');
    switch (kind) {
      case SyncKind.categories:
        final names = r['names'];
        return names is Map
            ? text(names['de'] ?? names.values.firstOrNull)
            : text(r['id']);
      case SyncKind.persons:
        return text(r['name']);
      case SyncKind.recipes:
        final raw = r['ingredients'];
        final ingredients = <String>[
          if (raw is List)
            for (final i in raw)
              if (i is Map)
                '${IngredientKey.of('${i['name']}')}:'
                    '${(i['amount'] as num?)?.toDouble()}:${i['unit']}',
        ]..sort();
        final yieldJson = r['yield'];
        final yieldText = yieldJson is Map
            ? '${(yieldJson['amount'] as num?)?.toDouble()}:${yieldJson['unit']}'
            : '';
        return '${text(r['name'])}|$yieldText|${ingredients.join(',')}';
      case SyncKind.meals:
        return '${r['date']}|${r['slot']}|${r['recipe']}';
      case SyncKind.manualItems:
        return '${text(r['name'])}|${r['unit']}|'
            '${(r['amount'] as num?)?.toDouble()}';
      case SyncKind.checks:
        return SyncData.recordId(kind, r);
      case SyncKind.pantry:
        return '${IngredientKey.of('${r['name']}')}|${r['unit']}';
    }
  }

  // --- Verweise --------------------------------------------------------

  /// Eine geplante Mahlzeit hält ihr Rezept am Leben; verschwundene Personen
  /// fallen aus den Mahlzeiten.
  static void _repairReferences(
    Map<SyncKind, Map<String, JsonMap>> result,
    SyncData local,
    SyncData remote,
  ) {
    final recipes = result[SyncKind.recipes]!;
    final persons = result[SyncKind.persons]!;
    final meals = result[SyncKind.meals]!;
    for (final id in meals.keys.toList()) {
      final meal = meals[id]!;
      final recipeId = '${meal['recipe']}';
      if (!recipes.containsKey(recipeId)) {
        final back =
            local.of(SyncKind.recipes)[recipeId] ??
            remote.of(SyncKind.recipes)[recipeId];
        if (back == null) {
          meals.remove(id);
          continue;
        }
        recipes[recipeId] = back;
      }
      final eating = meal['persons'];
      if (eating is List && eating.any((p) => !persons.containsKey(p))) {
        meals[id] = <String, Object?>{
          ...meal,
          'persons': <Object?>[
            for (final p in eating)
              if (persons.containsKey(p)) p,
          ],
        };
      }
    }
  }
}
