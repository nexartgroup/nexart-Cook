import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/planning/expiry.dart';
import 'package:nexart_cook/domain/planning/leftovers.dart';
import 'package:nexart_cook/domain/planning/recipe_availability.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

final DateTime _today = DateTime(2026, 10, 7); // Mittwoch

PantryItem _p(
  String id,
  String name, {
  int? days,
  double amount = 1,
  String unit = 'piece',
}) => PantryItem(
  id: id,
  name: name,
  quantity: Quantity(amount, unit),
  expiresOn: days == null ? null : DateTime(2026, 10, 7 + days),
);

final Recipe _soup = recipe(
  id: 'soup',
  name: 'Suppe',
  ingredients: <Ingredient>[
    ing('a', 'Sahne', 200, 'ml'),
    ing('b', 'Lauch', 2, 'piece'),
  ],
);
final Recipe _salad = recipe(
  id: 'salad',
  name: 'Salat',
  ingredients: <Ingredient>[ing('c', 'Gurke', 1, 'piece')],
);
final Recipe _cake = recipe(
  id: 'cake',
  name: 'Kuchen',
  ingredients: <Ingredient>[ing('d', 'Mehl', 500, 'g')],
);
final Map<String, Recipe> _recipes = <String, Recipe>{
  for (final r in <Recipe>[_soup, _salad, _cake]) r.id: r,
};
const Map<String, int> _slots = <String, int>{'dinner': 0};

List<PantryItem> _atRisk(
  List<PantryItem> pantry, [
  List<PlannedMealEntry> entries = const <PlannedMealEntry>[],
]) => const LeftoverPlanner().atRisk(
  pantry: pantry,
  entries: entries,
  recipes: _recipes,
  slotOrder: _slots,
  today: _today,
);

void main() {
  group('Haltbarkeit', () {
    test('Tage und Stufen', () {
      expect(Expiry.daysLeft(_p('x', 'x'), _today), isNull);
      expect(Expiry.daysLeft(_p('x', 'x', days: 0), _today), 0);
      expect(Expiry.daysLeft(_p('x', 'x', days: -3), _today), -3);
      const expected = <int, ExpiryState>{
        -1: ExpiryState.expired,
        0: ExpiryState.urgent,
        2: ExpiryState.urgent,
        3: ExpiryState.soon,
        7: ExpiryState.soon,
        8: ExpiryState.fine,
      };
      for (final e in expected.entries) {
        expect(
          Expiry.stateOf(_p('x', 'x', days: e.key), _today),
          e.value,
          reason: '${e.key} Tage',
        );
      }
      expect(Expiry.stateOf(_p('x', 'x'), _today), ExpiryState.fine);
    });

    test('Zeitumstellung verschiebt keine Tage', () {
      final item = PantryItem(
        id: 'x',
        name: 'x',
        quantity: const Quantity(1, 'piece'),
        expiresOn: DateTime(2026, 10, 26),
      );
      expect(Expiry.daysLeft(item, DateTime(2026, 10, 24, 23, 30)), 2);
    });

    test('am letzten Tag noch gut', () {
      final item = _p('x', 'x', days: 0);
      expect(Expiry.usableOn(item, DateTime(2026, 10, 7, 20)), isTrue);
      expect(Expiry.usableOn(item, DateTime(2026, 10, 8)), isFalse);
      expect(Expiry.usableOn(_p('x', 'x'), DateTime(2030)), isTrue);
    });

    test('fällig: Abgelaufenes und bald Fälliges, das Dringendste zuerst', () {
      final due = Expiry.due(<PantryItem>[
        _p('1', 'Mehl'),
        _p('2', 'Joghurt', days: 4),
        _p('3', 'Sahne', days: -2),
        _p('4', 'Käse', days: 30),
        _p('5', 'Gurke', days: 1),
      ], _today);
      expect(due.map((i) => i.id), <String>['3', '5', '2']);
    });

    test('das Datum übersteht JSON, ohne Angabe fehlt es', () {
      final json = _p('x', 'x', days: 2).toJson();
      expect(json['expiresOn'], '2026-10-09');
      expect(
        PantryItem.fromJson(json, 'pantry').expiresOn,
        DateTime(2026, 10, 9),
      );
      expect(_p('x', 'x').toJson().containsKey('expiresOn'), isFalse);
      expect(
        PantryItem.fromJson(_p('x', 'x').toJson(), 'pantry').expiresOn,
        isNull,
      );
    });
  });

  group('Reste verwerten', () {
    test('ohne Datum oder weit weg: nichts droht', () {
      expect(
        _atRisk(<PantryItem>[_p('1', 'Gurke'), _p('2', 'Lauch', days: 30)]),
        isEmpty,
      );
    });

    test('nur noch Gutes mit nahem Datum droht zu verfallen', () {
      final result = _atRisk(<PantryItem>[
        _p('1', 'Sahne', days: 2, amount: 200, unit: 'ml'),
        _p('2', 'Gurke', days: -1),
        _p('3', 'Mehl', days: 60, amount: 1, unit: 'kg'),
        _p('4', 'Lauch'),
      ]);
      expect(result.map((i) => i.id), <String>['1']);
    });

    test('was bis dahin verkocht wird, zählt nicht; ein Rest schon', () {
      final pantry = <PantryItem>[
        _p('1', 'Gurke', days: 3),
        _p('2', 'Sahne', days: 3, amount: 500, unit: 'ml'),
      ];
      final result = _atRisk(pantry, <PlannedMealEntry>[
        entry('e1', DateTime(2026, 10, 8), 'dinner', 'salad', 1),
        entry('e2', DateTime(2026, 10, 9), 'dinner', 'soup', 1),
      ]);
      expect(result.single.id, '2');
      expect(result.single.quantity, const Quantity(300, 'ml'));
    });

    test('nach dem Datum geplant rettet nichts', () {
      final result = _atRisk(
        <PantryItem>[_p('1', 'Gurke', days: 2)],
        <PlannedMealEntry>[
          entry('e1', DateTime(2026, 10, 10), 'dinner', 'salad', 1),
        ],
      );
      expect(result.single.id, '1');
    });

    test('eingeplant in anderer Einheit gilt als verplant', () {
      final result = _atRisk(
        <PantryItem>[_p('1', 'Sahne', days: 2, unit: 'pack')],
        <PlannedMealEntry>[
          entry('e1', DateTime(2026, 10, 8), 'dinner', 'soup', 1),
        ],
      );
      expect(result, isEmpty);
    });

    test('Rezepte: mehr und Dringenderes zuerst, mit genannten Vorräten', () {
      final atRisk = <PantryItem>[
        _p('1', 'Gurke', days: 1),
        _p('2', 'Sahne', days: 5, unit: 'pack'),
        _p('3', 'Lauch', days: 6),
      ];
      final ideas = const LeftoverPlanner().ideas(
        recipes: <Recipe>[_cake, _salad, _soup],
        atRisk: atRisk,
        availability: const <String, RecipeAvailability>{},
        today: _today,
      );
      expect(ideas.map((i) => i.recipe.id), <String>['soup', 'salad']);
      expect(ideas.first.uses.map((i) => i.name), <String>['Sahne', 'Lauch']);
      expect(
        const LeftoverPlanner()
            .ideas(
              recipes: <Recipe>[_salad, _soup],
              atRisk: atRisk,
              availability: const <String, RecipeAvailability>{},
              today: _today,
              limit: 1,
            )
            .length,
        1,
      );
    });
  });
}
