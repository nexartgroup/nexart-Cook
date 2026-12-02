import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/household.dart';
import '../../domain/models/meal_plan.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/household_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import '../recipes/recipe_picker.dart';
import 'plan_actions.dart';
import 'plan_formatting.dart';
import 'plan_widgets.dart';
import 'quantity_field.dart';

/// Slot-Editor: alle Rezepte einer Mahlzeit (Tag + Slot) bearbeiten. Je
/// Eintrag Menge, Personen, Verschieben und Löschen; dazu weiteres Rezept
/// hinzufügen und die ganze Mahlzeit leeren.
Future<void> showSlotEditor(
  BuildContext context, {
  required DateTime date,
  required String slotId,
  RecipePicker picker = pickRecipe,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    sheetAnimationStyle: sheetAnimation(context),
    builder: (sheetContext) => _SlotEditorSheet(
      rootContext: context,
      date: date,
      slotId: slotId,
      picker: picker,
    ),
  );
}

class _SlotEditorSheet extends StatefulWidget {
  const _SlotEditorSheet({
    required this.rootContext,
    required this.date,
    required this.slotId,
    required this.picker,
  });

  /// Kontext des Aufrufers: für Meldungen, die das Sheet überleben.
  final BuildContext rootContext;
  final DateTime date;
  final String slotId;
  final RecipePicker picker;

  @override
  State<_SlotEditorSheet> createState() => _SlotEditorSheetState();
}

class _SlotEditorSheetState extends State<_SlotEditorSheet> {
  late final PlanController _plan = context.read<PlanController>();
  Future<void> _pending = Future<void>.value();
  PlannedMealEntry? _removed;

  /// Änderungen laufen nacheinander, damit keine zwei Speichervorgänge denselben
  /// Eintrag gegeneinander überschreiben.
  void _enqueue(Future<void> Function() operation) {
    _pending = _pending.then((_) => operation()).catchError((Object e) {
      final root = widget.rootContext;
      if (root.mounted) showSnack(root, errorMessage(root, e));
    });
  }

  void _update(String id, PlannedMealEntry Function(PlannedMealEntry) change) {
    _enqueue(() async {
      final current = _plan.entryById(id);
      if (current == null) return;
      await _plan.updateEntry(change(current));
    });
  }

  void _togglePerson(PlannedMealEntry entry, Person person) {
    _update(entry.id, (current) {
      final ids = <String>[...current.personIds];
      if (!ids.remove(person.id)) ids.add(person.id);
      return current.copyWith(personIds: ids);
    });
  }

  void _remove(PlannedMealEntry entry) {
    setState(() => _removed = entry);
    _enqueue(() => _plan.removeEntry(entry.id));
  }

  void _undoRemove() {
    final entry = _removed;
    if (entry == null) return;
    setState(() => _removed = null);
    _enqueue(() => _plan.updateEntry(entry));
  }

