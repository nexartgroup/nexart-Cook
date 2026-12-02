import 'package:flutter/material.dart';

import '../../shared/formatting.dart';

/// Freitext-Liste als Chips (Einschränkungen, Tags): Eintrag tippen, mit
/// Plus oder Eingabetaste hinzufügen, über das Löschen-Symbol des Chips
/// entfernen. Doppelte Einträge (ohne Beachtung der Groß-/Kleinschreibung)
/// werden ignoriert.
class ChipListField extends StatefulWidget {
  const ChipListField({
    super.key,
    required this.title,
    required this.hint,
    required this.addTooltip,
    required this.values,
    required this.onChanged,
    this.help,
    this.icon,
    this.fieldKey,
  });

  final String title;
  final String? help;
  final String hint;
  final String addTooltip;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;

  /// Optionales Symbol vor jedem Chip.
  final IconData? icon;
  final Key? fieldKey;

  @override
  State<ChipListField> createState() => ChipListFieldState();
}

class ChipListFieldState extends State<ChipListField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Übernimmt einen noch nicht bestätigten Text (z. B. beim Speichern).
  void commitPending() => _add(_controller.text);

  void _add(String raw) {
    final text = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return;
    _controller.clear();
    final exists = widget.values.any(
      (v) => v.toLowerCase() == text.toLowerCase(),
    );
    if (!exists) widget.onChanged(<String>[...widget.values, text]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(widget.title, style: theme.textTheme.titleSmall),
        ),
        if (widget.help != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              widget.help!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                key: widget.fieldKey,
                controller: _controller,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: widget.hint),
                onSubmitted: _add,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: widget.addTooltip,
              icon: const Icon(Icons.add),
              onPressed: () => _add(_controller.text),
            ),
          ],
        ),
        if (widget.values.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final value in widget.values)
                  InputChip(
                    avatar: widget.icon == null
                        ? null
                        : Icon(widget.icon, size: 18),
                    label: Text(value),
                    deleteButtonTooltipMessage: l10n.householdChipRemove(value),
                    onDeleted: () => widget.onChanged(<String>[
                      for (final v in widget.values)
                        if (v != value) v,
                    ]),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
