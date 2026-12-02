import '../models/recipe.dart';
import '../units/quantity.dart';

/// Portionsskalierung: rechnet Zutaten- und Schrittmengen auf eine andere
/// Rezeptmenge um. Timer werden bewusst NICHT skaliert.
abstract final class RecipeScaler {
  /// Faktor von [baseYield] auf [targetYield]. Ungültige Werte ergeben 1.
  static double factor(double baseYield, double targetYield) {
    if (!baseYield.isFinite ||
        !targetYield.isFinite ||
        baseYield <= 0 ||
        targetYield <= 0) {
      return 1;
    }
    return targetYield / baseYield;
  }

  static Quantity scaleQuantity(Quantity q, double factor) =>
      Quantity(roundAmount(q.amount * factor), q.unitId);

  static Recipe scale(Recipe recipe, double targetYield) {
    final f = factor(recipe.yieldAmount, targetYield);
    if (f == 1) return recipe;
    return recipe.copyWith(
      yieldQuantity: Quantity(targetYield, recipe.yieldQuantity.unitId),
      ingredients: <Ingredient>[
        for (final i in recipe.ingredients)
          i.copyWith(amount: roundAmount(i.amount * f)),
      ],
      steps: <RecipeStep>[
        for (final s in recipe.steps)
          s.copyWith(
            uses: <StepIngredientUse>[
              for (final u in s.uses)
                u.copyWith(amount: roundAmount(u.amount * f)),
            ],
          ),
      ],
    );
  }
}
