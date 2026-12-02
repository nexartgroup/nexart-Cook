import 'package:flutter/material.dart';

import '../../domain/models/recipe.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../state/cooking_controller.dart';
import 'timer_panel.dart';

const EdgeInsets _widePadding = EdgeInsets.fromLTRB(12, 12, 12, 12);

/// Eine Seite des Kochmodus: Schritttext (Quick-Tap-Fläche), Timer-Bereich und
/// die für diesen Schritt verwendeten, skalierten Zutaten. Im Querformat liegen
/// Text und Timer/Zutaten nebeneinander; jeder Bereich scrollt für sich.
class StepPage extends StatelessWidget {
  const StepPage({
    super.key,
    required this.cooking,
    required this.stepIndex,
    required this.onQuickTap,
    required this.nudge,
    this.wide = false,
    this.timerInline = true,
    this.timerBar,
  });

  final CookingController cooking;
  final int stepIndex;
  final VoidCallback onQuickTap;

  /// Querformat: Text links, Timer/Zutaten rechts (jeder Bereich scrollt).
  final bool wide;

  /// Der Timer-Bereich liegt in der Seite (sonst steht er fest unter dem
  /// scrollenden Inhalt und wird vom Bildschirm selbst angezeigt).
  final bool timerInline;

  /// Timer-Leiste, die im Querformat in der rechten Spalte erscheint.
  final Widget? timerBar;

  /// Der Benutzer hat auf dem letzten Schritt getippt (dezenter Hinweis).
  final bool nudge;

  @override
  Widget build(BuildContext context) {
    final recipe = cooking.scaledRecipe ?? cooking.recipe;
    if (recipe == null || stepIndex < 0 || stepIndex >= recipe.steps.length) {
      return const SizedBox.shrink();
    }
    final step = recipe.steps[stepIndex];
    final isLast = stepIndex >= recipe.steps.length - 1;
    final uses = <(Ingredient, StepIngredientUse)>[
      for (final use in step.uses)
        if (recipe.ingredientById(use.ingredientId) case final ingredient?)
          (ingredient, use),
    ];
    final hasTimer = timerInline && cooking.timerFor(stepIndex) != null;

    final textCard = StepTextCard(
      text: step.text,
      isLast: isLast,
      nudge: nudge,
      onTap: onQuickTap,
    );
    final timer = TimerPanel(cooking: cooking, stepIndex: stepIndex);
    final ingredients = StepIngredients(uses: uses);

    if (wide) {
      final side = <Widget>[
        ?timerBar,
        if (hasTimer) timer,
        if (uses.isNotEmpty) ingredients,
      ];
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: ScrollPane(padding: _widePadding, child: textCard),
          ),
          if (side.isNotEmpty)
            Expanded(
              child: ScrollPane(
                padding: _widePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var i = 0; i < side.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 12),
                      side[i],
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    }
    return ScrollPane(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          textCard,
          if (hasTimer) ...<Widget>[const SizedBox(height: 12), timer],
          if (uses.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            ingredients,
          ],
        ],
      ),
    );
  }
}

/// Scrollbarer Bereich mit eigener Scrollposition und sichtbarer Leiste, damit
/// lange Texte erkennbar weiterlaufen (die Seiten teilen sich keinen
/// Primary-Scroll-Controller).
class ScrollPane extends StatefulWidget {
  const ScrollPane({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  State<ScrollPane> createState() => _ScrollPaneState();
}

class _ScrollPaneState extends State<ScrollPane> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _controller,
        padding: widget.padding,
        child: widget.child,
      ),
    );
  }
}

/// Schrittanweisung in großer Schrift. Ein Tap auf diese Fläche (und nur auf
/// sie) löst den Quick Tap aus. Buttons, Timer und Zutatenliste liegen
/// außerhalb und konsumieren ihre Taps selbst.
class StepTextCard extends StatelessWidget {
  const StepTextCard({
    super.key,
    required this.text,
    required this.isLast,
    required this.nudge,
    required this.onTap,
  });

  final String text;
  final bool isLast;
  final bool nudge;
  final VoidCallback onTap;

  static double fontSizeFor(String text) {
    final length = text.length;
    if (length <= 60) return 34;
    if (length <= 120) return 30;
    if (length <= 220) return 26;
    return 22;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final nex = context.nex;
    final highlighted = isLast && nudge;
    final hint = isLast ? l10n.cookingLastStepHint : l10n.cookingQuickTapHint;
    final hintColor = highlighted ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      onTapHint: isLast ? null : l10n.cookingNextStepSemantics,
      child: Material(
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: highlighted ? scheme.primary : nex.line,
            width: highlighted ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey<String>('cooking-step-text'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  text,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: fontSizeFor(text),
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: Icon(
                        isLast ? Icons.flag_outlined : Icons.touch_app_outlined,
                        size: 18,
                        color: hintColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hint,
                        key: const ValueKey<String>('cooking-step-hint'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: hintColor,
                          fontWeight: highlighted
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Zutaten, die dieser Schritt verbraucht, mit auf die gewählte Menge
/// skalierten Mengen.
class StepIngredients extends StatelessWidget {
  const StepIngredients({super.key, required this.uses});

  final List<(Ingredient, StepIngredientUse)> uses;

  @override
  Widget build(BuildContext context) {
    if (uses.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      key: const ValueKey<String>('step-ingredients'),
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: context.nex.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                l10n.cookingIngredientsTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 6),
            for (final (ingredient, use) in uses)
              _IngredientRow(
                quantity: context.quantityText(use.quantity),
                name: ingredient.name,
              ),
          ],
        ),
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({required this.quantity, required this.name});

  final String quantity;
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$quantity $name',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 72, maxWidth: 140),
              child: Text(
                quantity,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(name, style: theme.textTheme.titleMedium)),
          ],
        ),
      ),
    );
  }
}
