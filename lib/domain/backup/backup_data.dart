import 'dart:convert';
import 'dart:typed_data';

import '../../core/json_utils.dart';
import '../cooking/cooking_session.dart';
import '../localized_text.dart';
import '../models/catalog.dart';
import '../models/household.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import '../models/shopping.dart';

/// Ein im Backup eingebettetes Bild.
class BackupImage {
  const BackupImage({
    required this.id,
    required this.mimeType,
    required this.bytes,
  });

  final String id;
  final String mimeType;
  final Uint8List bytes;
}

/// Vollständiger, formatunabhängiger Datenbestand der App.
class BackupData {
  const BackupData({
    required this.household,
    this.persons = const <Person>[],
    this.recipes = const <Recipe>[],
    this.mealPlan = const <PlannedMealEntry>[],
    this.manualShoppingItems = const <ManualShoppingItem>[],
    this.shoppingChecks = const <ShoppingCheck>[],
    this.pantry = const <PantryItem>[],
    this.customCategories = const <FoodCategory>[],
    this.settings = const <String, Object?>{},
    this.cookingSession,
    this.images = const <BackupImage>[],
  });

  final Household household;
  final List<Person> persons;
  final List<Recipe> recipes;
  final List<PlannedMealEntry> mealPlan;
  final List<ManualShoppingItem> manualShoppingItems;
  final List<ShoppingCheck> shoppingChecks;
  final List<PantryItem> pantry;

  /// Nur vom Benutzer angelegte Warengruppen (Systemgruppen sind im Code).
  final List<FoodCategory> customCategories;
  final Map<String, Object?> settings;
  final CookingSession? cookingSession;
  final List<BackupImage> images;

  Map<String, int> get summary => <String, int>{
    'persons': persons.length,
    'recipes': recipes.length,
    'mealPlanEntries': mealPlan.length,
    'manualShoppingItems': manualShoppingItems.length,
    'pantryItems': pantry.length,
    'images': images.length,
  };

  /// Gleicher Inhalt ohne Bilder (z. B. für "ohne Bilder"-Backups).
  BackupData withoutImages() => BackupData(
    household: household,
    persons: persons
        .map((p) => p.copyWith(clearImage: true))
        .toList(growable: false),
    recipes: recipes
        .map((r) => r.copyWith(clearImage: true))
        .toList(growable: false),
    mealPlan: mealPlan,
    manualShoppingItems: manualShoppingItems,
    shoppingChecks: shoppingChecks,
    pantry: pantry,
    customCategories: customCategories,
    settings: settings,
    cookingSession: cookingSession,
  );

  JsonMap toDataJson({required bool includeImages}) {
    return <String, Object?>{
      'household': household.toJson(),
      'persons': persons.map((p) => p.toJson()).toList(),
      'categories': customCategories
          .map(
            (c) => <String, Object?>{
              'id': c.id,
              'names': c.names.toJson(),
              'sortOrder': c.sortOrder,
            },
          )
          .toList(),
      'recipes': recipes.map((r) => r.toJson()).toList(),
      'mealPlan': mealPlan.map((e) => e.toJson()).toList(),
      'shopping': <String, Object?>{
        'manualItems': manualShoppingItems.map((i) => i.toJson()).toList(),
        'checks': shoppingChecks.map((c) => c.toJson()).toList(),
      },
      'pantry': pantry.map((p) => p.toJson()).toList(),
      'settings': settings,
      'cookingSession': cookingSession?.toJson(),
    };
  }

  static JsonMap imagesToJson(List<BackupImage> images) => <String, Object?>{
    for (final image in images)
      image.id: <String, Object?>{
        'mime': image.mimeType,
        'data': base64Encode(image.bytes),
      },
  };

  static List<BackupImage> imagesFromJson(Object? json, String path) {
    if (json == null) return const <BackupImage>[];
    final map = asMap(json, path);
    final result = <BackupImage>[];
    for (final entry in map.entries) {
      final item = asMap(entry.value, '$path.${entry.key}');
      final data = readString(item, 'data', '$path.${entry.key}');
      try {
        result.add(
          BackupImage(
            id: entry.key,
            mimeType: readString(
              item,
              'mime',
              '$path.${entry.key}',
              fallback: 'image/jpeg',
            ),
            bytes: base64Decode(data),
          ),
        );
      } on FormatException {
        throw DataFormatException(
          'Bilddaten ungültig',
          path: '$path.${entry.key}',
        );
      }
    }
    return result;
  }

  /// Liest den `data`-Block eines Backups. Wirft [DataFormatException] bei
  /// strukturellen Fehlern.
  factory BackupData.fromDataJson(
    JsonMap data, {
    List<BackupImage> images = const <BackupImage>[],
  }) {
    const path = 'data';
    final household = Household.fromJson(data['household'], '$path.household');

    List<T> readList<T>(String key, T Function(Object?, String) parse) {
      final raw = data[key];
      if (raw == null) return <T>[];
      final list = asList(raw, '$path.$key');
      return <T>[
        for (var i = 0; i < list.length; i++) parse(list[i], '$path.$key[$i]'),
      ];
    }

    final shopping = data['shopping'] == null
        ? const <String, Object?>{}
        : asMap(data['shopping'], '$path.shopping');

    List<T> readNested<T>(String key, T Function(Object?, String) parse) {
      final raw = shopping[key];
      if (raw == null) return <T>[];
      final list = asList(raw, '$path.shopping.$key');
      return <T>[
        for (var i = 0; i < list.length; i++)
          parse(list[i], '$path.shopping.$key[$i]'),
      ];
    }

    final categories = readList<FoodCategory>('categories', (json, p) {
      final map = asMap(json, p);
      return FoodCategory(
        id: readString(map, 'id', p),
        names: LocalizedText.fromJson(map['names']),
        sortOrder: readInt(map, 'sortOrder', p, fallback: 100),
        isSystem: false,
      );
    });

    return BackupData(
      household: household,
      persons: readList<Person>('persons', Person.fromJson),
      recipes: readList<Recipe>('recipes', Recipe.fromJson),
      mealPlan: readList<PlannedMealEntry>(
        'mealPlan',
        PlannedMealEntry.fromJson,
      ),
      manualShoppingItems: readNested<ManualShoppingItem>(
        'manualItems',
        ManualShoppingItem.fromJson,
      ),
      shoppingChecks: readNested<ShoppingCheck>(
        'checks',
        ShoppingCheck.fromJson,
      ),
      pantry: readList<PantryItem>('pantry', PantryItem.fromJson),
      customCategories: categories,
      settings: data['settings'] is Map
          ? asMap(data['settings'], '$path.settings')
          : const <String, Object?>{},
      cookingSession: data['cookingSession'] == null
          ? null
          : CookingSession.fromJson(
              data['cookingSession'],
              '$path.cookingSession',
            ),
      images: images,
    );
  }
}
