import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/backup_service.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import 'backup_format.dart';
import 'backup_widgets.dart';

/// Backup erstellen: Optionen, Verschlüsselung, Erstellen und Teilen.
class CreateBackupCard extends StatefulWidget {
  const CreateBackupCard({super.key, required this.busy});

  /// Gemeinsames Signal, damit nie gleichzeitig erstellt und wiederhergestellt wird.
  final ValueNotifier<bool> busy;

  /// Mindestlänge für Backup-Passwörter.
  static const int minPasswordLength = 8;

  @override
  State<CreateBackupCard> createState() => _CreateBackupCardState();
}

class _CreateBackupCardState extends State<CreateBackupCard> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _repeat = TextEditingController();

  bool _includeImages = true;
  bool _compress = true;
  bool _encrypt = false;
  bool _showPassword = false;

  bool _creating = false;
  BackupFile? _created;
  bool _shareFailed = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_creating || widget.busy.value) return;
    if (_encrypt && !(_formKey.currentState?.validate() ?? false)) return;
    final services = context.read<AppServices>();
    setState(() {
      _creating = true;
      _created = null;
      _shareFailed = false;
      _error = null;
    });
    widget.busy.value = true;
    try {
      final file = await services.backup.createBackup(
        password: _encrypt ? _password.text : null,
        includeImages: _includeImages,
        compress: _compress,
      );
      if (!mounted) return;
      // Das Passwort wird nicht länger als nötig im Speicher gehalten.
      _password.clear();
      _repeat.clear();
      setState(() => _created = file);
      await _share(file);
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessage(context, e));
    } finally {
      widget.busy.value = false;
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _share(BackupFile file) async {
    final services = context.read<AppServices>();
    final subject = context.l10n.backupShareSubject;
    var failed = false;
    try {
      await services.share.shareFile(
        fileName: file.fileName,
        bytes: file.bytes,
        mimeType: file.mimeType,
        subject: subject,
      );
    } on Object {
      failed = true;
    }
    if (mounted) setState(() => _shareFailed = failed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final created = _created;
    return BackupSectionCard(
      icon: Icons.upload_file_outlined,
      title: l10n.backupCreateTitle,
      children: <Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.backupIncludeImages),
          subtitle: Text(l10n.backupIncludeImagesHint),
          value: _includeImages,
          onChanged: _creating
              ? null
              : (v) => setState(() => _includeImages = v),
        ),
        const Divider(),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(l10n.backupFormat, style: theme.textTheme.titleSmall),
        ),
        if (_encrypt)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.lock_outline, size: 20, color: muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.backupFormatEncryptedNote,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                ),
              ],
            ),
          )
        else
          RadioGroup<bool>(
            groupValue: _compress,
            onChanged: (value) {
              if (!_creating && value != null) {
                setState(() => _compress = value);
              }
            },
            child: Column(
              children: <Widget>[
                RadioListTile<bool>(
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text(l10n.backupFormatCompressed),
                  subtitle: Text(l10n.backupFormatHintCompressed),
                ),
                RadioListTile<bool>(
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  title: Text(l10n.backupFormatReadable),
                  subtitle: Text(l10n.backupFormatHintReadable),
                ),
              ],
            ),
          ),
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.backupEncrypt),
          subtitle: Text(l10n.backupEncryptHint),
          value: _encrypt,
          onChanged: _creating
              ? null
              : (v) => setState(() {
                  _encrypt = v;
                  if (!v) {
                    _password.clear();
                    _repeat.clear();
                  }
                }),
        ),
        if (_encrypt) ..._passwordFields(l10n),
        const SizedBox(height: 16),
        ValueListenableBuilder<bool>(
          valueListenable: widget.busy,
          builder: (context, busy, _) => FilledButton.icon(
            onPressed: busy ? null : _create,
            icon: const Icon(Icons.ios_share),
            label: Text(l10n.backupCreateButton),
          ),
        ),
        if (_creating) ...<Widget>[
          const SizedBox(height: 12),
          BackupProgress(l10n.backupCreating),
        ],
        if (_error != null) ...<Widget>[
          const SizedBox(height: 12),
          BackupResultPanel(
            tone: BackupPanelTone.error,
            title: l10n.backupCreateFailedTitle,
            messages: <String>[_error!],
          ),
        ],
        if (created != null) ...<Widget>[
          const SizedBox(height: 12),
          BackupResultPanel(
            tone: BackupPanelTone.success,
            title: l10n.backupCreatedTitle,
            children: <Widget>[
              const SizedBox(height: 6),
              BackupFileSummary(
                file: created,
                size: formatFileSize(
                  created.bytes.length,
                  context.languageCode,
                ),
              ),
              const SizedBox(height: 8),
              Text(l10n.backupCreatedHint),
            ],
          ),
          if (_shareFailed) ...<Widget>[
            const SizedBox(height: 8),
            BackupResultPanel(
              tone: BackupPanelTone.warning,
              messages: <String>[l10n.backupShareFailed],
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: _creating ? null : () => _share(created),
              icon: const Icon(Icons.share_outlined),
              label: Text(l10n.backupShareAgain),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _passwordFields(AppLocalizations l10n) {
    final min = CreateBackupCard.minPasswordLength;
    return <Widget>[
      Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SizedBox(height: 8),
            TextFormField(
              controller: _password,
              obscureText: !_showPassword,
              autocorrect: false,
              enableSuggestions: false,
              enabled: !_creating,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.backupPassword,
                errorMaxLines: 3,
                suffixIcon: IconButton(
                  tooltip: _showPassword
                      ? l10n.backupPasswordHide
                      : l10n.backupPasswordShow,
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                ),
              ),
              validator: (value) => (value ?? '').length < min
                  ? l10n.backupPasswordTooShort(min)
                  : null,
              onChanged: (_) {
                if (_repeat.text.isNotEmpty) _formKey.currentState?.validate();
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _repeat,
              obscureText: !_showPassword,
              autocorrect: false,
              enableSuggestions: false,
              enabled: !_creating,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.backupPasswordRepeat,
                errorMaxLines: 3,
              ),
              validator: (value) =>
                  value != _password.text ? l10n.backupPasswordMismatch : null,
            ),
            const SizedBox(height: 12),
            BackupResultPanel(
              tone: BackupPanelTone.warning,
              messages: <String>[l10n.backupPasswordWarning],
            ),
          ],
        ),
      ),
    ];
  }
}
