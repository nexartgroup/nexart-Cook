import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/cooking/step_timer.dart';
import '../../shared/formatting.dart';
import '../../state/cooking_controller.dart';
import 'cooking_utils.dart';

/// Leiste mit allen aktiven Timern ANDERER Schritte (mehrere gleichzeitig).
/// Antippen springt zum Schritt; abgelaufene, unbestätigte Timer bleiben
/// sichtbar („Abgelaufen – bestätigen“), auch wenn der visuelle Alarm
/// ausgeschaltet ist.
class TimerBar extends StatelessWidget {
  const TimerBar({super.key, required this.cooking, this.wrap = false});

  final CookingController cooking;

  /// Chips umbrechen statt horizontal zu scrollen (Querformat, Seitenleiste).
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final timers = cooking.activeTimers
        .where((t) => t.stepIndex != cooking.stepIndex)
        .toList(growable: false);
    if (timers.isEmpty) return const SizedBox.shrink();
    final label = context.l10n.cookingTimerBarLabel;
    if (wrap) {
      return Semantics(
        container: true,
        label: label,
        child: Wrap(
          key: const ValueKey<String>('timer-bar'),
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final timer in timers)
              _TimerChip(cooking: cooking, timer: timer, wrap: true),
          ],
        ),
      );
    }
    return Semantics(
      container: true,
      label: label,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: SingleChildScrollView(
          key: const ValueKey<String>('timer-bar'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: <Widget>[
              for (final timer in timers) ...<Widget>[
                _TimerChip(cooking: cooking, timer: timer, wrap: false),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({
    required this.cooking,
    required this.timer,
    required this.wrap,
  });

  final CookingController cooking;
  final StepTimer timer;

  /// Die Breite ist begrenzt (Querformat): Texte dürfen umbrechen.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final expired = timer.needsAcknowledgement;
    final (Color background, Color foreground) = switch (timer.status) {
      TimerStatus.running => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      TimerStatus.paused => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      _ => (scheme.errorContainer, scheme.onErrorContainer),
    };
    final step = l10n.cookingTimerChipStep(timer.stepIndex + 1);

    Widget fit(Widget child) => wrap ? Flexible(child: child) : child;

    final label = expired
        ? Text(
            step,
            style: theme.textTheme.labelLarge?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          )
        : _ChipCountdown(
            cooking: cooking,
            stepIndex: timer.stepIndex,
            prefix: step,
            foreground: foreground,
            suffix: timer.isPaused ? timerStatusLabel(l10n, timer) : null,
          );

    final jump = Semantics(
      hint: l10n.cookingTimerChipJump(timer.stepIndex + 1),
      child: InkWell(
        key: ValueKey<String>('timer-chip-${timer.stepIndex}'),
        borderRadius: BorderRadius.circular(24),
        onTap: () => unawaited(
          runCookingAction(context, () => cooking.goToStep(timer.stepIndex)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(timerStatusIcon(timer), size: 20, color: foreground),
                const SizedBox(width: 8),
                fit(label),
              ],
            ),
          ),
        ),
      ),
    );

    Widget chip = Material(
      color: background,
      shape: expired
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: foreground.withValues(alpha: 0.4)),
            )
          : StadiumBorder(
              side: BorderSide(color: foreground.withValues(alpha: 0.4)),
            ),
      clipBehavior: Clip.antiAlias,
      child: expired
          ? IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  jump,
                  TextButton(
                    key: ValueKey<String>('timer-chip-ack-${timer.stepIndex}'),
                    style: TextButton.styleFrom(
                      foregroundColor: foreground,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      shape: const RoundedRectangleBorder(),
                      textStyle: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () => unawaited(
                      runCookingAction(
                        context,
                        () => cooking.acknowledgeTimer(timer.stepIndex),
                      ),
                    ),
                    child: Text(
                      l10n.cookingTimerExpiredConfirm,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            )
          : jump,
    );
    if (expired) {
      chip = Semantics(liveRegion: true, container: true, child: chip);
    }
    return chip;
  }
}

class _ChipCountdown extends StatelessWidget {
  const _ChipCountdown({
    required this.cooking,
    required this.stepIndex,
    required this.prefix,
    required this.foreground,
    this.suffix,
  });

  final CookingController cooking;
  final int stepIndex;
  final String prefix;
  final Color foreground;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: foreground,
      fontWeight: FontWeight.w700,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    return ValueListenableBuilder<int>(
      valueListenable: cooking.ticks,
      builder: (context, _, _) {
        final timer = cooking.timerFor(stepIndex);
        final time = timer == null
            ? ''
            : formatCountdown(timer.remainingAt(cooking.nowMs));
        final label = suffix == null
            ? '$prefix · $time'
            : '$prefix · $time · $suffix';
        return Semantics(
          label:
              '$prefix, ${l10n.cookingTimerRemaining(time)}${suffix == null ? '' : ', $suffix'}',
          excludeSemantics: true,
          child: Text(label, style: style),
        );
      },
    );
  }
}
