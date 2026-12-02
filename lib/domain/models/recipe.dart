import '../../core/json_utils.dart';
import '../units/conversion_info.dart';
import '../units/quantity.dart';
import '../units/unit_def.dart';

/// Wie sich geplante Mengen auf Zutaten auswirken.
enum ScalingMode {
  /// Das Rezept liefert ganze Ansätze (z. B. Packung = 2 Pizzen). Reste
  /// bleiben als Bestand für spätere Mahlzeiten erhalten.
  batch,

  /// Zutaten werden anteilig berechnet (3 von 4 Portionen = 75 %).
  proportional,
}

ScalingMode scalingModeFromName(String? name) => ScalingMode.values.firstWhere(
  (m) => m.name == name,
  orElse: () => ScalingMode.batch,
);

/// Strukturierte Zutat eines Rezepts.
class Ingredient {
  const Ingredient({
    required this.id,
    required this.name,
    required this.amount,
    required this.unitId,
    required this.categoryId,
    this.tags = const <String>[],
    this.conversion,
    this.note,
  });

  final String id;
  final String name;
  final double amount;
  final String unitId;
  final String categoryId;
  final List<String> tags;
  final ConversionInfo? conversion;
  final String? note;

  Quantity get quantity => Quantity(amount, unitId);

  Ingredient copyWith({
    String? id,
    String? name,
    double? amount,
    String? unitId,
    String? categoryId,
    List<String>? tags,
    ConversionInfo? conversion,
    bool clearConversion = false,
    String? note,
    bool clearNote = false,
  }) => Ingredient(
    id: id ?? this.id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    unitId: unitId ?? this.unitId,
    categoryId: categoryId ?? this.categoryId,
    tags: tags ?? this.tags,
    conversion: clearConversion ? null : (conversion ?? this.conversion),
    note: clearNote ? null : (note ?? this.note),
  );

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'amount': amount,
    'unit': unitId,
    'category': categoryId,
    if (tags.isNotEmpty) 'tags': tags,
    if (conversion != null && !conversion!.isEmpty)
      'conversion': conversion!.toJson(),
    if (note != null) 'note': note,
  };

  factory Ingredient.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    return Ingredient(
      id: readString(map, 'id', path),
      name: readString(map, 'name', path),
      amount: readDouble(map, 'amount', path),
      unitId: readString(map, 'unit', path),
      categoryId: readString(map, 'category', path, fallback: 'other'),
      tags: readStringList(map, 'tags', path),
      conversion: ConversionInfo.fromJson(map['conversion']),
      note: readOptionalString(map, 'note', path),
    );
  }
}

/// Verbrauch einer Rezeptzutat in einem Zubereitungsschritt.
class StepIngredientUse {
  const StepIngredientUse({
    required this.ingredientId,
    required this.amount,
    required this.unitId,
  });

  final String ingredientId;
  final double amount;
  final String unitId;

  Quantity get quantity => Quantity(amount, unitId);

  StepIngredientUse copyWith({double? amount, String? unitId}) =>
      StepIngredientUse(
        ingredientId: ingredientId,
        amount: amount ?? this.amount,
        unitId: unitId ?? this.unitId,
      );

  JsonMap toJson() => <String, Object?>{
    'ingredient': ingredientId,
    'amount': amount,
    'unit': unitId,
  };

  factory StepIngredientUse.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    return StepIngredientUse(
      ingredientId: readString(map, 'ingredient', path),
      amount: readDouble(map, 'amount', path),
      unitId: readString(map, 'unit', path),
    );
  }
}

/// Ein Zubereitungsschritt. Die Reihenfolge ergibt sich aus der Listenposition.
class RecipeStep {
  const RecipeStep({
    required this.id,
    required this.text,
    this.uses = const <StepIngredientUse>[],
    this.timerSeconds,
  });

  final String id;
  final String text;
  final List<StepIngredientUse> uses;

  /// Optionaler Timer dieses Schritts in Sekunden.
  final int? timerSeconds;

  Duration? get timer =>
      timerSeconds == null ? null : Duration(seconds: timerSeconds!);

