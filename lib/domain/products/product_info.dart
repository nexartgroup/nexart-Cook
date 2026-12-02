import '../recipes/ingredient_key.dart';
import 'pack_info.dart';

/// Was eine Produktdatenbank zu einem Produkt weiß.
class ProductInfo {
  const ProductInfo({
    required this.barcode,
    required this.name,
    this.brand,
    this.quantity,
    this.genericName,
    this.ingredientsText,
    this.imageUrl,
    this.thumbnailUrl,
    this.categories = const <String>[],
    this.otherBrands = const <String>[],
    this.source = openFoodFacts,
  });

  static const String openFoodFacts = 'Open Food Facts';

  /// Lizenz der Produktfotos bei Open Food Facts.
  static const String photoLicense = 'CC BY-SA 3.0';

  final String barcode;
  final String name;
  final String? brand;

  /// Füllmenge wie auf der Packung ("250 g", "2 x 38 g").
  final String? quantity;

  /// Allgemeine Bezeichnung ("Würzmischung für Spaghetti Bolognese").
  final String? genericName;

  /// Zutatenliste des Produkts selbst (nicht die Zutaten, die man dazu braucht).
  final String? ingredientsText;

  /// Foto der Vorderseite (groß) und eine kleine Fassung für Listen.
  final String? imageUrl;
  final String? thumbnailUrl;

  /// Kategorien der Datenbank, z. B. `en:pizzas`.
  final List<String> categories;

  /// Weitere Marken oder Produktlinien ("La Mia Familia"), für die Suche.
  final List<String> otherBrands;
  final String source;

  /// Stückzahl und Gewicht laut Mengenangabe.
  PackInfo get pack => PackInfo.parse(quantity);

  bool get isFrozen => categories.contains('en:frozen-foods');

  /// Seite des Produkts bei Open Food Facts (für die Namensnennung).
  String get pageUrl => 'https://world.openfoodfacts.org/product/$barcode';

  /// Namensnennung, die zum Produktfoto gehört.
  String get photoCredit => '$openFoodFacts, $photoLicense, $pageUrl';

  /// Marke und Name, ohne die Marke doppelt zu nennen.
  String get displayName {
    final b = brand?.trim() ?? '';
    final n = name.trim();
    if (b.isEmpty) return n;
    if (n.isEmpty) return b;
    final haystack = IngredientKey.normalizeText(n);
    if (haystack.contains(IngredientKey.normalizeText(b))) return n;
    return '$b $n';
  }

  /// Ergänzt fehlende Angaben aus [other] (z. B. dem Suchtreffer).
  ProductInfo completedBy(ProductInfo other) => ProductInfo(
    barcode: barcode,
    name: name,
    brand: brand ?? other.brand,
    quantity: quantity ?? other.quantity,
    genericName: genericName ?? other.genericName,
    ingredientsText: ingredientsText ?? other.ingredientsText,
    imageUrl: imageUrl ?? other.imageUrl,
    thumbnailUrl: thumbnailUrl ?? other.thumbnailUrl,
    categories: categories.isEmpty ? other.categories : categories,
    otherBrands: otherBrands.isEmpty ? other.otherBrands : otherBrands,
    source: source,
  );

  /// Liest die Antwort von `api/v2/product/<code>.json` bei Open Food Facts.
  /// Gibt `null` zurück, wenn das Produkt nicht gefunden wurde oder keinen
  /// brauchbaren Namen hat. Deutsche Felder haben Vorrang.
  static ProductInfo? fromOpenFoodFacts(Map<String, Object?> json) {
    final status = json['status'];
    final product = json['product'];
    if (status is num && status != 1) return null;
    if (product is! Map<String, Object?>) return null;
    final code = (json['code'] ?? product['code'])?.toString() ?? '';
    final brands = _text(product, 'brands')?.split(',') ?? const <String>[];
    return _fromFields(product, code, <String>[
      for (final b in brands) b.trim(),
    ]);
  }

  /// Liest einen Treffer der Namenssuche (search.openfoodfacts.org). Dort ist
  /// `brands` eine Liste von Schlagworten wie `xx:dr-oetker`.
  static ProductInfo? fromSearchHit(Map<String, Object?> hit) {
    final code = hit['code']?.toString().trim() ?? '';
    if (code.isEmpty) return null;
    final raw = hit['brands'];
    final tags = raw is List
        ? raw.whereType<String>()
        : (raw is String ? raw.split(',') : const <String>[]);
    return _fromFields(hit, code, <String>[
      for (final tag in tags) _brandOfTag(tag),
    ]);
  }

  static ProductInfo? _fromFields(
    Map<String, Object?> product,
    String code,
    List<String> allBrands,
  ) {
    final brands = <String>[
      for (final b in allBrands)
        if (b.isNotEmpty) b,
    ];
    String? text(String key) => _text(product, key);
    final name =
        text('product_name_de') ??
        text('product_name') ??
        text('generic_name_de') ??
        text('generic_name');
    if (name == null) return null;
    final tags = product['categories_tags'];
    return ProductInfo(
      barcode: code,
      name: name,
      brand: brands.isEmpty ? null : brands.first,
      otherBrands: brands.length < 2 ? const <String>[] : brands.sublist(1),
      quantity: text('quantity'),
      genericName: text('generic_name_de') ?? text('generic_name'),
      ingredientsText: text('ingredients_text_de') ?? text('ingredients_text'),
      imageUrl: text('image_front_url'),
      thumbnailUrl: text('image_front_small_url') ?? text('image_front_url'),
      categories: tags is List
          ? tags.whereType<String>().toList(growable: false)
          : const <String>[],
    );
  }

  static String? _text(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is! String) return null;
    final cleaned = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  /// `xx:dr-oetker` wird zu `Dr Oetker`, `xx:La Mia Familia` bleibt so.
  static String _brandOfTag(String tag) {
    final value = tag.trim().replaceFirst(RegExp(r'^[a-z]{2}:'), '');
    if (value != value.toLowerCase()) return value;
    return value
        .split('-')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
