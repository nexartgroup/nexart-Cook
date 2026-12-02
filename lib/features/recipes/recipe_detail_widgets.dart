import 'package:flutter/material.dart';

import '../../domain/models/recipe.dart';
import '../../domain/units/quantity.dart';
import '../../domain/units/unit_def.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/image_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import 'recipe_format.dart';

/// Kopfkarte: Bild, Name, Dauer, Menge, Tags, Ernährungsformen, Beschreibung.
class RecipeHeaderCard extends StatelessWidget {
  const RecipeHeaderCard({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final minutes = recipe.totalMinutes;
    final description = recipe.description?.trim() ?? '';
    return PanelCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (recipe.imageId != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
              child: Semantics(
                image: true,
                label: recipe.name,
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: RecipeImage(
                    imageId: recipe.imageId,
                    cacheWidth: 900,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          if (recipe.imageId != null && recipe.imageCredit != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                l10n.onlinePhotoCredit(recipe.imageCredit!),
                key: const ValueKey<String>('recipe-photo-credit'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              recipe.imageId != null ? 12 : 20,
              16,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    recipe.name,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: <Widget>[
                    if (minutes != null)
                      _InfoItem(
                        icon: Icons.schedule,
                        text: formatMinutes(l10n, minutes),
                        semantics: l10n.recipesCardDuration(
                          formatMinutes(l10n, minutes),
                        ),
                      ),
                    _InfoItem(
                      icon: Icons.restaurant_menu,
                      text: l10n.recipesYield(yieldText(context, recipe)),
                      semantics: l10n.recipesYield(yieldText(context, recipe)),
                    ),
                  ],
                ),
                if (recipe.tags.isNotEmpty ||
                    recipe.dietIds.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final diet in recipe.dietIds)
                        TagChip(
                          context.dietName(diet),
                          icon: Icons.eco_outlined,
                          color: context.nex.ok,
                        ),
                      for (final tag in recipe.tags) TagChip(tag),
                    ],
                  ),
                ],
                if (description.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.icon,
    required this.text,
    required this.semantics,
  });

  final IconData icon;
  final String text;
  final String semantics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// Mengen-Stepper: skaliert die angezeigten Mengen lokal (ohne zu speichern).
class ServingsCard extends StatelessWidget {
  const ServingsCard({
    super.key,
    required this.original,
    required this.target,
    required this.mode,
    required this.onChanged,
  });

  final Quantity original;
  final double target;
  final ScalingMode mode;
  final ValueChanged<double> onChanged;

  /// Schrittweite je nach Einheit (halbe Schritte bei Litern, kg, Tassen).
  static double stepFor(String unitId) =>
      (unitId == UnitIds.kg || unitId == UnitIds.l || unitId == UnitIds.cup)
      ? 0.5
      : 1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final step = stepFor(original.unitId);
    final current = Quantity(target, original.unitId);
    final changed = (target - original.amount).abs() > 0.0005;
    return PanelCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              l10n.recipesServingsTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              IconButton.filledTonal(
                key: const ValueKey<String>('servings-decrease'),
                tooltip: l10n.recipesServingsDecrease,
                onPressed: target - step >= step
                    ? () => onChanged(target - step)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    context.quantityText(current),
                    key: const ValueKey<String>('servings-value'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              IconButton.filledTonal(
                key: const ValueKey<String>('servings-increase'),
                tooltip: l10n.recipesServingsIncrease,
                onPressed: target + step <= 9999
                    ? () => onChanged(target + step)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          if (changed)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey<String>('servings-reset'),
                onPressed: () => onChanged(original.amount),
                icon: const Icon(Icons.restart_alt),
                label: Text(
                  l10n.recipesServingsReset(context.quantityText(original)),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: Icon(
                  Icons.info_outline,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: '${scalingTitle(l10n, mode)}: ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: scalingHelp(l10n, mode)),
                    ],
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Zutatenliste mit (ggf. skalierten) Mengen.
class IngredientsCard extends StatelessWidget {
  const IngredientsCard({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    if (recipe.ingredients.isEmpty) {
      return PanelCard(
        padding: const EdgeInsets.all(16),
        child: Text(l10n.recipesIngredientsEmpty),
      );
    }
    return PanelCard(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        children: <Widget>[
          for (final ingredient in recipe.ingredients)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 88 * scale,
                    child: Text(
                      context.quantityText(ingredient.quantity),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(ingredient.name, style: theme.textTheme.bodyLarge),
                        if ((ingredient.note ?? '').trim().isNotEmpty)
                          Text(
                            ingredient.note!.trim(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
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

/// Schritte mit verwendeten Zutaten und Timer-Chip.
class StepsCard extends StatelessWidget {
  const StepsCard({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (recipe.steps.isEmpty) {
      return PanelCard(
        padding: const EdgeInsets.all(16),
        child: Text(l10n.recipesStepsEmpty),
      );
    }
    return PanelCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: <Widget>[
          for (var i = 0; i < recipe.steps.length; i++)
            _StepTile(
              recipe: recipe,
              index: i,
              last: i == recipe.steps.length - 1,
              scheme: scheme,
            ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.recipe,
    required this.index,
    required this.last,
    required this.scheme,
  });

  final Recipe recipe;
  final int index;
  final bool last;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final step = recipe.steps[index];
    final timer = step.timerSeconds;
    final uses = <String>[
      for (final use in step.uses)
        if (recipe.ingredientById(use.ingredientId) != null)
          '${context.quantityText(use.quantity)} ${recipe.ingredientById(use.ingredientId)!.name}'
              .trim(),
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Semantics(
        container: true,
        label: l10n.recipesStepNumber(index + 1),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 14,
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Text('${index + 1}', style: theme.textTheme.labelMedium),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    step.text,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
                  ),
                  if (uses.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          l10n.recipesStepUses,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        for (final use in uses)
                          TagChip(use, color: context.nex.ki),
                      ],
                    ),
                  ],
                  if (timer != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Semantics(
                      label: l10n.recipesStepTimer(
                        formatTimerSeconds(l10n, timer),
                      ),
                      excludeSemantics: true,
                      child: Chip(
                        avatar: const Icon(Icons.timer_outlined, size: 18),
                        label: Text(formatTimerSeconds(l10n, timer)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
