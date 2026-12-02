import '../../core/json_utils.dart';

class Household {
  const Household({
    required this.id,
    required this.name,
    this.settings = const <String, Object?>{},
  });

  final String id;
  final String name;

  /// Haushaltsspezifische Einstellungen (frei erweiterbar, als JSON gespeichert).
  final Map<String, Object?> settings;

  Household copyWith({String? name, Map<String, Object?>? settings}) =>
      Household(
        id: id,
        name: name ?? this.name,
        settings: settings ?? this.settings,
      );

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'settings': settings,
  };

  factory Household.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    return Household(
      id: readString(map, 'id', path),
      name: readString(map, 'name', path),
      settings: map['settings'] is Map
          ? asMap(map['settings'], '$path.settings')
          : const <String, Object?>{},
    );
  }
}

class Person {
  const Person({
    required this.id,
    required this.householdId,
    required this.name,
    this.imageId,
    this.tags = const <String>[],
    this.dietIds = const <String>[],
    this.restrictions = const <String>[],
    this.active = true,
    this.sortOrder = 0,
  });

  final String id;
  final String householdId;
  final String name;
  final String? imageId;
  final List<String> tags;

  /// Ernährungspräferenzen (IDs aus dem Diät-Katalog, z. B. `vegetarian`).
  final List<String> dietIds;

  /// Einschränkungen als Freitext (z. B. "Erdnüsse", "Koriander").
  final List<String> restrictions;
  final bool active;
  final int sortOrder;

  Person copyWith({
    String? name,
    String? imageId,
    bool clearImage = false,
    List<String>? tags,
    List<String>? dietIds,
    List<String>? restrictions,
    bool? active,
    int? sortOrder,
  }) => Person(
    id: id,
    householdId: householdId,
    name: name ?? this.name,
    imageId: clearImage ? null : (imageId ?? this.imageId),
    tags: tags ?? this.tags,
    dietIds: dietIds ?? this.dietIds,
    restrictions: restrictions ?? this.restrictions,
    active: active ?? this.active,
    sortOrder: sortOrder ?? this.sortOrder,
  );

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'householdId': householdId,
    'name': name,
    if (imageId != null) 'image': imageId,
    if (tags.isNotEmpty) 'tags': tags,
    if (dietIds.isNotEmpty) 'diets': dietIds,
    if (restrictions.isNotEmpty) 'restrictions': restrictions,
    'active': active,
    'sortOrder': sortOrder,
  };

  factory Person.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    return Person(
      id: readString(map, 'id', path),
      householdId: readString(map, 'householdId', path),
      name: readString(map, 'name', path),
      imageId: readOptionalString(map, 'image', path),
      tags: readStringList(map, 'tags', path),
      dietIds: readStringList(map, 'diets', path),
      restrictions: readStringList(map, 'restrictions', path),
      active: readBool(map, 'active', path, fallback: true),
      sortOrder: readInt(map, 'sortOrder', path, fallback: 0),
    );
  }
}
