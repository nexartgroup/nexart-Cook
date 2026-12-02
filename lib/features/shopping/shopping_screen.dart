import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../core/week.dart';
import '../../data/services/bring_api.dart';
import '../../domain/models/catalog.dart';
import '../../domain/models/shopping.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/bring_controller.dart';
import '../../state/catalog_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/shopping_controller.dart';
import '../bring/bring_compare_screen.dart';
import '../bring/bring_send_flow.dart';
import 'aisle_order_screen.dart';
import 'expiry_widgets.dart';
import 'item_dialog.dart';
import 'pantry_screen.dart';
import 'quick_add_field.dart';
import 'shopping_mode_screen.dart';
import 'shopping_widgets.dart';

/// Einkaufsliste: aus dem Wochenplan berechnet (Bedarf minus Bestand/Vorrat),
/// nach Warengruppen gegliedert, mit manuellen Artikeln, Teilen und Bring!.
class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});

  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

enum _MenuAction { clearChecked, uncheckAll, pantry, aisles, compare }

class _Group {
  _Group(this.id, this.name, this.lines);

  final String id;
  final String name;
  final List<ShoppingLine> lines;

  int get openCount => lines.where((l) => !l.checked).length;
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  /// Per Wischen entfernte manuelle Artikel, die bis zum Abschluss des
  /// Löschens nicht mehr angezeigt werden (Dismissible muss sofort
  /// verschwinden).
  final Set<String> _hidden = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shopping = context.watch<ShoppingController>();
    final catalog = context.watch<CatalogController>();
    final planWeek = context.select<PlanController, DateTime>(
      (p) => p.weekStart,
    );
    final lines = shopping.result.lines
        .where((l) => l.manualId == null || !_hidden.contains(l.manualId))
        .toList();
    final groups = _buildGroups(lines, catalog, context.languageCode);
    final done = lines.where((l) => l.checked).length;

