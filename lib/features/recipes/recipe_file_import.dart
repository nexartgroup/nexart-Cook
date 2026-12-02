import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../domain/backup/backup_codec.dart';
import '../../domain/exchange/recipe_exchange.dart';
import '../../domain/exchange/week_exchange.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/recipe_controller.dart';
import '../plan/week_share.dart';
import 'editor/issue_texts.dart';

/// Importiert eine Datei aus neXart cook (`.json` oder `.gz`): Datei wählen,
/// dann [importSharedFile].
Future<void> importRecipeFile(BuildContext context) async {
  final services = context.read<AppServices>();
  try {
    final picked = await services.files.pickFile(
      extensions: const <String>['json', 'gz'],
    );
    if (picked == null || !context.mounted) return;
    await importSharedFile(context, picked.bytes);
  } on Object catch (e) {
    if (context.mounted) showSnack(context, errorMessage(context, e));
  }
}

/// Übernimmt eine geteilte Datei: eine Woche oder Rezepte, jeweils mit
/// Vorschau (importierbar/abgelehnt mit Grund). Fehler werden verständlich
/// gemeldet, nie roh.
Future<void> importSharedFile(BuildContext context, Uint8List bytes) async {
  final controller = context.read<RecipeController>();
  final l10n = context.l10n;
  try {
    final format = RecipeExchange.formatOf(bytes);
    if (format == WeekExchange.formatName) {
      await openSharedWeek(context, bytes);
      return;
    }
    if (format == BackupCodec.formatName) {
      showSnack(context, l10n.incomingIsBackup);
      return;
    }
    final result = controller.parseExchange(bytes);
    if (result.recipes.isEmpty && result.rejected.isEmpty) {
      showSnack(context, l10n.recipesImportEmptyFile);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _ImportPreviewDialog(result: result),
    );
    if (confirmed != true || !context.mounted) return;
    final count = await controller.importExchange(result);
    if (context.mounted) showSnack(context, l10n.recipesImportDone(count));
  } on Object catch (e) {
    if (context.mounted) showSnack(context, errorMessage(context, e));
  }
}

class _ImportPreviewDialog extends StatelessWidget {
  const _ImportPreviewDialog({required this.result});

  final ExchangeParseResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final importable = result.importable;
    final skipped = <ImportedRecipe>[
      for (final r in result.recipes)
        if (!r.isImportable) r,
    ];
    final skippedCount = skipped.length + result.rejected.length;
    final rows = <Widget Function(BuildContext)>[
      (context) => Text(
        l10n.recipesImportSummary(importable.length),
        style: theme.textTheme.titleSmall,
      ),
      (context) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Text(
          l10n.recipesImportNote,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      for (final item in importable)
        (context) => _PreviewRow(
          icon: Icons.check_circle_outline,
          iconColor: theme.colorScheme.secondary,
          title: item.recipe.name,
          lines: <String>[
            if (!item.validation.isConsumptionComplete)
              l10n.recipesImportConsumptionNote,
          ],
        ),
      if (skippedCount > 0)
        (context) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(
            l10n.recipesImportSkippedTitle(skippedCount),
            style: theme.textTheme.titleSmall,
          ),
        ),
      for (final item in skipped)
        (context) => _PreviewRow(
          icon: Icons.block,
          iconColor: theme.colorScheme.error,
          title: item.recipe.name.isEmpty
              ? l10n.editorIngredientUnnamed
              : item.recipe.name,
          lines: <String>[
            for (final issue in item.validation.errors.take(3))
              issueText(context, issue),
          ],
        ),
      for (final item in result.rejected)
        (context) => _PreviewRow(
          icon: Icons.block,
          iconColor: theme.colorScheme.error,
          title: (item.name?.trim().isNotEmpty ?? false)
              ? item.name!.trim()
              : l10n.recipesImportEntryNumber(item.index + 1),
          lines: <String>[l10n.recipesImportUnreadable],
        ),
    ];
    return AlertDialog(
      title: Text(l10n.recipesImportPreviewTitle),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: rows.length,
          itemBuilder: (context, index) => rows[index](context),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('import-confirm'),
          onPressed: importable.isEmpty
              ? null
              : () => Navigator.pop(context, true),
          child: Text(l10n.recipesImportConfirm(importable.length)),
        ),
      ],
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.lines,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.bodyLarge),
                for (final line in lines)
                  Text(
                    line,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
