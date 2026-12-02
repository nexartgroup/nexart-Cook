import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/recipes/recipe_validation.dart';
import '../../../domain/units/unit_catalog.dart';
import '../../../domain/units/unit_converter.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/panel_card.dart';
import 'form_fields.dart';
import 'recipe_form.dart';

/// Ein Zubereitungsschritt im Editor: Text, optionaler Timer und die in diesem
/// Schritt verbrauchten Zutaten (ausschließlich Zutaten des Rezepts).
class StepRow extends StatefulWidget {
  const StepRow({
    super.key,
    required this.form,
    required this.index,
    required this.count,
    required this.ingredients,
    required this.consumption,
    required this.showErrors,
    required this.onChanged,
    required this.onAction,
  });

  final StepForm form;
  final int index;
  final int count;

  /// Alle Zutaten des Rezepts: die einzig mögliche Auswahl für Schrittzutaten.
  final List<IngredientForm> ingredients;

  /// Aktueller Verbrauch je Zutat-ID (für den Mengenvorschlag).
  final Map<String, IngredientConsumption> consumption;
  final bool showErrors;
  final VoidCallback onChanged;
  final ValueChanged<RowAction> onAction;

  @override
  State<StepRow> createState() => _StepRowState();
}

class _StepRowState extends State<StepRow> {
  late final TextEditingController _text;
  late final TextEditingController _minutes;
  late final TextEditingController _seconds;

