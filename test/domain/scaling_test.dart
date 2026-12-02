import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/recipes/recipe_scaler.dart';
import 'package:nexart_cook/domain/recipes/recipe_validation.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

void main() {
  final base = recipe(
    yieldQuantity: const Quantity(4, 'portion'),
    ingredients: <Ingredient>[
      ing('mehl', 'Mehl', 500, 'g'),
      ing('milch', 'Milch', 300, 'ml'),
      ing('ei', 'Eier', 2, 'piece'),
    ],
    steps: <RecipeStep>[
      step(
        's1',
        'Mischen',
        timer: 600,
        uses: <StepIngredientUse>[
          use('mehl', 500, 'g'),
          use('milch', 300, 'ml'),
          use('ei', 2, 'piece'),
        ],
      ),
    ],
  );

  group('Portionsskalierung', () {
    test('Faktor', () {
      expect(RecipeScaler.factor(4, 6), 1.5);
      expect(RecipeScaler.factor(4, 2), 0.5);
      expect(RecipeScaler.factor(4, 4), 1);
    });

    test('ungültige Zielmengen ergeben Faktor 1', () {
      expect(RecipeScaler.factor(4, 0), 1);
      expect(RecipeScaler.factor(4, -2), 1);
      expect(RecipeScaler.factor(0, 4), 1);
      expect(RecipeScaler.factor(4, double.nan), 1);
    });

    test('Zutaten und Schrittmengen werden mitskaliert, Timer nicht', () {
      final scaled = RecipeScaler.scale(base, 6);
      expect(scaled.yieldAmount, 6);
      expect(scaled.ingredients.map((i) => i.amount), [750, 450, 3]);
      expect(scaled.steps.first.uses.map((u) => u.amount), [750, 450, 3]);
      expect(scaled.steps.first.timerSeconds, 600);
    });

    test('Skalierung erhält die Konsistenz des Zutatenverbrauchs', () {
      for (final target in [1.0, 2.0, 3.0, 5.0, 7.5, 12.0]) {
        final scaled = RecipeScaler.scale(base, target);
        expect(
          const RecipeValidator().validate(scaled).isComplete,
          isTrue,
          reason: 'Ziel $target',
        );
      }
    });

    test('Halbieren und Runden', () {
      final scaled = RecipeScaler.scale(base, 1);
      expect(scaled.ingredients.map((i) => i.amount), [125, 75, 0.5]);
    });

    test('scaleQuantity rundet auf drei Stellen', () {
      expect(
        RecipeScaler.scaleQuantity(const Quantity(1, 'g'), 1 / 3).amount,
        0.333,
      );
    });

    test('Originalrezept bleibt unverändert', () {
      RecipeScaler.scale(base, 8);
      expect(base.ingredients.first.amount, 500);
    });
  });
}
