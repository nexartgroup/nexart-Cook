import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/catalog_controller.dart';

/// Abteilungen in die Reihenfolge bringen, in der man durch den Laden geht.
class AisleOrderScreen extends StatelessWidget {
  const AisleOrderScreen({super.key});

  Future<void> _save(BuildContext context, List<String> ids) async {
    try {
      await context.read<CatalogController>().setCategoryOrder(ids);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final catalog = context.watch<CatalogController>();
    final categories = catalog.categories;
    final ids = <String>[for (final c in categories) c.id];

    void move(int from, int to) {
      final next = <String>[...ids];
      next.insert(to, next.removeAt(from));
      unawaited(_save(context, next));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingAisleOrder),
        actions: <Widget>[
          if (catalog.hasCustomOrder)
            TextButton(
              key: const ValueKey<String>('aisle-reset'),
              onPressed: () => unawaited(_save(context, const <String>[])),
              child: Text(l10n.shoppingAisleReset),
            ),
        ],
      ),
      body: SafeArea(
        child: ReorderableListView.builder(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
          buildDefaultDragHandles: false,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
            child: Text(
              l10n.shoppingAisleOrderHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ),
          itemCount: categories.length,
          // Beim Ziehen nach unten zählt das Ziel noch mit dem gezogenen Element.
          onReorder: (from, to) => move(from, to > from ? to - 1 : to),
          itemBuilder: (context, index) {
            final name = categories[index].names.resolve(context.languageCode);
            return ListTile(
              key: ValueKey<String>('aisle-${categories[index].id}'),
              contentPadding: const EdgeInsets.only(left: 12, right: 4),
              leading: Text('${index + 1}', style: context.metaStyle),
              title: Text(name),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    key: ValueKey<String>('aisle-up-${categories[index].id}'),
                    tooltip: l10n.shoppingAisleUp(name),
                    onPressed: index == 0 ? null : () => move(index, index - 1),
                    icon: const Icon(Icons.keyboard_arrow_up),
                  ),
                  IconButton(
                    key: ValueKey<String>('aisle-down-${categories[index].id}'),
                    tooltip: l10n.shoppingAisleDown(name),
                    onPressed: index == categories.length - 1
                        ? null
                        : () => move(index, index + 1),
                    icon: const Icon(Icons.keyboard_arrow_down),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
