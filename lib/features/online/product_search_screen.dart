import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../domain/products/barcode.dart';
import '../../domain/products/product_info.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../import/import_widgets.dart';
import 'online_consent.dart';
import 'online_image.dart';

/// Öffnet die Produktsuche; liefert das gewählte Produkt mit allen Angaben,
/// die die Datenbank dazu hat, oder `null`.
Future<ProductInfo?> openProductSearch(
  BuildContext context, {
  String initialQuery = '',
}) => Navigator.of(context).push<ProductInfo>(
  MaterialPageRoute<ProductInfo>(
    builder: (_) => ProductSearchScreen(initialQuery: initialQuery),
  ),
);

/// Produkte nach Namen suchen (Open Food Facts, ohne Anmeldung). Gesucht wird
/// nur auf Knopfdruck und nach Zustimmung; nichts wird automatisch gespeichert.
class ProductSearchScreen extends StatefulWidget {
  const ProductSearchScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {
  late final TextEditingController _query = TextEditingController(
    text: widget.initialQuery,
  );
  bool _consented = false;
  bool _busy = false;

  /// Nummer des Produkts, dessen Details gerade geladen werden.
  String? _choosing;
  int _runId = 0;
  Object? _error;
  List<ProductInfo>? _results;

  @override
  void dispose() {
    _runId++;
    _query.dispose();
    super.dispose();
  }

  bool get _canSearch => !_busy && _query.text.trim().length >= 2;

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.length < 2) return;
    FocusScope.of(context).unfocus();
    if (!_consented) {
      if (!await ensureOnlineConsent(context)) return;
      _consented = true;
    }
    if (!mounted) return;
    final services = context.read<AppServices>();
    final id = ++_runId;
    setState(() {
      _busy = true;
      _error = null;
      _results = null;
    });
    try {
      // Eine eingetippte Strichcode-Nummer wird direkt nachgeschlagen.
      final code = Barcode.normalize(query);
      final List<ProductInfo> found;
      if (code != null) {
        final product = await services.productImporter.lookup(code);
        found = <ProductInfo>[?product];
      } else {
        found = await services.productSearch.search(query);
      }
      if (id != _runId || !mounted) return;
      setState(() {
        _busy = false;
        _results = found;
      });
    } on Object catch (e) {
      if (id != _runId || !mounted) return;
      setState(() {
        _busy = false;
        _error = e;
      });
    }
  }

  void _cancel() {
    _runId++;
    setState(() {
      _busy = false;
      _choosing = null;
    });
  }

  /// Holt zum Treffer die vollständigen Angaben; klappt das nicht, gilt der
  /// Treffer selbst.
  Future<void> _choose(ProductInfo hit) async {
    if (_choosing != null) return;
    final services = context.read<AppServices>();
    final id = ++_runId;
    setState(() => _choosing = hit.barcode);
    var product = hit;
    try {
      final full = await services.productImporter.lookup(hit.barcode);
      if (full != null) product = full.completedBy(hit);
    } on Object {
      // Ohne Details reicht, was die Suche geliefert hat.
    }
    if (id != _runId || !mounted) return;
    Navigator.pop(context, product);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.35,
    );
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.onlineSearchTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                TextField(
                  key: const ValueKey<String>('productSearchQuery'),
                  controller: _query,
                  autofocus: widget.initialQuery.isEmpty,
                  textInputAction: TextInputAction.search,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: l10n.onlineSearchLabel,
                    hintText: l10n.onlineSearchHint,
                    prefixIcon: const Icon(Icons.travel_explore),
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => unawaited(_search()),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const ValueKey<String>('productSearchRun'),
                  onPressed: _canSearch ? _search : null,
                  icon: const Icon(Icons.search),
                  label: Text(l10n.onlineSearchRun),
                ),
                const SizedBox(height: 6),
                Text(l10n.onlineSearchPrivacy, style: muted),
                const SizedBox(height: 12),
                if (_busy)
                  ImportProgressCard(
                    message: l10n.onlineSearching,
                    onCancel: _cancel,
                  ),
                if (_error != null)
                  ImportNotice(
                    message: errorMessage(context, _error!),
                    actions: <Widget>[
                      OutlinedButton.icon(
                        key: const ValueKey<String>('productSearchRetry'),
                        onPressed: _canSearch ? _search : null,
                        icon: const Icon(Icons.refresh),
                        label: Text(l10n.actionRetry),
                      ),
                    ],
                  ),
                if (results != null && results.isEmpty)
                  NoticeBox(
                    key: const ValueKey<String>('productSearchNothing'),
                    message: l10n.onlineSearchNothing,
                    tone: NoticeTone.warning,
                    icon: Icons.search_off,
                  ),
                if (results != null)
                  for (final hit in results)
                    _ProductRow(
                      key: ValueKey<String>('productHit-${hit.barcode}'),
                      product: hit,
                      loading: _choosing == hit.barcode,
                      onTap: _choosing == null ? () => _choose(hit) : null,
                    ),
                if (results != null && results.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(l10n.onlineSearchAttribution, style: muted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    super.key,
    required this.product,
    required this.loading,
    required this.onTap,
  });

  final ProductInfo product;
  final bool loading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pack = product.pack;
    final details = <String>[
      ?product.quantity,
      if (pack.hasSeveralItems) l10n.onlinePackCount(pack.count!),
    ].join(' · ');
    return Semantics(
      button: true,
      label: <String>[
        product.displayName,
        details,
        if (loading) l10n.onlineLoadingDetails,
      ].where((s) => s.isNotEmpty).join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: PanelCard(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        onTap: onTap,
        child: Row(
          children: <Widget>[
            OnlineImage(url: product.thumbnailUrl, width: 64, height: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    product.displayName,
                    style: theme.textTheme.titleSmall,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (details.isNotEmpty || loading) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      loading ? l10n.onlineLoadingDetails : details,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              loading ? Icons.hourglass_top : Icons.add_circle_outline,
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}
