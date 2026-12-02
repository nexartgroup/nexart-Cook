import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/catalog.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/catalog_controller.dart';
import '../../state/shopping_controller.dart';

/// Warengruppen verwalten: eigene Gruppen anlegen und löschen, Standardgruppen
/// nur anzeigen.
class CategoriesSection extends StatelessWidget {
  const CategoriesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final catalog = context.watch<CatalogController>();
    final lang = context.languageCode;
    final custom = catalog.customCategories;
    final system = catalog.categories.where((c) => c.isSystem).toList();
    final muted = theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.settingsCategoriesHint,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              l10n.settingsCategoriesCustom,
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: 4),
          if (custom.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                l10n.settingsCategoriesNoCustom,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            )
          else
            for (final category in custom)
              _CustomCategoryRow(
                name: catalog.categoryName(category.id, lang),
                onDelete: () => _delete(context, category),
              ),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.settingsCategoryAdd),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              l10n.settingsCategoriesSystem,
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final category in system)
                Semantics(
                  label: l10n.settingsCategorySystemSemantics(
                    catalog.categoryName(category.id, lang),
                  ),
                  excludeSemantics: true,
                  child: Chip(
                    label: Text(catalog.categoryName(category.id, lang)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static Future<void> _add(BuildContext context) async {
    final l10n = context.l10n;
    final catalog = context.read<CatalogController>();
    final lang = context.languageCode;
    final existing = <String>{
      for (final c in catalog.categories) ..._allNames(c).map(_normalize),
    };
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _CategoryNameDialog(existingNames: existing),
    );
    if (name == null || !context.mounted) return;
    try {
      await catalog.addCustomCategory(name, lang);
      if (context.mounted) showSnack(context, l10n.settingsCategoryAdded(name));
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  static Future<void> _delete(
    BuildContext context,
    FoodCategory category,
  ) async {
    final l10n = context.l10n;
    final catalog = context.read<CatalogController>();
    final shopping = context.read<ShoppingController>();
    final name = catalog.categoryName(category.id, context.languageCode);
    final confirmed = await confirmDialog(
      context,
      title: l10n.settingsCategoryDeleteTitle(name),
      message: l10n.settingsCategoryDeleteMessage,
      confirmLabel: l10n.actionDelete,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      // Manuelle Artikel der Gruppe wandern nach "Sonstiges", damit sie nicht
      // unter einer verschwundenen Gruppe hängen.
      for (final item
          in shopping.manualItems
              .where((i) => i.categoryId == category.id)
              .toList()) {
        await shopping.updateManual(
          item.copyWith(categoryId: FoodCategory.other),
        );
      }
      await catalog.deleteCustomCategory(category.id);
      if (context.mounted) {
        showSnack(context, l10n.settingsCategoryDeleted(name));
      }
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  static Iterable<String> _allNames(FoodCategory c) => c.names.values.values;

  static String _normalize(String name) => name.trim().toLowerCase();
}

class _CustomCategoryRow extends StatelessWidget {
  const _CustomCategoryRow({required this.name, required this.onDelete});

  final String name;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.label_outline,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(name, style: Theme.of(context).textTheme.bodyLarge),
          ),
          IconButton(
            tooltip: l10n.settingsCategoryDeleteTooltip(name),
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

class _CategoryNameDialog extends StatefulWidget {
  const _CategoryNameDialog({required this.existingNames});

  final Set<String> existingNames;

  @override
  State<_CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<_CategoryNameDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l10n.settingsCategoryErrorEmpty);
      return;
    }
    if (widget.existingNames.contains(name.toLowerCase())) {
      setState(() => _error = l10n.settingsCategoryErrorDuplicate);
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.settingsCategoryAddTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: l10n.settingsCategoryName,
          errorText: _error,
          errorMaxLines: 3,
          counterText: '',
        ),
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _submit(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.actionAdd)),
      ],
    );
  }
}
