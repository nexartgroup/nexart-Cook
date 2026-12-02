import '../../core/json_utils.dart';
import '../backup/backup_data.dart';

/// Was abgeglichen wird, in der Reihenfolge der Abhängigkeiten: spätere Arten
/// verweisen auf frühere.
enum SyncKind {
  categories,
  persons,
  recipes,
  meals,
  manualItems,
  checks,
  pantry,
}

/// Der abgleichbare Bestand eines Geräts: Datensätze je Art und ID, so wie sie
/// auch in Backups stehen. Einstellungen, Kochvorgang und der Haushalt selbst
/// bleiben auf jedem Gerät, wie sie sind.
class SyncData {
  const SyncData(this.records);

  static const SyncData empty = SyncData(<SyncKind, Map<String, JsonMap>>{});

  final Map<SyncKind, Map<String, JsonMap>> records;

  Map<String, JsonMap> of(SyncKind kind) =>
      records[kind] ?? const <String, JsonMap>{};

  factory SyncData.fromBackup(BackupData data) {
    final json = data.toDataJson(includeImages: true);
    final shopping = json['shopping']! as Map<String, Object?>;
    Map<String, JsonMap> byId(SyncKind kind, Object? list) {
      final result = <String, JsonMap>{};
      for (final item in list! as List<Object?>) {
        final record = <String, Object?>{...item! as Map<String, Object?>};
        if (kind == SyncKind.persons) record.remove('householdId');
        result[recordId(kind, record)] = record;
      }
      return result;
    }

    return SyncData(<SyncKind, Map<String, JsonMap>>{
      SyncKind.categories: byId(SyncKind.categories, json['categories']),
      SyncKind.persons: byId(SyncKind.persons, json['persons']),
      SyncKind.recipes: byId(SyncKind.recipes, json['recipes']),
      SyncKind.meals: byId(SyncKind.meals, json['mealPlan']),
      SyncKind.manualItems: byId(SyncKind.manualItems, shopping['manualItems']),
      SyncKind.checks: byId(SyncKind.checks, shopping['checks']),
      SyncKind.pantry: byId(SyncKind.pantry, json['pantry']),
    });
  }

  static String recordId(SyncKind kind, JsonMap record) {
    if (kind == SyncKind.checks) return '${record['week']}|${record['item']}';
    final id = record['id'];
    if (id is! String || id.isEmpty) {
      throw DataFormatException('Datensatz ohne ID', path: kind.name);
    }
    return id;
  }

  /// Bild-IDs, auf die Rezepte und Personen verweisen.
  Set<String> get imageIds => <String>{
    for (final kind in <SyncKind>[SyncKind.persons, SyncKind.recipes])
      for (final record in of(kind).values)
        if (record['image'] is String) record['image']! as String,
  };

  JsonMap toJson() => <String, Object?>{
    for (final kind in SyncKind.values) kind.name: of(kind).values.toList(),
  };

  /// Liest, was die Gegenstelle schickt. Wirft [DataFormatException].
  factory SyncData.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    return SyncData(<SyncKind, Map<String, JsonMap>>{
      for (final kind in SyncKind.values)
        kind: <String, JsonMap>{
          for (final item in asList(
            map[kind.name] ?? const <Object?>[],
            '$path.${kind.name}',
          ))
            recordId(kind, asMap(item, '$path.${kind.name}')): asMap(
              item,
              '$path.${kind.name}',
            ),
        },
    });
  }

  /// Der Bestand [local] mit diesen Datensätzen; [images] sind die neu
  /// hinzukommenden Bilder. Wirft [DataFormatException] bei kaputten Angaben.
  BackupData toBackup(
    BackupData local, {
    List<BackupImage> images = const <BackupImage>[],
  }) {
    List<JsonMap> list(SyncKind kind) => of(kind).values.toList();
    final session = local.cookingSession;
    return BackupData.fromDataJson(<String, Object?>{
      'household': local.household.toJson(),
      'persons': <JsonMap>[
        for (final p in of(SyncKind.persons).values)
          <String, Object?>{...p, 'householdId': local.household.id},
      ],
      'categories': list(SyncKind.categories),
      'recipes': list(SyncKind.recipes),
      'mealPlan': list(SyncKind.meals),
      'shopping': <String, Object?>{
        'manualItems': list(SyncKind.manualItems),
        'checks': list(SyncKind.checks),
      },
      'pantry': list(SyncKind.pantry),
      'settings': local.settings,
      'cookingSession':
          session != null && of(SyncKind.recipes).containsKey(session.recipeId)
          ? session.toJson()
          : null,
    }, images: images);
  }
}

/// Wie sich ein Bestand beim Abgleich verändert hat.
class SyncChanges {
  const SyncChanges(this.added, this.changed, this.removed);

  static const SyncChanges none = SyncChanges(
    <SyncKind, int>{},
    <SyncKind, int>{},
    <SyncKind, int>{},
  );

  final Map<SyncKind, int> added;
  final Map<SyncKind, int> changed;
  final Map<SyncKind, int> removed;

  int count(SyncKind kind) =>
      (added[kind] ?? 0) + (changed[kind] ?? 0) + (removed[kind] ?? 0);

  bool get isEmpty => SyncKind.values.every((k) => count(k) == 0);
}
