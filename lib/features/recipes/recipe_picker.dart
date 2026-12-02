import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/household.dart';
import '../../domain/models/recipe.dart';
import '../../domain/planning/recipe_availability.dart';
import '../../domain/recipes/recipe_search.dart';
import '../../domain/units/quantity.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/image_widgets.dart';
import '../../state/catalog_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import '../../state/shopping_controller.dart';
import 'recipe_format.dart';

/// Rezeptauswahl als Bottom-Sheet (Suche, Filter nach Personenprofil), z. B.
/// für den Wochenplan. Liefert `null`, wenn abgebrochen wurde.
///
/// Die Liste ist nach Vorrat und Planung geordnet: zuerst Rezepte, für die noch
/// alles da ist (der Vorrat abzüglich dessen, was die geplanten Mahlzeiten
/// schon verbrauchen), dann teilweise machbare mit Hinweis auf Fehlendes, dann
/// der Rest.
///
/// Suche und Filter sind lokal: der globale Filter des [RecipeController]
/// bleibt unverändert.
Future<Recipe?> pickRecipe(
  BuildContext context, {
  List<Person> forPersons = const <Person>[],
  String? title,
}) {
  return showModalBottomSheet<Recipe>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) =>
        _RecipePickerSheet(forPersons: forPersons, title: title),
  );
}

class _RecipePickerSheet extends StatefulWidget {
  const _RecipePickerSheet({required this.forPersons, this.title});

  final List<Person> forPersons;
  final String? title;

  @override
  State<_RecipePickerSheet> createState() => _RecipePickerSheetState();
}

class _RecipePickerSheetState extends State<_RecipePickerSheet> {
  late final RecipeController _recipes;
  late final RecipeSearchIndex _index;
  late final Map<String, RecipeAvailability> _availability;
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _favorites = false;
  bool _quick = false;
  late bool _fitsPersons;

