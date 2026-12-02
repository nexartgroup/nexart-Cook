import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/household.dart';
import '../../domain/models/recipe.dart';
import '../../shared/formatting.dart';
import '../../state/household_controller.dart';
import '../../state/plan_controller.dart';
import '../recipes/recipe_format.dart';
import 'plan_actions.dart';
import 'plan_widgets.dart';
import 'quantity_choices.dart';
import 'quantity_field.dart';

/// Gewählte Menge und wer mitisst.
class MealQuantity {
  const MealQuantity({required this.quantity, required this.personIds});

  final double quantity;
  final List<String> personIds;
}

/// Fragt beim Einplanen nach der Menge, passend zum Rezept vorbelegt (siehe
/// [PlanController.suggestQuantity]) und frei änderbar. `null`, wenn
/// abgebrochen wurde.
Future<MealQuantity?> showMealQuantitySheet(
  BuildContext context, {
  required Recipe recipe,
}) => showModalBottomSheet<MealQuantity>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 640),
  sheetAnimationStyle: sheetAnimation(context),
  builder: (_) => _MealQuantitySheet(recipe: recipe),
);

class _MealQuantitySheet extends StatefulWidget {
  const _MealQuantitySheet({required this.recipe});

  final Recipe recipe;

  @override
  State<_MealQuantitySheet> createState() => _MealQuantitySheetState();
}

class _MealQuantitySheetState extends State<_MealQuantitySheet> {
  final GlobalKey<QuantityFieldState> _field = GlobalKey<QuantityFieldState>();
  late final Set<String> _personIds = <String>{
    for (final p in context.read<HouseholdController>().activePersons) p.id,
  };
  late double _quantity = _suggestion();

  /// Eine selbst gewählte Menge bleibt, auch wenn sich die Personen ändern.
  bool _chosen = false;

  double _suggestion() => context.read<PlanController>().suggestQuantity(
    widget.recipe,
    _personIds.length,
  );

  void _togglePerson(Person person) {
    setState(() {
      if (!_personIds.remove(person.id)) _personIds.add(person.id);
      if (!_chosen) _quantity = _suggestion();
    });
  }

  void _choose(double value) => setState(() {
    _quantity = value;
    _chosen = true;
  });

  void _confirm() {
    final quantity = _field.currentState?.commit();
    if (quantity == null) return;
    final persons = context.read<HouseholdController>().persons;
    Navigator.pop(
      context,
      MealQuantity(
        quantity: quantity,
        // Reihenfolge wie im Haushalt.
        personIds: <String>[
          for (final p in persons)
            if (_personIds.contains(p.id)) p.id,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final household = context.watch<HouseholdController>();
    final persons = household.persons;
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
                l10n.planQuantitySheetTitle,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.recipe.name,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.planQuantityBatch(yieldText(context, widget.recipe)),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            QuantityChoices(
              recipe: widget.recipe,
              householdSize: household.activePersons.length,
              value: _quantity,
              onSelected: _choose,
            ),
            const SizedBox(height: 10),
            QuantityField(
              key: _field,
              value: _quantity,
              unitId: widget.recipe.yieldQuantity.unitId,
              onChanged: _choose,
            ),
            if (persons.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(l10n.planPersonsLabel, style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              PersonChips(
                persons: persons,
                selected: _personIds,
                onToggle: _togglePerson,
              ),
            ],
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.actionCancel),
                ),
                FilledButton.icon(
                  key: const ValueKey<String>('meal-quantity-confirm'),
                  onPressed: _confirm,
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(l10n.planQuantityConfirm),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
