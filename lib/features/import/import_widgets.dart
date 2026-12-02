import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/settings_controller.dart';
import 'import_flow.dart';

/// Einleitung eines Importwegs: Karte mit Symbol und kurzer Erklärung.
class ImportIntro extends StatelessWidget {
  const ImportIntro({super.key, required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: PanelCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              ExcludeSemantics(
                child: Icon(icon, color: theme.colorScheme.secondary),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lockerer Zeilenumbruch für mehrere Schaltflächen nebeneinander.
class ImportActionRow extends StatelessWidget {
  const ImportActionRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: children);
}

/// Fortschritt eines laufenden Imports, jederzeit abbrechbar (nicht modal).
class ImportProgressCard extends StatelessWidget {
  const ImportProgressCard({
    super.key,
    required this.message,
    required this.onCancel,
  });

  final String message;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    // Bei "Bewegungen reduzieren" kein drehender Kreis, sondern ein ruhiges Symbol.
    final reduceMotion = context
        .read<SettingsController>()
        .effectiveReduceMotion(context);
    return Semantics(
      liveRegion: true,
      child: PanelCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: reduceMotion
                        ? Icon(
                            Icons.hourglass_top,
                            color: theme.colorScheme.secondary,
                          )
                        : const CircularProgressIndicator(strokeWidth: 3),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(message, style: theme.textTheme.titleSmall),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.importProgressNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: onCancel,
                child: Text(l10n.actionCancel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zeigt je nach Zustand des [ImportRunner] Fortschritt, einen verständlichen
/// Fehler (nie technische Texte) oder den Hinweis "nichts erkannt".
class ImportStatus extends StatelessWidget {
  const ImportStatus({
    super.key,
    required this.runner,
    required this.progressMessage,
    this.errorActions,
    this.errorTip,
  });

  final ImportRunner runner;
  final String progressMessage;

  /// Weiterführende Schaltflächen zum Fehler (z. B. "Als Text einfügen").
  final List<Widget> Function(BuildContext context, Object error)? errorActions;

  /// Zusätzlicher Tipp unter der Fehlermeldung.
  final String? Function(Object error)? errorTip;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: runner,
      builder: (context, _) {
        final l10n = context.l10n;
        if (runner.busy) {
          return ImportProgressCard(
            message: progressMessage,
            onCancel: () {
              runner.cancel();
              showSnack(context, l10n.importCancelled);
            },
          );
        }
        final error = runner.error;
        if (error != null) {
          return ImportNotice(
            message: errorMessage(context, error),
            tip: errorTip?.call(error),
            actions: errorActions?.call(context, error) ?? const <Widget>[],
          );
        }
        if (runner.nothingRecognized) {
          return ImportNotice(
            message: l10n.importNothingFound,
            tone: NoticeTone.warning,
            icon: Icons.search_off,
            actions: <Widget>[
              OutlinedButton.icon(
                onPressed: () => openManualEditor(context),
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.importManualButton),
              ),
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

/// Fehler- oder Warnhinweis mit Icon, Text, optionalem Tipp und Aktionen.
/// Die Information steckt nie nur in der Farbe.
class ImportNotice extends StatelessWidget {
  const ImportNotice({
    super.key,
    required this.message,
    this.tip,
    this.tone = NoticeTone.error,
    this.icon = Icons.error_outline,
    this.actions = const <Widget>[],
  });

  final String message;
  final String? tip;
  final NoticeTone tone;
  final IconData icon;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          liveRegion: true,
          child: NoticeBox(message: message, tone: tone, icon: icon),
        ),
        if (tip != null) ...<Widget>[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              tip!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ),
        ],
        if (actions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          ImportActionRow(children: actions),
        ],
      ],
    );
  }
}

/// Ergebnis des Einwilligungsdialogs: bestätigt wurde immer, [remember] sagt,
/// ob die Zustimmung dauerhaft gelten soll ("Nicht mehr fragen").
class ConsentResult {
  const ConsentResult({required this.remember});

  final bool remember;
}

/// Fragt vor einer Abfrage im Internet um Erlaubnis. Liefert `null`, wenn der
/// Benutzer abbricht.
Future<ConsentResult?> showConsentDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String rememberLabel,
  required String confirmLabel,
  Key? rememberKey,
  Key? confirmKey,
}) {
  return showDialog<ConsentResult>(
    context: context,
    builder: (context) => _ConsentDialog(
      title: title,
      message: message,
      rememberLabel: rememberLabel,
      confirmLabel: confirmLabel,
      rememberKey: rememberKey,
      confirmKey: confirmKey,
    ),
  );
}

class _ConsentDialog extends StatefulWidget {
  const _ConsentDialog({
    required this.title,
    required this.message,
    required this.rememberLabel,
    required this.confirmLabel,
    this.rememberKey,
    this.confirmKey,
  });

  final String title;
  final String message;
  final String rememberLabel;
  final String confirmLabel;
  final Key? rememberKey;
  final Key? confirmKey;

  @override
  State<_ConsentDialog> createState() => _ConsentDialogState();
}

class _ConsentDialogState extends State<_ConsentDialog> {
  bool _remember = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(widget.message),
          const SizedBox(height: 8),
          CheckboxListTile(
            key: widget.rememberKey,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _remember,
            onChanged: (value) => setState(() => _remember = value ?? false),
            title: Text(widget.rememberLabel),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: widget.confirmKey,
          onPressed: () =>
              Navigator.pop(context, ConsentResult(remember: _remember)),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
