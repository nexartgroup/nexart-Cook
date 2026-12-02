import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/image_fetcher.dart';
import '../../data/services/platform_services.dart';
import '../../data/services/product_lookup.dart';
import '../../domain/models/shopping.dart';
import '../../domain/products/barcode.dart';
import '../../domain/products/product_info.dart';
import '../../domain/products/product_recipe_builder.dart';
import '../../domain/products/product_text_analyzer.dart';
import '../../domain/recipes/ingredient_key.dart';
import '../../domain/units/quantity.dart';
import '../../domain/units/unit_def.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/settings_controller.dart';
import '../../state/shopping_controller.dart';
import '../online/online_image.dart';
import '../online/product_search_screen.dart';
import 'import_flow.dart';
import 'import_widgets.dart';

enum _Side { front, back }

/// Bereich des Bildschirms, in dem eine Aktion läuft oder ein Fehler erscheint.
enum _Area { barcode, photos, recipe }

/// Importweg "Produkt": das Produkt online nach Namen suchen, den Strichcode
/// fotografieren (Kamera-App des Telefons, keine Kamera-Berechtigung; gelesen
/// wird auf dem Gerät) oder eintippen und bei Open Food Facts nachschlagen, dazu
/// Fotos von Vorder- und Rückseite der Packung (Texterkennung auf dem Gerät).
/// Daraus entsteht ein Rezept: die Packung als Zutat, die Zutaten, die man laut
/// Packung braucht, und die Zubereitung mit Timern, dazu das Produktfoto. Das
/// Rezept wird nie automatisch gespeichert, sondern im Editor geprüft.
///
/// Das Internet brauchen nur Suche und Nachschlagen (gesendet werden Suchwörter
/// bzw. die Nummer, nach ausdrücklicher Zustimmung) und das Laden des
/// Produktfotos. Eigene Fotos und ihr Text bleiben auf dem Gerät.
class ImportProductScreen extends StatefulWidget {
  const ImportProductScreen({super.key, this.initialProduct});

  /// Bereits gefundenes Produkt (aus der Online-Suche).
  final ProductInfo? initialProduct;

  @override
  State<ImportProductScreen> createState() => _ImportProductScreenState();
}

class _ImportProductScreenState extends State<ImportProductScreen> {
  final TextEditingController _number = TextEditingController();
  final TextEditingController _name = TextEditingController();

  /// Der Benutzer hat den Namen selbst geändert; Vorschläge überschreiben ihn
  /// dann nicht mehr.
  bool _nameEdited = false;
  bool _settingText = false;

  /// In diesem Bildschirm wurde dem Nachschlagen schon zugestimmt.
  bool _consented = false;

  ProductInfo? _product;

  /// Das Produkt kommt aus der Namenssuche: Dann steht es mit dem Knopf zum
  /// Anlegen oben, und Strichcode und Fotos folgen darunter.
  bool _fromSearch = false;
  bool _notFound = false;
  String _frontText = '';
  String _backText = '';
  bool _frontSeen = false;
  bool _backSeen = false;

  _Area? _busyArea;
  String _busyMessage = '';
  int _runId = 0;
  Object? _error;
  _Area? _errorArea;

  @override
  void initState() {
    super.initState();
    _number.addListener(_onNumberChanged);
    _name.addListener(_onNameChanged);
    final product = widget.initialProduct;
    if (product != null) {
      _product = product;
      _fromSearch = true;
      _settingText = true;
      _number.text = product.barcode;
      _name.text = product.displayName;
      _settingText = false;
    }
  }

  @override
  void dispose() {
    _runId++;
    _number.removeListener(_onNumberChanged);
    _name.removeListener(_onNameChanged);
    _number.dispose();
    _name.dispose();
    super.dispose();
  }

  bool get _busy => _busyArea != null;

  void _onNumberChanged() {
    if (_settingText) return;
    // Eine andere Nummer: das gezeigte Produkt gehört nicht mehr dazu.
    setState(() {
      _product = null;
      _fromSearch = false;
      _notFound = false;
      if (_errorArea == _Area.barcode) _error = null;
    });
    _refreshName();
  }

