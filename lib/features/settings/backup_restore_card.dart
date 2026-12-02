import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../app/app_state.dart';
import '../../data/services/platform_services.dart';
import '../../domain/backup/backup_codec.dart';
import '../../domain/backup/backup_data.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import 'backup_widgets.dart';

enum _Phase { idle, reading, preview, restoring, done, failed }

/// Wiederherstellen: Datei wählen (Erkennung am Inhalt), bei Bedarf Passwort,
/// Vorschau mit Warnung, Bestätigung, Wiederherstellung.
class RestoreBackupCard extends StatefulWidget {
  const RestoreBackupCard({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  State<RestoreBackupCard> createState() => _RestoreBackupCardState();
}

class _RestoreBackupCardState extends State<RestoreBackupCard> {
  _Phase _phase = _Phase.idle;
  BackupData? _data;
  String _fileName = '';
  BackupContainer _container = BackupContainer.unknown;
  String? _failureTitle;
  String? _failureMessage;
  bool _failureUnchanged = true;
  Map<String, int>? _restoredSummary;

  /// Zeigt einen Fehler an. Standardmäßig mit dem Hinweis, dass die bisherigen
  /// Daten unverändert sind (der Service ersetzt den Bestand nur atomar).
  void _fail(String title, String message, {bool unchanged = true}) {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.failed;
      _data = null;
      _failureTitle = title;
      _failureMessage = message;
      _failureUnchanged = unchanged;
    });
  }

  void _reset() {
    setState(() {
      _phase = _Phase.idle;
      _data = null;
      _failureTitle = null;
      _failureMessage = null;
    });
  }

  Future<void> _pick() async {
    if (widget.busy.value) return;
    final services = context.read<AppServices>();
    final l10n = context.l10n;
    PickedFile? picked;
    try {
      picked = await services.files.pickFile();
    } on Object {
      _fail(l10n.backupReadFailedTitle, l10n.errorFileRead);
      return;
    }
    if (picked == null || !mounted) return;
    final file = picked;

    setState(() {
      _phase = _Phase.reading;
      _data = null;
      _failureTitle = null;
      _failureMessage = null;
      _restoredSummary = null;
    });
    widget.busy.value = true;
    try {
      // Die Art der Datei wird nur am Inhalt erkannt, nie am Dateinamen.
      final container = services.backup.detect(file.bytes);
      BackupData data;
      if (container == BackupContainer.encrypted) {
        final result = await showDialog<Object>(
          context: context,
          barrierDismissible: false,
          builder: (context) => BackupPasswordDialog(
            verify: (password) =>
                services.backup.readBackup(file.bytes, password: password),
          ),
        );
        if (!mounted) return;
        if (result == null) {
          _reset();
          return;
        }
        if (result is! BackupData) {
          _fail(l10n.backupReadFailedTitle, errorMessage(context, result));
          return;
        }
        data = result;
      } else {
        data = await services.backup.readBackup(file.bytes);
      }
      if (!mounted) return;
      setState(() {
        _phase = _Phase.preview;
        _data = data;
        _fileName = file.name;
        _container = container;
      });
    } on Object catch (e) {
      if (mounted) _fail(l10n.backupReadFailedTitle, errorMessage(context, e));
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> _restore() async {
    final data = _data;
    if (data == null || widget.busy.value) return;
    final l10n = context.l10n;
    final confirmed = await confirmDialog(
      context,
      title: l10n.backupConfirmTitle,
      message: l10n.backupConfirmMessage,
      confirmLabel: l10n.backupConfirmButton,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final services = context.read<AppServices>();
    final appState = context.read<AppState>();
    setState(() => _phase = _Phase.restoring);
    widget.busy.value = true;
    try {
      try {
        await services.backup.restore(data);
      } on Object catch (e) {
        if (mounted) {
          _fail(l10n.backupRestoreFailedTitle, errorMessage(context, e));
        }
        return;
      }
      try {
        await appState.reloadAll();
      } on Object {
        _fail(
          l10n.backupRestoreFailedTitle,
          l10n.backupReloadFailed,
          unchanged: false,
        );
        return;
      }
      if (!mounted) return;
      setState(() {
        _phase = _Phase.done;
        _restoredSummary = data.summary;
        _data = null;
      });
      showSnack(context, l10n.backupRestoreDoneSnack);
    } finally {
      widget.busy.value = false;
    }
  }

  String _kindLabel() {
    final l10n = context.l10n;
    return switch (_container) {
      BackupContainer.encrypted => l10n.backupKindEncrypted,
      BackupContainer.gzip => l10n.backupKindGzip,
      _ => l10n.backupKindJson,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final data = _data;
    final busyPhase = _phase == _Phase.reading || _phase == _Phase.restoring;
    return BackupSectionCard(
      icon: Icons.settings_backup_restore,
      title: l10n.backupRestoreTitle,
      children: <Widget>[
        Text(
          l10n.backupRestoreIntro,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        if (_phase != _Phase.preview)
          ValueListenableBuilder<bool>(
            valueListenable: widget.busy,
            builder: (context, busy, _) => OutlinedButton.icon(
              onPressed: busy || busyPhase ? null : _pick,
              icon: const Icon(Icons.folder_open),
              label: Text(l10n.backupPickFile),
            ),
          ),
        if (_phase == _Phase.reading) ...<Widget>[
          const SizedBox(height: 12),
          BackupProgress(l10n.backupReading),
        ],
        if (_phase == _Phase.restoring) ...<Widget>[
          const SizedBox(height: 12),
          BackupProgress(l10n.backupRestoring),
        ],
        if (_phase == _Phase.preview && data != null)
          ..._preview(context, data),
        if (_phase == _Phase.failed) ...<Widget>[
          const SizedBox(height: 12),
          BackupResultPanel(
            tone: BackupPanelTone.error,
            title: _failureTitle,
            messages: <String>[
              ?_failureMessage,
              if (_failureUnchanged) l10n.backupUnchanged,
            ],
          ),
        ],
        if (_phase == _Phase.done) ...<Widget>[
          const SizedBox(height: 12),
          BackupResultPanel(
            tone: BackupPanelTone.success,
            title: l10n.backupRestoreDoneTitle,
            messages: <String>[l10n.backupRestoreDoneMessage],
            children: <Widget>[
              if (_restoredSummary != null) ...<Widget>[
                const SizedBox(height: 8),
                BackupCounts(_restoredSummary!),
              ],
            ],
          ),
        ],
      ],
    );
  }

  List<Widget> _preview(BuildContext context, BackupData data) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return <Widget>[
      const Divider(),
      const SizedBox(height: 8),
      Semantics(
        header: true,
        child: Text(
          l10n.backupPreviewTitle,
          style: theme.textTheme.titleMedium,
        ),
      ),
      const SizedBox(height: 8),
      Text(l10n.backupPreviewFile(_fileName)),
      Text(l10n.backupPreviewKind(_kindLabel())),
      const SizedBox(height: 8),
      BackupCounts(data.summary),
      const SizedBox(height: 16),
      BackupResultPanel(
        tone: BackupPanelTone.warning,
        title: l10n.backupReplaceWarningTitle,
        messages: <String>[l10n.backupReplaceWarning],
      ),
      const SizedBox(height: 16),
      ValueListenableBuilder<bool>(
        valueListenable: widget.busy,
        builder: (context, busy, _) => FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: busy ? null : _restore,
          icon: const Icon(Icons.restore),
          label: Text(l10n.backupReplaceButton),
        ),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: _reset, child: Text(l10n.actionCancel)),
    ];
  }
}