  RecipeStep copyWith({
    String? text,
    List<StepIngredientUse>? uses,
    int? timerSeconds,
    bool clearTimer = false,
  }) => RecipeStep(
    id: id,
    text: text ?? this.text,
    uses: uses ?? this.uses,
    timerSeconds: clearTimer ? null : (timerSeconds ?? this.timerSeconds),
  );

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'text': text,
    if (uses.isNotEmpty) 'uses': uses.map((u) => u.toJson()).toList(),
    if (timerSeconds != null) 'timerSeconds': timerSeconds,
  };

  factory RecipeStep.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    final rawUses = map['uses'];
    final uses = <StepIngredientUse>[];
    if (rawUses != null) {
      final list = asList(rawUses, '$path.uses');
      for (var i = 0; i < list.length; i++) {
        uses.add(StepIngredientUse.fromJson(list[i], '$path.uses[$i]'));
      }
    }
    return RecipeStep(
      id: readString(map, 'id', path),
      text: readString(map, 'text', path),
      uses: uses,
      timerSeconds: readOptionalInt(map, 'timerSeconds', path),
    );
  }
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.yieldQuantity,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.source,
    this.imageId,
    this.imageCredit,
    this.scalingMode = ScalingMode.batch,
    this.durationMinutes,
    this.tags = const <String>[],
    this.dietIds = const <String>[],
    this.notes,
    this.favorite = false,
    this.lastCookedAt,
    this.ingredients = const <Ingredient>[],
    this.steps = const <RecipeStep>[],
  });

  final String id;
  final String name;
  final String? description;
  final String? source;

  /// Dateiverweis auf das Rezeptbild (liegt als Datei, nie als DB-Blob).
  final String? imageId;

  /// Namensnennung zum Rezeptbild, wenn es aus einer offenen Quelle stammt
  /// (Urheber, Lizenz, Adresse). Eigene Fotos haben keine.
  final String? imageCredit;

  /// Menge, die ein Ansatz des Rezepts liefert, z. B. 2 Stück oder 4 Portionen.
  final Quantity yieldQuantity;
  final ScalingMode scalingMode;

  /// Manuell angegebene Gesamtdauer; sonst wird sie aus den Timern abgeleitet.
  final int? durationMinutes;
  final List<String> tags;
  final List<String> dietIds;
  final String? notes;
  final bool favorite;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastCookedAt;
  final List<Ingredient> ingredients;
  final List<RecipeStep> steps;

  double get yieldAmount => yieldQuantity.amount;

  /// Summe aller Schritt-Timer.
  Duration get derivedDuration => Duration(
    seconds: steps.fold<int>(0, (sum, s) => sum + (s.timerSeconds ?? 0)),
  );

  /// Angezeigte Zubereitungsdauer in Minuten (manuell oder abgeleitet).
  int? get totalMinutes {
    if (durationMinutes != null && durationMinutes! > 0) return durationMinutes;
    final derived = derivedDuration;
    if (derived.inSeconds <= 0) return null;
    return (derived.inSeconds / 60).ceil();
  }

  Ingredient? ingredientById(String id) {
    for (final i in ingredients) {
      if (i.id == id) return i;
    }
    return null;
  }

  Recipe copyWith({
    String? name,
    String? description,
    bool clearDescription = false,
    String? source,
    bool clearSource = false,
    String? imageId,
    bool clearImage = false,
    String? imageCredit,
    bool clearImageCredit = false,
    Quantity? yieldQuantity,
    ScalingMode? scalingMode,
    int? durationMinutes,
    bool clearDuration = false,
    List<String>? tags,
    List<String>? dietIds,
    String? notes,
    bool clearNotes = false,
    bool? favorite,
    DateTime? updatedAt,
    DateTime? lastCookedAt,
    List<Ingredient>? ingredients,
    List<RecipeStep>? steps,
  }) => Recipe(
    id: id,
    name: name ?? this.name,
    description: clearDescription ? null : (description ?? this.description),
    source: clearSource ? null : (source ?? this.source),
    imageId: clearImage ? null : (imageId ?? this.imageId),
    imageCredit: clearImage || clearImageCredit
        ? null
        : (imageCredit ?? this.imageCredit),
    yieldQuantity: yieldQuantity ?? this.yieldQuantity,
    scalingMode: scalingMode ?? this.scalingMode,
    durationMinutes: clearDuration
        ? null
        : (durationMinutes ?? this.durationMinutes),
    tags: tags ?? this.tags,
    dietIds: dietIds ?? this.dietIds,
    notes: clearNotes ? null : (notes ?? this.notes),
    favorite: favorite ?? this.favorite,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastCookedAt: lastCookedAt ?? this.lastCookedAt,
    ingredients: ingredients ?? this.ingredients,
    steps: steps ?? this.steps,
  );

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    if (source != null) 'source': source,
    if (imageId != null) 'image': imageId,
    if (imageCredit != null) 'imageCredit': imageCredit,
    'yield': yieldQuantity.toJson(),
    'scalingMode': scalingMode.name,
    if (durationMinutes != null) 'durationMinutes': durationMinutes,
    if (tags.isNotEmpty) 'tags': tags,
    if (dietIds.isNotEmpty) 'diets': dietIds,
    if (notes != null) 'notes': notes,
    'favorite': favorite,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    if (lastCookedAt != null)
      'lastCookedAt': lastCookedAt!.toUtc().toIso8601String(),
    'ingredients': ingredients.map((i) => i.toJson()).toList(),
    'steps': steps.map((s) => s.toJson()).toList(),
  };

  factory Recipe.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    final yieldMap = asMap(map['yield'], '$path.yield');
    final rawIngredients = asList(
      map['ingredients'] ?? const <Object?>[],
      '$path.ingredients',
    );
    final rawSteps = asList(map['steps'] ?? const <Object?>[], '$path.steps');
    final now = DateTime.now();
    return Recipe(
      id: readString(map, 'id', path),
      name: readString(map, 'name', path),
      description: readOptionalString(map, 'description', path),
      source: readOptionalString(map, 'source', path),
      imageId: readOptionalString(map, 'image', path),
      imageCredit: readOptionalString(map, 'imageCredit', path),
      yieldQuantity: Quantity(
        readDouble(yieldMap, 'amount', '$path.yield'),
        readString(yieldMap, 'unit', '$path.yield', fallback: UnitIds.portion),
      ),
      scalingMode: scalingModeFromName(map['scalingMode'] as String?),
      durationMinutes: readOptionalInt(map, 'durationMinutes', path),
      tags: readStringList(map, 'tags', path),
      dietIds: readStringList(map, 'diets', path),
      notes: readOptionalString(map, 'notes', path),
      favorite: readBool(map, 'favorite', path, fallback: false),
      createdAt: readDate(map, 'createdAt', path, fallback: now),
      updatedAt: readDate(map, 'updatedAt', path, fallback: now),
      lastCookedAt: readOptionalDate(map, 'lastCookedAt', path),
      ingredients: <Ingredient>[
        for (var i = 0; i < rawIngredients.length; i++)
          Ingredient.fromJson(rawIngredients[i], '$path.ingredients[$i]'),
      ],
      steps: <RecipeStep>[
        for (var i = 0; i < rawSteps.length; i++)
          RecipeStep.fromJson(rawSteps[i], '$path.steps[$i]'),
      ],
    );
  }
}