  void _onNameChanged() {
    if (!_settingText) _nameEdited = _name.text.trim().isNotEmpty;
    setState(() {});
  }

  void _setNumber(String text) {
    _settingText = true;
    _number.text = text;
    _settingText = false;
  }

  /// Schlägt dem Benutzer einen Namen vor, solange er keinen eigenen eingetippt
  /// hat: der aus der Datenbank, sonst der aus dem Text der Vorderseite.
  void _refreshName() {
    if (_nameEdited) return;
    final suggestion =
        _product?.displayName ?? ProductTextAnalyzer.guessName(_frontText);
    if (_name.text == suggestion) return;
    _settingText = true;
    _name.text = suggestion;
    _settingText = false;
    if (mounted) setState(() {});
  }

  void _fail(Object error, _Area area) {
    setState(() {
      _busyArea = null;
      _error = error;
      _errorArea = area;
    });
  }

  void _cancel() {
    _runId++;
    setState(() => _busyArea = null);
    showSnack(context, context.l10n.importCancelled);
  }

  // --- Suche nach Namen ----------------------------------------------------

  Future<void> _searchOnline() async {
    final product = await openProductSearch(
      context,
      initialQuery: _nameEdited ? _name.text.trim() : '',
    );
    if (product == null || !mounted) return;
    _runId++;
    _nameEdited = false;
    _setNumber(product.barcode);
    setState(() {
      _busyArea = null;
      _error = null;
      _product = product;
      _fromSearch = true;
      _notFound = false;
    });
    _refreshName();
  }

  // --- Strichcode ----------------------------------------------------------

  /// Foto des Strichcodes: Kamera-App oder Galerie, gelesen auf dem Gerät.
  Future<void> _readBarcodePhoto(ImageSourceKind kind) async {
    final services = context.read<AppServices>();
    setState(() => _error = null);
    final PickedFile? photo;
    try {
      photo = await services.files.pickImage(kind);
    } catch (e) {
      if (mounted) _fail(e, _Area.barcode);
      return;
    }
    if (photo == null || !mounted) return;
    final picked = photo;
    final id = ++_runId;
    setState(() {
      _busyArea = _Area.barcode;
      _busyMessage = context.l10n.productProgressBarcode;
      _error = null;
    });
    final String code;
    try {
      code = await services.productImporter.readBarcode(picked.bytes);
    } catch (e) {
      if (id != _runId || !mounted) return;
      _fail(e, _Area.barcode);
      return;
    }
    if (id != _runId || !mounted) return;
    setState(() {
      _busyArea = null;
      _product = null;
      _notFound = false;
    });
    _setNumber(code);
    _refreshName();
    await _lookup(code);
  }

  Future<void> _lookupFromField() async {
    final code = Barcode.normalize(_number.text);
    FocusScope.of(context).unfocus();
    if (code == null) {
      _fail(
        const ProductLookupException(ProductLookupError.invalidBarcode),
        _Area.barcode,
      );
      return;
    }
    _setNumber(code);
    await _lookup(code);
  }

  Future<void> _lookup(String code) async {
    if (!await _ensureConsent(code)) return;
    if (!mounted) return;
    final importer = context.read<AppServices>().productImporter;
    final id = ++_runId;
    setState(() {
      _busyArea = _Area.barcode;
      _busyMessage = context.l10n.productProgressLookup;
      _error = null;
      _product = null;
      _fromSearch = false;
      _notFound = false;
    });
    try {
      final info = await importer.lookup(code);
      if (id != _runId || !mounted) return;
      setState(() {
        _busyArea = null;
        _product = info;
        _notFound = info == null;
      });
      _refreshName();
    } catch (e) {
      if (id != _runId || !mounted) return;
      _fail(e, _Area.barcode);
    }
  }

