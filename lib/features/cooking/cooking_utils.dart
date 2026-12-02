import 'package:flutter/material.dart';

import '../../domain/cooking/step_timer.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/error_messages.dart';
import '../../shared/widgets/common_widgets.dart';

/// Name der Route des Kochmodus (verhindert doppeltes Öffnen).
const String cookingRouteName = 'cooking';

/// Führt eine Aktion des Kochmodus aus. Fehler (z. B. voller Speicher) werden
/// als verständliche Meldung angezeigt statt unbehandelt zu bleiben.
Future<void> runCookingAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } on Object catch (error) {
    if (context.mounted) showSnack(context, errorMessage(context, error));
  }
}

/// Zustand eines Timers als Text (immer zusätzlich zu Farbe und Symbol).
String timerStatusLabel(AppLocalizations l10n, StepTimer timer) =>
    switch (timer.status) {
      TimerStatus.idle => l10n.cookingTimerStatusIdle,
      TimerStatus.running => l10n.cookingTimerStatusRunning,
      TimerStatus.paused => l10n.cookingTimerStatusPaused,
      TimerStatus.finished => l10n.cookingTimerStatusFinished,
    };

IconData timerStatusIcon(StepTimer timer) => switch (timer.status) {
  TimerStatus.idle => Icons.timer_outlined,
  TimerStatus.running => Icons.timer,
  TimerStatus.paused => Icons.pause_circle_outline,
  TimerStatus.finished => Icons.alarm_on,
};

/// Kontrast nach WCAG 2.x (1 bis 21) zwischen zwei Farben.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
