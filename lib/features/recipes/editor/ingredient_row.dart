import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/catalog.dart';
import '../../../domain/recipes/category_guesser.dart';
import '../../../domain/units/unit_catalog.dart';
import '../../../domain/units/unit_def.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/panel_card.dart';
import 'form_fields.dart';
import 'recipe_form.dart';

/// Einheiten, für die eine Umrechnung in Gramm hinterlegt werden kann:
/// Volumen läuft über die Dichte (`ml`), alles Zählbare je Einheit.
List<UnitDef> conversionUnits() => <UnitDef>[
  for (final u in UnitCatalog.pickerOrder)
    if (u.id == UnitIds.ml ||
        (!u.isMass && !u.isVolume && u.id != UnitIds.none))
      u,
];

/// Eine Zutat im Editor: Name, Menge, Einheit und aufklappbar Warengruppe,
/// Notiz und Umrechnung.
class IngredientRow extends StatefulWidget {
  const IngredientRow({
    super.key,
    required this.form,
    required this.index,
    required this.count,
    required this.categories,
    required this.showErrors,
    required this.onChanged,
    required this.onUnitChanged,
    required this.onAction,
  });

  final IngredientForm form;
  final int index;
  final int count;
  final List<FoodCategory> categories;

  /// Nach einem fehlgeschlagenen Speichern: auch leere Pflichtfelder markieren.
  final bool showErrors;
  final VoidCallback onChanged;

  /// Die Einheit der Zutat hat sich geändert (Schritte passen sich an).
  final VoidCallback onUnitChanged;
  final ValueChanged<RowAction> onAction;

  @override
  State<IngredientRow> createState() => _IngredientRowState();
}