  /// Fragt vor dem Nachschlagen nach (außer die Zustimmung gilt dauerhaft).
  Future<bool> _ensureConsent(String code) async {
    final settings = context.read<SettingsController>();
    if (settings.productLookupConsent || _consented) return true;
    final l10n = context.l10n;
    final result = await showConsentDialog(
      context,
      title: l10n.productConsentTitle,
      message: l10n.productConsentMessage(code),
      rememberLabel: l10n.productConsentRemember,
      confirmLabel: l10n.productConsentConfirm,
      rememberKey: const ValueKey<String>('productConsentRemember'),
      confirmKey: const ValueKey<String>('productConsentConfirm'),
    );
    if (!mounted || result == null) return false;
    _consented = true;
    if (result.remember) {
      try {
        await settings.setProductLookupConsent(true);
      } catch (e) {
        if (mounted) showSnack(context, errorMessage(context, e));
      }
    }
    return mounted;
  }

  // --- Fotos ---------------------------------------------------------------

  Future<void> _pickPhoto(_Side side, ImageSourceKind kind) async {
    final services = context.read<AppServices>();
    final PickedFile? photo;
    try {
      photo = await services.files.pickImage(kind);
    } catch (e) {
      if (mounted) _fail(e, _Area.photos);
      return;
    }
    if (photo == null || !mounted) return;
    final picked = photo;
    final id = ++_runId;
    setState(() {
      _busyArea = _Area.photos;
      _busyMessage = context.l10n.productProgressPhoto;
      _error = null;
    });
    try {
      final result = await services.productImporter.readPhoto(picked.bytes);
      if (id != _runId || !mounted) return;
      setState(() {
        _busyArea = null;
        if (side == _Side.front) {
          _frontText = result.text;
          _frontSeen = true;
        } else {
          _backText = result.text;
          _backSeen = true;
        }
      });
      _refreshName();
      await _useBarcodeFromPhoto(result.barcode);
    } catch (e) {
      if (id != _runId || !mounted) return;
      _fail(e, _Area.photos);
    }
  }

  /// Hat das Foto einen Strichcode geliefert und gibt es noch keine Nummer,
  /// wird sie übernommen und, wenn der Benutzer dauerhaft zugestimmt hat, gleich
  /// nachgeschlagen. Sonst genügt ein Hinweis: gesendet wird nur auf Wunsch.
  Future<void> _useBarcodeFromPhoto(String? code) async {
    if (code == null || !mounted) return;
    if (Barcode.normalize(_number.text) != null) return;
    _setNumber(code);
    showSnack(context, context.l10n.productBarcodeInPhoto(code));
    if (context.read<SettingsController>().productLookupConsent) {
      await _lookup(code);
    }
  }

  void _removePhoto(_Side side) {
    setState(() {
      if (side == _Side.front) {
        _frontText = '';
        _frontSeen = false;
      } else {
        _backText = '';
        _backSeen = false;
      }
    });
    _refreshName();
  }

  // --- Ergebnis ------------------------------------------------------------

  bool get _hasAnything =>
      _product != null ||
      _frontSeen ||
      _backSeen ||
      _name.text.trim().isNotEmpty;

  Future<void> _create() async {
    final l10n = context.l10n;
    final services = context.read<AppServices>();
    final product = _product;
    final hasPhotos =
        _frontText.trim().isNotEmpty || _backText.trim().isNotEmpty;
    final draft = const ProductRecipeBuilder().build(
      product: product,
      frontText: _frontText,
      backText: _backText,
      nameOverride: _name.text,
      source: product != null
          ? l10n.productDraftSourceOff(product.barcode)
          : (hasPhotos ? l10n.productDraftSourcePhoto : null),
      texts: ProductDraftTexts(
        missingStep: l10n.productDraftMissingStep,
        servingsNote: l10n.productDraftServings,
        ingredientsNote: l10n.productDraftIngredients,
      ),
    );
    final recipe = draft.toRecipe(now: services.clock.now());
    final url = product?.imageUrl;
    Uint8List? image;
    if (url != null) {
      final id = ++_runId;
      setState(() {
        _busyArea = _Area.recipe;
        _busyMessage = l10n.onlineProductPhotoLoading;
        _error = null;
      });
      try {
        image = await services.imageFetcher.fetch(url);
      } on ImageFetchException {
        if (mounted && id == _runId) {
          showSnack(context, l10n.onlineProductPhotoFailed);
        }
      }
      if (id != _runId || !mounted) return;
      setState(() => _busyArea = null);
    }
    await openImportedRecipe(
      context,
      ImportOutcome(
        recipe: recipe,
        warnings: draft.warnings,
        image: image,
        imageCredit: image == null ? null : product!.photoCredit,
      ),
    );
  }

