import '../recipes/ingredient_key.dart';

/// Was eine Produktdatenbank zu einem Strichcode weiß.
class ProductInfo {
  const ProductInfo({
    required this.barcode,
    required this.name,
    this.brand,
    this.quantity,
    this.genericName,
    this.ingredientsText,
    this.source = openFoodFacts,
  });

  static const String openFoodFacts = 'Open Food Facts';

  final String barcode;
  final String name;
  final String? brand;

  /// Füllmenge wie auf der Packung ("250 g", "2 x 38 g").
  final String? quantity;

  /// Allgemeine Bezeichnung ("Würzmischung für Spaghetti Bolognese").
  final String? genericName;

  /// Zutatenliste des Produkts selbst (nicht die Zutaten, die man dazu braucht).
  final String? ingredientsText;
  final String source;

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

  /// Liest die Antwort von `api/v2/product/<code>.json` bei Open Food Facts.
  /// Gibt `null` zurück, wenn das Produkt nicht gefunden wurde oder keinen
  /// brauchbaren Namen hat. Deutsche Felder haben Vorrang.
  static ProductInfo? fromOpenFoodFacts(Map<String, Object?> json) {
    final status = json['status'];
    final product = json['product'];
    if (status is num && status != 1) return null;
    if (product is! Map<String, Object?>) return null;
    String? text(String key) {
      final value = product[key];
      if (value is! String) return null;
      final cleaned = value.replaceAll(RegExp(r'\s+'), ' ').trim();
      return cleaned.isEmpty ? null : cleaned;
    }

    final name =
        text('product_name_de') ??
        text('product_name') ??
        text('generic_name_de') ??
        text('generic_name');
    if (name == null) return null;
    final code = (json['code'] ?? product['code'])?.toString() ?? '';
    final brands = text('brands');
    return ProductInfo(
      barcode: code,
      name: name,
      brand: brands?.split(',').first.trim(),
      quantity: text('quantity'),
      genericName: text('generic_name_de') ?? text('generic_name'),
      ingredientsText: text('ingredients_text_de') ?? text('ingredients_text'),
    );
  }
}
