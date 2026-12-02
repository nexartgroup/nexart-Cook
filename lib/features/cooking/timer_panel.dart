import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/cooking/step_timer.dart';
import '../../shared/formatting.dart';
import '../../state/cooking_controller.dart';
import 'cooking_utils.dart';

/// Timer-Bereich eines Schritts: großer Countdown und Steuerung (Start,
/// Pause, Fortsetzen, Zurücksetzen, +1 Min., Bestätigen). Der Zustand liegt im
/// [CookingController]; nur der Countdown wird im Sekundentakt neu gezeichnet.
class TimerPanel extends StatelessWidget {
  const TimerPanel({super.key, required this.cooking, required this.stepIndex});

  final CookingController cooking;
  final int stepIndex;

  @override
  Widget build(BuildContext context) {
    final timer = cooking.timerFor(stepIndex);
    if (timer == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (Color background, Color foreground) = switch (timer.status) {
      TimerStatus.running => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      TimerStatus.paused => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      TimerStatus.finished when timer.needsAcknowledgement => (
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      _ => (scheme.surfaceContainerHigh, scheme.onSurface),
    };
    final status = timerStatusLabel(l10n, timer);
    final header = Row(
      children: <Widget>[
        Icon(timerStatusIcon(timer), color: foreground),
        const SizedBox(width: 10),
        Text(
          l10n.cookingTimerTitle,
          style: theme.textTheme.titleMedium?.copyWith(color: foreground),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            status,
            key: const ValueKey<String>('timer-status'),
            textAlign: TextAlign.end,
            style: theme.textTheme.titleMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
    return Material(
      key: const ValueKey<String>('timer-panel'),
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: foreground.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (timer.needsAcknowledgement)
              Semantics(
                liveRegion: true,
                label: l10n.cookingTimerExpiredConfirm,
                excludeSemantics: true,
                child: header,
              )
            else
              Semantics(container: true, child: header),
            const SizedBox(height: 8),
            _Countdown(
              cooking: cooking,
              stepIndex: stepIndex,
              foreground: foreground,
            ),
            const SizedBox(height: 14),
            _TimerButtons(
              cooking: cooking,
              timer: timer,
              stepIndex: stepIndex,
              foreground: foreground,
            ),
          ],
        ),
      ),
    );
  }
}

/// Countdown + Fortschrittsbalken; baut als Einziges im Sekundentakt neu.
class _Countdown extends StatelessWidget {
  const _Countdown({
    required this.cooking,
    required this.stepIndex,
    required this.foreground,
  });

  final CookingController cooking;
  final int stepIndex;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: cooking.ticks,
      builder: (context, _, _) {
        final timer = cooking.timerFor(stepIndex);
        if (timer == null) return const SizedBox.shrink();
        final now = cooking.nowMs;
        final text = formatCountdown(timer.remainingAt(now));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              label: l10n.cookingTimerRemaining(text),
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  key: const ValueKey<String>('timer-countdown'),
                  style: theme.textTheme.displayLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w800,
                    fontSize: 56,
                    height: 1.05,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 6,
                value: timer.progressAt(now),
                color: foreground,
                backgroundColor: foreground.withValues(alpha: 0.25),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TimerButtons extends StatelessWidget {
  const _TimerButtons({
    required this.cooking,
    required this.timer,
    required this.stepIndex,
    required this.foreground,
  });

  final CookingController cooking;
  final StepTimer timer;
  final int stepIndex;
  final Color foreground;

  Future<void> _run(BuildContext context, Future<void> Function() action) =>
      runCookingAction(context, action);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const bigSize = Size(88, 56);
    const smallSize = Size(64, 56);

    Widget label(String text) =>
        FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));

    Widget primary(
      String key,
      IconData icon,
      String text,
      Future<void> Function() action,
    ) => FilledButton.icon(
      key: ValueKey<String>(key),
      style: FilledButton.styleFrom(minimumSize: bigSize),
      onPressed: () => unawaited(_run(context, action)),
      icon: Icon(icon),
      label: label(text),
    );

    Widget secondary(
      String key,
      IconData? icon,
      String text,
      Future<void> Function() action, {
      String? semanticLabel,
    }) {
      final style = OutlinedButton.styleFrom(
        minimumSize: smallSize,
        foregroundColor: foreground,
        side: BorderSide(color: foreground.withValues(alpha: 0.7), width: 1.5),
      );
      final content = Semantics(
        label: semanticLabel,
        excludeSemantics: semanticLabel != null,
        child: label(text),
      );
      void onPressed() => unawaited(_run(context, action));
      return icon == null
          ? OutlinedButton(
              key: ValueKey<String>(key),
              style: style,
              onPressed: onPressed,
              child: content,
            )
          : OutlinedButton.icon(
              key: ValueKey<String>(key),
              style: style,
              onPressed: onPressed,
              icon: Icon(icon),
              label: content,
            );
    }

    final plus = secondary(
      'timer-plus',
      null,
      l10n.cookingTimerPlusMinute,
      () => cooking.extendTimer(stepIndex, const Duration(minutes: 1)),
      semanticLabel: l10n.cookingTimerPlusMinuteSemantics,
    );
    // Zurücksetzen als Symbol-Button mit Beschriftung (Tooltip/Screenreader),
    // damit Pause, +1 Min. und Zurücksetzen in eine Zeile passen.
    final reset = IconButton.outlined(
      key: const ValueKey<String>('timer-reset'),
      tooltip: l10n.actionReset,
      style: IconButton.styleFrom(
        minimumSize: const Size(56, 56),
        fixedSize: const Size(56, 56),
        foregroundColor: foreground,
        side: BorderSide(color: foreground.withValues(alpha: 0.7), width: 1.5),
      ),
      onPressed: () =>
          unawaited(_run(context, () => cooking.resetTimer(stepIndex))),
      icon: const Icon(Icons.restart_alt),
    );
    final restart = secondary(
      'timer-restart',
      Icons.replay,
      l10n.cookingTimerRestart,
      () => cooking.startTimer(stepIndex),
    );

    Widget row(List<(int, Widget)> items) => Row(
      children: <Widget>[
        for (var i = 0; i < items.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 10),
          if (items[i].$1 > 0)
            Expanded(flex: items[i].$1, child: items[i].$2)
          else
            items[i].$2,
        ],
      ],
    );

    // Haupt-Button plus Zusatzaktionen (Flex 0 = feste Größe).
    final (
      Widget main,
      List<(int, Widget)> extras,
      bool stackAlways,
    ) = switch (timer.status) {
      TimerStatus.idle => (
        primary(
          'timer-start',
          Icons.play_arrow,
          l10n.cookingTimerStart,
          () => cooking.startTimer(stepIndex),
        ),
        <(int, Widget)>[],
        false,
      ),
      TimerStatus.running => (
        primary(
          'timer-pause',
          Icons.pause,
          l10n.cookingTimerPause,
          () => cooking.pauseTimer(stepIndex),
        ),
        <(int, Widget)>[(4, plus), (0, reset)],
        false,
      ),
      TimerStatus.paused => (
        primary(
          'timer-resume',
          Icons.play_arrow,
          l10n.cookingTimerResume,
          () => cooking.resumeTimer(stepIndex),
        ),
        <(int, Widget)>[(4, plus), (0, reset)],
        false,
      ),
      TimerStatus.finished when timer.needsAcknowledgement => (
        primary(
          'timer-ack',
          Icons.check_circle_outline,
          l10n.cookingTimerExpiredConfirm,
          () => cooking.acknowledgeTimer(stepIndex),
        ),
        <(int, Widget)>[(1, restart), (1, plus)],
        true,
      ),
      TimerStatus.finished => (
        primary(
          'timer-restart',
          Icons.replay,
          l10n.cookingTimerRestart,
          () => cooking.startTimer(stepIndex),
        ),
        <(int, Widget)>[(4, plus)],
        false,
      ),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = stackAlways || constraints.maxWidth < 250;
        if (extras.isEmpty) return main;
        if (stacked) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[main, const SizedBox(height: 10), row(extras)],
          );
        }
        return row(<(int, Widget)>[(5, main), ...extras]);
      },
    );
  }
}
