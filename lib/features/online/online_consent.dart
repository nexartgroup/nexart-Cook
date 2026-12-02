import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/settings_controller.dart';
import '../import/import_widgets.dart';

/// Fragt vor einer Online-Suche um Erlaubnis, außer die Zustimmung gilt
/// dauerhaft. `true`, wenn gesucht werden darf.
Future<bool> ensureOnlineConsent(BuildContext context) async {
  final settings = context.read<SettingsController>();
  if (settings.onlineSearchConsent) return true;
  final l10n = context.l10n;
  final result = await showConsentDialog(
    context,
    title: l10n.onlineConsentTitle,
    message: l10n.onlineConsentMessage,
    rememberLabel: l10n.productConsentRemember,
    confirmLabel: l10n.onlineConsentConfirm,
    rememberKey: const ValueKey<String>('onlineConsentRemember'),
    confirmKey: const ValueKey<String>('onlineConsentConfirm'),
  );
  if (result == null || !context.mounted) return false;
  if (result.remember) {
    try {
      await settings.setOnlineSearchConsent(true);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }
  return context.mounted;
}
