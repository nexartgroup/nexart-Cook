import '../models/recipe.dart';
import '../units/quantity.dart';
import '../units/unit_catalog.dart';
import '../units/unit_converter.dart';

enum IssueSeverity {
  /// Blockiert das Speichern.
  error,

  /// Hinweis; das Rezept bleibt speicherbar, wird aber als unvollständig markiert.
  warning,
}

enum RecipeIssueCode {
  missingName,
  invalidYield,
  ingredientMissingName,
  ingredientInvalidAmount,
  ingredientInvalidUnit,
  duplicateIngredientId,
  stepEmptyText,
  stepInvalidTimer,
  stepUnknownIngredient,
  stepInvalidUseAmount,
  stepInvalidUseUnit,
  stepIncompatibleUnit,
  ingredientOverused,
  ingredientUnderused,
  ingredientUnused,
}

class RecipeIssue {
  const RecipeIssue({
    required this.code,
    required this.severity,
    this.ingredientId,
    this.ingredientName,
    this.stepIndex,
    this.expected,
    this.actual,
  });

  final RecipeIssueCode code;
  final IssueSeverity severity;
  final String? ingredientId;
  final String? ingredientName;

  /// Nullbasierter Index des betroffenen Schritts.
  final int? stepIndex;

  /// Soll-/Ist-Mengen bei Verbrauchsabweichungen.
  final Quantity? expected;
  final Quantity? actual;

  @override
  String toString() =>
      'RecipeIssue($code, $severity, ingredient: $ingredientId, step: $stepIndex)';
}

enum ConsumptionStatus { exact, under, over, unused }

/// Verbrauch einer einzelnen Zutat über alle Schritte hinweg.
class IngredientConsumption {
  const IngredientConsumption({
    required this.ingredient,
    required this.planned,
    required this.consumed,
    required this.status,
  });

  final Ingredient ingredient;
  final Quantity planned;

  /// In der Einheit der Zutat; bei inkompatiblen Einheiten 0.
  final Quantity consumed;
  final ConsumptionStatus status;

  /// Noch nicht verbrauchte Menge (negativ bei Überverbrauch).
  Quantity get remaining =>
      Quantity(roundAmount(planned.amount - consumed.amount), planned.unitId);
}

class RecipeValidationResult {
  const RecipeValidationResult({
    required this.issues,
    required this.consumption,
  });

  final List<RecipeIssue> issues;
  final List<IngredientConsumption> consumption;

  List<RecipeIssue> get errors =>
      issues.where((i) => i.severity == IssueSeverity.error).toList();

  List<RecipeIssue> get warnings =>
      issues.where((i) => i.severity == IssueSeverity.warning).toList();

  bool get hasErrors => issues.any((i) => i.severity == IssueSeverity.error);

  /// Strukturell gültig (keine Fehler); Verbrauch kann noch unvollständig sein.
  bool get isValid => !hasErrors;

  /// Alle Zutaten sind genau einmal vollständig verbraucht.
  bool get isConsumptionComplete =>
      consumption.every((c) => c.status == ConsumptionStatus.exact);

  /// Gültig und vollständig verbraucht.
  bool get isComplete => isValid && isConsumptionComplete;

  Iterable<IngredientConsumption> get underConsumed =>
      consumption.where((c) => c.status == ConsumptionStatus.under);

  Iterable<IngredientConsumption> get overConsumed =>
      consumption.where((c) => c.status == ConsumptionStatus.over);

  Iterable<IngredientConsumption> get unused =>
      consumption.where((c) => c.status == ConsumptionStatus.unused);

  Iterable<RecipeIssue> issuesFor(String ingredientId) =>
      issues.where((i) => i.ingredientId == ingredientId);
}

/// Reine Domainlogik zur Prüfung von Rezepten (inkl. Zutatenverbrauch).
class RecipeValidator {
  const RecipeValidator({UnitConverter converter = const UnitConverter()})
    : _converter = converter;

  final UnitConverter _converter;

