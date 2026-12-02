import 'package:flutter/widgets.dart';

import '../../../domain/importing/recipe_draft.dart';
import '../../../domain/recipes/recipe_validation.dart';
import '../../../domain/units/quantity.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/formatting.dart';

/// Übersetzt jede [RecipeIssue] in einen verständlichen, lokalisierten Satz.
String issueText(BuildContext context, RecipeIssue issue) {
  final l10n = context.l10n;
  final rawName = issue.ingredientName?.trim() ?? '';
  final name = rawName.isEmpty ? l10n.editorIngredientUnnamed : rawName;
  final step = (issue.stepIndex ?? 0) + 1;
  String quantity(Quantity? q) => q == null ? '' : context.quantityText(q);
  return switch (issue.code) {
    RecipeIssueCode.missingName => l10n.editorIssueMissingName,
    RecipeIssueCode.invalidYield => l10n.editorIssueInvalidYield,
    RecipeIssueCode.ingredientMissingName =>
      l10n.editorIssueIngredientMissingName,
    RecipeIssueCode.ingredientInvalidAmount =>
      l10n.editorIssueIngredientInvalidAmount(name),
    RecipeIssueCode.ingredientInvalidUnit =>
      l10n.editorIssueIngredientInvalidUnit(name),
    RecipeIssueCode.duplicateIngredientId =>
      l10n.editorIssueDuplicateIngredient(name),
    RecipeIssueCode.stepEmptyText => l10n.editorIssueStepEmptyText(step),
    RecipeIssueCode.stepInvalidTimer => l10n.editorIssueStepInvalidTimer(step),
    RecipeIssueCode.stepUnknownIngredient =>
      l10n.editorIssueStepUnknownIngredient(step),
    RecipeIssueCode.stepInvalidUseAmount =>
      l10n.editorIssueStepInvalidUseAmount(step, name),
    RecipeIssueCode.stepInvalidUseUnit => l10n.editorIssueStepInvalidUseUnit(
      step,
      name,
    ),
    RecipeIssueCode.stepIncompatibleUnit =>
      l10n.editorIssueStepIncompatibleUnit(
        step,
        name,
        quantity(issue.expected),
        quantity(issue.actual),
      ),
    RecipeIssueCode.ingredientOverused => l10n.editorIssueOverused(
      name,
      quantity(issue.actual),
      quantity(issue.expected),
    ),
    RecipeIssueCode.ingredientUnderused => l10n.editorIssueUnderused(
      name,
      quantity(issue.expected),
      quantity(issue.actual),
    ),
    RecipeIssueCode.ingredientUnused => l10n.editorIssueUnused(name),
  };
}

/// Übersetzt einen Importhinweis in einen verständlichen Satz.
String importWarningText(AppLocalizations l10n, ImportWarning warning) {
  final detail = warning.detail?.trim() ?? '';
  return switch (warning.code) {
    ImportWarningCode.titleNotFound => l10n.editorImportTitleNotFound,
    ImportWarningCode.noIngredientsFound => l10n.editorImportNoIngredients,
    ImportWarningCode.noStepsFound => l10n.editorImportNoSteps,
    ImportWarningCode.yieldNotFound => l10n.editorImportYieldNotFound,
    ImportWarningCode.amountMissing => l10n.editorImportAmountMissing(
      detail.isEmpty ? l10n.editorIngredientUnnamed : detail,
    ),
    ImportWarningCode.textTruncated => l10n.editorImportTruncated,
    ImportWarningCode.partialExtraction => l10n.editorImportPartial,
  };
}