  /// Legt eine Packung des Produkts in den Vorrat (eine bereits vorhandene
  /// gleichnamige Packung wird um eins erhöht).
  Future<void> _toPantry() async {
    final shopping = context.read<ShoppingController>();
    final name = (_product?.displayName ?? _name.text).trim();
    if (name.isEmpty) return;
    final key = IngredientKey.of(name);
    PantryItem? existing;
    for (final item in shopping.pantry) {
      if (!item.isPurchase &&
          item.quantity.unitId == UnitIds.pack &&
          IngredientKey.of(item.name) == key) {
        existing = item;
        break;
      }
    }
    try {
      await shopping.savePantryItem(
        id: existing?.id,
        name: name,
        quantity: Quantity((existing?.quantity.amount ?? 0) + 1, UnitIds.pack),
      );
    } catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
      return;
    }
    if (mounted) showSnack(context, context.l10n.productPantrySaved(name));
  }

  // --- Oberfläche ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final analysis = ProductRecipeBuilder.analyze(
      frontText: _frontText,
      backText: _backText,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.productScreenTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                if (!_fromSearch) ...<Widget>[
                  ImportIntro(
                    text: l10n.productIntro,
                    icon: Icons.qr_code_scanner,
                  ),
                  const SizedBox(height: 16),
                ],
                _buildSearchCard(context),
                const SizedBox(height: 12),
                if (_fromSearch) ...<Widget>[
                  ..._recipeSection(context, analysis),
                  const SizedBox(height: 12),
                  ..._photosSection(context),
                  const SizedBox(height: 12),
                  ..._barcodeSection(context),
                ] else ...<Widget>[
                  ..._barcodeSection(context),
                  const SizedBox(height: 12),
                  ..._photosSection(context),
                  const SizedBox(height: 12),
                  ..._recipeSection(context, analysis),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _barcodeSection(BuildContext context) => <Widget>[
    _buildBarcodeCard(context),
    _buildStatus(context, _Area.barcode),
  ];

  List<Widget> _photosSection(BuildContext context) => <Widget>[
    _buildPhotosCard(context),
    _buildStatus(context, _Area.photos),
  ];

  List<Widget> _recipeSection(BuildContext context, ProductAnalysis analysis) =>
      <Widget>[
        _buildRecipeCard(context, analysis),
        _buildStatus(context, _Area.recipe),
      ];

  Widget _buildSearchCard(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionTitle(
            l10n.onlineProductCardTitle,
            padding: const EdgeInsets.only(bottom: 6),
          ),
          if (_fromSearch && _product != null)
            _FoundProduct(product: _product!)
          else
            Text(
              l10n.onlineProductCardText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            key: const ValueKey<String>('importProductSearch'),
            onPressed: _busy ? null : _searchOnline,
            icon: const Icon(Icons.travel_explore),
            label: Text(l10n.onlineProductCardButton),
          ),
        ],
      ),
    );
  }

  Widget _buildBarcodeCard(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final canLookup = !_busy && Barcode.digitsOf(_number.text).length >= 8;
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionTitle(
            l10n.productSectionBarcode,
            padding: const EdgeInsets.only(bottom: 10),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey<String>('importProductBarcodeCamera'),
                  onPressed: _busy
                      ? null
                      : () => _readBarcodePhoto(ImageSourceKind.camera),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(l10n.productBarcodeCamera),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                key: const ValueKey<String>('importProductBarcodeGallery'),
                tooltip: l10n.productBarcodeGallery,
                onPressed: _busy
                    ? null
                    : () => _readBarcodePhoto(ImageSourceKind.gallery),
                icon: const Icon(Icons.photo_library_outlined),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.productBarcodeTip,
            style: theme.textTheme.bodySmall?.copyWith(
              color: muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey<String>('importProductNumber'),
            controller: _number,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.search,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
              LengthLimitingTextInputFormatter(20),
            ],
            onSubmitted: (_) {
              if (canLookup) unawaited(_lookupFromField());
            },
            decoration: InputDecoration(
              labelText: l10n.productNumberLabel,
              hintText: l10n.productNumberHint,
              prefixIcon: const Icon(Icons.pin_outlined),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            key: const ValueKey<String>('importProductLookup'),
            onPressed: canLookup ? _lookupFromField : null,
            icon: const Icon(Icons.search),
            label: Text(l10n.productLookup),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.productLookupPrivacy,
            style: theme.textTheme.bodySmall?.copyWith(
              color: muted,
              height: 1.35,
            ),
          ),
          if (_product != null && !_fromSearch) ...<Widget>[
            const SizedBox(height: 12),
            _FoundProduct(product: _product!),
          ],
          if (_notFound) ...<Widget>[
            const SizedBox(height: 12),
            NoticeBox(
              key: const ValueKey<String>('importProductNotFound'),
              message: l10n.productNotFound,
              tone: NoticeTone.warning,
              icon: Icons.search_off,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhotosCard(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionTitle(
            l10n.productSectionPhotos,
            padding: const EdgeInsets.only(bottom: 6),
          ),
          _PhotoRow(
            idPrefix: 'importProductFront',
            title: l10n.productPhotoFront,
            hint: l10n.productPhotoFrontHint,
            status: _photoStatus(_frontText, _frontSeen),
            hasPhoto: _frontSeen,
            cameraLabel: l10n.productFrontCamera,
            galleryLabel: l10n.productFrontGallery,
            removeLabel: l10n.productFrontRemove,
            enabled: !_busy,
            onPick: (kind) => _pickPhoto(_Side.front, kind),
            onRemove: () => _removePhoto(_Side.front),
          ),
          const Divider(height: 20),
          _PhotoRow(
            idPrefix: 'importProductBack',
            title: l10n.productPhotoBack,
            hint: l10n.productPhotoBackHint,
            status: _photoStatus(_backText, _backSeen),
            hasPhoto: _backSeen,
            cameraLabel: l10n.productBackCamera,
            galleryLabel: l10n.productBackGallery,
            removeLabel: l10n.productBackRemove,
            enabled: !_busy,
            onPick: (kind) => _pickPhoto(_Side.back, kind),
            onRemove: () => _removePhoto(_Side.back),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.productPhotosTip,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  String _photoStatus(String text, bool seen) {
    final l10n = context.l10n;
    if (!seen) return l10n.productPhotoNone;
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).length;
    return lines == 0
        ? l10n.productPhotoOnlyCode
        : l10n.productPhotoRead(lines);
  }

  Widget _buildRecipeCard(BuildContext context, ProductAnalysis analysis) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final canCreate = _hasAnything && !_busy;
    final canPantry =
        !_busy && (_product != null || _name.text.trim().isNotEmpty);
    final hasText = _backSeen || _frontSeen;
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionTitle(
            l10n.productSectionRecipe,
            padding: const EdgeInsets.only(bottom: 10),
          ),
          TextField(
            key: const ValueKey<String>('importProductName'),
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.productNameLabel,
              hintText: l10n.productNameHint,
              prefixIcon: const Icon(Icons.restaurant_menu),
            ),
          ),
          if (hasText || _product != null) ...<Widget>[
            const SizedBox(height: 12),
            _SummaryLine(
              key: const ValueKey<String>('importProductSteps'),
              ok: analysis.steps.isNotEmpty,
              text: analysis.steps.isNotEmpty
                  ? l10n.productStepsFound(analysis.steps.length)
                  : l10n.productStepsMissing,
            ),
          ],
          if (hasText) ...<Widget>[
            const SizedBox(height: 6),
            _SummaryLine(
              key: const ValueKey<String>('importProductNeeds'),
              ok: analysis.needs.isNotEmpty,
              text: analysis.needs.isNotEmpty
                  ? l10n.productNeedsFound(analysis.needs.length)
                  : l10n.productNeedsNone,
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const ValueKey<String>('importProductCreate'),
            onPressed: canCreate ? _create : null,
            icon: const Icon(Icons.edit_note),
            label: Text(l10n.productCreate),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey<String>('importProductPantry'),
            onPressed: canPantry ? _toPantry : null,
            icon: const Icon(Icons.kitchen_outlined),
            label: Text(l10n.productToPantry),
          ),
          if (!_hasAnything) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              l10n.productNothingYet,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Fortschritt oder Fehler der Aktion in [area], direkt unter ihrer Karte.
  Widget _buildStatus(BuildContext context, _Area area) {
    final l10n = context.l10n;
    if (_busyArea == area) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ImportProgressCard(message: _busyMessage, onCancel: _cancel),
      );
    }
    final error = _error;
    if (error != null && _errorArea == area) {
      final canRetry =
          error is ProductLookupException &&
          error.error != ProductLookupError.invalidBarcode &&
          Barcode.normalize(_number.text) != null;
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ImportNotice(
          message: errorMessage(context, error),
          tip: null,
          actions: <Widget>[
            if (canRetry)
              OutlinedButton.icon(
                key: const ValueKey<String>('importProductRetry'),
                onPressed: _lookupFromField,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.actionRetry),
              ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Das gefundene Produkt mit Quellenangabe.
class _FoundProduct extends StatelessWidget {
  const _FoundProduct({required this.product});

  final ProductInfo product;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pack = product.pack;
    final details = <String>[
      ?product.quantity,
      if (pack.hasSeveralItems) l10n.onlinePackCount(pack.count!),
      if (product.genericName != null && product.genericName != product.name)
        product.genericName!,
    ];
    return PanelCard(
      key: const ValueKey<String>('importProductFound'),
      tone: PanelTone.ok,
      semanticLabel: product.displayName,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (product.thumbnailUrl != null)
            OnlineImage(url: product.thumbnailUrl, width: 64, height: 64)
          else
            ExcludeSemantics(
              child: Icon(Icons.check_circle_outline, color: context.nex.ok),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(product.displayName, style: theme.textTheme.titleMedium),
                if (details.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(details.join(' · '), style: theme.textTheme.bodyMedium),
                ],
                const SizedBox(height: 4),
                Text(
                  l10n.productFoundSource,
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

/// Eine Seite der Packung: Titel, Stand und die Knöpfe für Kamera, Galerie und
/// Entfernen.
class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.idPrefix,
    required this.title,
    required this.hint,
    required this.status,
    required this.hasPhoto,
    required this.cameraLabel,
    required this.galleryLabel,
    required this.removeLabel,
    required this.enabled,
    required this.onPick,
    required this.onRemove,
  });

  final String idPrefix;
  final String title;
  final String hint;
  final String status;
  final bool hasPhoto;
  final String cameraLabel;
  final String galleryLabel;
  final String removeLabel;
  final bool enabled;
  final void Function(ImageSourceKind kind) onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Semantics(
            container: true,
            label: '$title, $status',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 2, right: 4),
                      child: Icon(
                        hasPhoto
                            ? Icons.check_circle_outline
                            : Icons.photo_camera_outlined,
                        size: 16,
                        color: muted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        hasPhoto ? status : '$status · $hint',
                        key: ValueKey<String>('${idPrefix}Status'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        IconButton.filledTonal(
          key: ValueKey<String>('${idPrefix}Camera'),
          tooltip: cameraLabel,
          onPressed: enabled ? () => onPick(ImageSourceKind.camera) : null,
          icon: const Icon(Icons.photo_camera),
        ),
        IconButton.outlined(
          key: ValueKey<String>('${idPrefix}Gallery'),
          tooltip: galleryLabel,
          onPressed: enabled ? () => onPick(ImageSourceKind.gallery) : null,
          icon: const Icon(Icons.photo_library_outlined),
        ),
        if (hasPhoto)
          IconButton(
            key: ValueKey<String>('${idPrefix}Remove'),
            tooltip: removeLabel,
            onPressed: enabled ? onRemove : null,
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }
}

/// Eine Zeile der Zusammenfassung: Symbol und Text, nie nur Farbe.
class _SummaryLine extends StatelessWidget {
  const _SummaryLine({super.key, required this.ok, required this.text});

  final bool ok;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ExcludeSemantics(
          child: Icon(
            ok ? Icons.check_circle_outline : Icons.info_outline,
            size: 18,
            color: ok ? context.nex.ok : theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.3),
          ),
        ),
      ],
    );
  }
}