  Future<void> _move(PlannedMealEntry entry) async {
    final messenger = ScaffoldMessenger.of(widget.rootContext);
    final format = PlanFormat.of(context);
    final slots = context.read<CatalogController>();
    final target = await moveEntryWithDialog(context, entry);
    if (target == null || !mounted) return;
    if (_plan.entriesFor(widget.date, widget.slotId).isEmpty) {
      Navigator.pop(context);
      final slotName = slots
          .slotById(target.slotId)
          .names
          .resolve(format.languageCode);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              format.l10n.planEntryMovedSnack(
                format.dayLong(target.date),
                slotName,
              ),
            ),
          ),
        );
    }
  }

  Future<void> _clear() async {
    final l10n = context.l10n;
    final format = PlanFormat.of(context);
    final slotName = context
        .read<CatalogController>()
        .slotById(widget.slotId)
        .names
        .resolve(format.languageCode);
    final removed = _plan.entriesFor(widget.date, widget.slotId);
    if (removed.isEmpty) return;
    final messenger = ScaffoldMessenger.of(widget.rootContext);
    final confirmed = await confirmDialog(
      context,
      title: l10n.planClearTitle,
      message: l10n.planClearMessage(
        removed.length,
        slotName,
        format.dayLong(widget.date),
      ),
      confirmLabel: l10n.actionClear,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await _pending;
      await _plan.clearSlot(widget.date, widget.slotId);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 8),
          content: Text(l10n.planClearedSnack),
          action: SnackBarAction(
            label: l10n.actionUndo,
            onPressed: () async {
              try {
                for (final entry in removed) {
                  await _plan.updateEntry(entry);
                }
              } on Object {
                // Rückgängig ist ein Komfort.
              }
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final format = PlanFormat.of(context);
    final slotName = context
        .read<CatalogController>()
        .slotById(widget.slotId)
        .names
        .resolve(format.languageCode);
    final persons = context.watch<HouseholdController>().persons;
    final plan = context.watch<PlanController>();
    final entries = plan.entriesFor(widget.date, widget.slotId);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                l10n.planEditorTitle(slotName, format.dayLong(widget.date)),
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 12),
            if (_removed != null) ...<Widget>[
              NoticeBox(
                message: l10n.planEntryRemovedSnack(
                  context
                          .read<RecipeController>()
                          .byId(_removed!.recipeId)
                          ?.name ??
                      '',
                ),
                icon: Icons.delete_outline,
                action: TextButton(
                  key: const ValueKey<String>('editor-undo'),
                  onPressed: _undoRemove,
                  child: Text(l10n.actionUndo),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.planEditorEmpty,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            for (final entry in entries)
              _EntryEditorCard(
                key: ValueKey<String>('editor-entry-${entry.id}'),
                entry: entry,
                persons: persons,
                onQuantity: (value) => _update(
                  entry.id,
                  (current) => current.copyWith(quantity: value),
                ),
                onTogglePerson: (person) => _togglePerson(entry, person),
                onMove: () => _move(entry),
                onRemove: () => _remove(entry),
              ),
            OutlinedButton.icon(
              key: const ValueKey<String>('editor-add-recipe'),
              onPressed: () => addRecipeToSlot(
                context,
                date: widget.date,
                slotId: widget.slotId,
                picker: widget.picker,
                undoSnack: false,
              ),
              icon: const Icon(Icons.add),
              label: Text(l10n.planEditorAddRecipe),
            ),
            if (entries.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextButton.icon(
                  key: const ValueKey<String>('editor-clear'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: _clear,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: Text(l10n.planEditorClear),
                ),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                key: const ValueKey<String>('editor-done'),
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.actionDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryEditorCard extends StatelessWidget {
  const _EntryEditorCard({
    super.key,
    required this.entry,
    required this.persons,
    required this.onQuantity,
    required this.onTogglePerson,
    required this.onMove,
    required this.onRemove,
  });

  final PlannedMealEntry entry;
  final List<Person> persons;
  final ValueChanged<double> onQuantity;
  final ValueChanged<Person> onTogglePerson;
  final VoidCallback onMove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final recipe = context.read<RecipeController>().byId(entry.recipeId);
    final hint = stockHintFor(
      context.read<PlanController>().consumptionFor(entry.id),
    );
    return PanelCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  recipe?.name ?? l10n.planRecipeMissing,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                key: ValueKey<String>('editor-remove-${entry.id}'),
                tooltip: l10n.planEntryRemoveTooltip,
                icon: const Icon(Icons.delete_outline),
                onPressed: onRemove,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (hint != null) ...<Widget>[
                  StockHintLabel(hint),
                  const SizedBox(height: 10),
                ],
                Text(l10n.planQuantityLabel, style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                QuantityField(
                  key: ValueKey<String>('editor-quantity-${entry.id}'),
                  value: entry.quantity,
                  unitId: recipe?.yieldQuantity.unitId ?? 'portion',
                  commitOnDispose: true,
                  onChanged: onQuantity,
                ),
                const SizedBox(height: 12),
                Text(l10n.planPersonsLabel, style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                if (persons.isEmpty)
                  Text(
                    l10n.planPersonsNoneInHousehold,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  PersonChips(
                    persons: persons,
                    selected: entry.personIds.toSet(),
                    onToggle: onTogglePerson,
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: ValueKey<String>('editor-move-${entry.id}'),
                  onPressed: onMove,
                  icon: const Icon(Icons.drive_file_move_outlined),
                  label: Text(l10n.planActionMove),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
