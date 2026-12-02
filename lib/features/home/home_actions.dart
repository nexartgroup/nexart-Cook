import 'package:flutter/material.dart';

import '../../domain/models/recipe.dart';
import '../import/import_hub_screen.dart';
import '../recipes/recipe_detail_screen.dart';
import '../recipes/recipe_editor_screen.dart';

/// Öffnet die Detailansicht eines Rezepts.
void openRecipeDetail(BuildContext context, Recipe recipe) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RecipeDetailScreen(recipeId: recipe.id),
    ),
  );
}

/// Öffnet den Editor für ein neues Rezept.
void openRecipeEditor(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const RecipeEditorScreen()));
}

/// Öffnet den Importbereich.
void openImportHub(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const ImportHubScreen()));
}