    final header = <Widget>[
      ShoppingWeekCard(
        weekStart: shopping.targetWeek,
        isCurrentWeek: shopping.isCurrentWeek,
        followsPlan: isSameDay(shopping.targetWeek, planWeek),
        onPrevious: shopping.previousWeek,
        onNext: shopping.nextWeek,
        onFollowPlan: shopping.followPlanWeek,
      ),
      if (lines.isNotEmpty) ShoppingProgress(done: done, total: lines.length),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: QuickAddField(),
      ),
      _ActionButtons(
        hasLines: lines.isNotEmpty,
        onShop: _startShopping,
        onShare: _share,
        onBring: _sendToBring,
        onCompare: context.watch<BringController>().hasList ? _compare : null,
        onPantry: _openPantry,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingTitle),
        actions: <Widget>[
          PopupMenuButton<_MenuAction>(
            tooltip: l10n.actionMore,
            onSelected: _onMenu,
            itemBuilder: (context) => <PopupMenuEntry<_MenuAction>>[
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.clearChecked,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_sweep_outlined),
                  title: Text(l10n.shoppingMenuClearChecked),
                ),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.uncheckAll,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.remove_done),
                  title: Text(l10n.shoppingMenuUncheckAll),
                ),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.compare,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.compare_arrows),
                  title: Text(l10n.bringCompareMenu),
                ),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.aisles,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.swap_vert),
                  title: Text(l10n.shoppingAisleOrder),
                ),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.pantry,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.kitchen_outlined),
                  title: Text(l10n.shoppingPantryButton),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: Text(l10n.shoppingAddItem),
      ),
      body: !shopping.loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              key: const PageStorageKey<String>('shopping-list'),
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: header.length + (groups.isEmpty ? 1 : groups.length),
              itemBuilder: (context, index) {
                if (index < header.length) return header[index];
                if (groups.isEmpty) return const _EmptyBlock();
                return _buildGroup(
                  context,
                  groups[index - header.length],
                  shopping,
                );
              },
            ),
    );
  }

  // --- Aufbau ----------------------------------------------------------

  /// Gruppiert nach Warengruppen (Reihenfolge wie im Katalog); unbekannte
  /// (z. B. gelöschte eigene) Gruppen erscheinen unter "Sonstiges". Offene
  /// Artikel stehen vor den erledigten.
  List<_Group> _buildGroups(
    List<ShoppingLine> lines,
    CatalogController catalog,
    String lang,
  ) {
    final known = <String>{for (final c in catalog.categories) c.id};
    final byId = <String, List<ShoppingLine>>{};
    for (final line in lines) {
      final id = known.contains(line.categoryId)
          ? line.categoryId
          : FoodCategory.other;
      byId.putIfAbsent(id, () => <ShoppingLine>[]).add(line);
    }
    final order = catalog.categoryOrder;
    final ids = byId.keys.toList()
      ..sort((a, b) => (order[a] ?? 999).compareTo(order[b] ?? 999));
    return <_Group>[
      for (final id in ids)
        _Group(id, catalog.categoryName(id, lang), <ShoppingLine>[
          ...byId[id]!.where((l) => !l.checked),
          ...byId[id]!.where((l) => l.checked),
        ]),
    ];
  }

  Widget _buildGroup(
    BuildContext context,
    _Group group,
    ShoppingController shopping,
  ) {
    return ShoppingGroupCard(
      key: ValueKey<String>('group-${group.id}'),
      name: group.name,
      openCount: group.openCount,
      children: <Widget>[
        for (final line in group.lines) _buildLine(context, line, shopping),
      ],
    );
  }

  Widget _buildLine(
    BuildContext context,
    ShoppingLine line,
    ShoppingController shopping,
  ) {
    final manual = line.source == ShoppingSource.manual;
    final tile = ShoppingLineTile(
      key: ValueKey<String>('line-${line.key}'),
      line: line,
      onToggle: () => _toggle(line),
      onEdit: manual ? () => _editManual(line) : null,
      onDelete: manual ? () => _deleteManual(line) : null,
    );
    if (!manual) return tile;
    return Dismissible(
      key: ValueKey<String>('dismiss-${line.key}'),
      direction: DismissDirection.endToStart,
      background: const DeleteSwipeBackground(),
      onDismissed: (_) {
        final id = line.manualId;
        if (id != null) setState(() => _hidden.add(id));
        _deleteManual(line);
      },
      child: tile,
    );
  }

  // --- Aktionen ---------------------------------------------------------

  Future<void> _toggle(ShoppingLine line) async {
    final shopping = context.read<ShoppingController>();
    try {
      await shopping.toggle(line);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  void _onMenu(_MenuAction action) {
    switch (action) {
      case _MenuAction.clearChecked:
        _clearChecked();
      case _MenuAction.uncheckAll:
        _uncheckAll();
      case _MenuAction.pantry:
        _openPantry();
      case _MenuAction.aisles:
        _openAisles();
      case _MenuAction.compare:
        _compare();
    }
  }

  void _compare() => unawaited(openBringComparison(context));

  void _openAisles() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AisleOrderScreen()));
  }

  void _startShopping() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ShoppingModeScreen()));
  }

  void _openPantry() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const PantryScreen()));
  }

  Future<void> _clearChecked() async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    if (!shopping.result.lines.any((l) => l.checked)) {
      showSnack(context, l10n.shoppingNothingChecked);
      return;
    }
    final confirmed = await confirmDialog(
      context,
      title: l10n.shoppingClearCheckedTitle,
      message: l10n.shoppingClearCheckedMessage,
      confirmLabel: l10n.actionRemove,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      // Frisches ohne Datum: danach lässt sich die Haltbarkeit nachtragen.
      final undated = <String>[
        for (final item in await shopping.clearChecked()) item.id,
      ];
      if (!mounted) return;
      showSnack(
        context,
        l10n.shoppingClearedSnack,
        action: undated.isEmpty
            ? null
            : SnackBarAction(
                label: l10n.shelfLifeSnackAction,
                onPressed: () {
                  if (mounted) unawaited(showShelfLifeSheet(context, undated));
                },
              ),
      );
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _uncheckAll() async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    if (!shopping.result.lines.any((l) => l.checked)) {
      showSnack(context, l10n.shoppingNothingChecked);
      return;
    }
    try {
      await shopping.uncheckAll();
      if (mounted) showSnack(context, l10n.shoppingUncheckedSnack);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _addItem() async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    final result = await showItemDialog(
      context,
      title: l10n.shoppingAddItem,
      confirmLabel: l10n.actionAdd,
      withCategory: true,
      initialCategoryId: FoodCategory.other,
      suggestions: shopping.suggestions,
    );
    if (result == null || !mounted) return;
    try {
      await shopping.addManual(
        name: result.name,
        categoryId: result.categoryId ?? FoodCategory.other,
        quantity: result.quantity,
      );
      if (mounted) showSnack(context, l10n.shoppingItemAdded(result.name));
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  ManualShoppingItem? _manualOf(
    ShoppingController shopping,
    ShoppingLine line,
  ) {
    final id = line.manualId;
    if (id == null) return null;
    for (final item in shopping.manualItems) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> _editManual(ShoppingLine line) async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    final item = _manualOf(shopping, line);
    if (item == null) return;
    final result = await showItemDialog(
      context,
      title: l10n.shoppingDialogEditTitle,
      confirmLabel: l10n.actionSave,
      initialName: item.name,
      initialQuantity: item.quantity,
      initialCategoryId: item.categoryId,
      withCategory: true,
      suggestions: shopping.suggestions,
    );
    if (result == null || !mounted) return;
    try {
      await shopping.updateManual(
        item.copyWith(
          name: result.name,
          categoryId: result.categoryId,
          quantity: result.quantity,
          clearQuantity: result.quantity == null,
        ),
      );
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _deleteManual(ShoppingLine line) async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    final item = _manualOf(shopping, line);
    if (item == null) {
      _unhide(line);
      return;
    }
    try {
      await shopping.deleteManual(item.id);
    } on Object catch (e) {
      _unhide(line);
      if (mounted) showSnack(context, errorMessage(context, e));
      return;
    }
    _unhide(line);
    if (!mounted) return;
    showSnack(
      context,
      l10n.shoppingItemDeleted(item.name),
      action: SnackBarAction(
        label: l10n.actionUndo,
        onPressed: () async {
          try {
            await shopping.updateManual(item);
          } on Object {
            // Wiederherstellen ist eine Bequemlichkeit; ein Fehler wird still
            // ignoriert, die Liste zeigt weiterhin den echten Stand.
          }
        },
      ),
    );
  }

  void _unhide(ShoppingLine line) {
    final id = line.manualId;
    if (id != null && _hidden.contains(id) && mounted) {
      setState(() => _hidden.remove(id));
    }
  }

  // --- Teilen / Bring! -----------------------------------------------------

  Future<void> _share() async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    final catalog = context.read<CatalogController>();
    final services = context.read<AppServices>();
    final lang = context.languageCode;
    if (shopping.result.openCount == 0) {
      showSnack(context, l10n.shoppingShareNothing);
      return;
    }
    final weekLabel = l10n.shoppingWeekLabel(
      isoWeekNumber(shopping.targetWeek),
    );
    final text = shopping.buildShareText(
      categoryName: (id) => catalog.categoryName(id, lang),
      formatLine: (line) => shoppingLineText(context, line),
      header: l10n.shoppingShareHeader(
        weekLabel,
        shoppingWeekRangeText(context, shopping.targetWeek),
      ),
    );
    try {
      await services.share.shareText(text, subject: l10n.shoppingShareSubject);
    } on Object {
      if (mounted) showSnack(context, l10n.shoppingShareFailed);
    }
  }

  /// Schickt die offenen Artikel über das Bring!-Konto in die gewählte Liste.
  Future<void> _sendToBring() async {
    final l10n = context.l10n;
    final shopping = context.read<ShoppingController>();
    if (shopping.result.openCount == 0) {
      showSnack(context, l10n.shoppingShareNothing);
      return;
    }
    final entries = <BringEntry>[
      for (final line in shopping.result.lines.where((l) => !l.checked))
        BringEntry(name: line.name, spec: _specText(line)),
    ];
    await sendEntriesToBring(context, entries, onShareInstead: _share);
  }

  /// Menge als freier Text für Bring!, z. B. `2 Zehen` oder `400 g`.
  String _specText(ShoppingLine line) {
    final quantity = line.quantity;
    return quantity == null ? '' : context.quantityText(quantity);
  }
}

/// Teilen, Bring! und Vorrat als gut erreichbare Schaltflächen.
class _ActionButtons extends StatelessWidget {
  const _ActionButtons({
    required this.hasLines,
    required this.onShop,
    required this.onShare,
    required this.onBring,
    required this.onCompare,
    required this.onPantry,
  });

  final bool hasLines;
  final VoidCallback onShop;
  final VoidCallback onShare;
  final VoidCallback onBring;

  /// Nur mit gewählter Bring!-Liste.
  final VoidCallback? onCompare;
  final VoidCallback onPantry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          if (hasLines) ...<Widget>[
            FilledButton.icon(
              key: const ValueKey<String>('shopping-start'),
              onPressed: onShop,
              icon: const Icon(Icons.shopping_cart_checkout),
              label: Text(l10n.shoppingStartMode),
            ),
            FilledButton.tonalIcon(
              onPressed: onShare,
              icon: const Icon(Icons.share_outlined),
              label: Text(l10n.actionShare),
            ),
            OutlinedButton.icon(
              key: const ValueKey<String>('shopping-bring'),
              onPressed: onBring,
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text(l10n.bringSendButton),
            ),
          ],
          if (onCompare != null)
            OutlinedButton.icon(
              key: const ValueKey<String>('shopping-compare'),
              onPressed: onCompare,
              icon: const Icon(Icons.compare_arrows),
              label: Text(l10n.bringCompareButton),
            ),
          OutlinedButton.icon(
            onPressed: onPantry,
            icon: const Icon(Icons.kitchen_outlined),
            label: Text(l10n.shoppingPantryButton),
          ),
        ],
      ),
    );
  }
}

/// Leerzustand: nichts zu kaufen, aber manuelle Artikel sind möglich.
class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Column(
        children: <Widget>[
          ExcludeSemantics(
            child: Icon(Icons.shopping_basket_outlined, size: 56, color: muted),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.shoppingEmptyTitle,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.shoppingEmptyMessage,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.shoppingEmptyManualHint,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
