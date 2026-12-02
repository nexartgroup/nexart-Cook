import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/planning/recipe_availability.dart';
import 'package:nexart_cook/domain/planning/week_suggester.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

Recipe _r(
  String id, {
  List<String> tags = const <String>[],
  bool favorite = false,
  int? minutes,
  DateTime? cooked,
}) => recipe(id: id, name: id, yieldQuantity: const Quantity(2, 'portion'))
    .copyWith(
      tags: tags,
      favorite: favorite,
      durationMinutes: minutes,
      lastCookedAt: cooked,
    );

/// Montag bis Freitag abends (5.–9. Oktober 2026).
final List<MealWish> _evenings = <MealWish>[
  for (var d = 5; d <= 9; d++) MealWish(DateTime(2026, 10, d), 'dinner'),
];

List<MealSuggestion> _suggest(
  List<Recipe> recipes, {
  List<MealWish>? wishes,
  List<PlannedMealEntry> planned = const <PlannedMealEntry>[],
  Map<String, RecipeAvailability> availability =
      const <String, RecipeAvailability>{},
  int seed = 1,
  Set<String> rejected = const <String>{},
}) => const WeekSuggester().suggest(
  wishes: wishes ?? _evenings,
  recipes: recipes,
  planned: planned,
  availability: availability,
  seed: seed,
  rejected: rejected,
);

