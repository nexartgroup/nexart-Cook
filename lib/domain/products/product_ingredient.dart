import '../models/catalog.dart';
import '../recipes/category_guesser.dart';
import '../units/conversion_info.dart';
import '../units/unit_def.dart';
import 'product_info.dart';

/// Was aus einem Produkt eine Zutat, einen Einkaufsartikel oder einen
/// Vorratseintrag macht: Name, eine Packung als Menge, Warengruppe und das
/// Packungsgewicht als Umrechnung.
class ProductIngredient {
  const ProductIngredient({
    required this.name,
    required this.categoryId,
    this.amount = 1,
    this.unitId = UnitIds.pack,
    this.conversion,
    this.note,
  });

  factory ProductIngredient.of(ProductInfo product) {
    final name = product.displayName;
    final grams = product.pack.totalGrams;
    return ProductIngredient(
      name: name,
      categoryId: _categoryOf(product, name),
      conversion: grams == null || grams <= 0
          ? null
          : ConversionInfo(<String, double>{UnitIds.pack: grams}),
      note: product.quantity,
    );
  }

  final String name;
  final String categoryId;
  final double amount;
  final String unitId;
  final ConversionInfo? conversion;

  /// Mengenangabe der Packung ("2 x 340 g").
  final String? note;

  static String _categoryOf(ProductInfo product, String name) {
    if (product.isFrozen) return FoodCategory.frozen;
    const categories = <String, String>{
      'en:beverages': FoodCategory.beverages,
      'en:canned-foods': FoodCategory.canned,
      'en:dairies': FoodCategory.dairy,
    };
    for (final entry in categories.entries) {
      if (product.categories.contains(entry.key)) return entry.value;
    }
    return CategoryGuesser.guess(name);
  }
}
