import 'package:flutter/material.dart';

import '../../domain/models/recipe.dart';
import '../../domain/units/quantity.dart';
import '../../domain/units/unit_def.dart';
import '../../shared/formatting.dart';
import '../../state/plan_controller.dart';

/// Schnellwahl der Menge, passend zum Rezept: bei Portionen und Stück eine,
/// so viele wie Personen im Haushalt oder ein ganzer Ansatz; sonst ein oder zwei
/// Ansätze, bei Packungen ab drei Personen auch eine je Person.
class QuantityChoices extends StatelessWidget {
  const QuantityChoices({
    super.key,
    required this.recipe,
    required this.householdSize,
    required this.value,
    required this.onSelected,
  });

  final Recipe recipe;

  /// Aktive Personen im Haushalt.
  final int householdSize;
  final double value;
  final ValueChanged<double> onSelected;

  /// Mengen mit Beschriftung, ohne Doppelte.
  static List<(double, String)> choices(
    BuildContext context,
    Recipe recipe,
    int householdSize,
  ) {
    final l10n = context.l10n;
    final unit = recipe.yieldQuantity.unitId;
    final batch = recipe.yieldAmount > 0 ? recipe.yieldAmount : 1.0;
    String text(double amount) => context.quantityText(Quantity(amount, unit));
    final result = <(double, String)>[];
    void add(double amount, String label) {
      if (result.any((c) => amountsEqual(c.$1, amount))) return;
      result.add((amount, label));
    }

    if (PlanController.countsPerPerson(recipe)) {
      if (householdSize > 1) {
        add(1, text(1));
        final all = householdSize.toDouble();
        add(all, l10n.planChoiceHousehold(text(all)));
      } else {
        add(1, text(1));
      }
      add(batch, l10n.planChoiceBatch(text(batch)));
    } else {
      add(batch, l10n.planChoiceBatch(text(batch)));
      add(batch * 2, l10n.planChoiceBatches(text(batch * 2), 2));
      if (unit == UnitIds.pack && householdSize > 2) {
        final all = householdSize.toDouble();
        add(all, l10n.planChoiceHousehold(text(all)));
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final options = choices(context, recipe, householdSize);
    if (options.length < 2) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final (amount, label) in options)
          ChoiceChip(
            key: ValueKey<String>('quantity-choice-$amount'),
            label: Text(label),
            selected: amountsEqual(amount, value),
            onSelected: (_) => onSelected(amount),
          ),
      ],
    );
  }
}
