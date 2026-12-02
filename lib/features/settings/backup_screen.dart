import 'package:flutter/material.dart';

import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import 'auto_backup_card.dart';
import 'backup_create_card.dart';
import 'backup_restore_card.dart';

/// Backup erstellen (optional verschlüsselt) und Backup wiederherstellen.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  /// `true`, solange etwas erstellt oder wiederhergestellt wird.
  final ValueNotifier<bool> _busy = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _busy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<bool>(
      valueListenable: _busy,
      // Während Erstellen oder Wiederherstellen läuft, bleibt die Seite offen:
      // So endet nie ein halber Vorgang unbemerkt.
      builder: (context, busy, child) => PopScope(canPop: !busy, child: child!),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.backupTitle)),
        body: ListView(
          key: const PageStorageKey<String>('backup-list'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: NoticeBox(
                message: l10n.backupIntro,
                icon: Icons.info_outline,
              ),
            ),
            AutoBackupCard(busy: _busy),
            CreateBackupCard(busy: _busy),
            RestoreBackupCard(busy: _busy),
          ],
        ),
      ),
    );
  }
}
