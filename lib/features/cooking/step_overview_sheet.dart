import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/cooking/step_timer.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/formatting.dart';
import '../../state/cooking_controller.dart';
import 'cooking_utils.dart';

/// Schrittübersicht: alle Schritte mit Status (erledigt / aktuell / offen) und
/// Timer-Zustand. Antippen springt zum Schritt.
Future<void> showStepOverviewSheet(
  BuildContext context,
  CookingController cooking,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _OverviewSheet(cooking: cooking),
  );
}

class _OverviewSheet extends StatelessWidget {
  const _OverviewSheet({required this.cooking});

  final CookingController cooking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scrollController) => ListenableBuilder(
        listenable: cooking,
        builder: (context, _) {
          final recipe = cooking.recipe;
          if (recipe == null) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.cookingOverviewTitle,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  key: const ValueKey<String>('overview-list'),
                  controller: scrollController,
                  itemCount: recipe.steps.length,
                  itemBuilder: (context, index) => _OverviewTile(
                    cooking: cooking,
                    index: index,
                    text: recipe.steps[index].text,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OverviewTile extends StatelessWidget {
  const _OverviewTile({
    required this.cooking,
    required this.index,
    required this.text,
  });

  final CookingController cooking;
  final int index;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = cooking.stepIndex;
    final isCurrent = index == current;
    final isDone = index < current;
    final (IconData icon, String status, Color color) = isCurrent
        ? (
            Icons.play_circle_filled,
            l10n.cookingOverviewCurrent,
            scheme.primary,
          )
        : isDone
        ? (Icons.check_circle, l10n.cookingOverviewDone, scheme.secondary)
        : (
            Icons.radio_button_unchecked,
            l10n.cookingOverviewUpcoming,
            scheme.onSurfaceVariant,
          );
    return Semantics(
      selected: isCurrent,
      child: ListTile(
        key: ValueKey<String>('overview-step-$index'),
        minTileHeight: 56,
        selected: isCurrent,
        selectedTileColor: scheme.primaryContainer.withValues(alpha: 0.35),
        leading: Icon(icon, color: color, semanticLabel: status),
        title: Text(
          '${index + 1}. $text',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: _TimerSubtitle(cooking: cooking, index: index),
        onTap: () {
          Navigator.pop(context);
          unawaited(runCookingAction(context, () => cooking.goToStep(index)));
        },
      ),
    );
  }
}

class _TimerSubtitle extends StatelessWidget {
  const _TimerSubtitle({required this.cooking, required this.index});

  final CookingController cooking;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (cooking.timerFor(index) == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: cooking.ticks,
      builder: (context, _, _) {
        final timer = cooking.timerFor(index);
        if (timer == null) return const SizedBox.shrink();
        final text = _timerText(l10n, timer, cooking.nowMs);
        return Row(
          children: <Widget>[
            Icon(timerStatusIcon(timer), size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static String _timerText(AppLocalizations l10n, StepTimer timer, int nowMs) {
    final time = formatCountdown(timer.remainingAt(nowMs));
    return switch (timer.status) {
      TimerStatus.idle => l10n.cookingOverviewTimerIdle(time),
      TimerStatus.running => l10n.cookingOverviewTimerRunning(time),
      TimerStatus.paused => l10n.cookingOverviewTimerPaused(time),
      TimerStatus.finished => l10n.cookingOverviewTimerFinished,
    };
  }
}
