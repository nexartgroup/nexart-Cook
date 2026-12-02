import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/formatting.dart';

/// Eingabefilter für Mengen: Ziffern, Trenner, Bruchstrich, Leerzeichen, ½ ¼ ¾ …
final TextInputFormatter amountInputFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,/ ½¼¾⅓⅔⅛⅜⅝⅞]'));

/// Tastatur für Mengen.
const TextInputType amountKeyboard = TextInputType.numberWithOptions(
  decimal: true,
);

/// Auswahlfeld (Dropdown) im Look der Textfelder; der Wert ist immer gültig,
/// Beschriftungen werden bei Platzmangel gekürzt.
class LabeledDropdown<T> extends StatelessWidget {
  const LabeledDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.fieldKey,
  });

  final String label;
  final T value;

  /// Wert und Anzeigetext.
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          key: fieldKey,
          value: value,
          isExpanded: true,
          isDense: false,
          menuMaxHeight: 420,
          borderRadius: BorderRadius.circular(12),
          style: theme.textTheme.bodyLarge,
          items: <DropdownMenuItem<T>>[
            for (final (itemValue, text) in items)
              DropdownMenuItem<T>(
                value: itemValue,
                child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

enum RowAction { moveUp, moveDown, delete }

/// Menü je Zeile (Zutat/Schritt): nach oben, nach unten, löschen.
class RowMenu extends StatelessWidget {
  const RowMenu({
    super.key,
    required this.label,
    required this.deleteLabel,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onAction,
  });

  /// Wird in der Semantik genannt ("Aktionen für Zutat 2").
  final String label;
  final String deleteLabel;
  final bool canMoveUp;
  final bool canMoveDown;
  final ValueChanged<RowAction> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<RowAction>(
      tooltip: l10n.editorRowActions(label),
      icon: const Icon(Icons.more_vert),
      onSelected: onAction,
      itemBuilder: (context) => <PopupMenuEntry<RowAction>>[
        PopupMenuItem<RowAction>(
          value: RowAction.moveUp,
          enabled: canMoveUp,
          child: _MenuRow(icon: Icons.arrow_upward, text: l10n.editorMoveUp),
        ),
        PopupMenuItem<RowAction>(
          value: RowAction.moveDown,
          enabled: canMoveDown,
          child: _MenuRow(
            icon: Icons.arrow_downward,
            text: l10n.editorMoveDown,
          ),
        ),
        PopupMenuItem<RowAction>(
          value: RowAction.delete,
          child: _MenuRow(icon: Icons.delete_outline, text: deleteLabel),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Icon(icon, size: 20),
      const SizedBox(width: 12),
      Flexible(child: Text(text)),
    ],
  );
}
