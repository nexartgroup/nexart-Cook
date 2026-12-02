import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/household.dart';
import '../../domain/models/recipe.dart';
import '../../domain/recipes/recipe_search.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/recipe_controller.dart';
import '../import/import_hub_screen.dart';
import 'recipe_card.dart';
import 'recipe_detail_screen.dart';
import 'recipe_editor_screen.dart';
import 'recipe_export.dart';
import 'recipe_file_import.dart';
import 'recipe_filter_sheet.dart';

/// Rezeptliste mit Suche und Filtern, Auswahlmodus zum Exportieren und den
/// Wegen, Rezepte anzulegen oder zu importieren.
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  late final RecipeController _recipes;
  final TextEditingController _search = TextEditingController();
  bool _selecting = false;
  final Set<String> _selected = <String>{};

  @override
  void initState() {
    super.initState();
    _recipes = context.read<RecipeController>();
    _search.text = _recipes.query;
    _recipes.addListener(_syncSearch);
  }

  @override
  void dispose() {
    _recipes.removeListener(_syncSearch);
    _search.dispose();
    super.dispose();
  }

  /// Hält das Suchfeld synchron, wenn der Suchtext von außen zurückgesetzt wird.
  void _syncSearch() {
    if (_search.text != _recipes.query) _search.text = _recipes.query;
  }

  // --- Aktionen ----------------------------------------------------------

  void _open(Recipe recipe) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecipeDetailScreen(recipeId: recipe.id),
      ),
    );
  }

  void _newRecipe() {
    Navigator.of(context).push(
      MaterialPageRoute<Recipe>(builder: (_) => const RecipeEditorScreen()),
    );
  }

  void _importRecipe() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ImportHubScreen()));
  }

  Future<void> _toggleFavorite(Recipe recipe) async {
    try {
      await _recipes.toggleFavorite(recipe.id);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _showAddSheet() async {
    final l10n = context.l10n;
    final choice = await showModalBottomSheet<_AddChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                l10n.recipesAddTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            ListTile(
              key: const ValueKey<String>('add-new'),
              leading: const Icon(Icons.edit_note),
              title: Text(l10n.recipesNewRecipe),
              subtitle: Text(l10n.recipesNewRecipeSubtitle),
              onTap: () => Navigator.pop(context, _AddChoice.manual),
            ),
            ListTile(
              key: const ValueKey<String>('add-import'),
              leading: const Icon(Icons.download_outlined),
              title: Text(l10n.recipesImportRecipe),
              subtitle: Text(l10n.recipesImportRecipeSubtitle),
              onTap: () => Navigator.pop(context, _AddChoice.import),
            ),
            ListTile(
              key: const ValueKey<String>('add-file'),
              leading: const Icon(Icons.folder_open_outlined),
              title: Text(l10n.recipesImportFile),
              subtitle: Text(l10n.recipesImportFileSubtitle),
              onTap: () => Navigator.pop(context, _AddChoice.file),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case _AddChoice.manual:
        _newRecipe();
      case _AddChoice.import:
        _importRecipe();
      case _AddChoice.file:
        await importRecipeFile(context);
    }
  }

  // --- Auswahlmodus ------------------------------------------------------

  void _startSelection(Recipe recipe) {
    setState(() {
      _selecting = true;
      _selected
        ..clear()
        ..add(recipe.id);
    });
  }

  void _endSelection() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  void _toggleSelected(Recipe recipe) {
    setState(() {
      if (!_selected.add(recipe.id)) _selected.remove(recipe.id);
    });
  }

  Future<void> _exportSelected(List<Recipe> visible) async {
    final ids = <String>[
      for (final r in _recipes.recipes)
        if (_selected.contains(r.id)) r.id,
    ];
    if (ids.isEmpty) return;
    await exportRecipesFlow(context, ids);
    if (mounted) _endSelection();
  }

  // --- Oberfläche --------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = context.watch<RecipeController>();
    final visible = controller.visibleRecipes;
    final filterCount = activeFilterCount(controller.filter);
    final empty = controller.loaded && controller.count == 0;

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _endSelection();
      },
      child: Scaffold(
        appBar: _selecting
            ? _selectionBar(l10n, visible)
            : AppBar(
                title: Text(l10n.recipesTitle),
                actions: <Widget>[
                  if (!empty)
                    IconButton(
                      key: const ValueKey<String>('select-mode'),
                      tooltip: l10n.recipesSelectMode,
                      onPressed: () => setState(() => _selecting = true),
                      icon: const Icon(Icons.checklist),
                    ),
                  if (!empty)
                    IconButton(
                      key: const ValueKey<String>('filter-button'),
                      tooltip: filterCount > 0
                          ? '${l10n.recipesFilterButton}, ${l10n.recipesFilterActive(filterCount)}'
                          : l10n.recipesFilterButton,
                      onPressed: () => showRecipeFilterSheet(context),
                      icon: Badge(
                        isLabelVisible: filterCount > 0,
                        label: Text('$filterCount'),
                        child: const Icon(Icons.tune),
                      ),
                    ),
                ],
              ),
        body: _body(context, controller, visible, empty),
        floatingActionButton: (_selecting || empty || !controller.loaded)
            ? null
            : FloatingActionButton.extended(
                key: const ValueKey<String>('add-recipe'),
                onPressed: _showAddSheet,
                icon: const Icon(Icons.add),
                label: Text(l10n.recipesAddTitle),
              ),
      ),
    );
  }

  PreferredSizeWidget _selectionBar(
    AppLocalizations l10n,
    List<Recipe> visible,
  ) {
    final allSelected =
        visible.isNotEmpty && visible.every((r) => _selected.contains(r.id));
    return AppBar(
      leading: IconButton(
        tooltip: l10n.recipesSelectionCancel,
        onPressed: _endSelection,
        icon: const Icon(Icons.close),
      ),
      title: Text(l10n.recipesSelectedCount(_selected.length)),
      actions: <Widget>[
        IconButton(
          key: const ValueKey<String>('select-all'),
          tooltip: allSelected ? l10n.recipesSelectNone : l10n.recipesSelectAll,
          onPressed: () => setState(() {
            if (allSelected) {
              _selected.clear();
            } else {
              _selected.addAll(visible.map((r) => r.id));
            }
          }),
          icon: Icon(allSelected ? Icons.deselect : Icons.select_all),
        ),
        IconButton(
          key: const ValueKey<String>('export-selected'),
          tooltip: l10n.recipesExportSelected,
          onPressed: _selected.isEmpty ? null : () => _exportSelected(visible),
          icon: const Icon(Icons.ios_share),
        ),
      ],
    );
  }

  Widget _body(
    BuildContext context,
    RecipeController controller,
    List<Recipe> visible,
    bool empty,
  ) {
    final l10n = context.l10n;
    if (!controller.loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (empty) {
      return EmptyState(
        icon: Icons.menu_book_outlined,
        title: l10n.recipesEmptyTitle,
        message: l10n.recipesEmptyMessage,
        action: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            FilledButton.icon(
              key: const ValueKey<String>('empty-new'),
              onPressed: _newRecipe,
              icon: const Icon(Icons.add),
              label: Text(l10n.recipesNewRecipe),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey<String>('empty-import'),
              onPressed: _importRecipe,
              icon: const Icon(Icons.download_outlined),
              label: Text(l10n.recipesImportRecipe),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              key: const ValueKey<String>('empty-file'),
              onPressed: () => importRecipeFile(context),
              icon: const Icon(Icons.folder_open_outlined),
              label: Text(l10n.recipesImportFile),
            ),
          ],
        ),
      );
    }
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            key: const ValueKey<String>('recipe-search'),
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: controller.setQuery,
            decoration: InputDecoration(
              hintText: l10n.recipesSearchHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: controller.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.recipesSearchClear,
                      onPressed: () => controller.setQuery(''),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        _ActiveFilters(controller: controller),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              controller.hasActiveFilters
                  ? l10n.recipesCountFiltered(visible.length, controller.count)
                  : l10n.recipesCount(controller.count),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? EmptyState(
                  icon: Icons.search_off,
                  title: l10n.recipesNoResultsTitle,
                  message: l10n.recipesNoResultsMessage,
                  action: FilledButton.tonalIcon(
                    key: const ValueKey<String>('reset-filters'),
                    onPressed: controller.clearFilters,
                    icon: const Icon(Icons.filter_alt_off_outlined),
                    label: Text(l10n.recipesFilterReset),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: visible.length,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemBuilder: (context, index) {
                    final recipe = visible[index];
                    return RecipeCard(
                      key: ValueKey<String>('recipe-${recipe.id}'),
                      recipe: recipe,
                      needsAttention: recipeNeedsAttention(controller, recipe),
                      selecting: _selecting,
                      selected: _selected.contains(recipe.id),
                      onTap: () =>
                          _selecting ? _toggleSelected(recipe) : _open(recipe),
                      onLongPress: _selecting
                          ? null
                          : () => _startSelection(recipe),
                      onToggleFavorite: () => _toggleFavorite(recipe),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

enum _AddChoice { manual, import, file }

/// Aktive Filter als entfernbare Chips plus "Zurücksetzen" (eine scrollbare Zeile).
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.controller});

  final RecipeController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filter = controller.filter;
    if (filter.isEmpty) return const SizedBox.shrink();

    Widget chip(String key, String label, VoidCallback onRemove) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InputChip(
        key: ValueKey<String>(key),
        label: Text(label),
        onDeleted: onRemove,
        deleteButtonTooltipMessage: l10n.recipesFilterRemove(label),
      ),
    );

    final chips = <Widget>[
      if (filter.favoritesOnly)
        chip(
          'chip-favorites',
          l10n.recipesFilterFavorites,
          () => controller.setFilter(filter.copyWith(favoritesOnly: false)),
        ),
      if (filter.maxMinutes != null)
        chip(
          'chip-duration',
          l10n.recipesFilterDurationUpTo(filter.maxMinutes!),
          () => controller.setFilter(filter.copyWith(clearMaxMinutes: true)),
        ),
      for (final diet in filter.dietIds)
        chip(
          'chip-diet-$diet',
          context.dietName(diet),
          () => controller.setFilter(
            filter.copyWith(dietIds: <String>{...filter.dietIds}..remove(diet)),
          ),
        ),
      for (final person in filter.profiles)
        chip(
          'chip-person-${person.id}',
          person.name,
          () => controller.setProfileFilter(<Person>[
            for (final p in filter.profiles)
              if (p.id != person.id) p,
          ]),
        ),
      for (final tag in filter.tags)
        chip(
          'chip-tag-$tag',
          tag,
          () => controller.setFilter(
            filter.copyWith(tags: <String>{...filter.tags}..remove(tag)),
          ),
        ),
    ];
    return SizedBox(
      height: 52,
      child: Row(
        children: <Widget>[
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              children: chips,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              key: const ValueKey<String>('chips-reset'),
              onPressed: () => controller.setFilter(RecipeFilter.none),
              child: Text(l10n.actionReset),
            ),
          ),
        ],
      ),
    );
  }
}
