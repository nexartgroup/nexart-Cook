import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/catalog.dart';
import '../../domain/models/household.dart';
import '../../domain/recipes/recipe_search.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/household_controller.dart';
import '../../state/recipe_controller.dart';

/// Wählbare Höchstdauern in Minuten.
const List<int> recipeDurationOptions = <int>[15, 30, 60];

/// Anzahl aktiver Filter (ohne Suchtext und Sortierung), z. B. für ein Badge.
int activeFilterCount(RecipeFilter filter) =>
    filter.tags.length +
    filter.dietIds.length +
    filter.profiles.length +
    (filter.favoritesOnly ? 1 : 0) +
    (filter.maxMinutes != null ? 1 : 0);

String sortLabel(AppLocalizations l10n, RecipeSort sort) => switch (sort) {
  RecipeSort.name => l10n.recipesSortName,
  RecipeSort.recentlyUpdated => l10n.recipesSortRecentlyUpdated,
  RecipeSort.recentlyCooked => l10n.recipesSortRecentlyCooked,
};

/// Öffnet das Filter-Bottom-Sheet. Änderungen wirken sofort auf die Liste.
Future<void> showRecipeFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _FilterSheet(),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet();

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  static const int _collapsedTags = 24;
  bool _allTags = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = context.watch<RecipeController>();
    final household = context.watch<HouseholdController>();
    final filter = controller.filter;
    final theme = Theme.of(context);
    final persons = household.activePersons;
    final tagCounts = controller.tagCounts;
    final tags = tagCounts.keys.toList()
      ..sort((a, b) {
        final byCount = tagCounts[b]!.compareTo(tagCounts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    final shownTags = _allTags ? tags : tags.take(_collapsedTags).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.recipesFilterTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey<String>('filter-reset'),
                  onPressed: filter.isEmpty
                      ? null
                      : () => controller.setFilter(RecipeFilter.none),
                  child: Text(l10n.actionReset),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: <Widget>[
                _Heading(l10n.recipesFilterSort),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    for (final sort in RecipeSort.values)
                      ChoiceChip(
                        key: ValueKey<String>('sort-${sort.name}'),
                        label: Text(sortLabel(l10n, sort)),
                        selected: controller.sort == sort,
                        onSelected: (_) => controller.setSort(sort),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const ValueKey<String>('filter-favorites'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.recipesFilterFavorites),
                  value: filter.favoritesOnly,
                  onChanged: (v) =>
                      controller.setFilter(filter.copyWith(favoritesOnly: v)),
                ),
                _Heading(l10n.recipesFilterDuration),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    ChoiceChip(
                      key: const ValueKey<String>('duration-any'),
                      label: Text(l10n.recipesFilterAnyDuration),
                      selected: filter.maxMinutes == null,
                      onSelected: (_) => controller.setFilter(
                        filter.copyWith(clearMaxMinutes: true),
                      ),
                    ),
                    for (final minutes in recipeDurationOptions)
                      ChoiceChip(
                        key: ValueKey<String>('duration-$minutes'),
                        label: Text(l10n.recipesFilterDurationUpTo(minutes)),
                        selected: filter.maxMinutes == minutes,
                        onSelected: (_) => controller.setFilter(
                          filter.copyWith(maxMinutes: minutes),
                        ),
                      ),
                  ],
                ),
                _Heading(l10n.recipesFilterDiets),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    for (final diet in DietCatalog.all)
                      FilterChip(
                        key: ValueKey<String>('filter-diet-${diet.id}'),
                        label: Text(context.dietName(diet.id)),
                        selected: filter.dietIds.contains(diet.id),
                        onSelected: (selected) => controller.setFilter(
                          filter.copyWith(
                            dietIds: _toggled(
                              filter.dietIds,
                              diet.id,
                              selected,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                _Heading(l10n.recipesFilterPersons),
                if (persons.isEmpty)
                  Text(l10n.recipesFilterNoPersons)
                else ...<Widget>[
                  Text(
                    l10n.recipesFilterPersonsHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final person in persons)
                        FilterChip(
                          key: ValueKey<String>('filter-person-${person.id}'),
                          label: Text(person.name),
                          selected: filter.profiles.any(
                            (p) => p.id == person.id,
                          ),
                          onSelected: (selected) => controller.setProfileFilter(
                            _toggledPersons(filter.profiles, person, selected),
                          ),
                        ),
                    ],
                  ),
                ],
                _Heading(l10n.recipesFilterTags),
                if (tags.isEmpty)
                  Text(l10n.recipesFilterNoTags)
                else ...<Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final tag in shownTags)
                        FilterChip(
                          key: ValueKey<String>('filter-tag-$tag'),
                          label: Text('$tag (${tagCounts[tag]})'),
                          selected: filter.tags.contains(tag),
                          onSelected: (selected) => controller.setFilter(
                            filter.copyWith(
                              tags: _toggled(filter.tags, tag, selected),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (tags.length > _collapsedTags)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setState(() => _allTags = !_allTags),
                        child: Text(
                          _allTags
                              ? l10n.recipesFilterFewerTags
                              : l10n.recipesFilterAllTags(tags.length),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey<String>('filter-done'),
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    l10n.recipesFilterShowResults(
                      controller.visibleRecipes.length,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Set<String> _toggled(Set<String> values, String value, bool selected) =>
      selected
      ? <String>{...values, value}
      : (<String>{...values}..remove(value));

  List<Person> _toggledPersons(
    List<Person> values,
    Person person,
    bool selected,
  ) => selected
      ? <Person>[...values, person]
      : <Person>[
          for (final p in values)
            if (p.id != person.id) p,
        ];
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      SectionTitle(text, padding: const EdgeInsets.fromLTRB(0, 16, 0, 8));
}
