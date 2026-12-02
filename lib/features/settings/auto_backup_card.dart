import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../app/app_state.dart';
import '../../data/services/folder_service.dart';
import '../../domain/backup/auto_backup.dart';
import '../../domain/backup/backup_data.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/auto_backup_controller.dart';
import 'backup_format.dart';
import 'backup_widgets.dart';

/// Automatische Sicherung: ein- und ausschalten, Rhythmus, Ordner, jetzt
/// sichern und frühere Stände zurückholen.
class AutoBackupCard extends StatefulWidget {
  const AutoBackupCard({super.key, required this.busy});

  /// Gemeinsames Signal, damit nie gleichzeitig gesichert und wiederhergestellt
  /// wird.
  final ValueNotifier<bool> busy;

  @override
  State<AutoBackupCard> createState() => _AutoBackupCardState();
}

class _AutoBackupCardState extends State<AutoBackupCard> {
  @override
  void initState() {
    super.initState();
    final controller = context.read<AutoBackupController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(controller.refreshFiles());
    });
  }

  String _time(DateTime time) =>
      DateFormat.yMMMd(context.languageCode).add_Hm().format(time);

  /// Führt [action] aus, während die übrigen Karten gesperrt sind.
  Future<void> _guarded(Future<void> Function() action) async {
    if (widget.busy.value) return;
    widget.busy.value = true;
    try {
      await action();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    } finally {
      widget.busy.value = false;
    }
  }

  Future<bool> _choose(AutoBackupController controller) async {
    try {
      return await controller.chooseFolder();
    } on FolderException {
      if (mounted) showSnack(context, context.l10n.autoBackupPickFailed);
      return false;
    }
  }

  Future<void> _save(
    AutoBackupController controller, {
    required bool onlyIfChanged,
  }) async {
    final outcome = await controller.runNow(onlyIfChanged: onlyIfChanged);
    if (!mounted) return;
    final l10n = context.l10n;
    if (outcome == AutoBackupOutcome.saved) {
      showSnack(context, l10n.autoBackupSaved);
    } else if (outcome == AutoBackupOutcome.unchanged && !onlyIfChanged) {
      showSnack(context, l10n.autoBackupUnchanged);
    }
  }

  Future<void> _toggle(bool value) => _guarded(() async {
    final controller = context.read<AutoBackupController>();
    if (value && controller.state.folder == null) {
      if (!await _choose(controller)) return;
    }
    await controller.setEnabled(value);
    // Die erste Sicherung gleich beim Einschalten.
    if (value) await _save(controller, onlyIfChanged: true);
  });

  Future<void> _changeFolder() => _guarded(() async {
    final controller = context.read<AutoBackupController>();
    if (await _choose(controller) && controller.state.enabled) {
      await _save(controller, onlyIfChanged: true);
    }
  });

  Future<void> _saveNow() => _guarded(
    () => _save(context.read<AutoBackupController>(), onlyIfChanged: false),
  );

  Future<void> _restore(FolderFile file) => _guarded(() async {
    final controller = context.read<AutoBackupController>();
    final services = context.read<AppServices>();
    final appState = context.read<AppState>();
    final l10n = context.l10n;
    final data = await services.backup.readBackup(await controller.read(file));
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _RestoreDialog(
        time: _time(AutoBackupFiles.timeOf(file.name)!),
        data: data,
      ),
    );
    if (confirmed != true || !mounted) return;
    // Der jetzige Stand wird vorher gesichert, damit es ein Zurück gibt.
    if (await controller.runNow(onlyIfChanged: true) ==
        AutoBackupOutcome.failed) {
      if (mounted) showSnack(context, l10n.autoBackupSafetyFailed);
      return;
    }
    await services.backup.restore(data);
    await appState.reloadAll();
    if (mounted) showSnack(context, l10n.backupRestoreDoneSnack);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final controller = context.watch<AutoBackupController>();
    final state = controller.state;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.35,
    );
    return ValueListenableBuilder<bool>(
      valueListenable: widget.busy,
      builder: (context, busy, _) => BackupSectionCard(
        icon: Icons.update,
        title: l10n.autoBackupTitle,
        children: <Widget>[
          Text(l10n.autoBackupIntro, style: muted),
          SwitchListTile(
            key: const ValueKey<String>('auto-backup-switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.autoBackupEnable),
            value: state.enabled,
            onChanged: busy ? null : (v) => unawaited(_toggle(v)),
          ),
          if (state.enabled) ...<Widget>[
            SegmentedButton<AutoBackupInterval>(
              key: const ValueKey<String>('auto-backup-interval'),
              segments: <ButtonSegment<AutoBackupInterval>>[
                ButtonSegment<AutoBackupInterval>(
                  value: AutoBackupInterval.daily,
                  label: Text(l10n.autoBackupDaily),
                ),
                ButtonSegment<AutoBackupInterval>(
                  value: AutoBackupInterval.weekly,
                  label: Text(l10n.autoBackupWeekly),
                ),
              ],
              selected: <AutoBackupInterval>{state.interval},
              onSelectionChanged: busy
                  ? null
                  : (value) => unawaited(controller.setInterval(value.single)),
            ),
            const SizedBox(height: 4),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.folder_outlined),
              title: Text(state.folder?.name ?? l10n.autoBackupNoFolder),
              subtitle: Text(l10n.autoBackupFolder),
              trailing: TextButton(
                key: const ValueKey<String>('auto-backup-folder'),
                onPressed: busy ? null : () => unawaited(_changeFolder()),
                child: Text(l10n.autoBackupChangeFolder),
              ),
            ),
            if (state.problem != null) ...<Widget>[
              BackupResultPanel(
                tone: BackupPanelTone.error,
                messages: <String>[
                  state.problem == AutoBackupProblem.folderUnavailable
                      ? l10n.autoBackupFolderGone
                      : l10n.autoBackupFailed,
                ],
              ),
              const SizedBox(height: 8),
            ],
            Text(
              state.savedAt == null
                  ? l10n.autoBackupNever
                  : l10n.autoBackupLast(_time(state.savedAt!)),
              key: const ValueKey<String>('auto-backup-status'),
              style: muted,
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              key: const ValueKey<String>('auto-backup-now'),
              onPressed: busy || controller.busy
                  ? null
                  : () => unawaited(_saveNow()),
              icon: const Icon(Icons.save_outlined),
              label: Text(l10n.autoBackupNow),
            ),
            if (busy || controller.busy) ...<Widget>[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            if (controller.files.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(l10n.autoBackupExisting, style: theme.textTheme.titleSmall),
              for (final file in controller.files)
                ListTile(
                  key: ValueKey<String>('auto-file-${file.name}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(_time(AutoBackupFiles.timeOf(file.name)!)),
                  subtitle: Text(
                    formatFileSize(file.size, context.languageCode),
                    style: context.metaStyle,
                  ),
                  trailing: TextButton(
                    onPressed: busy ? null : () => unawaited(_restore(file)),
                    child: Text(l10n.autoBackupRestore),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _RestoreDialog extends StatelessWidget {
  const _RestoreDialog({required this.time, required this.data});

  final String time;
  final BackupData data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.autoBackupRestoreTitle(time)),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          BackupCounts(data.summary),
          const SizedBox(height: 12),
          Text(l10n.autoBackupRestoreNote),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('auto-restore-confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.backupConfirmButton),
        ),
      ],
    );
  }
}