  @override
  void initState() {
    super.initState();
    _recipes = context.read<RecipeController>();
    _index = RecipeSearchIndex(_recipes.recipes);
    _fitsPersons = widget.forPersons.isNotEmpty;
    final plan = context.read<PlanController>();
    _availability = const AvailabilityPlanner().assessAll(
      recipes: _recipes.recipes,
      pantry: context.read<ShoppingController>().pantry,
      entries: plan.entries,
      recipeMap: _recipes.recipeMap,
      slotOrder: context.read<CatalogController>().slotOrder,
      today: plan.today,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Recipe> _results() {
    final filter = RecipeFilter(
      profiles: _fitsPersons ? widget.forPersons : const <Person>[],
      favoritesOnly: _favorites,
      maxMinutes: _quick ? 30 : null,
    );
    final ids = _index.search(_query, filter: filter);
    return AvailabilityPlanner.rank(<Recipe>[
      for (final id in ids)
        if (_recipes.byId(id) != null) _recipes.byId(id)!,
    ], _availability);
  }

  RecipeAvailability _of(Recipe recipe) =>
      _availability[recipe.id] ?? RecipeAvailability.none;

  /// Flache Liste aus Gruppenüberschriften und Rezepten. Überschriften gibt es
  /// nur, wenn der Vorrat überhaupt etwas zu sagen hat.
  List<Object> _rows(List<Recipe> results) {
    final grouped = results.any((r) => _of(r).level != AvailabilityLevel.none);
    if (!grouped) return results;
    final rows = <Object>[];
    AvailabilityLevel? current;
    for (final recipe in results) {
      final level = _of(recipe).level;
      if (level != current) {
        current = level;
        rows.add(level);
      }
      rows.add(recipe);
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final results = _results();
    final rows = _rows(results);
    final grouped = rows.length != results.length;
    final hasPersons = widget.forPersons.isNotEmpty;
    final names = widget.forPersons.map((p) => p.name).join(', ');
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  header: true,
                  child: Text(
                    widget.title ?? l10n.recipesPickerTitle,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: TextField(
                key: const ValueKey<String>('picker-search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.recipesSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.recipesSearchClear,
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                children: <Widget>[
                  if (hasPersons)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Tooltip(
                        message: l10n.recipesPickerFitsPersonsNames(names),
                        child: FilterChip(
                          key: const ValueKey<String>('picker-fits'),
                          label: Text(l10n.recipesPickerFitsPersons),
                          selected: _fitsPersons,
                          onSelected: (v) => setState(() => _fitsPersons = v),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      key: const ValueKey<String>('picker-favorites'),
                      label: Text(l10n.recipesFilterFavorites),
                      avatar: const Icon(Icons.star_border, size: 18),
                      selected: _favorites,
                      onSelected: (v) => setState(() => _favorites = v),
                    ),
                  ),
                  FilterChip(
                    key: const ValueKey<String>('picker-quick'),
                    label: Text(l10n.recipesFilterDurationUpTo(30)),
                    avatar: const Icon(Icons.schedule, size: 18),
                    selected: _quick,
                    onSelected: (v) => setState(() => _quick = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      title: _recipes.count == 0
                          ? l10n.recipesPickerNoRecipes
                          : l10n.recipesNoResultsTitle,
                      message: _recipes.count == 0
                          ? null
                          : l10n.recipesNoResultsMessage,
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: rows.length + (grouped ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (grouped && index == 0) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                            child: Text(
                              l10n.recipesPickerAvailabilityHint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        }
                        final row = rows[index - (grouped ? 1 : 0)];
                        if (row is AvailabilityLevel) {
                          return _GroupHeader(
                            key: ValueKey<String>('picker-group-${row.name}'),
                            level: row,
                            count: results
                                .where((r) => _of(r).level == row)
                                .length,
                          );
                        }
                        final recipe = row as Recipe;
                        return _PickerRow(
                          key: ValueKey<String>('picker-${recipe.id}'),
                          recipe: recipe,
                          suggestion: context
                              .read<PlanController>()
                              .suggestQuantity(
                                recipe,
                                widget.forPersons.length,
                              ),
                          availability: _of(recipe),
                          onTap: () => Navigator.pop(context, recipe),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({super.key, required this.level, required this.count});

  final AvailabilityLevel level;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final label = switch (level) {
      AvailabilityLevel.full => l10n.recipesPickerGroupReady,
      AvailabilityLevel.partial => l10n.recipesPickerGroupPartial,
      AvailabilityLevel.none => l10n.recipesPickerGroupOther,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              header: true,
              child: Text(label, style: theme.textTheme.titleSmall),
            ),
          ),
          ExcludeSemantics(child: Text('$count', style: context.metaStyle)),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.recipe,
    required this.suggestion,
    required this.availability,
    required this.onTap,
  });

  final Recipe recipe;

  /// Menge, die beim Einplanen vorgeschlagen wird.
  final double suggestion;
  final RecipeAvailability availability;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final minutes = recipe.totalMinutes;
    final details = <String>[
      if (minutes != null) formatMinutes(l10n, minutes),
      yieldText(context, recipe),
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: <Widget>[
              RecipeImage(
                imageId: recipe.imageId,
                width: 48,
                height: 48,
                cacheWidth: 120,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      details,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      l10n.planPickerSuggestion(
                        context.quantityText(
                          Quantity(suggestion, recipe.yieldQuantity.unitId),
                        ),
                      ),
                      key: ValueKey<String>('picker-suggestion-${recipe.id}'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    _AvailabilityHint(availability: availability),
                  ],
                ),
              ),
              if (recipe.favorite)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.star,
                    size: 20,
                    color: theme.colorScheme.tertiary,
                    semanticLabel: l10n.recipesFavoriteLabel,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kennzeichnung unter dem Rezeptnamen: "alles da" bzw. wie viele Zutaten da
/// sind und was fehlt.
class _AvailabilityHint extends StatelessWidget {
  const _AvailabilityHint({required this.availability});

  final RecipeAvailability availability;

  /// So viele fehlende Zutaten werden namentlich genannt.
  static const int _maxNames = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    switch (availability.level) {
      case AvailabilityLevel.none:
        return const SizedBox.shrink();
      case AvailabilityLevel.full:
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TagChip(
              l10n.recipesPickerAllAvailable,
              key: const ValueKey<String>('picker-all-available'),
              color: context.nex.ok,
              icon: Icons.check,
            ),
          ),
        );
      case AvailabilityLevel.partial:
        final names = availability.missing.take(_maxNames).join(', ');
        final more = availability.missing.length - _maxNames;
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TagChip(
                l10n.recipesPickerPartial(
                  availability.available,
                  availability.total,
                ),
                key: const ValueKey<String>('picker-partial'),
                color: context.nex.warn,
                icon: Icons.warning_amber_rounded,
              ),
              const SizedBox(height: 2),
              Text(
                l10n.recipesPickerMissing(names, more > 0 ? more : 0),
                key: const ValueKey<String>('picker-missing'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
    }
  }
}
