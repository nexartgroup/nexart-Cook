import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/shopping.dart';
import '../../domain/units/unit_def.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/shopping_controller.dart';
import 'item_dialog.dart';

/// Vorrat: vorhandene Zutaten (Name, Menge, Einheit). Sie mindern den
/// Einkaufsbedarf der Einkaufsliste.
class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shopping = context.watch<ShoppingController>();
    final items = <PantryItem>[...shopping.pantry]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.shoppingPantryTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, null),
        icon: const Icon(Icons.add),
        label: Text(l10n.shoppingPantryAdd),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: items.isEmpty ? 2 : items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NoticeBox(
                message: l10n.shoppingPantryInfo,
                icon: Icons.kitchen_outlined,
              ),
            );
          }
          if (items.isEmpty) return const _PantryEmpty();
          final item = items[index - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _PantryTile(
              item: item,
              onEdit: () => _edit(context, item),
              onDelete: () => _delete(context, item),
            ),
          );
        },
      ),
    );
  }

  static Future<void> _edit(BuildContext context, PantryItem? item) async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    final result = await showItemDialog(
      context,
      title: item == null
          ? l10n.shoppingPantryAdd
          : l10n.shoppingPantryEditTitle,
      confirmLabel: item == null ? l10n.actionAdd : l10n.actionSave,
      initialName: item?.name ?? '',
      initialQuantity: item?.quantity,
      quantityRequired: true,
      defaultUnitId: UnitIds.g,
      nameHelper: l10n.shoppingPantryNameHint,
      suggestions: shopping.suggestions,
    );
    final quantity = result?.quantity;
    if (result == null || quantity == null || !context.mounted) return;
    try {
      await shopping.savePantryItem(
        id: item?.id,
        name: result.name,
        quantity: quantity,
      );
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  static Future<void> _delete(BuildContext context, PantryItem item) async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    try {
      await shopping.deletePantryItem(item.id);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
      return;
    }
    if (!context.mounted) return;
    showSnack(
      context,
      l10n.shoppingPantryRemoved(item.name),
      action: SnackBarAction(
        label: l10n.actionUndo,
        onPressed: () async {
          try {
            await shopping.savePantryItem(
              id: item.id,
              name: item.name,
              quantity: item.quantity,
            );
          } on Object {
            // Rückgängig ist optional; die Liste zeigt immer den echten Stand.
          }
        },
      ),
    );
  }
}

class _PantryTile extends StatelessWidget {
  const _PantryTile({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final PantryItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final quantity = context.quantityText(item.quantity);
    return PanelCard(
      padding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                button: true,
                label: item.isPurchase
                    ? '${item.name}, $quantity, ${l10n.shoppingPantryBought}'
                    : '${item.name}, $quantity',
                hint: l10n.actionEdit,
                excludeSemantics: true,
                child: InkWell(
                  onTap: onEdit,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.kitchen_outlined,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(item.name, style: theme.textTheme.bodyLarge),
                              if (item.isPurchase) ...<Widget>[
                                const SizedBox(height: 4),
                                TagChip(
                                  l10n.shoppingPantryBought,
                                  key: const ValueKey<String>('pantry-bought'),
                                  color: context.nex.ok,
                                  icon: Icons.shopping_basket_outlined,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Text(
                            quantity,
                            style: theme.textTheme.titleSmall,
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: '${l10n.actionDelete}: ${item.name}',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _PantryEmpty extends StatelessWidget {
  const _PantryEmpty();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 32, 8, 0),
      child: Column(
        children: <Widget>[
          ExcludeSemantics(
            child: Icon(
              Icons.kitchen_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.shoppingPantryEmptyTitle,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.shoppingPantryEmptyMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
