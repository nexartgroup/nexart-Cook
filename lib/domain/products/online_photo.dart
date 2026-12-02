import 'product_info.dart';

/// Ein Foto aus einer offenen Quelle, mit der Namensnennung, die dazugehört.
class OnlinePhoto {
  const OnlinePhoto({
    required this.title,
    required this.thumbnailUrl,
    required this.imageUrl,
    required this.credit,
  });

  final String title;

  /// Kleine Fassung für die Auswahl.
  final String thumbnailUrl;

  /// Fassung, die im Rezept gespeichert wird.
  final String imageUrl;

  /// Urheber, Lizenz, Quelle und Adresse.
  final String credit;

  /// Das Produktfoto von [product], falls die Datenbank eines hat.
  static OnlinePhoto? ofProduct(ProductInfo product) {
    final url = product.imageUrl;
    if (url == null) return null;
    return OnlinePhoto(
      title: product.displayName,
      thumbnailUrl: product.thumbnailUrl ?? url,
      imageUrl: url,
      credit: product.photoCredit,
    );
  }
}
