import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/models/recipe.dart';
import '../../domain/units/quantity.dart';
import '../../domain/units/unit_catalog.dart';
import '../../domain/units/unit_def.dart';
import '../../shared/formatting.dart';

/// Schrittweite des Mengen-Steppers: ganze Einheiten bei Zählbarem
/// (Portionen, Stück), halbe bei Tassen/kleinen Mengen und eine runde Stufe
/// (ca. ein Zehntel) bei Gewichten und Volumen.
double servingsStepFor(String unitId, double base) {
  final unit = UnitCatalog.find(unitId);
  final measured =
      unit != null &&
      (unit.isMass || unit.isVolume) &&
      unitId != UnitIds.tsp &&
      unitId != UnitIds.tbsp &&
      unitId != UnitIds.cup;
  if (measured && base > 0) {
    const nice = <double>[
      0.05, 0.1, 0.25, 0.5, 1, 2, 5, 10, 20, 25, 50, 100, 200, 250, 500, //
    ];
    final target = base / 10;
    var best = nice.first;
    var bestDistance = double.infinity;
    for (final candidate in nice) {
      final distance = (math.log(candidate / target)).abs();
      if (distance < bestDistance) {
        best = candidate;
        bestDistance = distance;
      }
    }
    return best;
  }
  if (unitId == UnitIds.cup || base < 1 || base != base.roundToDouble()) {
    return 0.5;
  }
  return 1;
}

/// Mengenwahl für den Kochmodus: Stepper plus schnelle Vielfache der
/// Rezeptmenge. Liefert die gewählte Zielmenge oder `null` bei Abbruch.
Future<double?> showServingsSheet(
  BuildContext context, {
  required Recipe recipe,
  required double initial,
  required String title,
  required String confirmLabel,
  String? question,
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _ServingsSheet(
      recipe: recipe,
      initial: initial,
      title: title,
      confirmLabel: confirmLabel,
      question: question,
    ),
  );
}

class _ServingsSheet extends StatefulWidget {
  const _ServingsSheet({
    required this.recipe,
    required this.initial,
    required this.title,
    required this.confirmLabel,
    this.question,
  });

  final Recipe recipe;
  final double initial;
  final String title;
  final String confirmLabel;
  final String? question;

  @override
  State<_ServingsSheet> createState() => _ServingsSheetState();
}

class _ServingsSheetState extends State<_ServingsSheet> {
  late double _value = widget.initial;

  Quantity get _yield => widget.recipe.yieldQuantity;

  double get _step => servingsStepFor(_yield.unitId, _yield.amount);

  void _change(double value) {
    setState(() => _value = roundAmount(math.max(_step, value)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final amounts = context.amounts;
    final unitId = _yield.unitId;
    final current = amounts.quantityOf(_value, unitId);
    final chips = <double>{
      for (final factor in const <double>[0.5, 1, 2, 3])
        if (roundAmount(_yield.amount * factor) >= _step)
          roundAmount(_yield.amount * factor),
    }.toList();
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(widget.title, style: theme.textTheme.titleLarge),
            ),
            if (widget.question != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                widget.question!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 16),
            ServingsStepper(
              key: const ValueKey<String>('servings-stepper'),
              text: current,
              onDecrease: _value - _step >= _step - 1e-9
                  ? () => _change(_value - _step)
                  : null,
              onIncrease: () => _change(_value + _step),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.cookingServingsRecipeYield(
                amounts.quantityOf(_yield.amount, unitId),
              ),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (chips.length > 1) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final amount in chips)
                    ChoiceChip(
                      key: ValueKey<String>('servings-chip-$amount'),
                      label: Text(amounts.quantityOf(amount, unitId)),
                      selected: amountsEqual(amount, _value),
                      onSelected: (_) => _change(amount),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              key: const ValueKey<String>('servings-confirm'),
              style: FilledButton.styleFrom(minimumSize: const Size(88, 56)),
              onPressed: () => Navigator.pop(context, _value),
              child: Text(widget.confirmLabel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stepper mit großen Touch-Flächen (−/+) und der aktuellen Menge in der Mitte.
class ServingsStepper extends StatelessWidget {
  const ServingsStepper({
    super.key,
    required this.text,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String text;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    const size = Size(56, 56);
    return Row(
      children: <Widget>[
        IconButton.filledTonal(
          key: const ValueKey<String>('servings-decrease'),
          tooltip: l10n.cookingServingsLess,
          style: IconButton.styleFrom(minimumSize: size, fixedSize: size),
          onPressed: onDecrease,
          icon: const Icon(Icons.remove),
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            label: l10n.cookingServingsCurrent(text),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  key: const ValueKey<String>('servings-value'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton.filledTonal(
          key: const ValueKey<String>('servings-increase'),
          tooltip: l10n.cookingServingsMore,
          style: IconButton.styleFrom(minimumSize: size, fixedSize: size),
          onPressed: onIncrease,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
