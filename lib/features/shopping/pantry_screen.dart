import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/recipe.dart';
import '../../domain/models/shopping.dart';
import '../../domain/planning/expiry.dart';
import '../../domain/planning/leftovers.dart';
import '../../domain/planning/recipe_availability.dart';
import '../../domain/recipes/recipe_search.dart';
import '../../domain/units/unit_def.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/household_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import '../../state/shopping_controller.dart';
import '../plan/add_to_plan_sheet.dart';
import '../recipes/recipe_detail_screen.dart';
import 'expiry_widgets.dart';
import 'item_dialog.dart';

/// Vorrat: was zu Hause ist, was bald abläuft und womit man es verbraucht. Er
/// mindert den Einkaufsbedarf der Einkaufsliste.
class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shopping = context.watch<ShoppingController>();
    final today = context.watch<PlanController>().today;
    final due = Expiry.due(shopping.pantry, today);
    final dueIds = <String>{for (final i in due) i.id};
    final rest = <PantryItem>[
      for (final i in shopping.pantry)
        if (!dueIds.contains(i.id)) i,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final info = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NoticeBox(
        message: l10n.shoppingPantryInfo,
        icon: Icons.kitchen_outlined,
      ),
    );

    Widget tile(PantryItem item) => Padding(
      key: ValueKey<String>('pantry-${item.id}'),
      padding: const EdgeInsets.only(bottom: 8),
      child: _PantryTile(
        item: item,
        today: today,
        onEdit: () => unawaited(_edit(context, item)),
        onDelete: () => unawaited(_delete(context, item)),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.shoppingPantryTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => unawaited(_edit(context, null)),
        icon: const Icon(Icons.add),
        label: Text(l10n.shoppingPantryAdd),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: <Widget>[
          // Drängt etwas, steht es oben und die Erklärung unten.
          if (due.isEmpty) info,
          if (shopping.pantry.isEmpty) const _PantryEmpty(),
          if (due.isNotEmpty) ...<Widget>[
            SectionTitle(
              l10n.pantryDueTitle,
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            ),
            for (final item in due) tile(item),
            if (due.any((i) => !Expiry.usableOn(i, today)))
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Text(
                  l10n.pantryExpiredHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ),
            if (due.any((i) => Expiry.usableOn(i, today)))
              const _LeftoverCard(),
            if (rest.isNotEmpty)
              SectionTitle(
                l10n.pantryOtherTitle,
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
              ),
          ],
          for (final item in rest) tile(item),
          if (due.isNotEmpty) ...<Widget>[const SizedBox(height: 4), info],
        ],
      ),
    );
  }

  static Future<void> _edit(BuildContext context, PantryItem? item) async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    final result = await showItemDialog(
      context,
      title: item == null
          ? l10n.shoppingPantryAdd
          : l10n.shoppingPantryEditTitle,
      confirmLabel: item == null ? l10n.actionAdd : l10n.actionSave,
      initialName: item?.name ?? '',
      initialQuantity: item?.quantity,
      quantityRequired: true,
      defaultUnitId: UnitIds.g,
      nameHelper: l10n.shoppingPantryNameHint,
      suggestions: shopping.suggestions,
      expiryToday: context.read<PlanController>().today,
      initialExpiry: item?.expiresOn,
    );
    final quantity = result?.quantity;
    if (result == null || quantity == null || !context.mounted) return;
    try {
      await shopping.savePantryItem(
        id: item?.id,
        name: result.name,
        quantity: quantity,
        expiresOn: result.expiresOn,
        clearExpiry: result.expiresOn == null,
      );
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  static Future<void> _delete(BuildContext context, PantryItem item) async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    try {
      await shopping.deletePantryItem(item.id);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
      return;
    }
    if (!context.mounted) return;
    showSnack(
      context,
      l10n.shoppingPantryRemoved(item.name),
      action: SnackBarAction(
        label: l10n.actionUndo,
        onPressed: () async {
          try {
            await shopping.restorePantryItem(item);
          } on Object {
            // Rückgängig ist optional; die Liste zeigt immer den echten Stand.
          }
        },
      ),
    );
  }
}

/// Bis zu drei Rezepte, die bald Fälliges verbrauchen.
class _LeftoverCard extends StatelessWidget {
  const _LeftoverCard();

