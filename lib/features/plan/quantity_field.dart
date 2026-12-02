import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/units/amount_parser.dart';
import '../../domain/units/quantity.dart';
import '../../shared/formatting.dart';

/// Mengeneingabe mit Plus/Minus und freiem Feld (`1,5`, `1/2`, `½` werden über
/// [AmountParser] gelesen). Die Einheit ist die Einheit der Rezeptmenge.
///
/// Gültige Werte (> 0) werden über [onChanged] gemeldet: bei Plus/Minus sofort,
/// bei Texteingabe beim Bestätigen, beim Verlassen des Feldes und – falls
/// [commitOnDispose] gesetzt ist – beim Schließen des Widgets.
class QuantityField extends StatefulWidget {
  const QuantityField({
    super.key,
    required this.value,
    required this.unitId,
    required this.onChanged,
    this.commitOnDispose = false,
  });

  final double value;
  final String unitId;
  final ValueChanged<double> onChanged;
  final bool commitOnDispose;

  /// Nächster kleinerer Wert (ganze Schritte, unter 1 in Halben); `null`, wenn
  /// nicht weiter verringert werden kann.
  static double? stepDown(double value) {
    if (value > 1.0 + 1e-9) return roundAmount(value - 1);
    if (value > 0.5 + 1e-9) return 0.5;
    return null;
  }

  static double stepUp(double value) =>
      value < 1.0 - 1e-9 ? 1.0 : roundAmount(value + 1);

  @override
  State<QuantityField> createState() => QuantityFieldState();
}

/// Zustand des Mengenfelds; [commit] übernimmt den getippten Wert sofort.
class QuantityFieldState extends State<QuantityField> {
  late final TextEditingController _controller = TextEditingController();
  late final FocusNode _focus = FocusNode();
  bool _invalid = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) commit();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _controller.text = context.amounts.amount(widget.value);
      _initialized = true;
    }
  }

  @override
  void didUpdateWidget(QuantityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (amountsEqual(oldWidget.value, widget.value)) return;
    // Der Wert hat sich von außen geändert (Plus/Minus, gespeicherter Stand):
    // das Feld nur angleichen, wenn es nicht schon denselben Wert zeigt.
    final typed = AmountParser.parse(_controller.text);
    if (typed == null || !amountsEqual(typed, widget.value)) {
      _controller.text = context.amounts.amount(widget.value);
    }
    _invalid = false;
  }

  @override
  void dispose() {
    if (widget.commitOnDispose) {
      final parsed = AmountParser.parse(_controller.text);
      if (parsed != null && parsed > 0 && !amountsEqual(parsed, widget.value)) {
        widget.onChanged(parsed);
      }
    }
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Liest das Feld, meldet einen gültigen Wert über `onChanged` und liefert
  /// ihn zurück; bei ungültiger Eingabe erscheint ein Hinweis und es kommt
  /// `null` zurück.
  double? commit() {
    final parsed = AmountParser.parse(_controller.text);
    if (parsed == null || parsed <= 0) {
      if (!_invalid && mounted) setState(() => _invalid = true);
      return null;
    }
    if (_invalid && mounted) setState(() => _invalid = false);
    if (!amountsEqual(parsed, widget.value)) widget.onChanged(parsed);
    return parsed;
  }

  void _step(double? next) {
    if (next == null) return;
    _controller.text = context.amounts.amount(next);
    if (_invalid) setState(() => _invalid = false);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final current = AmountParser.parse(_controller.text) ?? widget.value;
    final down = QuantityField.stepDown(current);
    final unit = context.unitLabel(widget.unitId, plural: current > 1.0 + 1e-9);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: <Widget>[
            IconButton.outlined(
              key: const ValueKey<String>('quantity-decrease'),
              tooltip: l10n.planQuantityDecrease,
              icon: const Icon(Icons.remove),
              onPressed: down == null ? null : () => _step(down),
            ),
            SizedBox(
              width: 88,
              child: Semantics(
                label:
                    '${l10n.planQuantityLabel}${unit.isEmpty ? '' : ' ($unit)'}',
                textField: true,
                child: TextField(
                  key: const ValueKey<String>('quantity-field'),
                  controller: _controller,
                  focusNode: _focus,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[0-9.,/ ½¼¾⅓⅔⅛⅜⅝⅞]'),
                    ),
                    LengthLimitingTextInputFormatter(8),
                  ],
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    enabledBorder: _invalid
                        ? OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: scheme.error,
                              width: 2,
                            ),
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => commit(),
                ),
              ),
            ),
            IconButton.outlined(
              key: const ValueKey<String>('quantity-increase'),
              tooltip: l10n.planQuantityIncrease,
              icon: const Icon(Icons.add),
              onPressed: () => _step(QuantityField.stepUp(current)),
            ),
            if (unit.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(unit, style: Theme.of(context).textTheme.bodyLarge),
              ),
          ],
        ),
        if (_invalid)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.error_outline, size: 18, color: scheme.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.planQuantityInvalid,
                    style: TextStyle(color: scheme.error),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
