import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/planning/stock_planner.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

void main() {
  const planner = StockPlanner();
  final slotOrder = <String, int>{'breakfast': 0, 'lunch': 1, 'dinner': 2};
  final monday = DateTime(2026, 10, 5);
  final pizza = pizzaRecipe();
  final recipes = <String, Recipe>{pizza.id: pizza};

  group('Bestandsberechnung (TK-Pizza, 2 Stück pro Packung)', () {
    test('Beispiel aus der Anforderung: Bestand 2 → 1 → 0 → Einkauf', () {
      final result = planner.simulate(
        entries: <PlannedMealEntry>[
          entry('e1', monday, 'dinner', 'pizza', 1, persons: ['a']),
          entry(
            'e2',
            DateTime(2026, 10, 6),
            'dinner',
            'pizza',
            1,
            persons: ['b'],
          ),
          entry(
            'e3',
            DateTime(2026, 10, 7),
            'dinner',
            'pizza',
            1,
            persons: ['c'],
          ),
        ],
        recipes: recipes,
        slotOrder: slotOrder,
      );
      final e1 = result.forEntry('e1')!;
      // Erste Pizza: Packung wird fällig (Bestand vorher 0), 1 Rest.
      expect(e1.batches, 1);
      expect(e1.stockBefore, 0);
      expect(e1.stockAfter, 1);
      // Zweite Pizza kommt aus dem Rest: kein Einkauf.
      final e2 = result.forEntry('e2')!;
      expect(e2.batches, 0);
      expect(e2.unitsFromStock, 1);
      expect(e2.stockBefore, 1);
      expect(e2.stockAfter, 0);
      expect(e2.needsPurchase, isFalse);
      // Dritte Pizza: Bedarf 1, Bestand 0 → 1 Packung muss gekauft werden.
      final e3 = result.forEntry('e3')!;
      expect(e3.stockBefore, 0);
      expect(e3.batches, 1);
      expect(e3.stockAfter, 1);
      expect(result.finalStock['pizza'], 1);
    });

    test(
      'A und B essen je eine Pizza in einer Mahlzeit: Verbrauch 2, Bestand 0',
      () {
        final result = planner.simulate(
          entries: <PlannedMealEntry>[
            entry('e1', monday, 'dinner', 'pizza', 2, persons: ['a', 'b']),
          ],
          recipes: recipes,
          slotOrder: slotOrder,
        );
        final e1 = result.entries.single;
        expect(e1.batches, 1);
        expect(e1.stockAfter, 0);
        expect(result.finalStock['pizza'], 0);
      },
    );

    test('weitere Pizza nach Bestand 0 erzeugt neuen Einkaufsbedarf', () {
      final result = planner.simulate(
        entries: <PlannedMealEntry>[
          entry('e1', monday, 'dinner', 'pizza', 2),
          entry('e2', DateTime(2026, 10, 6), 'lunch', 'pizza', 1),
        ],
        recipes: recipes,
        slotOrder: slotOrder,
      );
      expect(result.forEntry('e2')!.stockBefore, 0);
      expect(result.forEntry('e2')!.batches, 1);
      final totalBatches = result.entries.fold<double>(
        0,
        (s, e) => s + e.batches,
      );
      expect(totalBatches, 2);
    });

    test('Menge über mehrere Ansätze: 5 Pizzen = 3 Packungen, 1 Rest', () {
      final result = planner.simulate(
        entries: <PlannedMealEntry>[entry('e1', monday, 'dinner', 'pizza', 5)],
        recipes: recipes,
        slotOrder: slotOrder,
      );
      expect(result.entries.single.batches, 3);
      expect(result.entries.single.stockAfter, 1);
    });

    test(
      'Teilweise aus Bestand, Rest neu: Bestand 1, Bedarf 3 → 1 Packung',
      () {
        final result = planner.simulate(
          entries: <PlannedMealEntry>[
            entry('e1', monday, 'lunch', 'pizza', 1),
            entry('e2', monday, 'dinner', 'pizza', 3),
          ],
          recipes: recipes,
          slotOrder: slotOrder,
        );
        final e2 = result.forEntry('e2')!;
        expect(e2.unitsFromStock, 1);
        expect(e2.batches, 1);
        expect(e2.stockAfter, 0);
      },
    );

    test('Reihenfolge ist chronologisch, nicht nach Einfügereihenfolge', () {
      // Abendbrot wird zuerst übergeben, liegt aber nach dem Mittag.
      final result = planner.simulate(
        entries: <PlannedMealEntry>[
          entry('dinner', monday, 'dinner', 'pizza', 1),
          entry('lunch', monday, 'lunch', 'pizza', 1),
        ],
        recipes: recipes,
        slotOrder: slotOrder,
      );
      expect(result.entries.first.entry.id, 'lunch');
      expect(result.forEntry('lunch')!.batches, 1);
      expect(result.forEntry('dinner')!.batches, 0);
    });

    test('Bestand geht nicht verloren: wird über mehrere Tage fortgeführt', () {
      final entries = <PlannedMealEntry>[
        entry('e1', monday, 'dinner', 'pizza', 1),
        entry('e2', DateTime(2026, 10, 9), 'dinner', 'pizza', 1),
        entry('e3', DateTime(2026, 10, 12), 'dinner', 'pizza', 1),
      ];
      final result = planner.simulate(
        entries: entries,
        recipes: recipes,
        slotOrder: slotOrder,
      );
      expect(result.forEntry('e2')!.batches, 0);
      expect(result.forEntry('e3')!.batches, 1);
    });

    test('verschiedene Rezepte haben getrennte Bestände', () {
      final fries = recipe(
        id: 'fries',
        name: 'Pommes',
        yieldQuantity: const Quantity(4, 'portion'),
        ingredients: <Ingredient>[ing('i', 'Pommes', 1, 'pack')],
      );
      final result = planner.simulate(
        entries: <PlannedMealEntry>[
          entry('e1', monday, 'dinner', 'pizza', 1),
          entry('e2', monday, 'dinner', 'fries', 1, position: 1),
        ],
        recipes: <String, Recipe>{...recipes, 'fries': fries},
        slotOrder: slotOrder,
      );
      expect(result.forEntry('e1')!.stockAfter, 1);
      expect(result.forEntry('e2')!.stockAfter, 3);
      expect(result.forEntry('e2')!.batches, 1);
    });

    test('proportionaler Modus: anteilige Ansätze, kein Bestand', () {
      final soup = recipe(
        id: 'soup',
        yieldQuantity: const Quantity(4, 'portion'),
        scalingMode: ScalingMode.proportional,
        ingredients: <Ingredient>[ing('i', 'Wasser', 1000, 'ml')],
      );
      final result = planner.simulate(
        entries: <PlannedMealEntry>[
          entry('e1', monday, 'dinner', 'soup', 2),
          entry('e2', DateTime(2026, 10, 6), 'dinner', 'soup', 1),
        ],
        recipes: <String, Recipe>{'soup': soup},
        slotOrder: slotOrder,
      );
      expect(result.forEntry('e1')!.batches, 0.5);
      expect(result.forEntry('e2')!.batches, 0.25);
      expect(result.finalStock['soup'], isNull);
    });

    test('Einträge mit gelöschtem Rezept werden übersprungen', () {
      final result = planner.simulate(
        entries: <PlannedMealEntry>[entry('e1', monday, 'dinner', 'weg', 1)],
        recipes: recipes,
        slotOrder: slotOrder,
      );
      expect(result.entries, isEmpty);
    });

    test('ungültige Mengen (0, negativ, NaN) verbrauchen nichts', () {
      final result = planner.simulate(
        entries: <PlannedMealEntry>[
          entry('e1', monday, 'dinner', 'pizza', 0),
          entry('e2', monday, 'dinner', 'pizza', -2, position: 1),
          entry('e3', monday, 'dinner', 'pizza', double.nan, position: 2),
        ],
        recipes: recipes,
        slotOrder: slotOrder,
      );
      expect(result.entries.every((e) => e.batches == 0), isTrue);
    });
  });
}
