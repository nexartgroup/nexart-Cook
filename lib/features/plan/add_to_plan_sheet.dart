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
import 'plan_actions.dart';
import 'plan_formatting.dart';
import 'plan_widgets.dart';
import 'quantity_choices.dart';
import 'quantity_field.dart';

/// "Zum Wochenplan hinzufügen": Tag, Mahlzeit, Menge und Personen wählen.
///
/// Nach dem Bestätigen erscheint eine SnackBar mit "Rückgängig".
Future<void> showAddToPlanSheet(
  BuildContext context, {
  required Recipe recipe,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final plan = context.read<PlanController>();
  final format = PlanFormat.of(context);
  final slots = context.read<CatalogController>();
  final result = await showModalBottomSheet<PlannedMealEntry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    sheetAnimationStyle: sheetAnimation(context),
    builder: (context) => _AddToPlanSheet(recipe: recipe),
  );
  if (result == null) return;
  final slotName = slots
      .slotById(result.slotId)
      .names
      .resolve(format.languageCode);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 8),
        content: Text(
          format.l10n.planEntryAddedSnack(
            recipe.name,
            format.dayLong(result.date),
            slotName,
          ),
        ),
        action: SnackBarAction(
          label: format.l10n.actionUndo,
          onPressed: () async {
            try {
              await plan.removeEntry(result.id);
            } on Object {
              // Rückgängig ist ein Komfort; ein Fehler ändert den Plan nicht.
            }
          },
        ),
      ),
    );
}

class _AddToPlanSheet extends StatefulWidget {
  const _AddToPlanSheet({required this.recipe});

  final Recipe recipe;

  @override
  State<_AddToPlanSheet> createState() => _AddToPlanSheetState();
}

class _AddToPlanSheetState extends State<_AddToPlanSheet> {
  final GlobalKey<QuantityFieldState> _quantityKey =
      GlobalKey<QuantityFieldState>();
  late DateTime _date;
  late String _slotId;
  late Set<String> _personIds;
  late double _quantity;
  bool _quantityEdited = false;
  bool _saving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    final plan = context.read<PlanController>();
    final household = context.read<HouseholdController>();
    final today = plan.today;
    final weekStart = plan.weekStart;
    final inShownWeek =
        !today.isBefore(weekStart) && !today.isAfter(endOfWeek(weekStart));
    _date = inShownWeek ? today : weekStart;
    final slots = context.read<CatalogController>().slots;
    _slotId = slots.any((s) => s.id == MealSlot.dinner)
        ? MealSlot.dinner
        : slots.last.id;
    _personIds = <String>{for (final p in household.activePersons) p.id};
    _quantity = plan.suggestQuantity(widget.recipe, _personIds.length);
  }

  void _setQuantity(double value) => setState(() {
    _quantity = value;
    _quantityEdited = true;
  });

  void _togglePerson(Person person) {
    setState(() {
      if (!_personIds.remove(person.id)) _personIds.add(person.id);
      if (!_quantityEdited) {
        _quantity = context.read<PlanController>().suggestQuantity(
          widget.recipe,
          _personIds.length,
        );
      }
    });
  }

  Future<void> _confirm() async {
    final quantity = _quantityKey.currentState?.commit();
    if (quantity == null) return;
    final plan = context.read<PlanController>();
    final persons = context.read<HouseholdController>().persons;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final entry = await plan.addEntry(
        date: _date,
        slotId: _slotId,
        recipeId: widget.recipe.id,
        quantity: quantity,
        // Reihenfolge wie im Haushalt, nur bekannte Personen.
        personIds: <String>[
          for (final p in persons)
            if (_personIds.contains(p.id)) p.id,
        ],
      );
      if (mounted) Navigator.pop(context, entry);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final plan = context.watch<PlanController>();
    final persons = context.watch<HouseholdController>().persons;
    final slots = context.read<CatalogController>().slots;
    final existing = plan.entriesFor(_date, _slotId).length;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(l10n.planAddTitle, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 4),
            Text(
              widget.recipe.name,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 16),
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
              slots: slots,
              selectedId: _slotId,
              onChanged: (id) => setState(() => _slotId = id),
            ),
            if (existing > 0) ...<Widget>[
              const SizedBox(height: 12),
              NoticeBox(message: l10n.planAddExisting(existing)),
            ],
            const SizedBox(height: 16),
            Text(l10n.planQuantityLabel, style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            QuantityChoices(
              recipe: widget.recipe,
              householdSize: context
                  .read<HouseholdController>()
                  .activePersons
                  .length,
              value: _quantity,
              onSelected: _setQuantity,
            ),
            const SizedBox(height: 8),
            QuantityField(
              key: _quantityKey,
              value: _quantity,
              unitId: widget.recipe.yieldQuantity.unitId,
              onChanged: _setQuantity,
            ),
            const SizedBox(height: 16),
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
                selected: _personIds,
                onToggle: _togglePerson,
              ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              NoticeBox(
                message: errorMessage(context, _error!),
                icon: Icons.error_outline,
                tone: NoticeTone.error,
              ),
            ],
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                TextButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: Text(l10n.actionCancel),
                ),
                FilledButton.icon(
                  key: const ValueKey<String>('add-to-plan-confirm'),
                  onPressed: _saving ? null : _confirm,
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(l10n.planAddConfirm),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
