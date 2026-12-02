import '../../core/ids.dart';
import '../models/catalog.dart';
import '../models/recipe.dart';
import '../recipes/category_guesser.dart';
import '../recipes/ingredient_key.dart';
import '../units/quantity.dart';
import '../units/unit_def.dart';

/// Hinweise, die beim Import entstehen und im Editor angezeigt werden.
enum ImportWarningCode {
  titleNotFound,
  noIngredientsFound,
  noStepsFound,
  yieldNotFound,
  amountMissing,
  textTruncated,
  partialExtraction,
}

class ImportWarning {
  const ImportWarning(this.code, {this.detail});

  final ImportWarningCode code;

  /// Z. B. Name der Zutat ohne erkannte Menge.
  final String? detail;
}

class DraftIngredient {
  const DraftIngredient({
    required this.name,
    required this.amount,
    required this.unitId,
    this.note,
    this.amountDetected = true,
    this.stepIndex,
  });

  final String name;
  final double amount;
  final String unitId;
  final String? note;
  final bool amountDetected;

  /// Schritt (0-basiert), der die Zutat verbraucht. Ohne Angabe wird der erste
  /// Schritt gesucht, dessen Text die Zutat nennt.
  final int? stepIndex;
}

class DraftStep {
  const DraftStep({required this.text, this.timerSeconds});

  final String text;
  final int? timerSeconds;
}

/// Vorläufiges Rezept aus einem Import (Text, PDF, Weblink, Foto). Muss vom
/// Benutzer im Editor geprüft werden, bevor es gespeichert wird.
class RecipeDraft {
  const RecipeDraft({
    this.name = '',
    this.description,
    this.notes,
    this.source,
    this.yieldAmount,
    this.yieldUnitId = UnitIds.portion,
    this.durationMinutes,
    this.tags = const <String>[],
    this.dietIds = const <String>[],
    this.ingredients = const <DraftIngredient>[],
    this.steps = const <DraftStep>[],
    this.imageUrl,
    this.warnings = const <ImportWarning>[],
  });

  final String name;
  final String? description;
  final String? notes;
  final String? source;
  final double? yieldAmount;
  final String yieldUnitId;
  final int? durationMinutes;
  final List<String> tags;
  final List<String> dietIds;
  final List<DraftIngredient> ingredients;
  final List<DraftStep> steps;

  /// Nur Weblink-Import: Adresse des Rezeptbilds (wird auf Wunsch geladen).
  final String? imageUrl;
  final List<ImportWarning> warnings;

  bool get isEmpty => name.isEmpty && ingredients.isEmpty && steps.isEmpty;

  RecipeDraft copyWith({
    String? name,
    String? source,
    String? imageUrl,
    List<ImportWarning>? warnings,
    List<String>? tags,
  }) => RecipeDraft(
    name: name ?? this.name,
    description: description,
    notes: notes,
    source: source ?? this.source,
    yieldAmount: yieldAmount,
    yieldUnitId: yieldUnitId,
    durationMinutes: durationMinutes,
    tags: tags ?? this.tags,
    dietIds: dietIds,
    ingredients: ingredients,
    steps: steps,
    imageUrl: imageUrl ?? this.imageUrl,
    warnings: warnings ?? this.warnings,
  );

  /// Baut ein [Recipe] mit frischen IDs. Zutaten werden Schritten zugeordnet,
  /// deren Text sie erwähnt; nicht zugeordnete Zutaten bleiben bewusst
  /// unverbraucht und werden im Editor als Warnung angezeigt.
  Recipe toRecipe({DateTime? now, String? imageId}) {
    final timestamp = now ?? DateTime.now();
    final built = <Ingredient>[
      for (final i in ingredients)
        Ingredient(
          id: generateId(),
          name: i.name,
          amount: i.amount > 0 ? i.amount : 1,
          unitId: UnitIds.none == i.unitId || _isValid(i.unitId)
              ? i.unitId
              : UnitIds.none,
          categoryId: CategoryGuesser.guess(i.name),
          note: i.note,
        ),
    ];

    final uses = List<List<StepIngredientUse>>.generate(
      steps.length,
      (_) => <StepIngredientUse>[],
    );
    for (var n = 0; n < built.length; n++) {
      final ingredient = built[n];
      final fixed = ingredients[n].stepIndex;
      if (fixed != null && fixed >= 0 && fixed < steps.length) {
        uses[fixed].add(
          StepIngredientUse(
            ingredientId: ingredient.id,
            amount: ingredient.amount,
            unitId: ingredient.unitId,
          ),
        );
        continue;
      }
      final key = IngredientKey.of(ingredient.name).split(' ').first;
      if (key.isEmpty) continue;
      for (var s = 0; s < steps.length; s++) {
        final words = IngredientKey.normalizeText(
          steps[s].text,
        ).split(' ').map(IngredientKey.of).toSet();
        if (words.contains(key)) {
          uses[s].add(
            StepIngredientUse(
              ingredientId: ingredient.id,
              amount: ingredient.amount,
              unitId: ingredient.unitId,
            ),
          );
          break;
        }
      }
    }

    final amount = yieldAmount != null && yieldAmount! > 0 ? yieldAmount! : 2.0;
    return Recipe(
      id: generateId(),
      name: name.trim(),
      description: description,
      notes: notes,
      source: source,
      imageId: imageId,
      yieldQuantity: Quantity(
        amount,
        _isValid(yieldUnitId) ? yieldUnitId : UnitIds.portion,
      ),
      durationMinutes: durationMinutes,
      tags: tags,
      dietIds: dietIds.where(DietCatalog.isValid).toList(),
      createdAt: timestamp,
      updatedAt: timestamp,
      ingredients: built,
      steps: <RecipeStep>[
        for (var s = 0; s < steps.length; s++)
          RecipeStep(
            id: generateId(),
            text: steps[s].text,
            timerSeconds: steps[s].timerSeconds,
            uses: uses[s],
          ),
      ],
    );
  }

  static bool _isValid(String unitId) =>
      unitId.isNotEmpty && UnitIds.none != '' && _known.contains(unitId);

  static const Set<String> _known = <String>{
    UnitIds.mg,
    UnitIds.g,
    UnitIds.kg,
    UnitIds.ml,
    UnitIds.cl,
    UnitIds.dl,
    UnitIds.l,
    UnitIds.tsp,
    UnitIds.tbsp,
    UnitIds.cup,
    UnitIds.pinch,
    UnitIds.piece,
    UnitIds.none,
    UnitIds.portion,
    UnitIds.pack,
    UnitIds.clove,
    UnitIds.bunch,
    UnitIds.can,
    UnitIds.slice,
  };
}
