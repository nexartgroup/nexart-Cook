import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/products/barcode.dart';
import 'package:nexart_cook/domain/products/product_info.dart';

void main() {
  group('Barcode', () {
    test('Prüfziffer von EAN-13, EAN-8 und UPC-A', () {
      expect(Barcode.hasValidChecksum('4006381333931'), isTrue);
      expect(Barcode.hasValidChecksum('4006381333932'), isFalse);
      expect(Barcode.hasValidChecksum('96385074'), isTrue);
      expect(Barcode.hasValidChecksum('96385075'), isFalse);
      expect(Barcode.hasValidChecksum('036000291452'), isTrue);
      expect(Barcode.hasValidChecksum('12ab'), isFalse);
      expect(Barcode.hasValidChecksum('1234567'), isFalse);
    });

    test('normalize: Leerzeichen und Striche, UPC-A bekommt eine 0', () {
      expect(Barcode.normalize('4 006381 333931'), '4006381333931');
      expect(Barcode.normalize('4006381-333931'), '4006381333931');
      expect(Barcode.normalize('036000291452'), '0036000291452');
      expect(Barcode.normalize('4006381333932'), isNull);
      expect(Barcode.normalize('12345'), isNull);
      expect(Barcode.normalize(''), isNull);
      expect(Barcode.normalize('40063813339311'), isNull);
    });

    test('findAll liest Nummern aus erkanntem Text', () {
      const text = 'MAGGI fix\nEAN 4 006381 333931\nwww.maggi.de\n96385074';
      expect(Barcode.findAll(text), <String>['4006381333931', '96385074']);
    });

    test('findAll findet die Nummer auch hinter weiteren Ziffern', () {
      expect(Barcode.findAll('Art.-Nr. 12 4006381333931'), <String>[
        '4006381333931',
      ]);
    });

    test('findAll ignoriert Zahlen ohne gültige Prüfziffer und Doppelte', () {
      expect(Barcode.findAll('Charge 20261231 1234567890123'), isEmpty);
      expect(
        Barcode.findAll('4006381333931 und noch einmal 4006381333931'),
        <String>['4006381333931'],
      );
      expect(Barcode.findAll(''), isEmpty);
    });
  });

  group('ProductInfo.fromOpenFoodFacts', () {
    Map<String, Object?> response(Map<String, Object?> product) =>
        <String, Object?>{
          'code': '4006381333931',
          'status': 1,
          'status_verbose': 'product found',
          'product': product,
        };

    test('bevorzugt deutsche Felder und nimmt die erste Marke', () {
      final info = ProductInfo.fromOpenFoodFacts(
        response(<String, Object?>{
          'product_name': 'Fix for Tomato Bolognese',
          'product_name_de': 'Fix für Tomaten-Bolognese',
          'brands': 'Maggi, Nestlé',
          'quantity': '42 g',
          'generic_name_de': 'Würzmischung',
          'ingredients_text_de': 'Stärke, Salz',
        }),
      )!;
      expect(info.barcode, '4006381333931');
      expect(info.name, 'Fix für Tomaten-Bolognese');
      expect(info.brand, 'Maggi');
      expect(info.displayName, 'Maggi Fix für Tomaten-Bolognese');
      expect(info.quantity, '42 g');
      expect(info.genericName, 'Würzmischung');
      expect(info.ingredientsText, 'Stärke, Salz');
      expect(info.source, 'Open Food Facts');
    });

    test('Marke wird nicht doppelt genannt', () {
      final info = ProductInfo.fromOpenFoodFacts(
        response(<String, Object?>{
          'product_name': 'MAGGI Fix für Tomaten-Bolognese',
          'brands': 'Maggi',
        }),
      )!;
      expect(info.displayName, 'MAGGI Fix für Tomaten-Bolognese');
    });

    test('ohne deutschen Namen gilt der allgemeine, dann die Bezeichnung', () {
      expect(
        ProductInfo.fromOpenFoodFacts(
          response(<String, Object?>{'product_name': 'Terrine'}),
        )!.name,
        'Terrine',
      );
      expect(
        ProductInfo.fromOpenFoodFacts(
          response(<String, Object?>{'generic_name': 'Nudelgericht'}),
        )!.name,
        'Nudelgericht',
      );
    });

    test('nicht gefunden, ohne Namen oder fremde Antwort: null', () {
      expect(
        ProductInfo.fromOpenFoodFacts(<String, Object?>{
          'code': '123',
          'status': 0,
          'status_verbose': 'product not found',
        }),
        isNull,
      );
      expect(
        ProductInfo.fromOpenFoodFacts(
          response(<String, Object?>{'product_name': '   ', 'brands': 'X'}),
        ),
        isNull,
      );
      expect(ProductInfo.fromOpenFoodFacts(<String, Object?>{}), isNull);
      expect(
        ProductInfo.fromOpenFoodFacts(<String, Object?>{
          'status': 1,
          'product': 'kaputt',
        }),
        isNull,
      );
    });

    test('Leerzeichen und Zeilenumbrüche in Texten werden geglättet', () {
      final info = ProductInfo.fromOpenFoodFacts(
        response(<String, Object?>{
          'product_name_de': '  Fix\n für   Pasta ',
          'brands': '',
          'quantity': '  ',
        }),
      )!;
      expect(info.name, 'Fix für Pasta');
      expect(info.brand, isNull);
      expect(info.quantity, isNull);
    });
  });
}
