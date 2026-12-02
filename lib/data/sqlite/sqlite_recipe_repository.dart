import 'package:sqflite/sqflite.dart';

import '../../domain/models/recipe.dart';
import '../../domain/units/conversion_info.dart';
import '../../domain/units/quantity.dart';
import '../database/app_database.dart';
import '../repositories/repositories.dart';
import 'sql_utils.dart';

class SqliteRecipeRepository implements RecipeRepository {
  SqliteRecipeRepository(this._db);

  final Database _db;

  @override
  Future<List<Recipe>> loadAll() =>
      guardStorage(() => _db.transaction(loadRecipes));

  /// Liest alle Rezepte über einen gegebenen Executor (auch für Backup).
  static Future<List<Recipe>> loadRecipes(DatabaseExecutor db) async {
    final recipeRows = await db.query(
      'recipes',
      orderBy: 'name COLLATE NOCASE',
    );
    if (recipeRows.isEmpty) return const <Recipe>[];
    final ingredientRows = await db.query(
      'recipe_ingredients',
      orderBy: 'recipe_id, position',
    );
    final stepRows = await db.query(
      'recipe_steps',
      orderBy: 'recipe_id, position',
    );
    final useRows = await db.query(
      'step_ingredient_uses',
      orderBy: 'recipe_id, step_id, position',
    );

    final ingredientsByRecipe = <String, List<Ingredient>>{};
    for (final row in ingredientRows) {
      ingredientsByRecipe
          .putIfAbsent(row['recipe_id']! as String, () => <Ingredient>[])
          .add(_ingredientFromRow(row));
    }
    final usesByStep = <String, List<StepIngredientUse>>{};
    for (final row in useRows) {
      final key = '${row['recipe_id']}|${row['step_id']}';
      usesByStep
          .putIfAbsent(key, () => <StepIngredientUse>[])
          .add(
            StepIngredientUse(
              ingredientId: row['ingredient_id']! as String,
              amount: (row['amount']! as num).toDouble(),
              unitId: row['unit']! as String,
            ),
          );
    }
    final stepsByRecipe = <String, List<RecipeStep>>{};
    for (final row in stepRows) {
      final recipeId = row['recipe_id']! as String;
      final stepId = row['id']! as String;
      stepsByRecipe
          .putIfAbsent(recipeId, () => <RecipeStep>[])
          .add(
            RecipeStep(
              id: stepId,
              text: row['text']! as String,
              timerSeconds: (row['timer_seconds'] as num?)?.toInt(),
              uses:
                  usesByStep['$recipeId|$stepId'] ??
                  const <StepIngredientUse>[],
            ),
          );
    }

    return <Recipe>[
      for (final row in recipeRows)
        Recipe(
          id: row['id']! as String,
          name: row['name']! as String,
          description: row['description'] as String?,
          source: row['source'] as String?,
          imageId: row['image_id'] as String?,
          imageCredit: row['image_credit'] as String?,
          yieldQuantity: Quantity(
            (row['yield_amount']! as num).toDouble(),
            row['yield_unit']! as String,
          ),
          scalingMode: scalingModeFromName(row['scaling_mode'] as String?),
          durationMinutes: (row['duration_minutes'] as num?)?.toInt(),
          tags: decodeStringList(row['tags_json']),
          dietIds: decodeStringList(row['diets_json']),
          notes: row['notes'] as String?,
          favorite: intToBool(row['favorite']),
          createdAt: fromMs(row['created_at']),
          updatedAt: fromMs(row['updated_at']),
          lastCookedAt: fromMsOrNull(row['last_cooked_at']),
          ingredients: ingredientsByRecipe[row['id']] ?? const <Ingredient>[],
          steps: stepsByRecipe[row['id']] ?? const <RecipeStep>[],
        ),
    ];
  }

  static Ingredient _ingredientFromRow(Map<String, Object?> row) {
    final conversion = row['conversion_json'] == null
        ? null
        : ConversionInfo.fromJson(decodeJsonMap(row['conversion_json']));
    return Ingredient(
      id: row['id']! as String,
      name: row['name']! as String,
      amount: (row['amount']! as num).toDouble(),
      unitId: row['unit']! as String,
      categoryId: row['category_id']! as String,
      tags: decodeStringList(row['tags_json']),
      conversion: conversion,
      note: row['note'] as String?,
    );
  }

  @override
  Future<void> save(Recipe recipe) =>
      guardStorage(() => _db.transaction((txn) => writeRecipe(txn, recipe)));

