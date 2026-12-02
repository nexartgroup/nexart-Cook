import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/catalog.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/shopping/list_comparison.dart';

ShoppingLine _line(String name, {bool checked = false}) => ShoppingLine(
  key: name,
  name: name,
  quantity: null,
  categoryId: FoodCategory.other,
  source: ShoppingSource.auto,
  checked: checked,
);

void main() {
  test('Vergleich nach Zutatenschlüssel', () {
    final result = ListComparison.of<String>(
      lines: <ShoppingLine>[
        _line('Zwiebeln'),
        _line('Milch'),
        _line('Brot'),
        _line('Butter', checked: true),
      ],
      open: <String>['zwiebel', 'Butter', 'Kaffee'],
      recently: <String>['Milch'],
      nameOf: (s) => s,
    );
    expect(result.onBoth.map((l) => l.name), <String>['Zwiebeln']);
    expect(result.doneThere.map((l) => l.name), <String>['Milch']);
    expect(result.missing.map((l) => l.name), <String>['Brot']);
    expect(result.onlyThere, <String>['Kaffee']);
    expect(result.isInSync, isFalse);
  });

  test('gleiche Listen passen', () {
    final result = ListComparison.of<String>(
      lines: <ShoppingLine>[_line('Brot')],
      open: <String>['Brot'],
      recently: const <String>[],
      nameOf: (s) => s,
    );
    expect(result.isInSync, isTrue);
  });
}
