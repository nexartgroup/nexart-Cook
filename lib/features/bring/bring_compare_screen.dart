import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/bring_api.dart';
import '../../domain/models/shopping.dart';
import '../../domain/shopping/list_comparison.dart';
import '../../domain/shopping/quick_add.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/bring_controller.dart';
import '../../state/shopping_controller.dart';
import '../import/import_widgets.dart';
import 'bring_dialogs.dart';

/// Öffnet den Abgleich mit der Bring!-Liste; meldet vorher an und lässt die
/// Liste wählen, falls nötig.
Future<void> openBringComparison(BuildContext context) async {
  final bring = context.read<BringController>();
  if (!bring.isConnected) {
    if (!await showBringConnectDialog(context)) return;
    if (!context.mounted) return;
  }
  if (!bring.hasList) {
    final list = await showBringListPicker(context, autoSelectSingle: true);
    if (list == null || !context.mounted) return;
  }
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const BringCompareScreen()));
}

/// Vergleicht die offenen Artikel der App mit der gewählten Bring!-Liste:
/// Fehlendes senden, in Bring! Erledigtes hier abhaken, nur dort Stehendes
/// übernehmen. Bring! wird nur beim Öffnen und auf Knopfdruck abgefragt.
class BringCompareScreen extends StatefulWidget {
  const BringCompareScreen({super.key});

  @override
  State<BringCompareScreen> createState() => _BringCompareScreenState();
}

class _BringCompareScreenState extends State<BringCompareScreen> {
  BringListContent? _content;
  Object? _error;
  bool _busy = false;
  bool _started = false;

