import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/localized_text.dart';
import 'package:nexart_cook/domain/units/amount_formatter.dart';
import 'package:nexart_cook/domain/units/conversion_info.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/domain/units/unit_catalog.dart';
import 'package:nexart_cook/domain/units/unit_converter.dart';

void main() {
  const converter = UnitConverter();

  group('UnitConverter', () {
    test('15 ml = 1 EL', () {
      expect(converter.convert(15, 'ml', 'tbsp'), closeTo(1, 1e-9));
      expect(converter.convert(1, 'tbsp', 'ml'), closeTo(15, 1e-9));
    });

    test('1 EL + 15 ml = 30 ml', () {
      final sum = converter.convert(1, 'tbsp', 'ml')! + 15;
      expect(sum, closeTo(30, 1e-9));
    });

    test('Masse und Volumen innerhalb der Dimension', () {
      expect(converter.convert(1.5, 'kg', 'g'), closeTo(1500, 1e-9));
      expect(converter.convert(250, 'ml', 'l'), closeTo(0.25, 1e-9));
      expect(converter.convert(2, 'tsp', 'tbsp'), closeTo(2 * 5 / 15, 1e-9));
      expect(converter.convert(1, 'cup', 'ml'), closeTo(240, 1e-9));
      expect(converter.convert(500, 'mg', 'g'), closeTo(0.5, 1e-9));
    });

    test('Nicht jede Einheit wird blind umgerechnet', () {
      expect(converter.convert(100, 'g', 'ml'), isNull);
      expect(converter.convert(2, 'clove', 'g'), isNull);
      expect(converter.convert(1, 'pack', 'piece'), isNull);
      expect(converter.convert(1, 'bunch', 'clove'), isNull);
      expect(converter.areCompatible('g', 'ml'), isFalse);
      expect(converter.areCompatible('g', 'kg'), isTrue);
      expect(converter.areCompatible('piece', 'none'), isTrue);
    });

    test('Unbekannte Einheit liefert null', () {
      expect(converter.convert(1, 'xyz', 'g'), isNull);
      expect(converter.convert(1, 'g', 'xyz'), isNull);
    });

    test('Zutatenspezifische Umrechnung (Zehe ↔ Gramm, Dichte)', () {
      const garlic = ConversionInfo(<String, double>{'clove': 5});
      expect(
        converter.convert(2, 'clove', 'g', info: garlic),
        closeTo(10, 1e-9),
      );
      expect(
        converter.convert(10, 'g', 'clove', info: garlic),
        closeTo(2, 1e-9),
      );
      const milk = ConversionInfo(<String, double>{'ml': 1.03});
      expect(converter.convert(1, 'l', 'g', info: milk), closeTo(1030, 1e-9));
      expect(converter.convert(103, 'g', 'ml', info: milk), closeTo(100, 1e-9));
      // Ohne passende Angabe bleibt es inkompatibel.
      expect(converter.convert(1, 'pack', 'g', info: garlic), isNull);
    });

    test('humanize wählt lesbare Einheiten', () {
      expect(
        converter.humanize(const Quantity(1500, 'g')),
        const Quantity(1.5, 'kg'),
      );
      expect(
        converter.humanize(const Quantity(0.25, 'kg')),
        const Quantity(250, 'g'),
      );
      expect(
        converter.humanize(const Quantity(1200, 'ml')),
        const Quantity(1.2, 'l'),
      );
      expect(
        converter.humanize(const Quantity(30, 'tbsp')),
        const Quantity(30, 'tbsp'),
      );
      expect(
        converter.humanize(const Quantity(0.5, 'g')),
        const Quantity(500, 'mg'),
      );
    });
  });

  group('AmountFormatter', () {
    test('deutsche und englische Dezimaltrennzeichen', () {
      expect(AmountFormatter('de').amount(1.5), '1,5');
      expect(AmountFormatter('en').amount(1.5), '1.5');
      expect(AmountFormatter('de').amount(500), '500');
      expect(AmountFormatter('de').amount(1234.5), '1234,5');
    });

    test('Brüche bei Löffeln und Stück', () {
      final f = AmountFormatter('de');
      expect(f.quantityOf(0.5, 'tbsp'), '½ EL');
      expect(f.quantityOf(1.5, 'piece'), '1 ½ Stück');
      expect(f.quantityOf(0.25, 'tsp'), '¼ TL');
      expect(f.quantityOf(0.5, 'kg'), '0,5 kg');
    });

    test('Einheiten werden gebeugt', () {
      final de = AmountFormatter('de');
      expect(de.quantityOf(1, 'clove'), '1 Zehe');
      expect(de.quantityOf(2, 'clove'), '2 Zehen');
      expect(de.quantityOf(2, 'pack'), '2 Packungen');
      expect(de.quantityOf(500, 'g'), '500 g');
      expect(de.quantityOf(3, 'none'), '3');
      final en = AmountFormatter('en');
      expect(en.quantityOf(2, 'clove'), '2 cloves');
      expect(en.quantityOf(1, 'clove'), '1 clove');
      expect(en.quantityOf(2, 'tbsp'), '2 tbsp');
    });
  });

  group('UnitCatalog', () {
    test('alle Einheiten haben de und en Texte', () {
      for (final unit in UnitCatalog.all) {
        for (final lang in const ['de', 'en']) {
          expect(
            unit.singular.values.containsKey(lang),
            isTrue,
            reason: '${unit.id} $lang',
          );
          expect(
            unit.plural.values.containsKey(lang),
            isTrue,
            reason: '${unit.id} $lang',
          );
          expect(
            unit.shortName.values.containsKey(lang),
            isTrue,
            reason: '${unit.id} $lang',
          );
        }
      }
    });

    test('die geforderten Einheiten existieren', () {
      for (final id in [
        'g',
        'kg',
        'mg',
        'ml',
        'l',
        'piece',
        'pack',
        'tbsp',
        'tsp',
        'cup',
        'clove',
      ]) {
        expect(UnitCatalog.isValid(id), isTrue, reason: id);
      }
      expect(UnitCatalog.isValid('foo'), isFalse);
    });
  });

  group('LocalizedText (N-language-ready)', () {
    test('Auflösung mit Fallback', () {
      const text = LocalizedText({'de': 'Abendessen', 'en': 'Dinner'});
      expect(text.resolve('de'), 'Abendessen');
      expect(text.resolve('en'), 'Dinner');
      expect(text.resolve('fr'), 'Dinner');
      expect(
        const LocalizedText({'de': 'Nur deutsch'}).resolve('fr'),
        'Nur deutsch',
      );
      expect(const LocalizedText.empty().resolve('de'), '');
    });

    test('weitere Sprache ohne Strukturänderung', () {
      const text = LocalizedText({'de': 'Abendessen', 'en': 'Dinner'});
      final extended = text.withValue('fr', 'Dîner');
      expect(extended.resolve('fr'), 'Dîner');
      expect(extended.toJson(), {
        'de': 'Abendessen',
        'en': 'Dinner',
        'fr': 'Dîner',
      });
      expect(LocalizedText.fromJson(extended.toJson()), extended);
    });

    test('ungültiges JSON wird robust gelesen', () {
      expect(LocalizedText.fromJson('x').isEmpty, isTrue);
      expect(LocalizedText.fromJson({'de': 1, 'en': 'ok'}).values, {
        'en': 'ok',
      });
    });
  });
}
