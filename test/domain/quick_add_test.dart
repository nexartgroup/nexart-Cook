import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/catalog.dart';
import 'package:nexart_cook/domain/recipes/name_suggestions.dart';
import 'package:nexart_cook/domain/shopping/quick_add.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/domain/units/unit_def.dart';

void main() {
  void expectItem(String input, String name, Quantity? quantity) {
    final item = QuickAdd.parse(input).single;
    expect(item.name, name, reason: input);
    expect(item.quantity, quantity, reason: input);
  }

  test('Menge vorn, hinten, mit x oder ohne', () {
    expectItem('2 l Milch', 'Milch', const Quantity(2, UnitIds.l));
    expectItem('500g mehl', 'Mehl', const Quantity(500, UnitIds.g));
    expectItem('3x Eier', 'Eier', const Quantity(3, UnitIds.none));
    expectItem('Äpfel 1 kg', 'Äpfel', const Quantity(1, UnitIds.kg));
    expectItem('Cola 2l', 'Cola', const Quantity(2, UnitIds.l));
    expectItem('1,5 l Saft', 'Saft', const Quantity(1.5, UnitIds.l));
    expectItem('Klopapier', 'Klopapier', null);
  });

  test('mehrere Artikel auf einmal', () {
    final items = QuickAdd.parse('Brot, Butter;6 Eier, 1,5 l Saft');
    expect(items.map((i) => i.name), <String>[
      'Brot',
      'Butter',
      'Eier',
      'Saft',
    ]);
    expect(items.last.quantity, const Quantity(1.5, UnitIds.l));
  });

  test('Warengruppe aus bekannten Zutaten, sonst geraten', () {
    final item = QuickAdd.parse(
      'hafermilch',
      known: const <NameSuggestion>[
        NameSuggestion(
          name: 'Hafermilch',
          kind: SuggestionKind.ingredient,
          categoryId: FoodCategory.beverages,
        ),
      ],
    ).single;
    expect(item.categoryId, FoodCategory.beverages);
    expect(QuickAdd.parse('Gouda Käse').single.categoryId, FoodCategory.dairy);
  });

  test('leere Eingabe ergibt nichts', () {
    expect(QuickAdd.parse('  , ; '), isEmpty);
  });
}