  @override
  Future<void> saveAll(List<Recipe> recipes) => guardStorage(
    () => _db.transaction((txn) async {
      for (final recipe in recipes) {
        await writeRecipe(txn, recipe);
      }
    }),
  );

  /// Schreibt ein Rezept vollständig (Zeile + Kinder) in einer Transaktion.
  static Future<void> writeRecipe(DatabaseExecutor txn, Recipe recipe) async {
    await txn.insert(
      'recipes',
      <String, Object?>{
        'id': recipe.id,
        'name': recipe.name,
        'description': recipe.description,
        'source': recipe.source,
        'image_id': recipe.imageId,
        'image_credit': recipe.imageCredit,
        'yield_amount': recipe.yieldQuantity.amount,
        'yield_unit': recipe.yieldQuantity.unitId,
        'scaling_mode': recipe.scalingMode.name,
        'duration_minutes': recipe.durationMinutes,
        'tags_json': encodeStringList(recipe.tags),
        'diets_json': encodeStringList(recipe.dietIds),
        'notes': recipe.notes,
        'favorite': boolToInt(recipe.favorite),
        'created_at': msOrNull(recipe.createdAt),
        'updated_at': msOrNull(recipe.updatedAt),
        'last_cooked_at': msOrNull(recipe.lastCookedAt),
      },
      // Kein REPLACE: das würde per Cascade die Wochenplan-Einträge löschen.
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    await txn.update(
      'recipes',
      <String, Object?>{
        'name': recipe.name,
        'description': recipe.description,
        'source': recipe.source,
        'image_id': recipe.imageId,
        'image_credit': recipe.imageCredit,
        'yield_amount': recipe.yieldQuantity.amount,
        'yield_unit': recipe.yieldQuantity.unitId,
        'scaling_mode': recipe.scalingMode.name,
        'duration_minutes': recipe.durationMinutes,
        'tags_json': encodeStringList(recipe.tags),
        'diets_json': encodeStringList(recipe.dietIds),
        'notes': recipe.notes,
        'favorite': boolToInt(recipe.favorite),
        'updated_at': msOrNull(recipe.updatedAt),
        'last_cooked_at': msOrNull(recipe.lastCookedAt),
      },
      where: 'id = ?',
      whereArgs: <Object?>[recipe.id],
    );

    // Kinder neu schreiben. Verwendungen zuerst löschen (Fremdschlüssel).
    await txn.delete(
      'step_ingredient_uses',
      where: 'recipe_id = ?',
      whereArgs: <Object?>[recipe.id],
    );
    await txn.delete(
      'recipe_steps',
      where: 'recipe_id = ?',
      whereArgs: <Object?>[recipe.id],
    );
    await txn.delete(
      'recipe_ingredients',
      where: 'recipe_id = ?',
      whereArgs: <Object?>[recipe.id],
    );

    for (var i = 0; i < recipe.ingredients.length; i++) {
      final ingredient = recipe.ingredients[i];
      await txn.insert('recipe_ingredients', <String, Object?>{
        'id': ingredient.id,
        'recipe_id': recipe.id,
        'position': i,
        'name': ingredient.name,
        'amount': ingredient.amount,
        'unit': ingredient.unitId,
        'category_id': ingredient.categoryId,
        'tags_json': encodeStringList(ingredient.tags),
        'conversion_json':
            ingredient.conversion == null || ingredient.conversion!.isEmpty
            ? null
            : encodeJsonMap(ingredient.conversion!.toJson()),
        'note': ingredient.note,
      });
    }
    for (var i = 0; i < recipe.steps.length; i++) {
      final step = recipe.steps[i];
      await txn.insert('recipe_steps', <String, Object?>{
        'id': step.id,
        'recipe_id': recipe.id,
        'position': i,
        'text': step.text,
        'timer_seconds': step.timerSeconds,
      });
      for (var j = 0; j < step.uses.length; j++) {
        final use = step.uses[j];
        await txn.insert('step_ingredient_uses', <String, Object?>{
          'recipe_id': recipe.id,
          'step_id': step.id,
          'position': j,
          'ingredient_id': use.ingredientId,
          'amount': use.amount,
          'unit': use.unitId,
        });
      }
    }
  }

  @override
  Future<void> delete(String id) => guardStorage(
    () => _db.delete('recipes', where: 'id = ?', whereArgs: <Object?>[id]),
  );
}
