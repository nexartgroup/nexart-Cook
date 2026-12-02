import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/catalog.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/planning/shopping_calculator.dart';
import 'package:nexart_cook/domain/units/conversion_info.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

void main() {
  const calc = ShoppingCalculator();
  final slotOrder = slotOrderOf(MealSlot.defaults);
  final categoryOrder = categoryOrderOf(FoodCategory.defaults);
  final monday = DateTime(2026, 10, 5);
  final tuesday = DateTime(2026, 10, 6);

  IngredientDemand d(
    String name,
    double amount,
    String unit, {
    String category = 'other',
    ConversionInfo? info,
  }) => IngredientDemand(
    name: name,
    quantity: Quantity(amount, unit),
    categoryId: category,
    conversion: info,
  );

  group('Aggregation', () {
    test('Knoblauch 2 Zehen + 3 Zehen = 5 Zehen', () {
      final result = calc.aggregate([
        d('Knoblauch', 2, 'clove', category: 'produce'),
        d('Knoblauch', 3, 'clove', category: 'produce'),
      ]);
      expect(result.length, 1);
      expect(result.single.quantity, const Quantity(5, 'clove'));
    });

    test(
      'Duplikate werden unabhängig von Groß-/Kleinschreibung und Plural entfernt',
      () {
        final result = calc.aggregate([
          d('Zwiebel', 1, 'piece'),
          d('zwiebeln', 2, 'piece'),
          d('  ZWIEBEL ', 1, 'piece'),
        ]);
        expect(result.length, 1);
        expect(result.single.quantity.amount, 4);
      },
    );

    test('kompatible Einheiten werden umgerechnet: 500 g + 1 kg = 1,5 kg', () {
      final result = calc.aggregate([d('Mehl', 500, 'g'), d('Mehl', 1, 'kg')]);
      expect(result.single.quantity, const Quantity(1.5, 'kg'));
    });

    test('1 EL + 15 ml = 30 ml', () {
      final result = calc.aggregate([
        d('Olivenöl', 1, 'tbsp'),
        d('Olivenöl', 15, 'ml'),
      ]);
      expect(result.length, 1);
      expect(result.single.quantity, const Quantity(30, 'ml'));
    });

    test('inkompatible Einheiten bleiben getrennt (Gramm vs. Zehe)', () {
      final result = calc.aggregate([
        d('Knoblauch', 10, 'g'),
        d('Knoblauch', 2, 'clove'),
      ]);
      expect(result.length, 2);
    });

    test(
      'mit Umrechnungsinformation werden Zehe und Gramm zusammengeführt',
      () {
        const info = ConversionInfo(<String, double>{'clove': 5});
        final result = calc.aggregate([
          d('Knoblauch', 2, 'clove', info: info),
          d('Knoblauch', 10, 'g'),
        ]);
        expect(result.length, 1);
        expect(result.single.quantity, const Quantity(4, 'clove'));
      },
    );

    test('gleiche Einheit bleibt erhalten, auch bei mehreren Zeilen (EL)', () {
      final result = calc.aggregate([
        d('Zucker', 1, 'tbsp'),
        d('Zucker', 2, 'tbsp'),
      ]);
      expect(result.single.quantity, const Quantity(3, 'tbsp'));
    });

    test('verschiedene Zutaten bleiben getrennt', () {
      final result = calc.aggregate([d('Mehl', 1, 'kg'), d('Zucker', 1, 'kg')]);
      expect(result.length, 2);
    });

    test('Gleitkomma-Summen werden gerundet (0,1+0,2 kg)', () {
      final result = calc.aggregate([
        d('Zucker', 0.1, 'kg'),
        d('Zucker', 0.2, 'kg'),
      ]);
      expect(result.single.quantity, const Quantity(300, 'g'));
    });
  });

  group('Vorrat', () {
    test('Vorrat mindert den Bedarf', () {
      final needs = calc.aggregate([d('Mehl', 1000, 'g')]);
      final result = calc.applyPantry(needs, <PantryItem>[
        const PantryItem(id: 'p', name: 'Mehl', quantity: Quantity(400, 'g')),
      ]);
      expect(result.single.quantity, const Quantity(600, 'g'));
    });

    test('ausreichender Vorrat entfernt die Zeile', () {
      final needs = calc.aggregate([d('Mehl', 500, 'g')]);
      final result = calc.applyPantry(needs, <PantryItem>[
        const PantryItem(id: 'p', name: 'Mehl', quantity: Quantity(1, 'kg')),
      ]);
      expect(result, isEmpty);
    });

    test('Vorrat in anderer kompatibler Einheit', () {
      final needs = calc.aggregate([d('Milch', 1, 'l')]);
      final result = calc.applyPantry(needs, <PantryItem>[
        const PantryItem(id: 'p', name: 'Milch', quantity: Quantity(250, 'ml')),
      ]);
      expect(result.single.quantity, const Quantity(750, 'ml'));
    });

    test('inkompatibler Vorrat wird ignoriert', () {
      final needs = calc.aggregate([d('Mehl', 500, 'g')]);
      final result = calc.applyPantry(needs, <PantryItem>[
        const PantryItem(id: 'p', name: 'Mehl', quantity: Quantity(1, 'pack')),
      ]);
      expect(result.single.quantity, const Quantity(500, 'g'));
    });
  });

  group('Einkaufsliste aus der Wochenplanung', () {
    final pizza = pizzaRecipe();
    final recipes = <String, Recipe>{'pizza': pizza};

    ShoppingListResult compute(
      List<PlannedMealEntry> entries, {
      DateTime? week,
      DateTime? today,
      Map<String, Recipe>? rs,
    }) {
      return calc.compute(
        targetWeekStart: week ?? monday,
        today: today ?? monday,
        entries: entries,
        recipes: rs ?? recipes,
        slotOrder: slotOrder,
        categoryOrder: categoryOrder,
      );
    }

    test('abgelaufener Vorrat deckt keinen Bedarf', () {
      ShoppingListResult list(DateTime expiresOn, {DateTime? week}) =>
          calc.compute(
            targetWeekStart: week ?? monday,
            today: monday,
            entries: <PlannedMealEntry>[
              entry('e1', week ?? monday, 'dinner', 'pizza', 2),
            ],
            recipes: recipes,
            slotOrder: slotOrder,
            pantry: <PantryItem>[
              PantryItem(
                id: 'p',
                name: 'Pizza',
                quantity: const Quantity(1, 'pack'),
                expiresOn: expiresOn,
              ),
            ],
          );
      expect(list(monday).lines, isEmpty);
      expect(
        list(monday.subtract(const Duration(days: 1))).lines.single.name,
        'Pizza',
      );
      // Für die nächste Woche zählt nur, was dann noch gut ist.
      final next = DateTime(monday.year, monday.month, monday.day + 7);
      expect(list(monday, week: next).lines.single.name, 'Pizza');
      expect(list(next, week: next).lines, isEmpty);
    });

    test('2 Pizzen verbrauchen 1 Packung (nicht 2)', () {
      final list = compute([
        entry('e1', monday, 'dinner', 'pizza', 2, persons: ['a', 'b']),
      ]);
      expect(list.lines.length, 1);
      expect(list.lines.single.name, 'Pizza');
      expect(list.lines.single.quantity, const Quantity(1, 'pack'));
      expect(list.lines.single.categoryId, 'frozen');
    });

    test(
      'weitere Pizza nach verbrauchtem Bestand: Pizza steht wieder auf der Liste',
      () {
        final list = compute([
          entry('e1', monday, 'dinner', 'pizza', 2),
          entry('e2', tuesday, 'dinner', 'pizza', 1),
        ]);
        expect(list.lines.single.quantity, const Quantity(2, 'pack'));
      },
    );

    test(
      'Rest der Packung deckt die nächste Mahlzeit: kein zusätzlicher Einkauf',
      () {
        final list = compute([
          entry('e1', monday, 'dinner', 'pizza', 1),
          entry('e2', tuesday, 'dinner', 'pizza', 1),
        ]);
        expect(list.lines.single.quantity, const Quantity(1, 'pack'));
      },
    );

    test(
      'Bestand wird aus der aktuellen Woche in die nächste Woche fortgeführt',
      () {
        final nextMonday = DateTime(2026, 10, 12);
        final entries = <PlannedMealEntry>[
          entry('e1', DateTime(2026, 10, 11), 'dinner', 'pizza', 1),
          entry('e2', nextMonday, 'dinner', 'pizza', 1),
        ];
        final thisWeek = compute(entries, today: monday);
        expect(thisWeek.lines.single.quantity, const Quantity(1, 'pack'));
        // Montag der nächsten Woche isst den Rest: nichts muss gekauft werden.
        final nextWeek = compute(entries, week: nextMonday, today: monday);
        expect(nextWeek.lines, isEmpty);
      },
    );

    test('Einkaufsliste enthält nur Mahlzeiten der gewählten Woche', () {
      final list = compute([
        entry('e1', DateTime(2026, 10, 12), 'dinner', 'pizza', 2),
      ]);
      expect(list.lines, isEmpty);
    });

    test('Rezept mit mehreren Zutaten wird aggregiert und gruppiert', () {
      final pasta = recipe(
        id: 'pasta',
        yieldQuantity: const Quantity(2, 'portion'),
        ingredients: <Ingredient>[
          ing('n', 'Nudeln', 250, 'g', category: 'pantry'),
          ing('k', 'Knoblauch', 2, 'clove', category: 'produce'),
          ing('o', 'Olivenöl', 2, 'tbsp', category: 'spices'),
        ],
      );
      final soup = recipe(
        id: 'soup',
        yieldQuantity: const Quantity(2, 'portion'),
        ingredients: <Ingredient>[
          ing('k', 'Knoblauch', 3, 'clove', category: 'produce'),
          ing('o', 'Olivenöl', 15, 'ml', category: 'spices'),
        ],
      );
      final list = compute(
        [
          entry('e1', monday, 'dinner', 'pasta', 2),
          entry('e2', tuesday, 'dinner', 'soup', 2),
        ],
        rs: <String, Recipe>{'pasta': pasta, 'soup': soup},
      );
      final byName = {for (final l in list.lines) l.name: l};
      expect(byName['Knoblauch']!.quantity, const Quantity(5, 'clove'));
      expect(byName['Olivenöl']!.quantity, const Quantity(45, 'ml'));
      expect(byName['Nudeln']!.quantity, const Quantity(250, 'g'));
      // Warengruppen in Katalogreihenfolge: Obst & Gemüse vor Trockenwaren vor Gewürzen.
      expect(list.lines.map((l) => l.categoryId).toList(), [
        'produce',
        'pantry',
        'spices',
      ]);
      expect(list.byCategory.keys.toList(), ['produce', 'pantry', 'spices']);
    });

    test('Vorrat wird berücksichtigt', () {
      final list = calc.compute(
        targetWeekStart: monday,
        today: monday,
        entries: [entry('e1', monday, 'dinner', 'pizza', 2)],
        recipes: recipes,
        slotOrder: slotOrder,
        pantry: const <PantryItem>[
          PantryItem(id: 'p', name: 'Pizza', quantity: Quantity(1, 'pack')),
        ],
      );
      expect(list.lines, isEmpty);
    });

    test('manuelle Artikel sind von automatischen unterscheidbar', () {
      final list = calc.compute(
        targetWeekStart: monday,
        today: monday,
        entries: [entry('e1', monday, 'dinner', 'pizza', 2)],
        recipes: recipes,
        slotOrder: slotOrder,
        categoryOrder: categoryOrder,
        manualItems: <ManualShoppingItem>[
          ManualShoppingItem(
            id: 'm1',
            name: 'Zahnpasta',
            categoryId: 'household',
            createdAt: testNow,
          ),
        ],
      );
      final auto = list.lines.where((l) => l.source == ShoppingSource.auto);
      final manual = list.lines.where((l) => l.source == ShoppingSource.manual);
      expect(auto.length, 1);
      expect(manual.single.name, 'Zahnpasta');
      expect(manual.single.manualId, 'm1');
      expect(manual.single.quantity, isNull);
    });

    test(
      'abgehakte Artikel bleiben abgehakt (Haken pro Woche und Artikel)',
      () {
        final key = calc
            .compute(
              targetWeekStart: monday,
              today: monday,
              entries: [entry('e1', monday, 'dinner', 'pizza', 2)],
              recipes: recipes,
              slotOrder: slotOrder,
            )
            .lines
            .single
            .key;
        final list = calc.compute(
          targetWeekStart: monday,
          today: monday,
          entries: [entry('e1', monday, 'dinner', 'pizza', 2)],
          recipes: recipes,
          slotOrder: slotOrder,
          checks: <ShoppingCheck>{
            ShoppingCheck(weekKey: '2026-10-05', itemKey: key),
          },
        );
        expect(list.lines.single.checked, isTrue);
        expect(list.openCount, 0);
        // Anderer Woche: kein Haken.
        final other = calc.compute(
          targetWeekStart: monday,
          today: monday,
          entries: [entry('e1', monday, 'dinner', 'pizza', 2)],
          recipes: recipes,
          slotOrder: slotOrder,
          checks: <ShoppingCheck>{
            ShoppingCheck(weekKey: '2026-10-12', itemKey: key),
          },
        );
        expect(other.lines.single.checked, isFalse);
      },
    );

    test('große Planung bleibt schnell (100 Rezepte, 52 Wochen)', () {
      final rs = <String, Recipe>{
        for (var i = 0; i < 100; i++)
          'r$i': recipe(
            id: 'r$i',
            name: 'Rezept $i',
            ingredients: <Ingredient>[
              ing('a', 'Zutat ${i % 20}', 100, 'g'),
              ing('b', 'Zutat ${(i + 3) % 20}', 1, 'piece'),
            ],
          ),
      };
      final entries = <PlannedMealEntry>[
        for (var w = 0; w < 52; w++)
          for (var d = 0; d < 7; d++)
            for (final slot in ['breakfast', 'lunch', 'dinner'])
              entry(
                'e$w-$d-$slot',
                DateTime(2026, 10, 5 + w * 7 + d),
                slot,
                'r${(w + d) % 100}',
                2,
              ),
      ];
      final sw = Stopwatch()..start();
      final list = calc.compute(
        targetWeekStart: DateTime(2026, 10, 5 + 7 * 30),
        today: monday,
        entries: entries,
        recipes: rs,
        slotOrder: slotOrder,
      );
      sw.stop();
      expect(list.lines, isNotEmpty);
      expect(sw.elapsedMilliseconds, lessThan(1500));
    });
  });
}
