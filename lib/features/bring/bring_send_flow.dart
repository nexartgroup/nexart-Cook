import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/bring_api.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/bring_controller.dart';
import 'bring_dialogs.dart';

/// Schickt [entries] mit einem Tipp in die gewählte Bring!-Liste: verbindet nur
/// beim allerersten Mal (und wenn Bring! die Anmeldung beendet hat), lässt dann
/// die Liste wählen und sendet. Das Ergebnis erscheint als Meldung mit dem
/// Listennamen und der Möglichkeit, die Liste zu ändern. Schlägt das Senden
/// fehl, bietet [onShareInstead] den Ausweg über das normale Teilen-Menü.
Future<void> sendEntriesToBring(
  BuildContext context,
  List<BringEntry> entries, {
  required Future<void> Function() onShareInstead,
}) async {
  final bring = context.read<BringController>();
  final l10n = context.l10n;
  String? notice;

  // Höchstens zwei Durchläufe: nach abgelaufener Anmeldung einmal neu anmelden.
  for (var attempt = 0; attempt < 2; attempt++) {
    if (!context.mounted) return;
    if (!bring.isConnected) {
      if (!await showBringConnectDialog(context, notice: notice)) return;
      if (!context.mounted) return;
    }
    if (!bring.hasList) {
      final list = await showBringListPicker(context, autoSelectSingle: true);
      if (list == null || !context.mounted) return;
    }
    final outcome = await _sendWithProgress(context, bring, entries);
    if (!context.mounted) return;
    if (outcome.error == null) {
      showSnack(
        context,
        l10n.bringSent(outcome.added, bring.listName ?? ''),
        action: SnackBarAction(
          label: l10n.bringChangeListShort,
          onPressed: () {
            if (context.mounted) showBringListPicker(context);
          },
        ),
      );
      return;
    }
    final error = outcome.error!;
    if (error is BringException &&
        error.error == BringError.authExpired &&
        attempt == 0) {
      notice = l10n.bringErrorAuthExpired;
      continue;
    }
    await _showFailure(context, error, onShareInstead);
    return;
  }
}

/// Zeigt während der Anfrage einen Fortschrittsdialog und liefert Ergebnis
/// oder Fehler.
Future<({int added, Object? error})> _sendWithProgress(
  BuildContext context,
  BringController bring,
  List<BringEntry> entries,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final l10n = context.l10n;
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: <Widget>[
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(l10n.bringSending(bring.listName ?? ''))),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    final result = await bring.send(entries);
    return (added: result.added, error: null);
  } on Object catch (e) {
    return (added: 0, error: e);
  } finally {
    navigator.pop();
  }
}

Future<void> _showFailure(
  BuildContext context,
  Object error,
  Future<void> Function() onShareInstead,
) async {
  final l10n = context.l10n;
  final share = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.error_outline),
      title: Text(l10n.bringSendFailedTitle),
      content: Text(errorMessage(context, error)),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.actionClose),
        ),
        FilledButton(
          key: const ValueKey<String>('bring-share-instead'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.bringShareInstead),
        ),
      ],
    ),
  );
  if (share == true && context.mounted) await onShareInstead();
}