  StepForm get form => widget.form;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: form.text);
    _minutes = TextEditingController(text: form.minutesText);
    _seconds = TextEditingController(text: form.secondsText);
  }

  @override
  void didUpdateWidget(StepRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.form, widget.form)) {
      if (_text.text != form.text) _text.text = form.text;
      if (_minutes.text != form.minutesText) _minutes.text = form.minutesText;
      if (_seconds.text != form.secondsText) _seconds.text = form.secondsText;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _minutes.dispose();
    _seconds.dispose();
    super.dispose();
  }

  IngredientForm? _ingredient(String id) {
    for (final i in widget.ingredients) {
      if (i.id == id) return i;
    }
    return null;
  }

  Future<void> _addUse() async {
    final available = <IngredientForm>[
      for (final i in widget.ingredients)
        if (!form.uses.any((u) => u.ingredientId == i.id)) i,
    ];
    final picked = await showIngredientPicker(
      context,
      candidates: available,
      consumption: widget.consumption,
      hasIngredients: widget.ingredients.isNotEmpty,
    );
    if (picked == null || !mounted) return;
    final remaining = widget.consumption[picked.id]?.remaining;
    final amount = remaining != null && remaining.amount > 0
        ? FormAmount.fromValue(remaining.amount, context.languageCode)
        : FormAmount('');
    setState(() {
      form.uses.add(
        UseForm(ingredientId: picked.id, amount: amount, unitId: picked.unitId),
      );
    });
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final number = widget.index + 1;
    return Semantics(
      container: true,
      label: l10n.editorStepNumber(number),
      child: PanelCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.editorStepNumber(number),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                RowMenu(
                  label: l10n.editorStepNumber(number),
                  deleteLabel: l10n.editorStepDelete,
                  canMoveUp: widget.index > 0,
                  canMoveDown: widget.index < widget.count - 1,
                  onAction: widget.onAction,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextField(
                key: ValueKey<String>('step-text-${form.uid}'),
                controller: _text,
                minLines: 2,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.editorStepText,
                  alignLabelWithHint: true,
                  errorText: widget.showErrors && form.text.trim().isEmpty
                      ? l10n.editorFieldRequired
                      : null,
                ),
                onChanged: (v) {
                  form.text = v;
                  widget.onChanged();
                },
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.editorStepTimer, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _TimerField(
                          fieldKey: ValueKey<String>(
                            'step-minutes-${form.uid}',
                          ),
                          controller: _minutes,
                          label: l10n.editorStepMinutes,
                          onChanged: (v) {
                            form.minutesText = v;
                            widget.onChanged();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _TimerField(
                          fieldKey: ValueKey<String>(
                            'step-seconds-${form.uid}',
                          ),
                          controller: _seconds,
                          label: l10n.editorStepSeconds,
                          onChanged: (v) {
                            form.secondsText = v;
                            widget.onChanged();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.editorStepIngredients,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  if (form.uses.isEmpty)
                    Text(
                      l10n.editorStepIngredientsEmpty,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  for (final use in form.uses)
                    _UseRow(
                      key: ValueKey<String>('use-${use.uid}'),
                      use: use,
                      ingredient: _ingredient(use.ingredientId),
                      showErrors: widget.showErrors,
                      onChanged: widget.onChanged,
                      onRemove: () {
                        setState(() => form.uses.remove(use));
                        widget.onChanged();
                      },
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: ValueKey<String>('step-add-use-${form.uid}'),
                      onPressed: _addUse,
                      icon: const Icon(Icons.add),
                      label: Text(l10n.editorStepAddIngredient),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerField extends StatelessWidget {
  const _TimerField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.onChanged,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    key: fieldKey,
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(4),
    ],
    decoration: InputDecoration(labelText: label),
    onChanged: onChanged,
  );
}

/// Eine Zutat in einem Schritt: Menge und Einheit (nur kompatible Einheiten).
class _UseRow extends StatefulWidget {
  const _UseRow({
    super.key,
    required this.use,
    required this.ingredient,
    required this.showErrors,
    required this.onChanged,
    required this.onRemove,
  });

  final UseForm use;
  final IngredientForm? ingredient;
  final bool showErrors;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  State<_UseRow> createState() => _UseRowState();
}

class _UseRowState extends State<_UseRow> {
  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: widget.use.amount.text);
  }

  @override
  void didUpdateWidget(_UseRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.use, widget.use) &&
        _amount.text != widget.use.amount.text) {
      _amount.text = widget.use.amount.text;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// Nur Einheiten, in die sich die Einheit der Zutat umrechnen lässt (die
  /// aktuell gewählte bleibt immer sichtbar, damit der Fehler erklärbar ist).
  List<(String, String)> _unitItems(BuildContext context) {
    final ingredient = widget.ingredient;
    const converter = UnitConverter();
    final items = <(String, String)>[];
    for (final unit in UnitCatalog.pickerOrder) {
      final compatible =
          ingredient == null ||
          unit.id == ingredient.unitId ||
          converter.areCompatible(
            unit.id,
            ingredient.unitId,
            info: ingredient.conversionInfo,
          );
      if (compatible || unit.id == widget.use.unitId) {
        items.add((unit.id, context.unitPickerLabel(unit.id)));
      }
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final use = widget.use;
    final rawName = widget.ingredient?.name.trim() ?? '';
    final name = rawName.isEmpty ? l10n.editorIngredientUnnamed : rawName;
    final amountError = use.amount.isInvalid
        ? l10n.editorAmountInvalid
        : (widget.showErrors && use.amount.isEmpty
              ? l10n.editorFieldRequired
              : null);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 4, 0, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  name,
                  style: theme.textTheme.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: l10n.editorUseRemove(name),
                onPressed: widget.onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: TextField(
                    key: ValueKey<String>('use-amount-${use.uid}'),
                    controller: _amount,
                    keyboardType: amountKeyboard,
                    inputFormatters: <TextInputFormatter>[amountInputFormatter],
                    decoration: InputDecoration(
                      labelText: l10n.editorUseAmount,
                      errorText: amountError,
                      errorMaxLines: 2,
                    ),
                    onChanged: (v) {
                      use.amount.text = v;
                      widget.onChanged();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: LabeledDropdown<String>(
                    fieldKey: ValueKey<String>('use-unit-${use.uid}'),
                    label: l10n.editorUseUnit,
                    value: use.unitId,
                    items: _unitItems(context),
                    onChanged: (unit) {
                      use.unitId = unit;
                      widget.onChanged();
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Auswahl-Sheet: bietet AUSSCHLIESSLICH Zutaten des Rezepts an (Freitext gibt
/// es hier bewusst nicht).
Future<IngredientForm?> showIngredientPicker(
  BuildContext context, {
  required List<IngredientForm> candidates,
  required Map<String, IngredientConsumption> consumption,
  required bool hasIngredients,
}) {
  return showModalBottomSheet<IngredientForm>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final l10n = context.l10n;
      final theme = Theme.of(context);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                l10n.editorStepPickTitle,
                style: theme.textTheme.titleLarge,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                l10n.editorStepPickHint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (candidates.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Text(
                  hasIngredients
                      ? l10n.editorStepPickAllAdded
                      : l10n.editorStepNeedIngredients,
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: candidates.length,
                  itemBuilder: (context, index) {
                    final ingredient = candidates[index];
                    final entry = consumption[ingredient.id];
                    final remaining = entry?.remaining;
                    final open = remaining != null && remaining.amount > 0;
                    final rawName = ingredient.name.trim();
                    return ListTile(
                      key: ValueKey<String>('pick-${ingredient.uid}'),
                      minVerticalPadding: 8,
                      title: Text(
                        rawName.isEmpty
                            ? l10n.editorIngredientUnnamed
                            : rawName,
                      ),
                      subtitle: Text(
                        open
                            ? l10n.editorStepPickOpen(
                                context.quantityText(remaining),
                              )
                            : l10n.editorStepPickDone,
                      ),
                      trailing: const Icon(Icons.add),
                      onTap: () => Navigator.pop(context, ingredient),
                    );
                  },
                ),
              ),
          ],
        ),
      );
    },
  );
}
