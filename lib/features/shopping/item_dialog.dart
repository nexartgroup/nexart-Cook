import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/catalog.dart';
import '../../domain/products/product_ingredient.dart';
import '../../domain/recipes/category_guesser.dart';
import '../../domain/recipes/name_suggestions.dart';
import '../../domain/units/amount_parser.dart';
import '../../domain/units/quantity.dart';
import '../../domain/units/unit_catalog.dart';
import '../../domain/units/unit_def.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_theme.dart';
import '../../state/catalog_controller.dart';
import '../online/product_search_screen.dart';
import 'expiry_widgets.dart';

/// Eingaben aus dem Artikel-Dialog.
class ItemDialogResult {
  const ItemDialogResult({
    required this.name,
    this.quantity,
    this.categoryId,
    this.expiresOn,
  });

  final String name;

  /// `null`, wenn keine Menge angegeben wurde (nur bei optionaler Menge).
  final Quantity? quantity;

  /// Gewählte Warengruppe (nur wenn der Dialog Gruppen anbietet).
  final String? categoryId;

  /// Haltbar bis (nur wenn der Dialog danach fragt); `null` heißt ohne Datum.
  final DateTime? expiresOn;
}

/// Dialog zum Anlegen oder Bearbeiten eines Einkaufsartikels (mit Warengruppe)
/// bzw. eines Vorratseintrags (Menge Pflicht, keine Warengruppe). Mit
/// [suggestions] schlägt der Namensfeld beim Tippen bekannte Zutaten, frühere
/// Einträge und Rezepte vor; ein Vorschlag übernimmt auch die übliche Einheit
/// (und bei Artikeln die Warengruppe), solange man sie nicht selbst gewählt hat.
/// Mit [expiryToday] fragt der Dialog auch nach der Haltbarkeit.
Future<ItemDialogResult?> showItemDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String initialName = '',
  Quantity? initialQuantity,
  String? initialCategoryId,
  bool withCategory = false,
  bool quantityRequired = false,
  String defaultUnitId = UnitIds.none,
  String? nameHelper,
  List<NameSuggestion> suggestions = const <NameSuggestion>[],
  DateTime? expiryToday,
  DateTime? initialExpiry,
}) {
  return showDialog<ItemDialogResult>(
    context: context,
    builder: (context) => _ItemDialog(
      title: title,
      confirmLabel: confirmLabel,
      initialName: initialName,
      initialQuantity: initialQuantity,
      initialCategoryId: initialCategoryId,
      withCategory: withCategory,
      quantityRequired: quantityRequired,
      defaultUnitId: defaultUnitId,
      nameHelper: nameHelper,
      suggestions: suggestions,
      expiryToday: expiryToday,
      initialExpiry: initialExpiry,
    ),
  );
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
    required this.initialQuantity,
    required this.initialCategoryId,
    required this.withCategory,
    required this.quantityRequired,
    required this.defaultUnitId,
    required this.nameHelper,
    required this.suggestions,
    required this.expiryToday,
    required this.initialExpiry,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final Quantity? initialQuantity;
  final String? initialCategoryId;
  final bool withCategory;
  final bool quantityRequired;
  final String defaultUnitId;
  final String? nameHelper;
  final List<NameSuggestion> suggestions;
  final DateTime? expiryToday;
  final DateTime? initialExpiry;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  final FocusNode _nameFocus = FocusNode();
  final GlobalKey _nameFieldKey = GlobalKey(debugLabel: 'item-name');
  late String _unitId;
  late String _categoryId;
  late bool _categoryTouched;
  late bool _unitTouched;
  bool _amountInitialized = false;
  late DateTime? _expiry = widget.initialExpiry;
  String? _nameError;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
    final quantity = widget.initialQuantity;
    _amount = TextEditingController();
    _unitId = quantity?.unitId ?? widget.defaultUnitId;
    if (!UnitCatalog.isValid(_unitId)) _unitId = UnitIds.none;
    _categoryId = widget.initialCategoryId ?? FoodCategory.other;
    if (widget.withCategory &&
        !context.read<CatalogController>().categories.any(
          (c) => c.id == _categoryId,
        )) {
      _categoryId = FoodCategory.other;
    }
    // Beim Bearbeiten bleibt die gespeicherte Gruppe; bei neuen Artikeln
    // schlägt die App anhand des Namens eine Gruppe vor.
    _categoryTouched = widget.initialName.isNotEmpty;
    _unitTouched = widget.initialName.isNotEmpty;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_amountInitialized) return;
    _amountInitialized = true;
    final quantity = widget.initialQuantity;
    if (quantity != null) {
      _amount.text = context.amounts.amount(quantity.amount);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    setState(() {
      _nameError = null;
      if (widget.withCategory && !_categoryTouched && value.trim().isNotEmpty) {
        _categoryId = CategoryGuesser.guess(value);
      }
    });
  }

  /// Übernimmt Einheit und Warengruppe eines gewählten Vorschlags, sofern der
  /// Benutzer sie nicht schon selbst gewählt hat. Der Name steht dann bereits im
  /// Feld.
  void _onSuggestion(NameSuggestion suggestion) {
    final categories = context.read<CatalogController>().categories;
    setState(() {
      _nameError = null;
      final unit = suggestion.unitId;
      if (!_unitTouched && unit != null && UnitCatalog.isValid(unit)) {
        _unitId = unit;
      }
      if (widget.withCategory && !_categoryTouched) {
        final category =
            suggestion.categoryId ?? CategoryGuesser.guess(suggestion.name);
        if (categories.any((c) => c.id == category)) _categoryId = category;
      }
    });
  }

  /// Sucht ein Produkt online und übernimmt Name, eine Packung und, soweit nicht
  /// selbst gewählt, die Warengruppe.
  Future<void> _searchOnline() async {
    final categories = context.read<CatalogController>().categories;
    final amounts = context.amounts;
    final product = await openProductSearch(
      context,
      initialQuery: _name.text.trim(),
    );
    if (product == null || !mounted) return;
    final found = ProductIngredient.of(product);
    // Der Dialog erlaubt 80 Zeichen.
    final name = found.name.length > 80
        ? found.name.substring(0, 80).trim()
        : found.name;
    setState(() {
      _name.text = name;
      _nameError = null;
      // Eine schon getippte Menge bleibt.
      if (_amount.text.trim().isEmpty) {
        _amount.text = amounts.amount(found.amount);
        if (!_unitTouched) _unitId = found.unitId;
        _amountError = null;
      }
      if (widget.withCategory &&
          !_categoryTouched &&
          categories.any((c) => c.id == found.categoryId)) {
        _categoryId = found.categoryId;
      }
    });
    _nameFocus.unfocus();
  }

  Widget _nameField(BuildContext context) {
    final l10n = context.l10n;
    Widget textField(TextEditingController controller, FocusNode focusNode) =>
        TextField(
          key: _nameFieldKey,
          controller: controller,
          focusNode: focusNode,
          autofocus: widget.initialName.isEmpty,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          maxLength: 80,
          decoration: InputDecoration(
            labelText: l10n.shoppingFieldName,
            helperText: widget.nameHelper,
            helperMaxLines: 2,
            errorText: _nameError,
            errorMaxLines: 3,
            counterText: '',
            suffixIcon: IconButton(
              key: const ValueKey<String>('item-search-online'),
              tooltip: l10n.onlineItemSearch,
              onPressed: () => unawaited(_searchOnline()),
              icon: const Icon(Icons.travel_explore),
            ),
          ),
          onChanged: _onNameChanged,
        );
    if (widget.suggestions.isEmpty) return textField(_name, _nameFocus);
    // Kein LayoutBuilder: der Dialog fragt die Größe seines Inhalts ab, das
    // verträgt LayoutBuilder nicht. Die Breite der Vorschlagsliste kommt aus
    // dem fertig gelayouteten Namensfeld.
    return RawAutocomplete<NameSuggestion>(
      textEditingController: _name,
      focusNode: _nameFocus,
      displayStringForOption: (option) => option.name,
      optionsBuilder: (value) =>
          NameSuggestions.match(widget.suggestions, value.text),
      onSelected: _onSuggestion,
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
          textField(controller, focusNode),
      optionsViewBuilder: (context, onSelected, options) {
        final box = _nameFieldKey.currentContext?.findRenderObject();
        final width = box is RenderBox && box.hasSize ? box.size.width : 280.0;
        return _SuggestionList(
          width: width,
          options: options.toList(growable: false),
          onSelected: onSelected,
        );
      },
    );
  }

  void _save() {
    final l10n = context.l10n;
    final name = _name.text.trim();
    String? nameError;
    String? amountError;
    Quantity? quantity;
    if (name.isEmpty) nameError = l10n.shoppingErrorName;
    final amountText = _amount.text.trim();
    if (amountText.isEmpty) {
      if (widget.quantityRequired) {
        amountError = l10n.shoppingErrorAmountRequired;
      }
    } else {
      final parsed = AmountParser.parse(amountText);
      if (parsed == null || parsed <= 0 || !parsed.isFinite) {
        amountError = widget.quantityRequired
            ? l10n.shoppingErrorAmountRequired
            : l10n.shoppingErrorAmount;
      } else {
        quantity = Quantity(parsed, _unitId);
      }
    }
    if (nameError != null || amountError != null) {
      setState(() {
        _nameError = nameError;
        _amountError = amountError;
      });
      return;
    }
    Navigator.pop(
      context,
      ItemDialogResult(
        name: name,
        quantity: quantity,
        categoryId: widget.withCategory ? _categoryId : null,
        expiresOn: _expiry,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.languageCode;
    final catalog = context.read<CatalogController>();
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _nameField(context),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: widget.quantityRequired
                  ? l10n.shoppingFieldAmountRequired
                  : l10n.shoppingFieldAmount,
              hintText: l10n.shoppingFieldAmountHint,
              errorText: _amountError,
              errorMaxLines: 3,
            ),
            onChanged: (_) => setState(() => _amountError = null),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey<String>('unit-$_unitId'),
            initialValue: _unitId,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.shoppingFieldUnit),
            items: <DropdownMenuItem<String>>[
              for (final unit in UnitCatalog.pickerOrder)
                DropdownMenuItem<String>(
                  value: unit.id,
                  child: Text(
                    context.unitPickerLabel(unit.id),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _unitId = value;
                  _unitTouched = true;
                });
              }
            },
          ),
          if (widget.expiryToday != null) ...<Widget>[
            const SizedBox(height: 16),
            Text(
              _expiry == null
                  ? l10n.pantryExpiryLabel
                  : l10n.pantryBestBefore(expiryDate(context, _expiry!)),
              key: const ValueKey<String>('item-expiry-label'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            ExpiryPicker(
              today: widget.expiryToday!,
              value: _expiry,
              onChanged: (date) => setState(() => _expiry = date),
            ),
          ],
          if (widget.withCategory) ...<Widget>[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('category-$_categoryId'),
              initialValue: _categoryId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.shoppingFieldCategory,
              ),
              items: <DropdownMenuItem<String>>[
                for (final category in catalog.categories)
                  DropdownMenuItem<String>(
                    value: category.id,
                    child: Text(
                      catalog.categoryName(category.id, lang),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _categoryId = value;
                    _categoryTouched = true;
                  });
                }
              },
            ),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(onPressed: _save, child: Text(widget.confirmLabel)),
      ],
    );
  }
}

