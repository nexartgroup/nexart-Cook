import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../core/week.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/recipe.dart';
import '../../domain/planning/next_meal.dart';
import '../../domain/units/quantity.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/brand_logo.dart';
import '../../shared/widgets/image_widgets.dart';
import '../../shared/widgets/nex_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/cooking_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import '../../state/settings_controller.dart';
import '../../state/shopping_controller.dart';
import '../cooking/cooking_screen.dart';
import 'home_actions.dart';
import 'home_extras.dart';
import 'home_hero.dart';
import 'home_week_card.dart';
import 'shell_navigation.dart';

/// Startseite als Wochenzentrale: laufender Kochvorgang, Planen und Einkaufen
/// mit Kennzahlen, dann nummerierte Abschnitte für heute, die Woche, den
/// Einkauf, zuletzt Gekochtes und Schnellaktionen.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final recipes = context.watch<RecipeController>();
    final plan = context.watch<PlanController>();
    final catalog = context.watch<CatalogController>();
    final lang = context.languageCode;
    final today = plan.today;
    final dateText = DateFormat.yMMMMEEEEd(lang).format(today);

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 60,
        leading: const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: BrandLogo(size: 36),
        ),
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.appName),
            Text(dateText, style: context.metaStyle),
          ],
        ),
        actions: const <Widget>[_ThemeToggle(), SizedBox(width: 4)],
      ),
      body: GridBackground(
        child: ListView(
          key: const PageStorageKey<String>('home-list'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            const _CookingNowCard(),
            if (recipes.recipes.isEmpty) ...<Widget>[
              const _FirstRunCard(),
              const HomeQuickActions(),
            ] else ...<Widget>[
              const HomeHero(),
              NumberedTitle(1, l10n.homeToday),
              _NextMealCard(plan: plan, recipes: recipes, catalog: catalog),
              _TodayCard(plan: plan, recipes: recipes, catalog: catalog),
              NumberedTitle(2, l10n.homeSectionPlan),
              HomeWeekCard(plan: plan, catalog: catalog),
              NumberedTitle(3, l10n.homeShoppingTitle),
              const _ShoppingCard(),
              HomeRecentRecipes(recipes: recipes, number: 4),
              const HomeQuickActions(number: 5),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

/// Beschriftung `Heute`, `Morgen` oder `Freitag, 9. Okt.`.
String _dayLabel(BuildContext context, DateTime day, DateTime today) {
  final l10n = context.l10n;
  if (isSameDay(day, today)) return l10n.commonToday;
  if (isSameDay(day, addDays(today, 1))) return l10n.commonTomorrow;
  return DateFormat.MMMEd(context.languageCode).format(day);
}

String _entryLine(BuildContext context, PlannedMealEntry entry, Recipe recipe) {
  final quantity = context.quantityText(
    Quantity(entry.quantity, recipe.yieldQuantity.unitId),
  );
  return context.l10n.homeEntryLine(recipe.name, quantity);
}

class _CookingNowCard extends StatelessWidget {
  const _CookingNowCard();

  @override
  Widget build(BuildContext context) {
    final cooking = context.watch<CookingController>();
    final recipe = cooking.recipe;
    if (!cooking.isActive || recipe == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final alert = cooking.pendingAlerts.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PanelCard(
        key: const ValueKey<String>('home-cooking-now'),
        color: alert ? scheme.errorContainer : scheme.secondaryContainer,
        onTap: () => openCookingScreen(context),
        child: Row(
          children: <Widget>[
            Icon(alert ? Icons.alarm_on : Icons.restaurant, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    alert ? l10n.homeCookingAlert : l10n.homeCookingNow,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    recipe.name,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    l10n.shellResumeCookingSubtitle(
                      recipe.name,
                      cooking.stepIndex + 1,
                      cooking.stepCount,
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: () => openCookingScreen(context),
              child: Text(l10n.actionContinue),
            ),
          ],
        ),
      ),
    );
  }
}

class _FirstRunCard extends StatelessWidget {
  const _FirstRunCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: PanelCard(
        key: const ValueKey<String>('home-first-run'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const BrandLogo(size: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.homeFirstRunTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.homeFirstRunMessage),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: () => openRecipeEditor(context),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.homeFirstRunButton),
                ),
                OutlinedButton.icon(
                  onPressed: () => openImportHub(context),
                  icon: const Icon(Icons.file_download_outlined),
                  label: Text(l10n.homeImportRecipe),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NextMealCard extends StatelessWidget {
  const _NextMealCard({
    required this.plan,
    required this.recipes,
    required this.catalog,
  });

  final PlanController plan;
  final RecipeController recipes;
  final CatalogController catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.languageCode;
    final now = context.read<AppServices>().clock.now();
    final next = NextMealFinder.find(
      entries: plan.entries.where((e) => recipes.byId(e.recipeId) != null),
      now: now,
      slotOrder: catalog.slotOrder,
    );
    if (next == null) return const SizedBox.shrink();
    final recipe = recipes.byId(next.recipeId)!;
    final slot = catalog.slotById(next.slotId).names.resolve(lang);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PanelCard(
        key: const ValueKey<String>('home-next-meal'),
        onTap: () => openRecipeDetail(context, recipe),
        child: Row(
          children: <Widget>[
            RecipeImage(
              imageId: recipe.imageId,
              width: 72,
              height: 72,
              cacheWidth: 200,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.homeNextMeal,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    recipe.name,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    l10n.homeNextMealWhen(
                      _dayLabel(context, next.date, dateOnly(now)),
                      slot,
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: l10n.homeCook,
              onPressed: () => startCookingFlow(context, recipe),
              icon: const Icon(Icons.play_arrow),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.plan,
    required this.recipes,
    required this.catalog,
  });

  final PlanController plan;
  final RecipeController recipes;
  final CatalogController catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.languageCode;
    final today = plan.today;
    final entries = plan
        .entriesOnDay(today)
        .where((e) => recipes.byId(e.recipeId) != null);
    final hasAny = entries.isNotEmpty;
    return PanelCard(
      key: const ValueKey<String>('home-today'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!hasAny)
            Text(l10n.homeNothingPlannedToday)
          else
            for (final slot in catalog.slots) ...<Widget>[
              _SlotRow(
                slotName: slot.names.resolve(lang),
                entries: plan
                    .entriesFor(today, slot.id)
                    .where((e) => recipes.byId(e.recipeId) != null)
                    .toList(),
                recipes: recipes,
              ),
            ],
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () {
                plan.goToWeekOf(today);
                ShellNavigation.go(context, ShellTab.plan);
              },
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(l10n.homePlanMeal),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slotName,
    required this.entries,
    required this.recipes,
  });

  final String slotName;
  final List<PlannedMealEntry> entries;
  final RecipeController recipes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // Die Spalte wächst mit der Systemschrift, damit "Frühstück" und
    // "Abendbrot" nicht mitten im Wort umbrechen. Der Faktor kommt von einer
    // kleinen Schriftgröße, weil Android 14+ große Größen nichtlinear skaliert.
    final scaleFactor = MediaQuery.textScalerOf(context).scale(14) / 14;
    final labelWidth = (92 * scaleFactor).clamp(92.0, 160.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: labelWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                slotName,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.secondary,
                ),
              ),
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      l10n.homeSlotEmpty,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Column(
                    children: <Widget>[
                      for (final entry in entries)
                        _EntryTile(
                          entry: entry,
                          recipe: recipes.byId(entry.recipeId)!,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.recipe});

  final PlannedMealEntry entry;
  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: <Widget>[
          Expanded(
            child: InkWell(
              onTap: () => openRecipeDetail(context, recipe),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  _entryLine(context, entry, recipe),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '${l10n.homeCook}: ${recipe.name}',
            onPressed: () => startCookingFlow(context, recipe),
            icon: const Icon(Icons.play_circle_outline),
          ),
        ],
      ),
    );
  }
}

class _ShoppingCard extends StatelessWidget {
  const _ShoppingCard();

  /// So viele Abteilungen werden mit ihrer Anzahl genannt.
  static const int _departments = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shopping = context.watch<ShoppingController>();
    final catalog = context.read<CatalogController>();
    final lines = shopping.result.lines;
    final open = shopping.result.openCount;
    final counts = <String, int>{};
    for (final line in lines.where((l) => !l.checked)) {
      counts[line.categoryId] = (counts[line.categoryId] ?? 0) + 1;
    }
    final order = catalog.categoryOrder;
    final ids = counts.keys.toList()
      ..sort((a, b) => (order[a] ?? 999).compareTo(order[b] ?? 999));
    final summary = <String>[
      for (final id in ids.take(_departments))
        '${catalog.categoryName(id, context.languageCode)} ${counts[id]}',
      if (ids.length > _departments) '…',
    ].join(' · ');
    return PanelCard(
      key: const ValueKey<String>('home-shopping'),
      onTap: () => ShellNavigation.go(context, ShellTab.shopping),
      child: Row(
        children: <Widget>[
          const Icon(Icons.shopping_basket_outlined, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  lines.isEmpty
                      ? l10n.homeShoppingEmpty
                      : l10n.homeShoppingOpen(open),
                  style: theme.textTheme.titleMedium,
                ),
                if (summary.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(summary, style: context.metaStyle),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

/// Wechselt mit einem Tipp zwischen hellem und dunklem Design.
class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      key: const ValueKey<String>('home-theme'),
      tooltip: dark ? l10n.homeThemeToLight : l10n.homeThemeToDark,
      onPressed: () => context.read<SettingsController>().setThemeMode(
        dark ? ThemeMode.light : ThemeMode.dark,
      ),
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
    );
  }
}
