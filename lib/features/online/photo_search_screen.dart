import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../domain/products/online_photo.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../import/import_widgets.dart';
import 'online_consent.dart';
import 'online_image.dart';

/// Ein ausgewähltes und geladenes Foto samt Namensnennung.
class PickedOnlinePhoto {
  const PickedOnlinePhoto({required this.bytes, required this.credit});

  final Uint8List bytes;
  final String credit;
}

/// Öffnet die Fotosuche; liefert das gewählte Foto oder `null`.
Future<PickedOnlinePhoto?> openPhotoSearch(
  BuildContext context, {
  String initialQuery = '',
}) => Navigator.of(context).push<PickedOnlinePhoto>(
  MaterialPageRoute<PickedOnlinePhoto>(
    builder: (_) => PhotoSearchScreen(initialQuery: initialQuery),
  ),
);

/// Treffer oder Fehler einer der beiden Quellen.
typedef _Found = ({List<OnlinePhoto> photos, Object? error});

/// Fotos zu einem Rezept oder Produkt suchen: Produktfotos aus Open Food Facts
/// und freie Fotos aus Wikimedia Commons, beides ohne Anmeldung.
class PhotoSearchScreen extends StatefulWidget {
  const PhotoSearchScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<PhotoSearchScreen> createState() => _PhotoSearchScreenState();
}

class _PhotoSearchScreenState extends State<PhotoSearchScreen> {
  late final TextEditingController _query = TextEditingController(
    text: widget.initialQuery,
  );
  bool _consented = false;
  bool _busy = false;
  bool _downloading = false;
  int _runId = 0;
  _Found? _products;
  _Found? _commons;

  @override
  void dispose() {
    _runId++;
    _query.dispose();
    super.dispose();
  }

  bool get _canSearch =>
      !_busy && !_downloading && _query.text.trim().length >= 2;

  static Future<_Found> _guard(Future<List<OnlinePhoto>> Function() job) async {
    try {
      return (photos: await job(), error: null);
    } on Object catch (e) {
      return (photos: const <OnlinePhoto>[], error: e);
    }
  }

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
      _products = null;
      _commons = null;
    });
    final found = await Future.wait(<Future<_Found>>[
      _guard(() async {
        final products = await services.productSearch.search(query);
        return <OnlinePhoto>[
          for (final p in products) ?OnlinePhoto.ofProduct(p),
        ];
      }),
      _guard(() => services.commonsSearch.search(query)),
    ]);
    if (id != _runId || !mounted) return;
    setState(() {
      _busy = false;
      _products = found[0];
      _commons = found[1];
    });
  }

  void _cancel() {
    _runId++;
    setState(() {
      _busy = false;
      _downloading = false;
    });
  }

  Future<void> _open(OnlinePhoto photo) async {
    if (_downloading) return;
    final use = await showDialog<bool>(
      context: context,
      builder: (context) => _PhotoDialog(photo: photo),
    );
    if (use != true || !mounted) return;
    final fetcher = context.read<AppServices>().imageFetcher;
    final id = ++_runId;
    setState(() => _downloading = true);
    try {
      final bytes = await fetcher.fetch(photo.imageUrl);
      if (id != _runId || !mounted) return;
      Navigator.pop(
        context,
        PickedOnlinePhoto(bytes: bytes, credit: photo.credit),
      );
    } on Object catch (e) {
      if (id != _runId || !mounted) return;
      setState(() => _downloading = false);
      showSnack(context, errorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.35,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.onlinePhotoTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                TextField(
                  key: const ValueKey<String>('photoSearchQuery'),
                  controller: _query,
                  autofocus: widget.initialQuery.isEmpty,
                  textInputAction: TextInputAction.search,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: l10n.onlinePhotoLabel,
                    hintText: l10n.onlinePhotoHint,
                    prefixIcon: const Icon(Icons.image_search),
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => unawaited(_search()),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const ValueKey<String>('photoSearchRun'),
                  onPressed: _canSearch ? _search : null,
                  icon: const Icon(Icons.search),
                  label: Text(l10n.onlineSearchRun),
                ),
                const SizedBox(height: 6),
                Text(l10n.onlinePhotoPrivacy, style: muted),
                const SizedBox(height: 12),
                if (_busy)
                  ImportProgressCard(
                    message: l10n.onlinePhotoSearching,
                    onCancel: _cancel,
                  ),
                if (_downloading)
                  ImportProgressCard(
                    message: l10n.onlinePhotoDownloading,
                    onCancel: _cancel,
                  ),
                if (_products != null)
                  ..._section(
                    context,
                    l10n.onlinePhotoSectionProducts,
                    _products!,
                    'photoProduct',
                  ),
                if (_commons != null)
                  ..._section(
                    context,
                    l10n.onlinePhotoSectionCommons,
                    _commons!,
                    'photoCommons',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _section(
    BuildContext context,
    String title,
    _Found found,
    String idPrefix,
  ) {
    final l10n = context.l10n;
    final error = found.error;
    return <Widget>[
      SectionTitle(title, padding: const EdgeInsets.fromLTRB(4, 12, 4, 8)),
      if (error != null)
        ImportNotice(message: errorMessage(context, error))
      else if (found.photos.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(l10n.onlinePhotoNone),
        )
      else
        LayoutBuilder(
          builder: (context, constraints) => GridView.count(
            crossAxisCount: (constraints.maxWidth / 130).floor().clamp(2, 4),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: <Widget>[
              for (var i = 0; i < found.photos.length; i++)
                _PhotoTile(
                  key: ValueKey<String>('$idPrefix-$i'),
                  photo: found.photos[i],
                  onTap: _downloading ? null : () => _open(found.photos[i]),
                ),
            ],
          ),
        ),
    ];
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({super.key, required this.photo, required this.onTap});

  final OnlinePhoto photo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: context.l10n.onlinePhotoOpen(photo.title),
    onTap: onTap,
    excludeSemantics: true,
    child: Tooltip(
      message: photo.title,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: OnlineImage(url: photo.thumbnailUrl),
      ),
    ),
  );
}

/// Größere Ansicht mit Namensnennung vor der Übernahme.
class _PhotoDialog extends StatelessWidget {
  const _PhotoDialog({required this.photo});

  final OnlinePhoto photo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(photo.title, maxLines: 3, overflow: TextOverflow.ellipsis),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          OnlineImage(
            url: photo.thumbnailUrl,
            width: 260,
            height: 200,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.onlinePhotoCredit(photo.credit),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('photoUse'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.onlinePhotoUse),
        ),
      ],
    );
  }
}
