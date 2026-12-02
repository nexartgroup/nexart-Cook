import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../domain/exchange/recipe_exchange.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/recipe_controller.dart';

/// Fragt nach dem Umfang (minimal/vollständig), erzeugt die Austauschdatei für
/// [ids] und öffnet die Android-Freigabe. Fehler werden verständlich gemeldet.
Future<void> exportRecipesFlow(BuildContext context, List<String> ids) async {
  if (ids.isEmpty) return;
  final variant = await showDialog<ExchangeVariant>(
    context: context,
    builder: (context) => _VariantDialog(count: ids.length),
  );
  if (variant == null || !context.mounted) return;
  final controller = context.read<RecipeController>();
  final services = context.read<AppServices>();
  final subject = context.l10n.recipesExportSubject;
  try {
    final file = await controller.exportRecipes(ids, variant: variant);
    await services.share.shareFile(
      fileName: file.fileName,
      bytes: file.bytes,
      mimeType: 'application/json',
      subject: subject,
    );
  } on Object catch (e) {
    if (context.mounted) showSnack(context, errorMessage(context, e));
  }
}

class _VariantDialog extends StatelessWidget {
  const _VariantDialog({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.recipesExportTitle(count)),
      contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                l10n.recipesExportIntro,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const ValueKey<String>('export-minimal'),
              leading: const Icon(Icons.description_outlined),
              title: Text(l10n.recipesExportMinimal),
              subtitle: Text(l10n.recipesExportMinimalDesc),
              onTap: () => Navigator.pop(context, ExchangeVariant.minimal),
            ),
            ListTile(
              key: const ValueKey<String>('export-complete'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.recipesExportComplete),
              subtitle: Text(l10n.recipesExportCompleteDesc),
              onTap: () => Navigator.pop(context, ExchangeVariant.complete),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
      ],
    );
  }
}
