import 'package:flutter/material.dart';

import '../../shared/formatting.dart';

/// Antwort auf „Es läuft bereits ein Kochvorgang“.
enum RunningChoice { continueCurrent, restart }

/// Hinweis: Das Rezept hat keine Zubereitungsschritte.
Future<void> showNoStepsDialog(BuildContext context, String recipeName) {
  final l10n = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.list_alt_outlined),
      title: Text(l10n.cookingNoStepsTitle),
      content: Text(l10n.cookingNoStepsMessage(recipeName)),
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionOk),
        ),
      ],
    ),
  );
}

/// Es läuft bereits ein Kochvorgang eines anderen Rezepts: fortsetzen oder
/// verwerfen und neu starten. `null` = abgebrochen.
Future<RunningChoice?> showRunningDialog(
  BuildContext context, {
  required String currentName,
  required int step,
  required int total,
  required String newName,
}) {
  final l10n = context.l10n;
  return showDialog<RunningChoice>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return AlertDialog(
        icon: const Icon(Icons.soup_kitchen_outlined),
        title: Text(l10n.cookingRunningTitle),
        content: SingleChildScrollView(
          child: Text(
            l10n.cookingRunningMessage(currentName, step, total, newName),
          ),
        ),
        actionsOverflowDirection: VerticalDirection.down,
        actionsOverflowAlignment: OverflowBarAlignment.end,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.actionCancel),
          ),
          OutlinedButton(
            key: const ValueKey<String>('running-continue'),
            onPressed: () =>
                Navigator.pop(context, RunningChoice.continueCurrent),
            child: Text(l10n.cookingRunningContinue),
          ),
          FilledButton(
            key: const ValueKey<String>('running-restart'),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(context, RunningChoice.restart),
            child: Text(l10n.cookingRunningRestart),
          ),
        ],
      );
    },
  );
}
