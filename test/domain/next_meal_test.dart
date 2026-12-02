import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/planning/next_meal.dart';

import '../support/builders.dart';

void main() {
  const order = <String, int>{'breakfast': 0, 'lunch': 1, 'dinner': 2};
  final day = DateTime(2026, 10, 7);

  PlannedMealEntry at(String id, DateTime d, String slot, {int position = 0}) =>
      entry(id, d, slot, 'r1', 1, position: position);

  test(
    'liefert die früheste noch nicht vorbeigegangene Mahlzeit des Tages',
    () {
      final entries = <PlannedMealEntry>[
        at('a', day, 'breakfast'),
        at('b', day, 'lunch'),
        at('c', day, 'dinner'),
      ];
      expect(
        NextMealFinder.find(
          entries: entries,
          now: DateTime(2026, 10, 7, 8),
          slotOrder: order,
        )!.id,
        'a',
      );
      expect(
        NextMealFinder.find(
          entries: entries,
          now: DateTime(2026, 10, 7, 11),
          slotOrder: order,
        )!.id,
        'b',
      );
      expect(
        NextMealFinder.find(
          entries: entries,
          now: DateTime(2026, 10, 7, 16),
          slotOrder: order,
        )!.id,
        'c',
      );
    },
  );

  test('springt nach dem Abendbrot auf den nächsten Tag', () {
    final entries = <PlannedMealEntry>[
      at('c', day, 'dinner'),
      at('d', DateTime(2026, 10, 8), 'lunch'),
    ];
    expect(
      NextMealFinder.find(
        entries: entries,
        now: DateTime(2026, 10, 7, 22, 30),
        slotOrder: order,
      )!.id,
      'd',
    );
  });

  test(
    'vergangene Tage zählen nicht, ohne Einträge gibt es keine nächste Mahlzeit',
    () {
      final entries = <PlannedMealEntry>[
        at('old', DateTime(2026, 10, 5), 'dinner'),
      ];
      expect(
        NextMealFinder.find(
          entries: entries,
          now: DateTime(2026, 10, 7, 9),
          slotOrder: order,
        ),
        isNull,
      );
      expect(
        NextMealFinder.find(
          entries: const <PlannedMealEntry>[],
          now: day,
          slotOrder: order,
        ),
        isNull,
      );
    },
  );

  test('mehrere Rezepte im gleichen Slot: Position entscheidet', () {
    final entries = <PlannedMealEntry>[
      at('x', day, 'dinner', position: 1),
      at('y', day, 'dinner'),
    ];
    expect(
      NextMealFinder.find(
        entries: entries,
        now: DateTime(2026, 10, 7, 9),
        slotOrder: order,
      )!.id,
      'y',
    );
  });
}