class _IngredientRowState extends State<IngredientRow> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _note;

  IngredientForm get form => widget.form;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: form.name);
    _amount = TextEditingController(text: form.amount.text);
    _note = TextEditingController(text: form.note);
  }

  @override
  void didUpdateWidget(IngredientRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.form, widget.form)) {
      if (_name.text != form.name) _name.text = form.name;
      if (_amount.text != form.amount.text) _amount.text = form.amount.text;
      if (_note.text != form.note) _note.text = form.note;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _nameError(BuildContext context) =>
      widget.showErrors && form.name.trim().isEmpty
      ? context.l10n.editorFieldRequired
      : null;

  String? _amountError(BuildContext context) {
    final l10n = context.l10n;
    if (form.amount.isInvalid) return l10n.editorAmountInvalid;
    if (widget.showErrors && form.amount.isEmpty) {
      return l10n.editorFieldRequired;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final lang = context.languageCode;
    final number = widget.index + 1;
    final categoryIds = widget.categories.map((c) => c.id).toSet();
    final categoryValue = categoryIds.contains(form.categoryId)
        ? form.categoryId
        : FoodCategory.other;
    final unitItems = <(String, String)>[
      for (final u in UnitCatalog.pickerOrder)
        (u.id, context.unitPickerLabel(u.id)),
    ];
    if (!unitItems.any((e) => e.$1 == form.unitId)) {
      unitItems.add((form.unitId, form.unitId));
    }
    final categoryName = widget.categories
        .firstWhere(
          (c) => c.id == categoryValue,
          orElse: () => FoodCategory.defaults.last,
        )
        .names
        .resolve(lang);

    return Semantics(
      container: true,
      label: l10n.editorIngredientNumber(number),
      child: PanelCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: TextField(
                      key: ValueKey<String>('ingredient-name-${form.uid}'),
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.editorIngredientName,
                        prefixText: '$number. ',
                        errorText: _nameError(context),
                      ),
                      onChanged: (v) {
                        form.name = v;
                        if (!form.categoryTouched) {
                          form.categoryId = CategoryGuesser.guess(v);
                        }
                        widget.onChanged();
                      },
                    ),
                  ),
                ),
                RowMenu(
                  label: l10n.editorIngredientNumber(number),
                  deleteLabel: l10n.editorIngredientDelete,
                  canMoveUp: widget.index > 0,
                  canMoveDown: widget.index < widget.count - 1,
                  onAction: widget.onAction,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: TextField(
                      key: ValueKey<String>('ingredient-amount-${form.uid}'),
                      controller: _amount,
                      keyboardType: amountKeyboard,
                      inputFormatters: <TextInputFormatter>[
                        amountInputFormatter,
                      ],
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.editorIngredientAmount,
                        errorText: _amountError(context),
                        errorMaxLines: 2,
                      ),
                      onChanged: (v) {
                        form.amount.text = v;
                        form.amountFlagged = false;
                        widget.onChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: LabeledDropdown<String>(
                      fieldKey: ValueKey<String>('ingredient-unit-${form.uid}'),
                      label: l10n.editorIngredientUnit,
                      value: form.unitId,
                      items: unitItems,
                      onChanged: (unit) {
                        if (unit == form.unitId) return;
                        form.unitId = unit;
                        widget.onUnitChanged();
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (form.amountFlagged)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: theme.colorScheme.tertiary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.editorMissingAmount,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: ValueKey<String>('ingredient-more-${form.uid}'),
                tilePadding: const EdgeInsets.only(right: 8),
                childrenPadding: const EdgeInsets.only(right: 8, bottom: 8),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                shape: const Border(),
                collapsedShape: const Border(),
                initiallyExpanded:
                    form.note.isNotEmpty || form.conversions.isNotEmpty,
                title: Text(
                  l10n.editorIngredientDetails,
                  style: theme.textTheme.labelLarge,
                ),
                subtitle: Text(
                  categoryName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                children: <Widget>[
                  LabeledDropdown<String>(
                    fieldKey: ValueKey<String>(
                      'ingredient-category-${form.uid}',
                    ),
                    label: l10n.editorIngredientCategory,
                    value: categoryValue,
                    items: <(String, String)>[
                      for (final c in widget.categories)
                        (c.id, c.names.resolve(lang)),
                    ],
                    onChanged: (id) {
                      form.categoryId = id;
                      form.categoryTouched = true;
                      widget.onChanged();
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: ValueKey<String>('ingredient-note-${form.uid}'),
                    controller: _note,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l10n.editorIngredientNote,
                    ),
                    onChanged: (v) {
                      form.note = v;
                      widget.onChanged();
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.editorConversion,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.editorConversionHelp,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final conversion in form.conversions)
                    _ConversionRow(
                      key: ObjectKey(conversion),
                      conversion: conversion,
                      onChanged: widget.onChanged,
                      onRemove: () {
                        setState(() => form.conversions.remove(conversion));
                        widget.onChanged();
                      },
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: ValueKey<String>(
                        'ingredient-conversion-add-${form.uid}',
                      ),
                      onPressed: _addConversion,
                      icon: const Icon(Icons.add),
                      label: Text(l10n.editorConversionAdd),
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

  void _addConversion() {
    final used = form.conversions.map((c) => c.unitId).toSet();
    final options = conversionUnits().map((u) => u.id).toList();
    final preferred = <String>[
      if (UnitCatalog.find(form.unitId)?.isVolume ?? false) UnitIds.ml,
      if (!(UnitCatalog.find(form.unitId)?.isMass ?? true) &&
          !(UnitCatalog.find(form.unitId)?.isVolume ?? true) &&
          form.unitId != UnitIds.none)
        form.unitId,
      UnitIds.piece,
      ...options,
    ];
    final unit = preferred.firstWhere(
      (id) => options.contains(id) && !used.contains(id),
      orElse: () =>
          preferred.firstWhere(options.contains, orElse: () => UnitIds.piece),
    );
    setState(
      () => form.conversions.add(
        ConversionForm(unitId: unit, grams: FormAmount('')),
      ),
    );
    widget.onChanged();
  }
}

class _ConversionRow extends StatefulWidget {
  const _ConversionRow({
    super.key,
    required this.conversion,
    required this.onChanged,
    required this.onRemove,
  });

  final ConversionForm conversion;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  State<_ConversionRow> createState() => _ConversionRowState();
}

class _ConversionRowState extends State<_ConversionRow> {
  late final TextEditingController _grams;

  @override
  void initState() {
    super.initState();
    _grams = TextEditingController(text: widget.conversion.grams.text);
  }

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final conversion = widget.conversion;
    final units = conversionUnits();
    final items = <(String, String)>[
      for (final u in units) (u.id, context.unitPickerLabel(u.id)),
    ];
    if (!items.any((e) => e.$1 == conversion.unitId)) {
      items.add((
        conversion.unitId,
        context.unitPickerLabel(conversion.unitId),
      ));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: <Widget>[
          LabeledDropdown<String>(
            label: l10n.editorConversionUnit,
            value: conversion.unitId,
            items: items,
            onChanged: (unit) {
              setState(() => conversion.unitId = unit);
              widget.onChanged();
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _grams,
                  keyboardType: amountKeyboard,
                  inputFormatters: <TextInputFormatter>[amountInputFormatter],
                  decoration: InputDecoration(
                    labelText: l10n.editorConversionGrams,
                    prefixText: '= ',
                    suffixText: 'g',
                    errorText: conversion.grams.isInvalid
                        ? l10n.editorAmountInvalid
                        : null,
                  ),
                  onChanged: (v) {
                    conversion.grams.text = v;
                    setState(() {});
                    widget.onChanged();
                  },
                ),
              ),
              IconButton(
                tooltip: l10n.editorConversionRemove,
                onPressed: widget.onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