  /// Abgewählte Einträge je Abschnitt (alles andere ist ausgewählt).
  final Set<String> _skipSend = <String>{};
  final Set<String> _skipCheck = <String>{};
  final Set<String> _skipTake = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_load()));
  }

  String get _locale => context.languageCode == 'de' ? 'de-DE' : 'en-US';

  Future<void> _load() async {
    if (!mounted) return;
    final bring = context.read<BringController>();
    final locale = _locale;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final content = await bring.fetchItems(locale);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _content = content;
        _skipSend.clear();
        _skipCheck.clear();
        _skipTake.clear();
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e;
      });
    }
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() => _busy = true);
    try {
      final message = await action();
      if (!mounted) return;
      if (message != null) showSnack(context, message);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
    if (mounted) await _load();
  }

  Future<void> _send(List<ShoppingLine> lines) => _run(() async {
    final bring = context.read<BringController>();
    final l10n = context.l10n;
    final entries = <BringEntry>[
      for (final line in lines)
        BringEntry(
          name: line.name,
          spec: line.quantity == null
              ? ''
              : context.quantityText(line.quantity!),
        ),
    ];
    final result = await bring.send(entries);
    return l10n.bringSent(result.added, bring.listName ?? '');
  });

  Future<void> _check(List<ShoppingLine> lines) => _run(() async {
    final shopping = context.read<ShoppingController>();
    final l10n = context.l10n;
    for (final line in lines) {
      await shopping.setChecked(line, checked: true);
    }
    return l10n.bringCompareChecked(lines.length);
  });

  Future<void> _take(List<BringEntry> entries) => _run(() async {
    final shopping = context.read<ShoppingController>();
    final l10n = context.l10n;
    var added = 0;
    for (final entry in entries) {
      // "2 l" + "Milch"; unverständliche Angaben bleiben im Namen weg.
      final parsed = QuickAdd.parse(
        entry.spec.isEmpty ? entry.name : '${entry.spec} ${entry.name}',
        known: shopping.suggestions,
      );
      final match =
          parsed.length == 1 &&
              parsed.single.name.toLowerCase().contains(
                entry.name.toLowerCase(),
              )
          ? parsed.single
          : QuickAdd.parse(entry.name, known: shopping.suggestions).firstOrNull;
      if (match == null) continue;
      await shopping.addManual(
        name: match.name,
        categoryId: match.categoryId,
        quantity: match.quantity,
      );
      added++;
    }
    return l10n.bringCompareTaken(added);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bring = context.watch<BringController>();
    final shopping = context.watch<ShoppingController>();
    final content = _content;
    final comparison = content == null
        ? null
        : ListComparison.of<BringEntry>(
            lines: shopping.result.lines,
            open: content.purchase,
            recently: content.recently,
            nameOf: (e) => e.name,
          );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.bringCompareTitle),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('bring-compare-reload'),
            tooltip: l10n.actionRetry,
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: <Widget>[
            Text(
              l10n.bringCompareList(bring.listName ?? ''),
              style: theme.textTheme.titleMedium,
            ),
            if (_busy) ...<Widget>[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              ImportNotice(
                message: errorMessage(context, _error!),
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.actionRetry),
                  ),
                ],
              ),
            ],
            if (comparison != null) ...<Widget>[
              if (comparison.isInSync)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: NoticeBox(
                    key: const ValueKey<String>('bring-compare-synced'),
                    message: l10n.bringCompareSynced,
                    icon: Icons.check_circle_outline,
                  ),
                ),
              ..._section<ShoppingLine>(
                title: l10n.bringCompareMissing(comparison.missing.length),
                items: comparison.missing,
                id: (l) => l.key,
                label: _lineLabel,
                skipped: _skipSend,
                button: l10n.bringCompareSend,
                buttonKey: 'bring-compare-send',
                onApply: _send,
              ),
              ..._section<ShoppingLine>(
                title: l10n.bringCompareDone(comparison.doneThere.length),
                items: comparison.doneThere,
                id: (l) => l.key,
                label: _lineLabel,
                skipped: _skipCheck,
                button: l10n.bringCompareCheck,
                buttonKey: 'bring-compare-check',
                onApply: _check,
              ),
              ..._section<BringEntry>(
                title: l10n.bringCompareOnly(comparison.onlyThere.length),
                items: comparison.onlyThere,
                id: (e) => '${e.name}|${e.spec}',
                label: (e) => e.spec.isEmpty ? e.name : '${e.name} · ${e.spec}',
                skipped: _skipTake,
                button: l10n.bringCompareTake,
                buttonKey: 'bring-compare-take',
                onApply: _take,
              ),
              if (comparison.onBoth.isNotEmpty) ...<Widget>[
                SectionTitle(
                  l10n.bringCompareBoth(comparison.onBoth.length),
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
                ),
                for (final line in comparison.onBoth)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Text(_lineLabel(line)),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  String _lineLabel(ShoppingLine line) => line.quantity == null
      ? line.name
      : '${line.name} · ${context.quantityText(line.quantity!)}';

  List<Widget> _section<T>({
    required String title,
    required List<T> items,
    required String Function(T) id,
    required String Function(T) label,
    required Set<String> skipped,
    required String button,
    required String buttonKey,
    required Future<void> Function(List<T>) onApply,
  }) {
    if (items.isEmpty) return const <Widget>[];
    final chosen = <T>[
      for (final item in items)
        if (!skipped.contains(id(item))) item,
    ];
    return <Widget>[
      SectionTitle(title, padding: const EdgeInsets.fromLTRB(4, 16, 4, 4)),
      for (final item in items)
        CheckboxListTile(
          key: ValueKey<String>('$buttonKey-${id(item)}'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          controlAffinity: ListTileControlAffinity.leading,
          value: !skipped.contains(id(item)),
          onChanged: (value) => setState(() {
            value == true ? skipped.remove(id(item)) : skipped.add(id(item));
          }),
          title: Text(label(item)),
        ),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: FilledButton.tonal(
          key: ValueKey<String>(buttonKey),
          onPressed: _busy || chosen.isEmpty ? null : () => onApply(chosen),
          child: Text(button),
        ),
      ),
    ];
  }
}
