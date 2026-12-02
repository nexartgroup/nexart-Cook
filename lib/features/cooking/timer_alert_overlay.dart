import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/cooking/step_timer.dart';
import '../../domain/models/recipe.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../state/cooking_controller.dart';
import 'cooking_utils.dart';

/// Visueller Timer-Alarm in Korall und Petrol (Vollbild).
///
/// Mit Bewegung: weicher, langsamer Farbwechsel (unter 1 Hz, kein Blitzen).
/// Mit „Bewegung reduzieren“: statisch zweifarbig, ohne Animation. In beiden
/// Fällen tragen Symbol, Text und Semantik die Information – Farbe allein nie.
class TimerAlertOverlay extends StatefulWidget {
  const TimerAlertOverlay({
    super.key,
    required this.cooking,
    required this.recipe,
    required this.alerts,
    required this.reduceMotion,
  });

  final CookingController cooking;
  final Recipe recipe;

  /// Unbestätigte, abgelaufene Timer (mindestens einer).
  final List<StepTimer> alerts;
  final bool reduceMotion;

  @override
  State<TimerAlertOverlay> createState() => _TimerAlertOverlayState();
}

class _TimerAlertOverlayState extends State<TimerAlertOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(TimerAlertOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reduceMotion != widget.reduceMotion) _syncAnimation();
  }

  void _syncAnimation() {
    if (widget.reduceMotion) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      unawaited(_pulse.repeat(reverse: true));
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) =>
      runCookingAction(context, action);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ink = theme.colorScheme.surfaceContainerLowest;
    final first = widget.alerts.first;
    final index = first.stepIndex;
    final stepText = index < widget.recipe.steps.length
        ? widget.recipe.steps[index].text
        : '';
    final more = widget.alerts.length - 1;

    final info = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ExcludeSemantics(child: Icon(Icons.alarm_on, size: 76, color: ink)),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            label: l10n.cookingAlertSemantics(index + 1, stepText),
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l10n.cookingAlertTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.cookingStepOf(index + 1, widget.recipe.steps.length),
                  key: const ValueKey<String>('alert-step'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (stepText.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    stepText,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(color: ink),
                  ),
                ],
                if (more > 0) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    l10n.cookingAlertMore(more),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    final buttons = Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FilledButton.icon(
            key: const ValueKey<String>('alert-ack'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(160, 64),
              backgroundColor: ink,
              foregroundColor: theme.colorScheme.onSurface,
              textStyle: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () =>
                unawaited(_run(() => widget.cooking.acknowledgeTimer(index))),
            icon: const Icon(Icons.check_circle_outline, size: 28),
            label: Text(l10n.actionConfirm),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _OverlayOutlinedButton(
                  key: const ValueKey<String>('alert-plus'),
                  ink: ink,
                  icon: Icons.add,
                  label: l10n.cookingTimerPlusMinute,
                  semanticLabel: l10n.cookingTimerPlusMinuteSemantics,
                  onPressed: () => unawaited(
                    _run(
                      () => widget.cooking.extendTimer(
                        index,
                        const Duration(minutes: 1),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OverlayOutlinedButton(
                  key: const ValueKey<String>('alert-restart'),
                  ink: ink,
                  icon: Icons.replay,
                  label: l10n.cookingTimerRestart,
                  onPressed: () =>
                      unawaited(_run(() => widget.cooking.startTimer(index))),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final content = SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >= 560 &&
              constraints.maxWidth > constraints.maxHeight;
          if (wide) {
            return Row(
              children: <Widget>[
                Expanded(
                  child: Center(child: SingleChildScrollView(child: info)),
                ),
                SizedBox(
                  width: 320,
                  child: Center(child: SingleChildScrollView(child: buttons)),
                ),
              ],
            );
          }
          return Column(
            children: <Widget>[
              Expanded(
                child: Center(child: SingleChildScrollView(child: info)),
              ),
              buttons,
            ],
          );
        },
      ),
    );

    final Widget background;
    if (widget.reduceMotion) {
      background = DecoratedBox(
        key: const ValueKey<String>('alert-static'),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: <double>[0, 0.5, 0.5, 1],
            colors: <Color>[
              AppColors.alertCoral,
              AppColors.alertCoral,
              AppColors.alertTeal,
              AppColors.alertTeal,
            ],
          ),
        ),
        child: content,
      );
    } else {
      background = AnimatedBuilder(
        key: const ValueKey<String>('alert-animated'),
        animation: _pulse,
        child: content,
        builder: (context, child) => ColoredBox(
          color: Color.lerp(
            AppColors.alertCoral,
            AppColors.alertTeal,
            _blend(_pulse.value),
          )!,
          child: child,
        ),
      );
    }

    return Stack(
      key: const ValueKey<String>('alert-overlay'),
      children: <Widget>[
        const Positioned.fill(child: ModalBarrier(dismissible: false)),
        Positioned.fill(
          child: Material(type: MaterialType.transparency, child: background),
        ),
      ],
    );
  }
}

/// Kurzer, weicher Übergang zwischen zwei gesättigten Phasen: Korall und
/// Petrol bleiben je etwa die Hälfte der Zeit stehen, statt zu einem
/// matten Grau zu verlaufen.
double _blend(double t) =>
    Curves.easeInOut.transform(((t - 0.35) / 0.3).clamp(0.0, 1.0));

class _OverlayOutlinedButton extends StatelessWidget {
  const _OverlayOutlinedButton({
    super.key,
    required this.ink,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
  });

  final Color ink;
  final IconData icon;
  final String label;
  final String? semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        foregroundColor: ink,
        side: BorderSide(color: ink, width: 2),
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Semantics(
        label: semanticLabel,
        excludeSemantics: semanticLabel != null,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, maxLines: 1),
        ),
      ),
    );
  }
}
