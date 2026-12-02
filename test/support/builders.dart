import 'dart:typed_data';

import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/domain/cooking/cooking_session.dart';
import 'package:nexart_cook/domain/cooking/step_timer.dart';
import 'package:nexart_cook/domain/localized_text.dart';
import 'package:nexart_cook/domain/models/catalog.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/units/conversion_info.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

final DateTime testNow = DateTime(2026, 10, 6, 12);

Ingredient ing(
  String id,
  String name,
  double amount,
  String unit, {
  String category = 'other',
}) => Ingredient(
  id: id,
  name: name,
  amount: amount,
  unitId: unit,
  categoryId: category,
);

StepIngredientUse use(String ingredientId, double amount, String unit) =>
    StepIngredientUse(ingredientId: ingredientId, amount: amount, unitId: unit);

RecipeStep step(
  String id,
  String text, {
  List<StepIngredientUse> uses = const <StepIngredientUse>[],
  int? timer,
}) => RecipeStep(id: id, text: text, uses: uses, timerSeconds: timer);

Recipe recipe({
  String id = 'r1',
  String name = 'Testrezept',
  Quantity yieldQuantity = const Quantity(4, 'portion'),
  List<Ingredient> ingredients = const <Ingredient>[],
  List<RecipeStep> steps = const <RecipeStep>[],
  ScalingMode scalingMode = ScalingMode.batch,
  List<String> tags = const <String>[],
  List<String> dietIds = const <String>[],
}) => Recipe(
  id: id,
  name: name,
  yieldQuantity: yieldQuantity,
  createdAt: testNow,
  updatedAt: testNow,
  ingredients: ingredients,
  steps: steps,
  scalingMode: scalingMode,
  tags: tags,
  dietIds: dietIds,
);

PlannedMealEntry entry(
  String id,
  DateTime date,
  String slot,
  String recipeId,
  double quantity, {
  List<String> persons = const <String>[],
  int position = 0,
}) => PlannedMealEntry(
  id: id,
  date: date,
  slotId: slot,
  recipeId: recipeId,
  quantity: quantity,
  personIds: persons,
  position: position,
);

/// TK-Pizza: eine Packung enthält 2 Pizzen.
Recipe pizzaRecipe() => recipe(
  id: 'pizza',
  name: 'TK-Pizza',
  yieldQuantity: const Quantity(2, 'piece'),
  ingredients: <Ingredient>[
    ing('i-pizza', 'Pizza', 1, 'pack', category: 'frozen'),
  ],
  steps: <RecipeStep>[
    step(
      's1',
      'Pizza backen',
      uses: <StepIngredientUse>[use('i-pizza', 1, 'pack')],
      timer: 720,
    ),
  ],
);

