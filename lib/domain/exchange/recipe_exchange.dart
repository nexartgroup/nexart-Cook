import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../core/ids.dart';
import '../../core/json_utils.dart';
import '../backup/backup_crypto.dart';
import '../backup/backup_data.dart';
import '../models/catalog.dart';
import '../models/recipe.dart';
import '../recipes/recipe_validation.dart';

/// Umfang des Rezept-Exports.
enum ExchangeVariant {
  /// Name, Zutaten, Mengen, Einheiten, Zubereitung, Tags, relevante Metadaten.
  minimal,

  /// Zusätzlich Bilder und vollständige Metadaten (Notizen, Favorit, Zeitstempel).
  complete,
}

/// Ein erfolgreich gelesenes Rezept aus einer Austauschdatei.
class ImportedRecipe {
  const ImportedRecipe({required this.recipe, required this.validation});

  /// Mit frischen IDs versehen (keine Kollision mit vorhandenen Rezepten).
  final Recipe recipe;
  final RecipeValidationResult validation;

  /// Importierbar, wenn keine strukturellen Fehler vorliegen.
  bool get isImportable => validation.isValid;
}

/// Ein nicht lesbarer Eintrag der Austauschdatei.
class RejectedRecipe {
  const RejectedRecipe({required this.index, required this.reason, this.name});

  final int index;
  final String? name;
  final String reason;
}

class ExchangeParseResult {
  const ExchangeParseResult({
    required this.recipes,
    required this.rejected,
    required this.images,
    required this.variant,
  });

  final List<ImportedRecipe> recipes;
  final List<RejectedRecipe> rejected;

  /// Bilder mit den neuen IDs, auf die [Recipe.imageId] verweist.
  final List<BackupImage> images;
  final ExchangeVariant variant;

  List<ImportedRecipe> get importable =>
      recipes.where((r) => r.isImportable).toList();
}

enum ExchangeErrorCode {
  unreadable,
  notARecipeFile,
  unsupportedVersion,
  encrypted,
}

class ExchangeException implements Exception {
  const ExchangeException(this.code, [this.detail]);

  final ExchangeErrorCode code;
  final String? detail;

  @override
  String toString() =>
      'ExchangeException($code${detail == null ? '' : ', $detail'})';
}

/// Versioniertes Austauschformat für einzelne Rezepte oder Rezeptsammlungen.
class RecipeExchange {
  const RecipeExchange({RecipeValidator validator = const RecipeValidator()})
    : _validator = validator;

  static const String formatName = 'nexartcook-recipes';
  static const int currentVersion = 1;
  static const String fileName = 'nexartcook-recipes.json';

  final RecipeValidator _validator;

