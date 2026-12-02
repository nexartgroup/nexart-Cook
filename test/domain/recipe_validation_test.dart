import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/recipes/consumption_assigner.dart';
import 'package:nexart_cook/domain/recipes/recipe_validation.dart';
import 'package:nexart_cook/domain/units/conversion_info.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

void main() {
  const validator = RecipeValidator();

  Recipe flourRecipe(List<StepIngredientUse> uses, {double amount = 500}) =>
      recipe(
        ingredients: <Ingredient>[ing('mehl', 'Mehl', amount, 'g')],
        steps: <RecipeStep>[step('s1', 'Mehl sieben', uses: uses)],
      );

  group('Rezeptvalidierung (Datenintegrität)', () {
    test('gültiges, vollständig verbrauchtes Rezept', () {
      final result = validator.validate(flourRecipe([use('mehl', 500, 'g')]));
      expect(result.isValid, isTrue);
      expect(result.isConsumptionComplete, isTrue);
      expect(result.isComplete, isTrue);
      expect(result.issues, isEmpty);
    });

    test('fehlender Rezeptname', () {
      final result = validator.validate(recipe(name: '   '));
      expect(
        result.errors.map((e) => e.code),
        contains(RecipeIssueCode.missingName),
      );
    });

    test('ungültige Rezeptmenge', () {
      expect(
        validator
            .validate(recipe(yieldQuantity: const Quantity(0, 'portion')))
            .errors
            .map((e) => e.code),
        contains(RecipeIssueCode.invalidYield),
      );
      expect(
        validator
            .validate(recipe(yieldQuantity: const Quantity(2, 'xyz')))
            .errors
            .map((e) => e.code),
        contains(RecipeIssueCode.invalidYield),
      );
    });

    test(
      'ungültige Zutaten: leerer Name, negative Menge, ungültige Einheit',
      () {
        final result = validator.validate(
          recipe(
            ingredients: <Ingredient>[
              ing('a', '', 1, 'g'),
              ing('b', 'Salz', -3, 'g'),
              ing('c', 'Zucker', 0, 'g'),
              ing('d', 'Reis', 100, 'foo'),
            ],
          ),
        );
        final codes = result.errors.map((e) => e.code).toList();
        expect(codes, contains(RecipeIssueCode.ingredientMissingName));
        expect(
          codes
              .where((c) => c == RecipeIssueCode.ingredientInvalidAmount)
              .length,
          2,
        );
        expect(codes, contains(RecipeIssueCode.ingredientInvalidUnit));
        expect(result.hasErrors, isTrue);
      },
    );

    test('doppelte Zutaten-IDs', () {
      final result = validator.validate(
        recipe(
          ingredients: <Ingredient>[
            ing('a', 'Salz', 1, 'g'),
            ing('a', 'Pfeffer', 1, 'g'),
          ],
        ),
      );
      expect(
        result.errors.map((e) => e.code),
        contains(RecipeIssueCode.duplicateIngredientId),
      );
    });

    test('REGEL 1: Schritt darf nur Zutaten des Rezepts verwenden', () {
      final result = validator.validate(
        recipe(
          ingredients: <Ingredient>[ing('mehl', 'Mehl', 500, 'g')],
          steps: <RecipeStep>[
            step(
              's1',
              'Mischen',
              uses: <StepIngredientUse>[
                use('mehl', 500, 'g'),
                use('gibt-es-nicht', 100, 'g'),
              ],
            ),
          ],
        ),
      );
      final unknown = result.errors.where(
        (e) => e.code == RecipeIssueCode.stepUnknownIngredient,
      );
      expect(unknown.length, 1);
      expect(unknown.first.ingredientId, 'gibt-es-nicht');
      expect(unknown.first.stepIndex, 0);
      expect(result.isValid, isFalse);
    });

    test(
      'ungültige Schrittdaten: leerer Text, negativer Timer, negative Menge',
      () {
        final result = validator.validate(
          recipe(
            ingredients: <Ingredient>[ing('mehl', 'Mehl', 500, 'g')],
            steps: <RecipeStep>[
              step(
                's1',
                '',
                uses: <StepIngredientUse>[use('mehl', -5, 'g')],
                timer: -10,
              ),
              step('s2', 'x', uses: <StepIngredientUse>[use('mehl', 5, 'foo')]),
            ],
          ),
        );
        final codes = result.errors.map((e) => e.code).toList();
        expect(
          codes,
          containsAll(<RecipeIssueCode>[
            RecipeIssueCode.stepEmptyText,
            RecipeIssueCode.stepInvalidTimer,
            RecipeIssueCode.stepInvalidUseAmount,
            RecipeIssueCode.stepInvalidUseUnit,
          ]),
        );
      },
    );

    test('inkompatible Einheit im Schritt (Gramm Mehl in ml)', () {
      final result = validator.validate(flourRecipe([use('mehl', 100, 'ml')]));
      expect(
        result.errors.map((e) => e.code),
        contains(RecipeIssueCode.stepIncompatibleUnit),
      );
    });
  });

  group('Zutatenverbrauch', () {
    test('zu wenig verbraucht: 400 g von 500 g → Warnung', () {
      final result = validator.validate(flourRecipe([use('mehl', 400, 'g')]));
      expect(result.isConsumptionComplete, isFalse);
      expect(result.isComplete, isFalse);
      expect(result.isValid, isTrue);
      final under = result.underConsumed.single;
      expect(under.ingredient.id, 'mehl');
      expect(under.consumed.amount, 400);
      expect(under.remaining.amount, 100);
      expect(result.warnings.single.code, RecipeIssueCode.ingredientUnderused);
    });

    test('zu viel verbraucht: 600 g von 500 g → ungültig', () {
      final result = validator.validate(flourRecipe([use('mehl', 600, 'g')]));
      expect(result.isValid, isFalse);
      expect(result.overConsumed.single.ingredient.id, 'mehl');
      expect(result.overConsumed.single.remaining.amount, -100);
      expect(result.errors.single.code, RecipeIssueCode.ingredientOverused);
    });

    test('überhaupt nicht verwendet', () {
      final result = validator.validate(
        recipe(
          ingredients: <Ingredient>[
            ing('mehl', 'Mehl', 500, 'g'),
            ing('salz', 'Salz', 1, 'pinch'),
          ],
          steps: <RecipeStep>[
            step(
              's1',
              'Mehl sieben',
              uses: <StepIngredientUse>[use('mehl', 500, 'g')],
            ),
          ],
        ),
      );
      expect(result.unused.single.ingredient.id, 'salz');
      expect(result.warnings.single.code, RecipeIssueCode.ingredientUnused);
      expect(result.isValid, isTrue);
      expect(result.isConsumptionComplete, isFalse);
    });

    test('Verbrauch über mehrere Schritte wird summiert', () {
      final result = validator.validate(
        recipe(
          ingredients: <Ingredient>[ing('mehl', 'Mehl', 500, 'g')],
          steps: <RecipeStep>[
            step('s1', 'a', uses: <StepIngredientUse>[use('mehl', 200, 'g')]),
            step('s2', 'b', uses: <StepIngredientUse>[use('mehl', 300, 'g')]),
          ],
        ),
      );
      expect(result.isComplete, isTrue);
    });

    test(
      'Einheiten im Schritt werden umgerechnet (0,5 kg ↔ 500 g, EL ↔ ml)',
      () {
        expect(
          validator.validate(flourRecipe([use('mehl', 0.5, 'kg')])).isComplete,
          isTrue,
        );
        final milk = recipe(
          ingredients: <Ingredient>[ing('milch', 'Milch', 300, 'ml')],
          steps: <RecipeStep>[
            step(
              's1',
              'a',
              uses: <StepIngredientUse>[
                use('milch', 10, 'tbsp'),
                use('milch', 150, 'ml'),
              ],
            ),
          ],
        );
        expect(validator.validate(milk).isComplete, isTrue);
      },
    );

    test('zutatenspezifische Umrechnung (Zehe ↔ Gramm)', () {
      final r = recipe(
        ingredients: <Ingredient>[
          const Ingredient(
            id: 'k',
            name: 'Knoblauch',
            amount: 2,
            unitId: 'clove',
            categoryId: 'produce',
            conversion: ConversionInfo(<String, double>{'clove': 5}),
          ),
        ],
        steps: <RecipeStep>[
          step('s1', 'hacken', uses: <StepIngredientUse>[use('k', 10, 'g')]),
        ],
      );
      expect(validator.validate(r).isComplete, isTrue);
    });

    test('Gleitkomma-Rauschen wird toleriert (0,1 + 0,2 = 0,3)', () {
      final r = recipe(
        ingredients: <Ingredient>[ing('z', 'Zucker', 0.3, 'kg')],
        steps: <RecipeStep>[
          step('s1', 'a', uses: <StepIngredientUse>[use('z', 0.1, 'kg')]),
          step('s2', 'b', uses: <StepIngredientUse>[use('z', 0.2, 'kg')]),
        ],
      );
      expect(validator.validate(r).isComplete, isTrue);
    });

    test(
      'Rezept ohne Schritte: alle Zutaten unverbraucht (Warnung, kein Fehler)',
      () {
        final result = validator.validate(
          recipe(ingredients: <Ingredient>[ing('mehl', 'Mehl', 500, 'g')]),
        );
        expect(result.isValid, isTrue);
        expect(result.unused.length, 1);
      },
    );
  });

  group('ConsumptionAssigner', () {
    const assigner = ConsumptionAssigner();

    test('verteilt fehlenden Rest auf den Schritt, der die Zutat erwähnt', () {
      final r = recipe(
        ingredients: <Ingredient>[
          ing('mehl', 'Mehl', 500, 'g'),
          ing('zwiebel', 'Zwiebeln', 2, 'piece'),
        ],
        steps: <RecipeStep>[
          step(
            's1',
            'Mehl sieben',
            uses: <StepIngredientUse>[use('mehl', 400, 'g')],
          ),
          step('s2', 'Zwiebeln schälen und hacken'),
          step('s3', 'Servieren'),
        ],
      );
      final fixed = assigner.autoAssign(r);
      expect(validator.validate(fixed).isComplete, isTrue);
      expect(fixed.steps[0].uses.single.amount, 500);
      expect(fixed.steps[1].uses.single.ingredientId, 'zwiebel');
      expect(fixed.steps[2].uses, isEmpty);
    });

    test('Zutat ohne Erwähnung landet im letzten Schritt', () {
      final r = recipe(
        ingredients: <Ingredient>[ing('salz', 'Salz', 1, 'pinch')],
        steps: <RecipeStep>[step('s1', 'Kochen'), step('s2', 'Servieren')],
      );
      final fixed = assigner.autoAssign(r);
      expect(fixed.steps[1].uses.single.ingredientId, 'salz');
      expect(validator.validate(fixed).isComplete, isTrue);
    });

    test('Überverbrauch wird nie automatisch verändert', () {
      final r = flourRecipe([use('mehl', 600, 'g')]);
      final fixed = assigner.autoAssign(r);
      expect(fixed.steps.first.uses.single.amount, 600);
      expect(validator.validate(fixed).isValid, isFalse);
    });
  });
}
