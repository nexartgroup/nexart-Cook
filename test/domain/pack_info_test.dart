import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/products/pack_info.dart';
import 'package:nexart_cook/domain/units/unit_def.dart';

void main() {
  // Mengenangaben, wie sie bei Open Food Facts stehen.
  final cases = <String, PackInfo>{
    '480 g': const PackInfo(itemAmount: 480, unitId: UnitIds.g),
    'e335g': const PackInfo(itemAmount: 335, unitId: UnitIds.g),
    '1 kg': const PackInfo(itemAmount: 1, unitId: UnitIds.kg),
    '0,5 l': const PackInfo(itemAmount: 0.5, unitId: UnitIds.l),
    '680 g (2 x 340 g)': const PackInfo(
      count: 2,
      itemAmount: 340,
      unitId: UnitIds.g,
    ),
    '6x0,33l': const PackInfo(count: 6, itemAmount: 0.33, unitId: UnitIds.l),
    '4 × 125 ml': const PackInfo(
      count: 4,
      itemAmount: 125,
      unitId: UnitIds.ml,
    ),
    '125 g x 2': const PackInfo(count: 2, itemAmount: 125, unitId: UnitIds.g),
    '2pcs': const PackInfo(count: 2),
    '1pcs': const PackInfo(count: 1),
    '6 Stück': const PackInfo(count: 6),
    '3 Pizzen': const PackInfo(count: 3),
    '2 Stück, 700 g': const PackInfo(
      count: 2,
      itemAmount: 350,
      unitId: UnitIds.g,
    ),
    '41g; zubereitet 369g': const PackInfo(itemAmount: 41, unitId: UnitIds.g),
    '40 grammes': PackInfo.unknown,
    '339unknown': PackInfo.unknown,
    '6 oz': PackInfo.unknown,
    '': PackInfo.unknown,
  };

  for (final entry in cases.entries) {
    test('"${entry.key}"', () {
      expect(PackInfo.parse(entry.key), entry.value);
    });
  }

  test('ohne Angabe: unbekannt', () {
    expect(PackInfo.parse(null), PackInfo.unknown);
    expect(PackInfo.unknown.hasSeveralItems, isFalse);
    expect(PackInfo.unknown.totalGrams, isNull);
  });

  test('Gesamtgewicht in Gramm', () {
    expect(PackInfo.parse('2 x 340 g').totalGrams, 680);
    expect(PackInfo.parse('1,5 kg').totalGrams, 1500);
    // Ein Volumen ist kein Gewicht.
    expect(PackInfo.parse('1 l').totalGrams, isNull);
    expect(PackInfo.parse('2 x 340 g').hasSeveralItems, isTrue);
    expect(PackInfo.parse('1pcs').hasSeveralItems, isFalse);
  });
}