  RecipeValidationResult validate(Recipe recipe) {
    final issues = <RecipeIssue>[];

    if (recipe.name.trim().isEmpty) {
      issues.add(
        const RecipeIssue(
          code: RecipeIssueCode.missingName,
          severity: IssueSeverity.error,
        ),
      );
    }
    final yieldQ = recipe.yieldQuantity;
    if (!yieldQ.amount.isFinite ||
        yieldQ.amount <= 0 ||
        !UnitCatalog.isValid(yieldQ.unitId)) {
      issues.add(
        const RecipeIssue(
          code: RecipeIssueCode.invalidYield,
          severity: IssueSeverity.error,
        ),
      );
    }

    final seenIds = <String>{};
    for (final ingredient in recipe.ingredients) {
      if (!seenIds.add(ingredient.id)) {
        issues.add(
          RecipeIssue(
            code: RecipeIssueCode.duplicateIngredientId,
            severity: IssueSeverity.error,
            ingredientId: ingredient.id,
            ingredientName: ingredient.name,
          ),
        );
      }
      if (ingredient.name.trim().isEmpty) {
        issues.add(
          RecipeIssue(
            code: RecipeIssueCode.ingredientMissingName,
            severity: IssueSeverity.error,
            ingredientId: ingredient.id,
          ),
        );
      }
      if (!ingredient.amount.isFinite || ingredient.amount <= 0) {
        issues.add(
          RecipeIssue(
            code: RecipeIssueCode.ingredientInvalidAmount,
            severity: IssueSeverity.error,
            ingredientId: ingredient.id,
            ingredientName: ingredient.name,
          ),
        );
      }
      if (!UnitCatalog.isValid(ingredient.unitId)) {
        issues.add(
          RecipeIssue(
            code: RecipeIssueCode.ingredientInvalidUnit,
            severity: IssueSeverity.error,
            ingredientId: ingredient.id,
            ingredientName: ingredient.name,
          ),
        );
      }
    }

    final consumedById = <String, double>{
      for (final i in recipe.ingredients) i.id: 0,
    };
    final validIngredients = <String, Ingredient>{
      for (final i in recipe.ingredients) i.id: i,
    };

    for (var s = 0; s < recipe.steps.length; s++) {
      final step = recipe.steps[s];
      if (step.text.trim().isEmpty) {
        issues.add(
          RecipeIssue(
            code: RecipeIssueCode.stepEmptyText,
            severity: IssueSeverity.error,
            stepIndex: s,
          ),
        );
      }
      final timer = step.timerSeconds;
      if (timer != null && timer <= 0) {
        issues.add(
          RecipeIssue(
            code: RecipeIssueCode.stepInvalidTimer,
            severity: IssueSeverity.error,
            stepIndex: s,
          ),
        );
      }
      for (final use in step.uses) {
        final ingredient = validIngredients[use.ingredientId];
        if (ingredient == null) {
          // HARTE REGEL: Schritte dürfen nur Zutaten des Rezepts verwenden.
          issues.add(
            RecipeIssue(
              code: RecipeIssueCode.stepUnknownIngredient,
              severity: IssueSeverity.error,
              ingredientId: use.ingredientId,
              stepIndex: s,
            ),
          );
          continue;
        }
        if (!use.amount.isFinite || use.amount <= 0) {
          issues.add(
            RecipeIssue(
              code: RecipeIssueCode.stepInvalidUseAmount,
              severity: IssueSeverity.error,
              ingredientId: ingredient.id,
              ingredientName: ingredient.name,
              stepIndex: s,
            ),
          );
          continue;
        }
        if (!UnitCatalog.isValid(use.unitId)) {
          issues.add(
            RecipeIssue(
              code: RecipeIssueCode.stepInvalidUseUnit,
              severity: IssueSeverity.error,
              ingredientId: ingredient.id,
              ingredientName: ingredient.name,
              stepIndex: s,
            ),
          );
          continue;
        }
        final converted = _converter.convert(
          use.amount,
          use.unitId,
          ingredient.unitId,
          info: ingredient.conversion,
        );
        if (converted == null) {
          issues.add(
            RecipeIssue(
              code: RecipeIssueCode.stepIncompatibleUnit,
              severity: IssueSeverity.error,
              ingredientId: ingredient.id,
              ingredientName: ingredient.name,
              stepIndex: s,
              expected: ingredient.quantity,
              actual: use.quantity,
            ),
          );
          continue;
        }
        consumedById[ingredient.id] =
            (consumedById[ingredient.id] ?? 0) + converted;
      }
    }

    final consumption = <IngredientConsumption>[];
    for (final ingredient in recipe.ingredients) {
      final consumedAmount = roundAmount(consumedById[ingredient.id] ?? 0);
      final planned = ingredient.quantity;
      final ConsumptionStatus status;
      if (consumedAmount <= 0) {
        status = ConsumptionStatus.unused;
      } else if (amountsEqual(consumedAmount, planned.amount)) {
        status = ConsumptionStatus.exact;
      } else if (consumedAmount < planned.amount) {
        status = ConsumptionStatus.under;
      } else {
        status = ConsumptionStatus.over;
      }
      final consumed = Quantity(consumedAmount, ingredient.unitId);
      consumption.add(
        IngredientConsumption(
          ingredient: ingredient,
          planned: planned,
          consumed: consumed,
          status: status,
        ),
      );
      switch (status) {
        case ConsumptionStatus.exact:
          break;
        case ConsumptionStatus.over:
          issues.add(
            RecipeIssue(
              code: RecipeIssueCode.ingredientOverused,
              severity: IssueSeverity.error,
              ingredientId: ingredient.id,
              ingredientName: ingredient.name,
              expected: planned,
              actual: consumed,
            ),
          );
        case ConsumptionStatus.under:
          issues.add(
            RecipeIssue(
              code: RecipeIssueCode.ingredientUnderused,
              severity: IssueSeverity.warning,
              ingredientId: ingredient.id,
              ingredientName: ingredient.name,
              expected: planned,
              actual: consumed,
            ),
          );
        case ConsumptionStatus.unused:
          issues.add(
            RecipeIssue(
              code: RecipeIssueCode.ingredientUnused,
              severity: IssueSeverity.warning,
              ingredientId: ingredient.id,
              ingredientName: ingredient.name,
              expected: planned,
              actual: consumed,
            ),
          );
      }
    }

    return RecipeValidationResult(issues: issues, consumption: consumption);
  }
}