/// Liste der Namensvorschläge unter dem Namensfeld.
class _SuggestionList extends StatelessWidget {
  const _SuggestionList({
    required this.width,
    required this.options,
    required this.onSelected,
  });

  final double width;
  final List<NameSuggestion> options;
  final AutocompleteOnSelected<NameSuggestion> onSelected;

  static IconData _icon(SuggestionKind kind) => switch (kind) {
    SuggestionKind.ingredient => Icons.eco_outlined,
    SuggestionKind.earlier => Icons.history,
    SuggestionKind.recipe => Icons.restaurant_menu,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final nex = context.nex;
    String kindLabel(SuggestionKind kind) => switch (kind) {
      SuggestionKind.ingredient => l10n.shoppingSuggestIngredient,
      SuggestionKind.earlier => l10n.shoppingSuggestEarlier,
      SuggestionKind.recipe => l10n.shoppingSuggestRecipe,
    };
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Material(
        color: nex.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: nex.lineStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: 288),
          child: ListView.builder(
            key: const ValueKey<String>('item-suggestions'),
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (context, index) {
              final option = options[index];
              final label = kindLabel(option.kind);
              return Semantics(
                button: true,
                label: '${option.name}, $label',
                excludeSemantics: true,
                child: InkWell(
                  key: ValueKey<String>('suggestion-${option.name}'),
                  onTap: () => onSelected(option),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            _icon(option.kind),
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              option.name,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(label, style: context.metaStyle),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
