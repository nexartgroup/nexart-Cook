import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/products/product_info.dart';
import 'package:nexart_cook/domain/products/product_query.dart';

ProductInfo _hit(
  String code,
  String name, {
  List<String> brands = const <String>[],
  String? image,
}) => ProductInfo.fromSearchHit(<String, Object?>{
  'code': code,
  'product_name': name,
  'brands': brands,
  'image_front_small_url': ?image,
})!;

void main() {
  test('Wörter: ohne Füllwörter, klein geschrieben, ohne Doppelte', () {
    expect(ProductQuery('La Mia Familia Vier Käse').terms, <String>[
      'mia',
      'familia',
      'vier',
      'käse',
    ]);
    expect(ProductQuery('  Dr. Oetker  Ristorante ').terms, <String>[
      'oetker',
      'ristorante',
    ]);
    expect(ProductQuery("So wird's gemacht").terms, <String>[
      'so',
      'wirds',
      'gemacht',
    ]);
    // Nur Füllwörter: dann gelten sie.
    expect(ProductQuery('die das').terms, <String>['die', 'das']);
    expect(ProductQuery(' -- ').isEmpty, isTrue);
  });

  test('Abfrage: mindestens zwei Wörter, Zahlen in beiden Schreibweisen', () {
    expect(ProductQuery('mehl').primary, 'mehl');
    expect(ProductQuery('maggi bolognese').primary, 'maggi AND bolognese');
    expect(
      ProductQuery('mia familia vier').primary,
      '(mia AND familia) OR (mia AND (vier OR 4)) OR '
      '(familia AND (vier OR 4))',
    );
    expect(ProductQuery('familia 4').relaxed, 'familia~1 OR (vier OR 4)');
  });

  test('Sonderzeichen der Suchsprache gelangen nicht in die Abfrage', () {
    final query = ProductQuery('pizza (käse) "AND" ~ * : \\ /');
    expect(query.primary, isNot(contains('"')));
    expect(query.primary, isNot(contains('*')));
    expect(query.primary, isNot(contains(':')));
    expect(query.terms, <String>['pizza', 'käse']);
  });

  test('Treffer werden nach passenden Wörtern geordnet', () {
    final query = ProductQuery('La Mia Familia Vier Käse');
    final ranked = query.rank(<ProductInfo>[
      _hit(
        '1',
        'Pizza Mia Grande 4 Formaggi',
        brands: <String>['xx:dr-oetker'],
      ),
      _hit('2', 'Vier Käse Pizza', brands: <String>['xx:edeka']),
      _hit(
        '3',
        'La Famila 4 Käse',
        brands: <String>['xx:dr-oetker', 'xx:La Mia Familia'],
      ),
      _hit('4', 'Mineralwasser'),
      _hit('3', 'La Famila 4 Käse'),
    ]);
    expect(ranked.map((p) => p.barcode), <String>['3', '1', '2']);
    expect(query.scoreOf(ranked.first), 1);
    expect(ranked.first.brand, 'Dr Oetker');
    expect(ranked.first.otherBrands, <String>['La Mia Familia']);
    expect(ranked.first.displayName, 'Dr Oetker La Famila 4 Käse');
  });

  test('Ein Tippfehler zählt fast so viel wie das richtige Wort', () {
    final query = ProductQuery('familia');
    expect(query.scoreOf(_hit('1', 'La Famila')), closeTo(0.8, 1e-9));
    expect(query.scoreOf(_hit('2', 'Familiapizza')), closeTo(0.8, 1e-9));
    expect(query.scoreOf(_hit('3', 'Salami')), 0);
  });

  test('Bei gleich guten Treffern zuerst die mit Foto', () {
    final ranked = ProductQuery('mozzarella').rank(<ProductInfo>[
      _hit('1', 'Mozzarella'),
      _hit('2', 'Mozzarella', image: 'https://images.openfoodfacts.org/2.jpg'),
    ]);
    expect(ranked.map((p) => p.barcode), <String>['2', '1']);
  });

  test('Ohne jeden guten Treffer bleibt die Reihenfolge der Datenbank', () {
    final ranked = ProductQuery(
      'gustavo margherita',
    ).rank(<ProductInfo>[_hit('1', 'Schinken'), _hit('2', 'Salami')]);
    expect(ranked.map((p) => p.barcode), <String>['1', '2']);
  });

  test('Suchtreffer ohne Nummer oder Namen zählen nicht', () {
    expect(ProductInfo.fromSearchHit(<String, Object?>{'code': '1'}), isNull);
    expect(
      ProductInfo.fromSearchHit(<String, Object?>{'product_name': 'x'}),
      isNull,
    );
  });

  test('Kategorien, Fotos und Namensnennung', () {
    final product = ProductInfo.fromSearchHit(<String, Object?>{
      'code': '4001724051473',
      'product_name': 'La Famila 4 Käse',
      'brands': <String>['xx:gut-gunstig'],
      'quantity': '480 g',
      'categories_tags': <String>['en:pizzas', 'en:frozen-foods'],
      'image_front_url': 'https://images.openfoodfacts.org/a.400.jpg',
      'image_front_small_url': 'https://images.openfoodfacts.org/a.200.jpg',
    })!;
    expect(product.isFrozen, isTrue);
    expect(product.brand, 'Gut Gunstig');
    expect(product.thumbnailUrl, endsWith('a.200.jpg'));
    expect(
      product.photoCredit,
      'Open Food Facts, CC BY-SA 3.0, '
      'https://world.openfoodfacts.org/product/4001724051473',
    );
  });
}