  static String _names(Iterable<PantryItem> items) =>
      <String>{for (final i in items) i.name}.join(', ');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shopping = context.watch<ShoppingController>();
    final plan = context.watch<PlanController>();
    final recipes = context.watch<RecipeController>();
    final persons = context.watch<HouseholdController>().activePersons;
    final slotOrder = context.read<CatalogController>().slotOrder;
    const planner = LeftoverPlanner();
    final atRisk = planner.atRisk(
      pantry: shopping.pantry,
      entries: plan.entries,
      recipes: recipes.recipeMap,
      slotOrder: slotOrder,
      today: plan.today,
    );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.35,
    );
    if (atRisk.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Text(l10n.pantryLeftoversPlanned, style: muted),
      );
    }
    final open = <String>{for (final i in atRisk) i.name.toLowerCase()};
    final planned = <PantryItem>[
      for (final i in Expiry.due(shopping.pantry, plan.today))
        if (Expiry.usableOn(i, plan.today) &&
            !open.contains(i.name.toLowerCase()))
          i,
    ];
    // Nur Rezepte, die zu den Personen im Haushalt passen.
    final candidates = <Recipe>[
      for (final id in RecipeSearchIndex(
        recipes.recipes,
      ).search('', filter: RecipeFilter(profiles: persons)))
        ?recipes.byId(id),
    ];
    final ideas = planner.ideas(
      recipes: candidates,
      atRisk: atRisk,
      availability: const AvailabilityPlanner().assessAll(
        recipes: candidates,
        pantry: shopping.pantry,
        entries: plan.entries,
        recipeMap: recipes.recipeMap,
        slotOrder: slotOrder,
        today: plan.today,
      ),
      today: plan.today,
    );
    return PanelCard(
      key: const ValueKey<String>('pantry-leftovers'),
      tone: PanelTone.accent,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.pantryLeftoversTitle, style: theme.textTheme.titleMedium),
          if (ideas.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 6, 6, 4),
              child: Text(
                l10n.pantryLeftoversNone(_names(atRisk)),
                style: muted,
              ),
            ),
          for (final idea in ideas)
            Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    key: ValueKey<String>('leftover-open-${idea.recipe.id}'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            RecipeDetailScreen(recipeId: idea.recipe.id),
                      ),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              idea.recipe.name,
                              style: theme.textTheme.bodyLarge,
                            ),
                            Text(
                              l10n.pantryLeftoversUses(_names(idea.uses)),
                              style: context.metaStyle,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  key: ValueKey<String>('leftover-plan-${idea.recipe.id}'),
                  tooltip: l10n.pantryLeftoversPlan(idea.recipe.name),
                  onPressed: () => unawaited(
                    showAddToPlanSheet(context, recipe: idea.recipe),
                  ),
                  icon: const Icon(Icons.event_available_outlined),
                ),
              ],
            ),
          if (planned.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 6, 4),
              child: Text(
                l10n.pantryLeftoversInPlan(_names(planned)),
                style: muted,
              ),
            ),
        ],
      ),
    );
  }
}

class _PantryTile extends StatelessWidget {
  const _PantryTile({
    required this.item,
    required this.today,
    required this.onEdit,
    required this.onDelete,
  });

  final PantryItem item;
  final DateTime today;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final quantity = context.quantityText(item.quantity);
    final status = expiryStatus(context, item, today);
    final state = Expiry.stateOf(item, today);
    final urgent = state != ExpiryState.fine;
    return PanelCard(
      padding: EdgeInsets.zero,
      tone: state == ExpiryState.expired ? PanelTone.danger : PanelTone.plain,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                button: true,
                label: <String>[
                  item.name,
                  quantity,
                  ?status,
                  if (item.isPurchase) l10n.shoppingPantryBought,
                ].join(', '),
                hint: l10n.actionEdit,
                excludeSemantics: true,
                child: InkWell(
                  onTap: onEdit,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.kitchen_outlined,
                          color: urgent
                              ? expiryColor(context, state)
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(item.name, style: theme.textTheme.bodyLarge),
                              if (status != null ||
                                  item.isPurchase) ...<Widget>[
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    if (status != null && urgent)
                                      TagChip(
                                        status,
                                        key: ValueKey<String>(
                                          'pantry-expiry-${item.id}',
                                        ),
                                        color: expiryColor(context, state),
                                        icon: Icons.schedule,
                                      )
                                    else if (status != null)
                                      Text(status, style: context.metaStyle),
                                    if (item.isPurchase)
                                      TagChip(
                                        l10n.shoppingPantryBought,
                                        key: const ValueKey<String>(
                                          'pantry-bought',
                                        ),
                                        color: context.nex.ok,
                                        icon: Icons.shopping_basket_outlined,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Text(
                            quantity,
                            style: theme.textTheme.titleSmall,
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: '${l10n.actionDelete}: ${item.name}',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _PantryEmpty extends StatelessWidget {
  const _PantryEmpty();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 32, 8, 0),
      child: Column(
        children: <Widget>[
          ExcludeSemantics(
            child: Icon(
              Icons.kitchen_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.shoppingPantryEmptyTitle,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.shoppingPantryEmptyMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
