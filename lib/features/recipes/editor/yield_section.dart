import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/recipe.dart';
import '../../../domain/units/unit_catalog.dart';
import '../../../shared/formatting.dart';
import '../recipe_format.dart';
import 'form_fields.dart';
import 'recipe_form.dart';

/// Menge, Skalierungsart und Dauer des Rezepts im Editor.
///
/// Die Felder schreiben direkt in [form] und melden jede Änderung über
/// [onChanged].
class YieldSection extends StatelessWidget {
  const YieldSection({
    super.key,
    required this.form,
    required this.amount,
    required this.duration,
    required this.derived,
    required this.showErrors,
    required this.onChanged,
  });

  final RecipeForm form;
  final TextEditingController amount;
  final TextEditingController duration;

  /// Aus den Schritt-Timern abgeleitete Dauer (für den Hilfetext).
  final Duration derived;
  final bool showErrors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final helpStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final yieldUnits = <(String, String)>[
      for (final u in UnitCatalog.yieldUnits)
        (u.id, context.unitPickerLabel(u.id)),
    ];
    if (!yieldUnits.any((e) => e.$1 == form.yieldUnitId)) {
      yieldUnits.add((
        form.yieldUnitId,
        context.unitPickerLabel(form.yieldUnitId),
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 2,
              child: TextField(
                key: const ValueKey<String>('editor-yield-amount'),
                controller: amount,
                keyboardType: amountKeyboard,
                inputFormatters: <TextInputFormatter>[amountInputFormatter],
                decoration: InputDecoration(
                  labelText: l10n.editorYieldAmount,
                  errorText:
                      form.yieldAmount.isInvalid ||
                          (showErrors && form.yieldAmount.isEmpty)
                      ? l10n.editorYieldInvalid
                      : null,
                  errorMaxLines: 3,
                ),
                onChanged: (v) {
                  form.yieldAmount.text = v;
                  onChanged();
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: LabeledDropdown<String>(
                fieldKey: const ValueKey<String>('editor-yield-unit'),
                label: l10n.editorYieldUnit,
                value: form.yieldUnitId,
                items: yieldUnits,
                onChanged: (unit) {
                  form.yieldUnitId = unit;
                  onChanged();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(l10n.editorYieldHelp, style: helpStyle),
        const SizedBox(height: 16),
        Text(l10n.editorScaling, style: theme.textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: <Widget>[
            for (final mode in ScalingMode.values)
              ChoiceChip(
                key: ValueKey<String>('scaling-${mode.name}'),
                label: Text(scalingTitle(l10n, mode)),
                selected: form.scaling == mode,
                onSelected: (_) {
                  form.scaling = mode;
                  onChanged();
                },
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(scalingHelp(l10n, form.scaling), style: helpStyle),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey<String>('editor-duration'),
          controller: duration,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          decoration: InputDecoration(
            labelText: l10n.editorDuration,
            suffixText: l10n.editorDurationSuffix,
            helperText: derived.inSeconds > 0
                ? l10n.editorDurationDerived(
                    formatMinutes(l10n, (derived.inSeconds / 60).ceil()),
                  )
                : l10n.editorDurationNoTimers,
            helperMaxLines: 3,
          ),
          onChanged: (v) {
            form.durationText = v;
            onChanged();
          },
        ),
      ],
    );
  }
}
