import 'package:flutter/material.dart';

import '../../../domain/models/catalog.dart';
import '../../../shared/formatting.dart';

/// Chip-Eingabe für Tags mit Vorschlägen aus bereits vorhandenen Tags.
class TagsSection extends StatelessWidget {
  const TagsSection({
    super.key,
    required this.tags,
    required this.input,
    required this.suggestions,
    required this.onAdd,
    required this.onRemove,
    required this.onInputChanged,
  });

  final List<String> tags;
  final TextEditingController input;

  /// Vorhandene Tags (ohne die schon gewählten), häufigste zuerst.
  final List<String> suggestions;

  /// Übernimmt Text als Tag(s).
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;
  final VoidCallback onInputChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final tag in tags)
                  InputChip(
                    key: ValueKey<String>('tag-$tag'),
                    label: Text(tag),
                    onDeleted: () => onRemove(tag),
                    deleteButtonTooltipMessage: l10n.editorTagRemove(tag),
                  ),
              ],
            ),
          ),
        TextField(
          key: const ValueKey<String>('tag-input'),
          controller: input,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.editorTagInput,
            suffixIcon: IconButton(
              tooltip: l10n.editorTagAdd,
              onPressed: () => onAdd(input.text),
              icon: const Icon(Icons.add),
            ),
          ),
          onChanged: (value) {
            if (value.contains(',')) {
              onAdd(value);
            } else {
              onInputChanged();
            }
          },
          onSubmitted: onAdd,
        ),
        if (suggestions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            l10n.editorTagSuggestions,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              for (final tag in suggestions)
                ActionChip(
                  key: ValueKey<String>('tag-suggestion-$tag'),
                  label: Text(tag),
                  avatar: const Icon(Icons.add, size: 16),
                  onPressed: () => onAdd(tag),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Auswahl der Ernährungsformen, die das Rezept erfüllt.
class DietSection extends StatelessWidget {
  const DietSection({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  /// Gewählte Ernährungsformen (wird direkt verändert).
  final List<String> selected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.editorDiets, style: theme.textTheme.labelLarge),
        const SizedBox(height: 2),
        Text(
          l10n.editorDietsHelp,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: <Widget>[
            for (final diet in DietCatalog.all)
              FilterChip(
                key: ValueKey<String>('diet-${diet.id}'),
                label: Text(context.dietName(diet.id)),
                selected: selected.contains(diet.id),
                onSelected: (value) {
                  if (value) {
                    selected.add(diet.id);
                  } else {
                    selected.remove(diet.id);
                  }
                  onChanged();
                },
              ),
          ],
        ),
      ],
    );
  }
}