/// Umfangreicher Beispielbestand für Backup-Tests.
BackupData sampleBackupData({bool withImages = true}) {
  const household = Household(
    id: 'h1',
    name: 'Familie Muster',
    settings: <String, Object?>{'defaultServings': 2},
  );
  const persons = <Person>[
    Person(
      id: 'p1',
      householdId: 'h1',
      name: 'Anna',
      imageId: 'img-p1',
      tags: ['Eltern'],
      dietIds: ['vegetarian'],
      sortOrder: 0,
    ),
    Person(
      id: 'p2',
      householdId: 'h1',
      name: 'Ben',
      restrictions: ['Erdnüsse'],
      active: false,
      sortOrder: 1,
    ),
  ];
  final pasta =
      recipe(
        id: 'r-pasta',
        name: 'Pasta mit Tomatensoße',
        yieldQuantity: const Quantity(2, 'portion'),
        ingredients: <Ingredient>[
          ing('i1', 'Nudeln', 250, 'g', category: 'pantry'),
          ing('i2', 'Tomaten', 400, 'g', category: 'produce'),
          const Ingredient(
            id: 'i3',
            name: 'Knoblauch',
            amount: 2,
            unitId: 'clove',
            categoryId: 'produce',
            conversion: ConversionInfo(<String, double>{'clove': 5}),
            note: 'fein gehackt',
          ),
        ],
        steps: <RecipeStep>[
          step(
            's1',
            'Knoblauch hacken',
            uses: <StepIngredientUse>[use('i3', 2, 'clove')],
          ),
          step(
            's2',
            'Nudeln kochen',
            timer: 600,
            uses: <StepIngredientUse>[use('i1', 250, 'g')],
          ),
          step(
            's3',
            'Soße köcheln',
            timer: 900,
            uses: <StepIngredientUse>[use('i2', 400, 'g')],
          ),
        ],
        tags: <String>['Pasta', 'schnell'],
        dietIds: <String>['vegan'],
      ).copyWith(
        imageId: 'img-r1',
        description: 'Klassiker',
        source: 'Oma',
        favorite: true,
      );
  final pizza = pizzaRecipe();
  final plan = <PlannedMealEntry>[
    entry(
      'e1',
      DateTime(2026, 10, 5),
      'dinner',
      'r-pasta',
      2,
      persons: <String>['p1', 'p2'],
    ),
    entry(
      'e2',
      DateTime(2026, 10, 6),
      'dinner',
      'pizza',
      2,
      persons: <String>['p1'],
    ),
  ];
  final session = const CookingSession(
    id: 'cs1',
    recipeId: 'r-pasta',
    servings: 2,
    stepIndex: 1,
    startedAtMs: 1000,
    updatedAtMs: 2000,
    timers: <int, StepTimer>{
      1: StepTimer(
        stepIndex: 1,
        durationMs: 600000,
        status: TimerStatus.running,
        endsAtMs: 900000,
      ),
    },
  );
  return BackupData(
    household: household,
    persons: persons,
    recipes: <Recipe>[pasta, pizza],
    mealPlan: plan,
    manualShoppingItems: <ManualShoppingItem>[
      ManualShoppingItem(
        id: 'm1',
        name: 'Zahnpasta',
        categoryId: 'household',
        quantity: const Quantity(1, 'pack'),
        createdAt: testNow,
      ),
    ],
    shoppingChecks: const <ShoppingCheck>[
      ShoppingCheck(weekKey: '2026-10-05', itemKey: 'pizza|pack'),
    ],
    pantry: const <PantryItem>[
      PantryItem(id: 'pa1', name: 'Mehl', quantity: Quantity(1, 'kg')),
    ],
    customCategories: const <FoodCategory>[
      FoodCategory(
        id: 'cat-custom',
        names: LocalizedText({'de': 'Bäckerei Müller'}),
        sortOrder: 20,
        isSystem: false,
      ),
    ],
    settings: const <String, Object?>{
      'themeMode': 'dark',
      'language': 'de',
      'visualAlertEnabled': true,
    },
    cookingSession: session,
    images: withImages
        ? <BackupImage>[
            BackupImage(
              id: 'img-r1',
              mimeType: 'image/jpeg',
              bytes: Uint8List.fromList(
                List<int>.generate(300, (i) => i % 256),
              ),
            ),
            BackupImage(
              id: 'img-p1',
              mimeType: 'image/jpeg',
              bytes: Uint8List.fromList(<int>[1, 2, 3, 4, 5]),
            ),
          ]
        : const <BackupImage>[],
  );
}

/// Beispielbestand mit ausgetauschten Rezepten.
BackupData sampleBackupDataWith({List<Recipe>? recipes}) {
  final base = sampleBackupData(withImages: false);
  return BackupData(
    household: base.household,
    persons: base.persons,
    recipes: recipes ?? base.recipes,
    mealPlan: base.mealPlan,
    manualShoppingItems: base.manualShoppingItems,
    shoppingChecks: base.shoppingChecks,
    pantry: base.pantry,
    customCategories: base.customCategories,
    settings: base.settings,
    cookingSession: base.cookingSession,
  );
}
