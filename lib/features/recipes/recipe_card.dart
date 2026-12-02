import 'package:flutter/material.dart';

import '../../domain/models/recipe.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/image_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/recipe_controller.dart';
import 'recipe_format.dart';

final Expando<bool> _hintCache = Expando<bool>('recipe-consumption-hint');

/// `true`, wenn das Rezept Verbrauchsfehler oder -warnungen hat (Zutaten nicht
/// vollständig in Schritten verbraucht). Das Ergebnis wird je Rezeptobjekt
/// gemerkt, damit lange Listen beim Scrollen nicht neu rechnen.
bool recipeNeedsAttention(RecipeController controller, Recipe recipe) {
  final cached = _hintCache[recipe];
  if (cached != null) return cached;
  final result = controller.validate(recipe);
  return _hintCache[recipe] = result.hasErrors || result.warnings.isNotEmpty;
}

/// Rezeptkarte der Liste: Bild, Name, Dauer, Menge, Tags, Favorit, Hinweis.
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    this.onLongPress,
    this.onToggleFavorite,
    this.needsAttention = false,
    this.selecting = false,
    this.selected = false,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggleFavorite;
  final bool needsAttention;

  /// Auswahlmodus: Kontrollkästchen statt Favoritenstern.
  final bool selecting;
  final bool selected;

  static const int _maxTags = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final minutes = recipe.totalMinutes;
    final tags = recipe.tags;
    return PanelCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
      color: selected ? scheme.secondaryContainer : null,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (selecting)
            Padding(
              padding: const EdgeInsets.only(right: 4, top: 14),
              child: Semantics(
                label: recipe.name,
                child: Checkbox(value: selected, onChanged: (_) => onTap()),
              ),
            ),
          RecipeImage(
            imageId: recipe.imageId,
            width: 76,
            height: 76,
            cacheWidth: 200,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    recipe.name,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    runSpacing: 2,
                    children: <Widget>[
                      if (minutes != null)
                        _Meta(
                          icon: Icons.schedule,
                          text: formatMinutes(l10n, minutes),
                          semantics: l10n.recipesCardDuration(
                            formatMinutes(l10n, minutes),
                          ),
                        ),
                      _Meta(
                        icon: Icons.restaurant_menu,
                        text: yieldText(context, recipe),
                        semantics: l10n.recipesYield(
                          yieldText(context, recipe),
                        ),
                      ),
                    ],
                  ),
                  if (tags.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        for (final tag in tags.take(_maxTags)) TagChip(tag),
                        if (tags.length > _maxTags)
                          TagChip('+${tags.length - _maxTags}'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Column(
            children: <Widget>[
              if (!selecting && onToggleFavorite != null)
                IconButton(
                  key: ValueKey<String>('favorite-${recipe.id}'),
                  tooltip: recipe.favorite
                      ? l10n.recipesFavoriteRemove
                      : l10n.recipesFavoriteAdd,
                  onPressed: onToggleFavorite,
                  icon: Icon(
                    recipe.favorite ? Icons.star : Icons.star_border,
                    color: recipe.favorite
                        ? scheme.tertiary
                        : scheme.onSurfaceVariant,
                  ),
                )
              else if (recipe.favorite)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    Icons.star,
                    color: scheme.tertiary,
                    semanticLabel: l10n.recipesFavoriteLabel,
                  ),
                ),
              if (needsAttention)
                Tooltip(
                  message: l10n.recipesConsumptionHint,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      key: ValueKey<String>('hint-${recipe.id}'),
                      color: scheme.tertiary,
                      semanticLabel: l10n.recipesConsumptionHint,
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

class _Meta extends StatelessWidget {
  const _Meta({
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
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
