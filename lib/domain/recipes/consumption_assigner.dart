import '../../core/ids.dart';
import '../models/recipe.dart';
import '../units/quantity.dart';
import '../units/unit_converter.dart';
import 'ingredient_key.dart';
import 'recipe_validation.dart';

/// Verteilt noch nicht verbrauchte Zutatenmengen automatisch auf Schritte.
///
/// Es wird nur der FEHLENDE Rest zugeordnet; Überverbrauch wird nie
/// automatisch korrigiert. Ein Schritt, dessen Text die Zutat erwähnt, wird
/// bevorzugt, sonst der letzte Schritt.
class ConsumptionAssigner {
  const ConsumptionAssigner({
    UnitConverter converter = const UnitConverter(),
    RecipeValidator validator = const RecipeValidator(),
  }) : _converter = converter,
       _validator = validator;

  final UnitConverter _converter;
  final RecipeValidator _validator;

  Recipe autoAssign(Recipe recipe) {
    if (recipe.steps.isEmpty || recipe.ingredients.isEmpty) return recipe;
    final report = _validator.validate(recipe);
    final steps = recipe.steps.map((s) => s).toList();

    for (final c in report.consumption) {
      if (c.status != ConsumptionStatus.under &&
          c.status != ConsumptionStatus.unused) {
        continue;
      }
      final remaining = c.remaining;
      if (remaining.amount <= 0) continue;
      final target = _targetStep(recipe, c.ingredient);
      final step = steps[target];
      final uses = step.uses.toList();
      final existing = uses.indexWhere(
        (u) => u.ingredientId == c.ingredient.id,
      );
      if (existing >= 0) {
        final use = uses[existing];
        final add = _converter.convert(
          remaining.amount,
          c.ingredient.unitId,
          use.unitId,
          info: c.ingredient.conversion,
        );
        if (add == null) continue;
        uses[existing] = use.copyWith(amount: roundAmount(use.amount + add));
      } else {
        uses.add(
          StepIngredientUse(
            ingredientId: c.ingredient.id,
            amount: roundAmount(remaining.amount),
            unitId: c.ingredient.unitId,
          ),
        );
      }
      steps[target] = step.copyWith(uses: uses);
    }
    return recipe.copyWith(steps: steps);
  }

  int _targetStep(Recipe recipe, Ingredient ingredient) {
    final key = IngredientKey.of(ingredient.name);
    if (key.isNotEmpty) {
      for (var i = 0; i < recipe.steps.length; i++) {
        final text = IngredientKey.normalizeText(recipe.steps[i].text);
        final textKeys = text.split(' ').map(_stemWord).toSet();
        final firstWord = key.split(' ').first;
        if (textKeys.contains(firstWord)) return i;
      }
    }
    return recipe.steps.length - 1;
  }

  String _stemWord(String word) => IngredientKey.of(word);
}

/// Erzeugt eine neue Schritt-ID (Hilfsfunktion für Editor und Importer).
String newStepId() => generateId();
