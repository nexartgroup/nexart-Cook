import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../domain/models/recipe.dart';
import '../../domain/recipes/recipe_scaler.dart';
import '../../domain/recipes/recipe_validation.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/recipe_controller.dart';
import '../../state/shopping_controller.dart';
import '../cooking/cooking_screen.dart';
import '../plan/add_to_plan_sheet.dart';
import 'recipe_detail_widgets.dart';
import 'recipe_editor_screen.dart';
import 'recipe_export.dart';

/// Detailansicht eines Rezepts.
class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});

  final String recipeId;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

enum _MenuAction { markCooked, duplicate, share, delete }

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  /// Lokal gewählte Menge (`null` = Originalmenge des Rezepts).
  double? _target;
  double? _baseYield;
  bool _busy = false;

  void _syncBase(Recipe recipe) {
    if (_baseYield != recipe.yieldAmount) {
      // Wurde die Rezeptmenge im Editor geändert, gilt wieder die Originalmenge.
      _baseYield = recipe.yieldAmount;
      _target = null;
    }
  }

  Future<void> _edit(Recipe recipe) async {
    await Navigator.of(context).push(
      MaterialPageRoute<Recipe>(
        builder: (_) => RecipeEditorScreen(recipe: recipe),
      ),
    );
  }

  /// Vermerkt das Rezept als gekocht (ohne Kochmodus) und zieht die Zutaten
  /// der gewählten Menge vom Vorrat ab.
  Future<void> _markCooked(Recipe recipe, Recipe scaled) async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    try {
      await context.read<RecipeController>().markCooked(recipe.id);
      final usage = await shopping.consumeRecipe(scaled);
      if (!mounted) return;
      final cooked = l10n.recipesMarkedCooked(recipe.name);
      showSnack(
        context,
        usage.isEmpty
            ? cooked
            : '$cooked ${l10n.cookingPantryUsed(usage.count)}',
        action: usage.isEmpty
            ? null
            : SnackBarAction(
                label: l10n.cookingPantryUndo,
                onPressed: () async {
                  try {
                    await shopping.undoUsage(usage);
                  } on Object {
                    // Rückgängig ist optional; der Vorrat zeigt den echten Stand.
                  }
                },
              ),
      );
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _toggleFavorite(Recipe recipe) async {
    try {
      await context.read<RecipeController>().toggleFavorite(recipe.id);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _duplicate(Recipe recipe) async {
    final l10n = context.l10n;
    final controller = context.read<RecipeController>();
    final navigator = Navigator.of(context);
    try {
      final copy = await controller.duplicate(
        recipe.id,
        copyName: l10n.recipesDuplicateName(recipe.name),
      );
      if (!mounted) return;
      showSnack(context, l10n.recipesDuplicated);
      await navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => RecipeDetailScreen(recipeId: copy.id),
        ),
      );
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _delete(Recipe recipe) async {
    final l10n = context.l10n;
    final controller = context.read<RecipeController>();
    final confirmed = await confirmDialog(
      context,
      title: l10n.recipesDeleteTitle,
      message: l10n.recipesDeleteMessage(recipe.name),
      confirmLabel: l10n.actionDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await controller.delete(recipe.id);
      if (!mounted) return;
      showSnack(context, l10n.recipesDeleted);
      Navigator.of(context).pop();
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, errorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = context.watch<RecipeController>();
    final recipe = controller.byId(widget.recipeId);
    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.recipesDetailTitle)),
        body: _busy
            ? const SizedBox.shrink()
            : EmptyState(
                icon: Icons.menu_book_outlined,
                title: l10n.recipesNotFound,
              ),
      );
    }
    _syncBase(recipe);
    final target = _target ?? recipe.yieldAmount;
    final scaled = RecipeScaler.scale(recipe, target);
    final validation = controller.validate(recipe);
    final incomplete = validation.hasErrors || validation.warnings.isNotEmpty;
    final lastCooked = recipe.lastCookedAt;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recipesDetailTitle),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('detail-favorite'),
            tooltip: recipe.favorite
                ? l10n.recipesFavoriteRemove
                : l10n.recipesFavoriteAdd,
            onPressed: () => _toggleFavorite(recipe),
            icon: Icon(
              recipe.favorite ? Icons.star : Icons.star_border,
              color: recipe.favorite
                  ? Theme.of(context).colorScheme.tertiary
                  : null,
            ),
          ),
          IconButton(
            key: const ValueKey<String>('detail-edit'),
            tooltip: l10n.actionEdit,
            onPressed: () => _edit(recipe),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<_MenuAction>(
            key: const ValueKey<String>('detail-menu'),
            tooltip: l10n.recipesMoreActions,
            onSelected: (action) {
              switch (action) {
                case _MenuAction.markCooked:
                  _markCooked(recipe, scaled);
                case _MenuAction.duplicate:
                  _duplicate(recipe);
                case _MenuAction.share:
                  exportRecipesFlow(context, <String>[recipe.id]);
                case _MenuAction.delete:
                  _delete(recipe);
              }
            },
            itemBuilder: (context) => <PopupMenuEntry<_MenuAction>>[
              PopupMenuItem<_MenuAction>(
                key: const ValueKey<String>('detail-mark-cooked'),
                value: _MenuAction.markCooked,
                child: _MenuRow(
                  icon: Icons.task_alt_outlined,
                  text: l10n.recipesMarkCooked,
                ),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.duplicate,
                child: _MenuRow(
                  icon: Icons.copy_outlined,
                  text: l10n.recipesDuplicate,
                ),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.share,
                child: _MenuRow(icon: Icons.ios_share, text: l10n.recipesShare),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.delete,
                child: _MenuRow(
                  icon: Icons.delete_outline,
                  text: l10n.actionDelete,
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          RecipeHeaderCard(recipe: recipe),
          const SizedBox(height: 16),
          ServingsCard(
            original: recipe.yieldQuantity,
            target: target,
            mode: recipe.scalingMode,
            onChanged: (value) => setState(() => _target = value),
          ),
          if (incomplete) ...<Widget>[
            const SizedBox(height: 16),
            _ConsumptionNotice(
              validation: validation,
              onReview: () => _edit(recipe),
            ),
          ],
          SectionTitle(
            l10n.recipesIngredients,
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
          ),
          IngredientsCard(recipe: scaled),
          SectionTitle(
            l10n.recipesSteps,
            padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
          ),
          StepsCard(recipe: scaled),
          if ((recipe.notes ?? '').trim().isNotEmpty) ...<Widget>[
            SectionTitle(
              l10n.recipesNotes,
              padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
            ),
            PanelCard(
              padding: const EdgeInsets.all(16),
              tone: PanelTone.accent,
              child: Text(
                recipe.notes!.trim(),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
          if ((recipe.source ?? '').trim().isNotEmpty) ...<Widget>[
            SectionTitle(
              l10n.recipesSource,
              padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
            ),
            PanelCard(
              padding: const EdgeInsets.all(16),
              child: SelectableText(
                recipe.source!.trim(),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
          if (lastCooked != null) ...<Widget>[
            const SizedBox(height: 20),
            Text(
              l10n.recipesLastCooked(
                DateFormat.yMMMd(context.languageCode).format(lastCooked),
              ),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: _ActionBar(
        canCook: recipe.steps.isNotEmpty,
        onCook: () => startCookingFlow(context, scaled),
        onPlan: () => showAddToPlanSheet(context, recipe: recipe),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Icon(icon, size: 20),
      const SizedBox(width: 12),
      Flexible(child: Text(text)),
    ],
  );
}

/// Hinweis, wenn Zutaten nicht vollständig in Schritten verbraucht werden.
class _ConsumptionNotice extends StatelessWidget {
  const _ConsumptionNotice({required this.validation, required this.onReview});

  final RecipeValidationResult validation;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = <String>[
      for (final c in validation.consumption)
        if (c.status != ConsumptionStatus.exact &&
            c.ingredient.name.trim().isNotEmpty)
          c.ingredient.name.trim(),
    ];
    final shown = names.take(4).join(', ');
    final suffix = names.length > 4 ? ' …' : '';
    final message = names.isEmpty
        ? l10n.recipesConsumptionIncomplete
        : '${l10n.recipesConsumptionIncomplete} ${l10n.recipesConsumptionAffected('$shown$suffix')}';
    return NoticeBox(
      key: const ValueKey<String>('consumption-notice'),
      tone: NoticeTone.warning,
      icon: Icons.warning_amber_rounded,
      message: message,
      action: TextButton(
        onPressed: onReview,
        child: Text(l10n.recipesConsumptionFix),
      ),
    );
  }
}

/// Untere Leiste: Kochen (nur mit Schritten) und Zum Wochenplan.
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.canCook,
    required this.onCook,
    required this.onPlan,
  });

  final bool canCook;
  final VoidCallback onCook;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: context.nex.raised,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: <Widget>[
              if (canCook) ...<Widget>[
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey<String>('detail-cook'),
                    onPressed: onCook,
                    icon: const Icon(Icons.restaurant),
                    label: Text(l10n.recipesCook, textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('detail-plan'),
                  onPressed: onPlan,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    l10n.recipesAddToPlan,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