  Uint8List export(
    List<Recipe> recipes, {
    required ExchangeVariant variant,
    List<BackupImage> images = const <BackupImage>[],
    DateTime? createdAt,
  }) {
    final complete = variant == ExchangeVariant.complete;
    final usedImages = <String>{
      if (complete)
        for (final r in recipes)
          if (r.imageId != null) r.imageId!,
    };
    final document = <String, Object?>{
      'format': formatName,
      'version': currentVersion,
      'variant': variant.name,
      'createdAt': (createdAt ?? DateTime.now()).toUtc().toIso8601String(),
      'recipes': recipes.map((r) => _recipeJson(r, complete)).toList(),
      if (complete && usedImages.isNotEmpty)
        'images': BackupData.imagesToJson(
          images.where((i) => usedImages.contains(i.id)).toList(),
        ),
    };
    return Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(document)),
    );
  }

  JsonMap _recipeJson(Recipe recipe, bool complete) {
    final json = recipe.toJson();
    if (!complete) {
      for (final key in <String>[
        'image',
        'favorite',
        'createdAt',
        'updatedAt',
        'lastCookedAt',
        'notes',
      ]) {
        json.remove(key);
      }
    }
    return json;
  }

  /// Liest eine Austauschdatei (JSON oder GZip-JSON) und validiert jedes Rezept.
  ExchangeParseResult parse(
    List<int> bytes, {
    Set<String> knownCategoryIds = const <String>{},
    DateTime? now,
  }) {
    if (BackupCrypto.isEncrypted(bytes)) {
      throw const ExchangeException(ExchangeErrorCode.encrypted);
    }
    var content = bytes;
    if (content.length >= 2 && content[0] == 0x1f && content[1] == 0x8b) {
      try {
        content = gzip.decode(content);
      } on Object catch (e) {
        throw ExchangeException(ExchangeErrorCode.unreadable, e.toString());
      }
    }
    if (content.length >= 3 &&
        content[0] == 0xEF &&
        content[1] == 0xBB &&
        content[2] == 0xBF) {
      content = content.sublist(3);
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(content));
    } on FormatException catch (e) {
      throw ExchangeException(ExchangeErrorCode.unreadable, e.message);
    }
    if (decoded is! Map || decoded['format'] != formatName) {
      throw const ExchangeException(ExchangeErrorCode.notARecipeFile);
    }
    final version = decoded['version'];
    if (version is! int || version < 1 || version > currentVersion) {
      throw ExchangeException(ExchangeErrorCode.unsupportedVersion, '$version');
    }
    final variant = decoded['variant'] == 'complete'
        ? ExchangeVariant.complete
        : ExchangeVariant.minimal;

    final List<BackupImage> sourceImages;
    try {
      sourceImages = BackupData.imagesFromJson(decoded['images'], 'images');
    } on DataFormatException catch (e) {
      throw ExchangeException(ExchangeErrorCode.unreadable, e.toString());
    }

    final rawRecipes = decoded['recipes'];
    if (rawRecipes is! List) {
      throw const ExchangeException(ExchangeErrorCode.notARecipeFile);
    }

    final categories = knownCategoryIds.isEmpty
        ? FoodCategory.defaults.map((c) => c.id).toSet()
        : knownCategoryIds;
    final timestamp = now ?? DateTime.now();
    final recipes = <ImportedRecipe>[];
    final rejected = <RejectedRecipe>[];
    final images = <BackupImage>[];

    for (var i = 0; i < rawRecipes.length; i++) {
      final raw = rawRecipes[i];
      String? name;
      try {
        name = raw is Map ? raw['name']?.toString() : null;
        final parsed = Recipe.fromJson(raw, 'recipes[$i]');
        final fresh = _withFreshIds(
          parsed,
          timestamp,
          categories,
          sourceImages,
          images,
        );
        recipes.add(
          ImportedRecipe(recipe: fresh, validation: _validator.validate(fresh)),
        );
      } on DataFormatException catch (e) {
        rejected.add(
          RejectedRecipe(index: i, name: name, reason: e.toString()),
        );
      }
    }
    return ExchangeParseResult(
      recipes: recipes,
      rejected: rejected,
      images: images,
      variant: variant,
    );
  }

  /// Vergibt neue IDs (Rezept, Zutaten, Schritte) und passt alle Verweise an.
  Recipe _withFreshIds(
    Recipe recipe,
    DateTime now,
    Set<String> categories,
    List<BackupImage> sourceImages,
    List<BackupImage> outImages,
  ) {
    final ingredientIds = <String, String>{
      for (final i in recipe.ingredients) i.id: generateId(),
    };
    String? newImageId;
    if (recipe.imageId != null) {
      for (final image in sourceImages) {
        if (image.id == recipe.imageId) {
          newImageId = generateId();
          outImages.add(
            BackupImage(
              id: newImageId,
              mimeType: image.mimeType,
              bytes: image.bytes,
            ),
          );
          break;
        }
      }
    }
    return Recipe(
      id: generateId(),
      name: recipe.name.trim(),
      description: recipe.description,
      source: recipe.source,
      imageId: newImageId,
      imageCredit: newImageId == null ? null : recipe.imageCredit,
      yieldQuantity: recipe.yieldQuantity,
      scalingMode: recipe.scalingMode,
      durationMinutes: recipe.durationMinutes,
      tags: recipe.tags,
      dietIds: recipe.dietIds.where(DietCatalog.isValid).toList(),
      notes: recipe.notes,
      favorite: recipe.favorite,
      createdAt: now,
      updatedAt: now,
      lastCookedAt: recipe.lastCookedAt,
      ingredients: <Ingredient>[
        for (final i in recipe.ingredients)
          Ingredient(
            id: ingredientIds[i.id]!,
            name: i.name.trim(),
            amount: i.amount,
            unitId: i.unitId,
            categoryId: categories.contains(i.categoryId)
                ? i.categoryId
                : FoodCategory.other,
            tags: i.tags,
            conversion: i.conversion,
            note: i.note,
          ),
      ],
      steps: <RecipeStep>[
        for (final s in recipe.steps)
          RecipeStep(
            id: generateId(),
            text: s.text,
            timerSeconds: s.timerSeconds,
            uses: <StepIngredientUse>[
              for (final u in s.uses)
                StepIngredientUse(
                  // Unbekannte Verweise bleiben erhalten und werden vom
                  // Validator als Fehler gemeldet (nie stillschweigend repariert).
                  ingredientId: ingredientIds[u.ingredientId] ?? u.ingredientId,
                  amount: u.amount,
                  unitId: u.unitId,
                ),
            ],
          ),
      ],
    );
  }
}
