import 'package:flutter/material.dart';

import '../../data/services/backup_service.dart';
import '../../domain/backup/backup_data.dart';
import '../../domain/backup/backup_exception.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/panel_card.dart';

/// Abschnittskarte der Backup-Seite (Überschrift, Inhalt).
class BackupSectionCard extends StatelessWidget {
  const BackupSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PanelCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(
                    icon,
                    size: 24,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// Ergebnisbox mit Symbol, fettem Titel und Text. Wird Screenreadern als
/// Statusmeldung angesagt.
class BackupResultPanel extends StatelessWidget {
  const BackupResultPanel({
    super.key,
    required this.tone,
    this.title,
    this.messages = const <String>[],
    this.children = const <Widget>[],
  });

  final BackupPanelTone tone;
  final String? title;
  final List<String> messages;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color background, Color foreground, IconData icon) = switch (tone) {
      BackupPanelTone.success => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        Icons.check_circle_outline,
      ),
      BackupPanelTone.warning => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
        Icons.warning_amber_rounded,
      ),
      BackupPanelTone.error => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.error_outline,
      ),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(child: Icon(icon, color: foreground)),
            const SizedBox(width: 12),
            Expanded(
              child: DefaultTextStyle.merge(
                style: TextStyle(color: foreground, height: 1.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (title != null)
                      Text(
                        title!,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    for (var i = 0; i < messages.length; i++) ...<Widget>[
                      if (i > 0 || title != null) const SizedBox(height: 6),
                      Text(messages[i]),
                    ],
                    ...children,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum BackupPanelTone { success, warning, error }

/// Zählzeilen "2 Rezepte", "1 Person" … aus einer Zusammenfassung.
class BackupCounts extends StatelessWidget {
  const BackupCounts(this.summary, {super.key});

  final Map<String, int> summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = <(IconData, String)>[
      (
        Icons.menu_book_outlined,
        l10n.backupCountRecipes(summary['recipes'] ?? 0),
      ),
      (Icons.people_outline, l10n.backupCountPersons(summary['persons'] ?? 0)),
      (
        Icons.calendar_month_outlined,
        l10n.backupCountPlanEntries(summary['mealPlanEntries'] ?? 0),
      ),
      (Icons.image_outlined, l10n.backupCountImages(summary['images'] ?? 0)),
      if ((summary['manualShoppingItems'] ?? 0) > 0)
        (
          Icons.shopping_basket_outlined,
          l10n.backupCountShopping(summary['manualShoppingItems'] ?? 0),
        ),
      if ((summary['pantryItems'] ?? 0) > 0)
        (
          Icons.kitchen_outlined,
          l10n.backupCountPantry(summary['pantryItems'] ?? 0),
        ),
    ];
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (icon, text) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ExcludeSemantics(child: Icon(icon, size: 20, color: color)),
                const SizedBox(width: 10),
                Expanded(child: Text(text)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Fortschrittsanzeige mit Text (unbestimmt).
class BackupProgress extends StatelessWidget {
  const BackupProgress(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: const LinearProgressIndicator(minHeight: 6),
          ),
          const SizedBox(height: 8),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// Passwortabfrage für verschlüsselte Backups. Prüft das Passwort direkt über
/// [verify]; bei falschem Passwort bleibt der Dialog offen und erlaubt einen
/// neuen Versuch. Liefert die gelesenen [BackupData], bei anderen Fehlern das
/// Fehlerobjekt (zur Anzeige durch den Aufrufer) und bei Abbruch `null`.
class BackupPasswordDialog extends StatefulWidget {
  const BackupPasswordDialog({super.key, required this.verify});

  final Future<BackupData> Function(String password) verify;

  @override
  State<BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<BackupPasswordDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = context.l10n;
    final password = _controller.text;
    if (password.isEmpty) {
      setState(() => _error = l10n.errorBackupPasswordRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await widget.verify(password);
      if (mounted) Navigator.pop<Object>(context, data);
    } on BackupException catch (e) {
      if (!mounted) return;
      if (e.code == BackupErrorCode.wrongPassword) {
        setState(() {
          _busy = false;
          _error = errorMessage(context, e);
        });
      } else {
        Navigator.pop<Object>(context, e);
      }
    } on Object catch (e) {
      if (mounted) Navigator.pop<Object>(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.lock_outline),
      title: Text(l10n.backupPasswordDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l10n.backupPasswordDialogMessage),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: _obscure,
            enabled: !_busy,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.backupPassword,
              errorText: _error,
              errorMaxLines: 4,
              suffixIcon: IconButton(
                tooltip: _obscure
                    ? l10n.backupPasswordShow
                    : l10n.backupPasswordHide,
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          if (_busy) ...<Widget>[
            const SizedBox(height: 16),
            BackupProgress(l10n.backupReading),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(l10n.backupPasswordUnlock),
        ),
      ],
    );
  }
}

/// Dateiname, Größe und Zusammenfassung eines erstellten Backups.
class BackupFileSummary extends StatelessWidget {
  const BackupFileSummary({super.key, required this.file, required this.size});

  final BackupFile file;
  final String size;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.backupCreatedFile(file.fileName)),
        Text(l10n.backupCreatedSize(size)),
        const SizedBox(height: 8),
        BackupCounts(file.summary),
      ],
    );
  }
}