void main() {
  test('Mahlzeit passt nach den Tags', () {
    final pancakes = _r('a', tags: <String>['Frühstück', 'süß']);
    final cake = _r('b', tags: <String>['Kuchen']);
    final both = _r('c', tags: <String>['frühstück', 'Mittagessen']);
    final soup = _r('d', tags: <String>['Suppe']);
    expect(WeekSuggester.fitsSlot(pancakes, MealSlot.breakfast), isTrue);
    expect(WeekSuggester.fitsSlot(pancakes, MealSlot.dinner), isFalse);
    expect(WeekSuggester.fitsSlot(cake, MealSlot.lunch), isFalse);
    expect(WeekSuggester.fitsSlot(both, MealSlot.lunch), isTrue);
    expect(WeekSuggester.fitsSlot(soup, MealSlot.breakfast), isFalse);
    expect(WeekSuggester.fitsSlot(soup, MealSlot.dinner), isTrue);
  });

  test('mit genug Rezepten kommt keines doppelt vor', () {
    final recipes = <Recipe>[for (var i = 0; i < 8; i++) _r('r$i')];
    for (var seed = 0; seed < 20; seed++) {
      final result = _suggest(recipes, seed: seed);
      expect(result, hasLength(5));
      expect(result.map((s) => s.recipe.id).toSet(), hasLength(5));
    }
  });

  test('bei wenigen Rezepten wird abgewechselt statt wiederholt', () {
    final result = _suggest(<Recipe>[_r('a'), _r('b')]);
    for (var i = 1; i < result.length; i++) {
      expect(result[i].recipe.id, isNot(result[i - 1].recipe.id));
    }
  });

  test('gleicher Startwert, gleiches Ergebnis', () {
    final recipes = <Recipe>[for (var i = 0; i < 12; i++) _r('r$i')];
    expect(
      _suggest(recipes, seed: 42).map((s) => s.recipe.id),
      _suggest(recipes.reversed.toList(), seed: 42).map((s) => s.recipe.id),
    );
  });

  test('Vorrat und Favoriten gehen vor, mit Begründung', () {
    final full = RecipeAvailability(
      level: AvailabilityLevel.full,
      available: 1,
      total: 1,
    );
    for (var seed = 0; seed < 20; seed++) {
      final result = _suggest(
        <Recipe>[
          _r('x'),
          _r('lieblings', favorite: true, minutes: 20),
          _r('y'),
        ],
        wishes: <MealWish>[_evenings.first],
        availability: <String, RecipeAvailability>{'lieblings': full},
        seed: seed,
      );
      expect(result.single.recipe.id, 'lieblings');
      expect(result.single.reasons, <SuggestionReason>[
        SuggestionReason.pantryFull,
        SuggestionReason.favorite,
        SuggestionReason.quick,
      ]);
    }
  });

  test('kürzlich Geplantes oder Gekochtes rückt nach hinten', () {
    for (var seed = 0; seed < 20; seed++) {
      final result = _suggest(
        <Recipe>[
          _r('gestern'),
          _r('gekocht', cooked: DateTime(2026, 10, 4)),
          _r('neu'),
        ],
        wishes: <MealWish>[_evenings.first],
        planned: <PlannedMealEntry>[
          PlannedMealEntry(
            id: 'm',
            date: DateTime(2026, 10, 4),
            slotId: 'dinner',
            recipeId: 'gestern',
            quantity: 2,
          ),
        ],
        seed: seed,
      );
      expect(result.single.recipe.id, 'neu');
    }
  });

  test('lange nicht Gekochtes wird so genannt', () {
    final result = _suggest(
      <Recipe>[_r('alt', cooked: DateTime(2026, 8, 1))],
      wishes: <MealWish>[_evenings.first],
    );
    expect(result.single.reasons, <SuggestionReason>[SuggestionReason.longAgo]);
  });

  test('ausgeschlossene Paare kommen nicht wieder', () {
    final wish = _evenings.first;
    final result = _suggest(
      <Recipe>[_r('a'), _r('b')],
      wishes: <MealWish>[wish],
      rejected: <String>{'${wish.key}|a'},
    );
    expect(result.single.recipe.id, 'b');
  });

  group('bald Fälliges', () {
    final cream = PantryItem(
      id: 'c',
      name: 'Sahne',
      quantity: const Quantity(1, 'pack'),
      expiresOn: DateTime(2026, 10, 6),
    );
    final withCream = _r(
      'sahnig',
    ).copyWith(ingredients: <Ingredient>[ing('s', 'Sahne', 200, 'ml')]);
    final others = <Recipe>[for (var i = 0; i < 8; i++) _r('r$i')];

    test('kommt vor dem Datum einmal auf den Plan, mit Begründung', () {
      for (var seed = 0; seed < 20; seed++) {
        final result = const WeekSuggester().suggest(
          wishes: _evenings,
          recipes: <Recipe>[...others, withCream],
          planned: const <PlannedMealEntry>[],
          availability: const <String, RecipeAvailability>{},
          seed: seed,
          expiring: <PantryItem>[cream],
        );
        final first = result.first;
        expect(first.recipe.id, 'sahnig', reason: 'seed $seed');
        expect(first.reasons.first, SuggestionReason.leftovers);
        expect(first.leftovers, <String>['Sahne']);
        expect(result.skip(1).where((s) => s.leftovers.isNotEmpty), isEmpty);
      }
    });

    test('nach dem Datum gibt es dafür keinen Vorzug', () {
      final result = const WeekSuggester().suggest(
        wishes: <MealWish>[_evenings.last],
        recipes: <Recipe>[withCream],
        planned: const <PlannedMealEntry>[],
        availability: const <String, RecipeAvailability>{},
        seed: 3,
        expiring: <PantryItem>[cream],
      );
      expect(
        result.single.reasons,
        isNot(contains(SuggestionReason.leftovers)),
      );
    });

    test('schon Gewähltes verbraucht den Vorrat', () {
      final also = _r(
        'auch',
      ).copyWith(ingredients: <Ingredient>[ing('t', 'Sahne', 100, 'ml')]);
      final result = const WeekSuggester().suggest(
        wishes: <MealWish>[_evenings[1]],
        recipes: <Recipe>[also],
        planned: const <PlannedMealEntry>[],
        availability: const <String, RecipeAvailability>{},
        seed: 5,
        fixed: <MealSuggestion>[
          MealSuggestion(wish: _evenings.first, recipe: withCream),
        ],
        expiring: <PantryItem>[cream],
      );
      expect(result.single.leftovers, isEmpty);
    });
  });

  test('ohne passendes Rezept gibt es keinen Vorschlag', () {
    expect(
      _suggest(
        <Recipe>[_r('a')],
        wishes: <MealWish>[MealWish(DateTime(2026, 10, 5), 'breakfast')],
      ),
      isEmpty,
    );
    expect(_suggest(const <Recipe>[]), isEmpty);
  });
}
