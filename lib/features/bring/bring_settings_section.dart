import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/bring_controller.dart';
import 'bring_dialogs.dart';

/// Inhalt der Bring!-Karte in den Einstellungen: Konto verbinden, Liste
/// wählen, abmelden.
class BringSettingsSection extends StatelessWidget {
  const BringSettingsSection({super.key});

  Future<void> _connect(BuildContext context) async {
    if (!await showBringConnectDialog(context)) return;
    if (!context.mounted) return;
    await showBringListPicker(context, autoSelectSingle: true);
  }

  Future<void> _forgetPassword(BuildContext context) async {
    final l10n = context.l10n;
    final bring = context.read<BringController>();
    await bring.forgetPassword();
    if (context.mounted) showSnack(context, l10n.bringPasswordForgotten);
  }

  Future<void> _disconnect(BuildContext context) async {
    final l10n = context.l10n;
    final bring = context.read<BringController>();
    final ok = await confirmDialog(
      context,
      title: l10n.bringDisconnectTitle,
      message: l10n.bringDisconnectMessage,
      confirmLabel: l10n.bringSettingsDisconnect,
      destructive: true,
    );
    if (!ok) return;
    await bring.disconnect();
    if (context.mounted) showSnack(context, l10n.bringDisconnected);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bring = context.watch<BringController>();
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.bringSettingsIntro,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: 12),
          if (!bring.isConnected)
            FilledButton.icon(
              key: const ValueKey<String>('bring-settings-connect'),
              onPressed: () => _connect(context),
              icon: const Icon(Icons.login),
              label: Text(l10n.bringSettingsConnect),
            )
          else ...<Widget>[
            Text(
              l10n.bringSettingsConnectedAs(bring.email ?? ''),
              key: const ValueKey<String>('bring-settings-account'),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              bring.hasList
                  ? l10n.bringSettingsList(bring.listName ?? '')
                  : l10n.bringSettingsNoList,
              key: const ValueKey<String>('bring-settings-list'),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              bring.hasStoredPassword
                  ? l10n.bringSettingsPasswordStored
                  : l10n.bringSettingsPasswordNotStored,
              key: const ValueKey<String>('bring-settings-password'),
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  key: const ValueKey<String>('bring-settings-choose-list'),
                  onPressed: () => showBringListPicker(context),
                  icon: const Icon(Icons.list_alt),
                  label: Text(l10n.bringSettingsChooseList),
                ),
                if (bring.hasStoredPassword)
                  OutlinedButton.icon(
                    key: const ValueKey<String>(
                      'bring-settings-forget-password',
                    ),
                    onPressed: () => _forgetPassword(context),
                    icon: const Icon(Icons.key_off_outlined),
                    label: Text(l10n.bringSettingsForgetPassword),
                  ),
                OutlinedButton.icon(
                  key: const ValueKey<String>('bring-settings-disconnect'),
                  onPressed: () => _disconnect(context),
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.bringSettingsDisconnect),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
