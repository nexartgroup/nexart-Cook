import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/screen_awake.dart';
import '../../domain/models/catalog.dart';
import '../../domain/models/shopping.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/shopping_controller.dart';
import 'aisle_order_screen.dart';
import 'expiry_widgets.dart';
import 'quick_add_field.dart';

/// Einkaufen im Laden: große Zeilen nach Abteilungen in der Reihenfolge des
/// Ladens, ein Tipp legt in den Wagen, der Bildschirm bleibt an.
class ShoppingModeScreen extends StatefulWidget {
  const ShoppingModeScreen({super.key});

  @override
  State<ShoppingModeScreen> createState() => _ShoppingModeScreenState();
}

class _ShoppingModeScreenState extends State<ShoppingModeScreen> {
  late final ScreenAwake _awake = context.read<AppServices>().screenAwake;
  bool _showDone = false;

  @override
  void initState() {
    super.initState();
    unawaited(_awake.enable());
  }

  @override
  void dispose() {
    unawaited(_awake.disable());
    super.dispose();
  }

  Future<void> _toggle(ShoppingLine line) async {
    try {
      await context.read<ShoppingController>().toggle(line);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _clearAndLeave() async {
    final navigator = Navigator.of(context);
    try {
      await context.read<ShoppingController>().clearChecked();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
      return;
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final shopping = context.watch<ShoppingController>();
    final catalog = context.watch<CatalogController>();
    final lines = shopping.result.lines;
    final open = <ShoppingLine>[
      for (final l in lines)
        if (!l.checked) l,
    ];
    final done = <ShoppingLine>[
      for (final l in lines)
        if (l.checked) l,
    ];
    final fresh = <String>[for (final i in shopping.freshPurchases()) i.id];
    final order = catalog.categoryOrder;
    final known = <String>{for (final c in catalog.categories) c.id};
    final groups = <String, List<ShoppingLine>>{};
    for (final line in open) {
      final id = known.contains(line.categoryId)
          ? line.categoryId
          : FoodCategory.other;
      groups.putIfAbsent(id, () => <ShoppingLine>[]).add(line);
    }
    final groupIds = groups.keys.toList()
      ..sort((a, b) => (order[a] ?? 999).compareTo(order[b] ?? 999));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingModeTitle),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('mode-aisles'),
            tooltip: l10n.shoppingAisleOrder,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AisleOrderScreen()),
            ),
            icon: const Icon(Icons.swap_vert),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      l10n.shoppingModeProgress(done.length, lines.length),
                      key: const ValueKey<String>('mode-progress'),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: lines.isEmpty ? 0 : done.length / lines.length,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                key: const PageStorageKey<String>('shopping-mode'),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: QuickAddField(),
                  ),
                  if (lines.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.shoppingModeEmpty),
                    )
                  else if (open.isEmpty)
                    PanelCard(
                      key: const ValueKey<String>('mode-all-done'),
                      tone: PanelTone.ok,
                      margin: const EdgeInsets.only(top: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.shoppingModeAllDone,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          if (fresh.isNotEmpty) ...<Widget>[
                            OutlinedButton.icon(
                              key: const ValueKey<String>('mode-shelf-life'),
                              onPressed: () =>
                                  unawaited(showShelfLifeSheet(context, fresh)),
                              icon: const Icon(Icons.schedule),
                              label: Text(l10n.shelfLifeAction),
                            ),
                            const SizedBox(height: 8),
                          ],
                          FilledButton.icon(
                            key: const ValueKey<String>('mode-clear'),
                            onPressed: _clearAndLeave,
                            icon: const Icon(Icons.delete_sweep_outlined),
                            label: Text(l10n.shoppingMenuClearChecked),
                          ),
                        ],
                      ),
                    ),
                  for (final id in groupIds) ...<Widget>[
                    SectionTitle(
                      catalog.categoryName(id, context.languageCode),
                      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
                    ),
                    for (final line in groups[id]!)
                      _BigLine(
                        key: ValueKey<String>('mode-line-${line.key}'),
                        line: line,
                        onTap: () => _toggle(line),
                      ),
                  ],
                  if (done.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      key: const ValueKey<String>('mode-show-done'),
                      onPressed: () => setState(() => _showDone = !_showDone),
                      icon: Icon(
                        _showDone ? Icons.expand_less : Icons.expand_more,
                      ),
                      label: Text(l10n.shoppingModeDone(done.length)),
                    ),
                    if (_showDone)
                      for (final line in done)
                        _BigLine(
                          key: ValueKey<String>('mode-line-${line.key}'),
                          line: line,
                          onTap: () => _toggle(line),
                        ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            key: const ValueKey<String>('mode-finish'),
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.shoppingModeFinish),
          ),
        ),
      ),
    );
  }
}

/// Große Zeile: Kästchen, Name und Menge; die ganze Zeile reagiert.
class _BigLine extends StatelessWidget {
  const _BigLine({super.key, required this.line, required this.onTap});

  final ShoppingLine line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nex = context.nex;
    final quantity = line.quantity == null
        ? null
        : context.quantityText(line.quantity!);
    final checked = line.checked;
    final color = checked ? theme.colorScheme.onSurfaceVariant : null;
    return Semantics(
      button: true,
      checked: checked,
      label: <String>[line.name, ?quantity].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: PanelCard(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: <Widget>[
              Icon(
                checked ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 30,
                color: checked ? nex.ok : theme.colorScheme.primary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  line.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: color,
                    decoration: checked ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (quantity != null) ...<Widget>[
                const SizedBox(width: 10),
                Text(
                  quantity,
                  style: theme.textTheme.titleMedium?.copyWith(color: color),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
