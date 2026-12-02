import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/week.dart';
import '../../domain/models/household.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/recipe.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/catalog_controller.dart';
import '../../state/household_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import '../../state/settings_controller.dart';
import '../recipes/recipe_picker.dart';
import 'meal_quantity_sheet.dart';
import 'plan_formatting.dart';
import 'plan_widgets.dart';

/// Rezeptauswahl für den Wochenplan (Standard: [pickRecipe]; Tests können
/// eine Attrappe einsetzen).
typedef RecipePicker =
    Future<Recipe?> Function(
      BuildContext context, {
      List<Person> forPersons,
      String? title,
    });

/// Bottom-Sheets ohne Übergangsanimation, wenn "Bewegung reduzieren" gilt.
AnimationStyle? sheetAnimation(BuildContext context) =>
    context.read<SettingsController>().effectiveReduceMotion(context)
    ? AnimationStyle.noAnimation
    : null;

/// Wählt ein Rezept, fragt nach Menge und Personen (vorbelegt passend zum
/// Rezept und für alle aktiven Personen) und plant es ein. Zeigt optional eine
/// SnackBar mit "Rückgängig". Liefert den neuen Eintrag oder `null`.
Future<PlannedMealEntry?> addRecipeToSlot(
  BuildContext context, {
  required DateTime date,
  required String slotId,
  RecipePicker picker = pickRecipe,
  bool undoSnack = true,
}) async {
  final plan = context.read<PlanController>();
  final persons = context.read<HouseholdController>().activePersons;
  final slotName = context
      .read<CatalogController>()
      .slotById(slotId)
      .names
      .resolve(context.languageCode);
  final format = PlanFormat.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final recipe = await picker(
    context,
    forPersons: persons,
    title: l10n.planEditorPickRecipeTitle(slotName),
  );
  if (recipe == null || !context.mounted) return null;
  final choice = await showMealQuantitySheet(context, recipe: recipe);
  if (choice == null || !context.mounted) return null;
  try {
    final entry = await plan.addEntry(
      date: date,
      slotId: slotId,
      recipeId: recipe.id,
      quantity: choice.quantity,
      personIds: choice.personIds,
    );
    if (undoSnack) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            persist: false,
            duration: const Duration(seconds: 8),
            content: Text(
              l10n.planEntryAddedSnack(
                recipe.name,
                format.dayLong(date),
                slotName,
              ),
            ),
            action: SnackBarAction(
              label: l10n.actionUndo,
              onPressed: () async {
                try {
                  await plan.removeEntry(entry.id);
                } on Object {
                  // Rückgängig ist ein Komfort; ein Fehler ändert den Plan nicht.
                }
              },
            ),
          ),
        );
    }
    return entry;
  } on Object catch (e) {
    if (context.mounted) showSnack(context, errorMessage(context, e));
    return null;
  }
}

/// Entfernt einen Eintrag und bietet in einer SnackBar "Rückgängig" an.
Future<void> deleteEntryWithUndo(
  BuildContext context,
  PlannedMealEntry entry,
) async {
  final plan = context.read<PlanController>();
  final recipeName =
      context.read<RecipeController>().byId(entry.recipeId)?.name ?? '';
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  try {
    await plan.removeEntry(entry.id);
  } on Object catch (e) {
    if (context.mounted) showSnack(context, errorMessage(context, e));
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 8),
        content: Text(l10n.planEntryRemovedSnack(recipeName)),
        action: SnackBarAction(
          label: l10n.actionUndo,
          onPressed: () async {
            try {
              await plan.updateEntry(entry);
            } on Object {
              // Siehe oben.
            }
          },
        ),
      ),
    );
}

/// Dialog "Verschieben nach": Tag und Mahlzeit wählen, dann `moveEntry`.
/// Liefert das Ziel, wenn verschoben wurde.
Future<({DateTime date, String slotId})?> moveEntryWithDialog(
  BuildContext context,
  PlannedMealEntry entry,
) async {
  final plan = context.read<PlanController>();
  final target = await showDialog<({DateTime date, String slotId})>(
    context: context,
    builder: (context) => _MoveEntryDialog(entry: entry),
  );
  if (target == null || !context.mounted) return null;
  try {
    await plan.moveEntry(entry.id, date: target.date, slotId: target.slotId);
    return target;
  } on Object catch (e) {
    if (context.mounted) showSnack(context, errorMessage(context, e));
    return null;
  }
}

class _MoveEntryDialog extends StatefulWidget {
  const _MoveEntryDialog({required this.entry});

  final PlannedMealEntry entry;

  @override
  State<_MoveEntryDialog> createState() => _MoveEntryDialogState();
}

class _MoveEntryDialogState extends State<_MoveEntryDialog> {
  late DateTime _date = widget.entry.date;
  late String _slotId = widget.entry.slotId;

  bool get _changed =>
      !isSameDay(_date, widget.entry.date) || _slotId != widget.entry.slotId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final catalog = context.read<CatalogController>();
    final plan = context.read<PlanController>();
    final recipe = context.read<RecipeController>().byId(widget.entry.recipeId);
    final theme = Theme.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.planMoveTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (recipe != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(recipe.name, style: theme.textTheme.titleMedium),
            ),
          Text(l10n.planDayLabel, style: theme.textTheme.labelLarge),
          DaySelector(
            selected: _date,
            today: plan.today,
            onChanged: (day) => setState(() => _date = day),
          ),
          const SizedBox(height: 8),
          Text(l10n.planSlotLabel, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          SlotSelector(
            slots: catalog.slots,
            selectedId: _slotId,
            onChanged: (id) => setState(() => _slotId = id),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('move-confirm'),
          onPressed: _changed
              ? () => Navigator.pop(context, (date: _date, slotId: _slotId))
              : null,
          child: Text(l10n.planMoveConfirm),
        ),
      ],
    );
  }
}
