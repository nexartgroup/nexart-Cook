import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/planning/recipe_availability.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

PantryItem item(String id, String name, double amount, String unit) =>
    PantryItem(id: id, name: name, quantity: Quantity(amount, unit));

void main() {
  const planner = AvailabilityPlanner();
  final today = DateTime(2026, 10, 7);
  const slots = <String, int>{'breakfast': 0, 'lunch': 1, 'dinner': 2};

  final pasta = recipe(
    id: 'pasta',
    name: 'Pasta',
    yieldQuantity: const Quantity(2, 'portion'),
    ingredients: <Ingredient>[
      ing('a', 'Nudeln', 250, 'g'),
      ing('b', 'Tomaten', 400, 'g'),
      ing('c', 'Knoblauch', 2, 'clove'),
    ],
  );
  final salad = recipe(
    id: 'salad',
    name: 'Nudelsalat',
    ingredients: <Ingredient>[
      ing('d', 'Nudeln', 250, 'g'),
      ing('e', 'Gurke', 1, 'piece'),
    ],
  );
  final soup = recipe(
    id: 'soup',
    name: 'Suppe',
    ingredients: <Ingredient>[ing('f', 'Brühe', 500, 'ml')],
  );
  final recipes = <String, Recipe>{
    for (final r in <Recipe>[pasta, salad, soup]) r.id: r,
  };

  test('Abgelaufenes gehört nicht zum freien Vorrat', () {
    final free = planner.freePantry(
      pantry: <PantryItem>[
        PantryItem(
          id: 'alt',
          name: 'Brühe',
          quantity: const Quantity(1, 'l'),
          expiresOn: DateTime(2026, 10, 6),
        ),
        PantryItem(
          id: 'heute',
          name: 'Nudeln',
          quantity: const Quantity(250, 'g'),
          expiresOn: today,
        ),
      ],
      entries: const <PlannedMealEntry>[],
      recipes: recipes,
      slotOrder: slots,
      from: today,
    );
    expect(free.map((p) => p.id), <String>['heute']);
  });

  group('Ein Rezept gegen den freien Vorrat bewerten', () {
    test('alles vorhanden: voll', () {
      final result = planner.assess(pasta, <PantryItem>[
        item('1', 'Nudeln', 500, 'g'),
        item('2', 'Tomaten', 1, 'kg'),
        item('3', 'Knoblauch', 3, 'clove'),
      ]);
      expect(result.level, AvailabilityLevel.full);
      expect(result.available, 3);
      expect(result.total, 3);
      expect(result.missing, isEmpty);
      expect(result.share, 1);
    });

    test('nur ein Teil da: teilweise, fehlende Zutaten werden genannt', () {
      final result = planner.assess(pasta, <PantryItem>[
        item('1', 'Nudeln', 250, 'g'),
      ]);
      expect(result.level, AvailabilityLevel.partial);
      expect(result.available, 1);
      expect(result.total, 3);
      expect(result.missing, <String>['Tomaten', 'Knoblauch']);
      expect(result.share, closeTo(1 / 3, 1e-9));
    });

    test('zu wenig einer Zutat zählt als nicht ganz vorhanden', () {
      final result = planner.assess(pasta, <PantryItem>[
        item('1', 'Nudeln', 250, 'g'),
        item('2', 'Tomaten', 100, 'g'),
        item('3', 'Knoblauch', 2, 'clove'),
      ]);
      expect(result.level, AvailabilityLevel.partial);
      expect(result.available, 2);
      expect(result.missing, <String>['Tomaten']);
    });

    test('nichts da: keine', () {
      final result = planner.assess(pasta, const <PantryItem>[]);
      expect(result.level, AvailabilityLevel.none);
      expect(result.available, 0);
      expect(result.missing, hasLength(3));
    });

    test('Rezept ohne Zutaten: keine', () {
      final empty = recipe(id: 'e', name: 'Leer');
      expect(
        planner.assess(empty, <PantryItem>[item('1', 'Mehl', 1, 'kg')]).level,
        AvailabilityLevel.none,
      );
    });

    test('Vorrat fremder Zutaten macht ein Rezept nicht teilweise machbar', () {
      final result = planner.assess(pasta, <PantryItem>[
        item('1', 'Mehl', 1, 'kg'),
      ]);
      expect(result.level, AvailabilityLevel.none);
    });
  });

  group('Freier Vorrat nach der Planung', () {
    final stock = <PantryItem>[
      item('1', 'Nudeln', 500, 'g'),
      item('2', 'Tomaten', 400, 'g'),
      item('3', 'Knoblauch', 2, 'clove'),
    ];

    test('geplante Mahlzeiten verbrauchen den Vorrat zuerst', () {
      final free = planner.freePantry(
        pantry: stock,
        entries: <PlannedMealEntry>[
          entry('e1', DateTime(2026, 10, 8), 'dinner', 'pasta', 2),
        ],
        recipes: recipes,
        slotOrder: slots,
        from: today,
      );
      // Pasta verbraucht 250 g Nudeln, Tomaten und Knoblauch ganz.
      expect(free.map((p) => p.name), <String>['Nudeln']);
      expect(free.single.quantity, const Quantity(250, 'g'));
      final pastaResult = planner.assess(pasta, free);
      expect(pastaResult.level, AvailabilityLevel.partial);
      expect(pastaResult.missing, <String>['Tomaten', 'Knoblauch']);
      // Der Nudelsalat bekommt seine Nudeln noch, nur die Gurke fehlt.
      final saladResult = planner.assess(salad, free);
      expect(saladResult.level, AvailabilityLevel.partial);
      expect(saladResult.missing, <String>['Gurke']);
    });

    test('Einträge vor heute zählen nicht', () {
      final free = planner.freePantry(
        pantry: stock,
        entries: <PlannedMealEntry>[
          entry('e1', DateTime(2026, 10, 6), 'dinner', 'pasta', 2),
        ],
        recipes: recipes,
        slotOrder: slots,
        from: today,
      );
      expect(free, hasLength(3));
      expect(planner.assess(pasta, free).level, AvailabilityLevel.full);
    });

    test('Einträge von heute zählen mit (Uhrzeit spielt keine Rolle)', () {
      final free = planner.freePantry(
        pantry: stock,
        entries: <PlannedMealEntry>[
          entry('e1', DateTime(2026, 10, 7), 'dinner', 'pasta', 2),
        ],
        recipes: recipes,
        slotOrder: slots,
        from: DateTime(2026, 10, 7, 18, 30),
      );
      expect(free.map((p) => p.name), <String>['Nudeln']);
    });

    test(
      'Reste einer Packung (zweite Pizza) verbrauchen nichts zusätzlich',
      () {
        final pizza = pizzaRecipe();
        final map = <String, Recipe>{...recipes, 'pizza': pizza};
        final free = planner.freePantry(
          pantry: <PantryItem>[item('p', 'Pizza', 2, 'pack')],
          entries: <PlannedMealEntry>[
            entry('e1', DateTime(2026, 10, 8), 'dinner', 'pizza', 1),
            entry('e2', DateTime(2026, 10, 9), 'dinner', 'pizza', 1),
          ],
          recipes: map,
          slotOrder: slots,
          from: today,
        );
        // Eine Packung für beide Pizzen: eine Packung bleibt frei.
        expect(free.single.quantity, const Quantity(1, 'pack'));
      },
    );

    test('ohne Planung bleibt der Vorrat unverändert', () {
      final free = planner.freePantry(
        pantry: stock,
        entries: const <PlannedMealEntry>[],
        recipes: recipes,
        slotOrder: slots,
        from: today,
      );
      expect(free, stock);
    });
  });

  group('Reihenfolge der Vorschläge', () {
    test(
      'voll vor teilweise (mehr Vorhandenes zuerst) vor keine, sonst stabil',
      () {
        final list = <Recipe>[
          soup,
          pasta,
          salad,
          recipe(
            id: 'x',
            name: 'X',
            ingredients: <Ingredient>[ing('g', 'Reis', 100, 'g')],
          ),
          recipe(
            id: 'y',
            name: 'Y',
            ingredients: <Ingredient>[ing('h', 'Hirse', 100, 'g')],
          ),
        ];
        final availability = planner.assessAll(
          recipes: list,
          pantry: <PantryItem>[
            item('1', 'Nudeln', 250, 'g'),
            item('2', 'Gurke', 1, 'piece'),
            item('3', 'Reis', 200, 'g'),
          ],
          entries: const <PlannedMealEntry>[],
          recipeMap: {for (final r in list) r.id: r},
          slotOrder: slots,
          today: today,
        );
        expect(availability['salad']!.level, AvailabilityLevel.full);
        expect(availability['x']!.level, AvailabilityLevel.full);
        expect(availability['pasta']!.level, AvailabilityLevel.partial);
        expect(availability['soup']!.level, AvailabilityLevel.none);
        final ranked = AvailabilityPlanner.rank(list, availability);
        expect(ranked.map((r) => r.id), <String>[
          'salad',
          'x', // voll, Reihenfolge der Suche bleibt
          'pasta',
          'soup',
          'y',
        ]);
      },
    );

    test('Rezepte ohne Bewertung gelten als keine', () {
      final ranked = AvailabilityPlanner.rank(<Recipe>[pasta, soup], const {});
      expect(ranked.map((r) => r.id), <String>['pasta', 'soup']);
    });
  });
}
