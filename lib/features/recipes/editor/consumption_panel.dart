import 'package:flutter/material.dart';

import '../../../domain/recipes/recipe_validation.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/panel_card.dart';
import 'issue_texts.dart';

/// Live-Bericht "Zutatenverbrauch": je Zutat Status (Symbol UND Text) mit
/// Soll/Ist, darüber die Fehler, die das Speichern verhindern.
class ConsumptionPanel extends StatelessWidget {
  const ConsumptionPanel({
    super.key,
    required this.result,
    required this.onAutoAssign,
  });

  final RecipeValidationResult result;
  final VoidCallback onAutoAssign;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final errors = result.errors;
    return PanelCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              l10n.editorConsumptionTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.editorConsumptionIntro,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          if (result.consumption.isEmpty)
            Text(l10n.editorConsumptionNoIngredients)
          else
            for (final entry in result.consumption)
              _ConsumptionRow(entry: entry),
          const SizedBox(height: 4),
          if (errors.isNotEmpty)
            _Banner(
              key: const ValueKey<String>('consumption-errors'),
              icon: Icons.error_outline,
              background: theme.colorScheme.errorContainer,
              foreground: theme.colorScheme.onErrorContainer,
              title: l10n.editorConsumptionBlocked,
              lines: <String>[for (final e in errors) issueText(context, e)],
            )
          else if (result.consumption.isNotEmpty &&
              !result.isConsumptionComplete)
            _Banner(
              key: const ValueKey<String>('consumption-warnings'),
              icon: Icons.warning_amber_rounded,
              background: theme.colorScheme.tertiaryContainer,
              foreground: theme.colorScheme.onTertiaryContainer,
              title: l10n.editorConsumptionWarnings,
              lines: const <String>[],
            )
          else if (result.consumption.isNotEmpty)
            _Banner(
              key: const ValueKey<String>('consumption-ok'),
              icon: Icons.check_circle_outline,
              background: theme.colorScheme.secondaryContainer,
              foreground: theme.colorScheme.onSecondaryContainer,
              title: l10n.editorConsumptionAllOk,
              lines: const <String>[],
            ),
          const SizedBox(height: 12),
          Text(
            l10n.editorAutoAssignHelp,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey<String>('auto-assign'),
              onPressed: onAutoAssign,
              icon: const Icon(Icons.auto_fix_high),
              label: Text(l10n.editorAutoAssign),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.title,
    required this.lines,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: foreground, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: foreground,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '• $line',
                      style: TextStyle(color: foreground, height: 1.3),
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

class _ConsumptionRow extends StatelessWidget {
  const _ConsumptionRow({required this.entry});

  final IngredientConsumption entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (IconData icon, String label, Color color) = switch (entry.status) {
      ConsumptionStatus.exact => (
        Icons.check_circle,
        l10n.editorConsumptionExact,
        scheme.secondary,
      ),
      ConsumptionStatus.under => (
        Icons.trending_down,
        l10n.editorConsumptionUnder,
        scheme.tertiary,
      ),
      ConsumptionStatus.over => (
        Icons.trending_up,
        l10n.editorConsumptionOver,
        scheme.error,
      ),
      ConsumptionStatus.unused => (
        Icons.do_not_disturb_on_outlined,
        l10n.editorConsumptionUnused,
        scheme.onSurfaceVariant,
      ),
    };
    final rawName = entry.ingredient.name.trim();
    final name = rawName.isEmpty ? l10n.editorIngredientUnnamed : rawName;
    final amounts = l10n.editorConsumptionAmounts(
      context.quantityText(entry.planned),
      context.quantityText(entry.consumed),
    );
    return Semantics(
      container: true,
      label: '$name, $label, $amounts',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    children: <Widget>[
                      Text(
                        label,
                        key: ValueKey<String>('status-${entry.ingredient.id}'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        amounts,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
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
