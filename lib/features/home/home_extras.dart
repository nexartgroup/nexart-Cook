import 'package:flutter/material.dart';

import '../../domain/models/recipe.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/image_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/recipe_controller.dart';
import 'home_actions.dart';

/// Zuletzt gekochte Rezepte als waagerechte Liste.
class HomeRecentRecipes extends StatelessWidget {
  const HomeRecentRecipes({super.key, required this.recipes});

  final RecipeController recipes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final recent = <Recipe>[
      for (final r in recipes.recipes)
        if (r.lastCookedAt != null) r,
    ]..sort((a, b) => b.lastCookedAt!.compareTo(a.lastCookedAt!));
    final shown = recent.take(8).toList();
    return Column(
      key: const ValueKey<String>('home-recent'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionTitle(
          l10n.homeRecentTitle,
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        ),
        if (shown.isEmpty)
          PanelCard(child: Text(l10n.homeRecentEmpty))
        else
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: shown.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) =>
                  _RecentTile(recipe: shown[index]),
            ),
          ),
      ],
    );
  }
}

class _RecentTile extends StatelessWidget {
  const _RecentTile({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: PanelCard(
        padding: EdgeInsets.zero,
        onTap: () => openRecipeDetail(context, recipe),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RecipeImage(
              imageId: recipe.imageId,
              height: 90,
              cacheWidth: 300,
              borderRadius: BorderRadius.zero,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Schnellaktionen: Rezept anlegen oder importieren.
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionTitle(
          l10n.homeQuickActions,
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.tonalIcon(
              key: const ValueKey<String>('home-add-recipe'),
              onPressed: () => openRecipeEditor(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.homeAddRecipe),
            ),
            FilledButton.tonalIcon(
              key: const ValueKey<String>('home-import-recipe'),
              onPressed: () => openImportHub(context),
              icon: const Icon(Icons.file_download_outlined),
              label: Text(l10n.homeImportRecipe),
            ),
          ],
        ),
      ],
    );
  }
}
