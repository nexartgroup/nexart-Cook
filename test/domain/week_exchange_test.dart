import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/exchange/recipe_exchange.dart';
import 'package:nexart_cook/domain/exchange/week_exchange.dart';
import 'package:nexart_cook/domain/exchange/week_import.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';

import '../support/builders.dart';

final DateTime _monday = DateTime(2026, 10, 5);
const Set<String> _slots = <String>{'breakfast', 'lunch', 'dinner'};

final _data = sampleBackupData();
final Map<String, Recipe> _recipes = <String, Recipe>{
  for (final r in _data.recipes) r.id: r,
};

SharedWeek _shared({List<PlannedMealEntry>? entries}) {
  final bytes = const WeekExchange().export(
    weekStart: _monday,
    entries: entries ?? _data.mealPlan,
    recipes: _recipes,
    personNames: <String, String>{for (final p in _data.persons) p.id: p.name},
    images: _data.images,
  );
  return const WeekExchange().parse(bytes);
}

WeekImportPlan _plan(
  SharedWeek week, {
  DateTime? target,
  List<Recipe> library = const <Recipe>[],
  List<PlannedMealEntry> existing = const <PlannedMealEntry>[],
  List<Person> persons = const <Person>[],
  bool replace = false,
}) => const WeekImporter().plan(
  week: week,
  targetWeek: target ?? _monday,
  library: library,
  existing: existing,
  persons: persons,
  slotIds: _slots,
  replace: replace,
);

void main() {
  test('Woche mit Rezepten, Fotos und Namen bleibt erhalten', () {
    final week = _shared();
    expect(week.weekStart, _monday);
    expect(week.recipes.keys, unorderedEquals(<String>['r-pasta', 'pizza']));
    expect(week.meals.map((m) => (m.day, m.recipeKey)), <(int, String)>[
      (0, 'r-pasta'),
      (1, 'pizza'),
    ]);
    expect(week.meals.first.persons, <String>['Anna', 'Ben']);
    final pasta = week.recipes['r-pasta']!.recipe;
    expect(pasta.id, isNot('r-pasta'));
    expect(week.images.single.id, pasta.imageId);
    expect(WeekExchange.fileName(_monday), 'nexartcook-woche-2026-KW41.json');
  });

  test('nur Mahlzeiten der Woche werden geteilt', () {
    final week = _shared(
      entries: <PlannedMealEntry>[
        entry('x', DateTime(2026, 10, 12), 'dinner', 'pizza', 1),
        entry('y', DateTime(2026, 10, 11), 'lunch', 'pizza', 1),
      ],
    );
    expect(week.meals.single.day, 6);
    expect(week.recipes.keys, <String>['pizza']);
  });

  test('in eine leere Sammlung: neue Rezepte, Tage verschoben, Personen', () {
    const anna = Person(id: 'a', householdId: 'h', name: 'anna');
    const dora = Person(id: 'd', householdId: 'h', name: 'Dora');
    final plan = _plan(
      _shared(),
      target: DateTime(2026, 10, 19),
      persons: <Person>[anna, dora],
    );
    expect(plan.newRecipes, hasLength(2));
    expect(plan.meals.map((m) => m.entry.date), <DateTime>[
      DateTime(2026, 10, 19),
      DateTime(2026, 10, 20),
    ]);
    expect(plan.meals.every((m) => m.isNew), isTrue);
    // Anna passt per Name, Ben gibt es hier nicht.
    expect(plan.meals.first.entry.personIds, <String>['a']);
    expect(plan.meals.first.entry.quantity, 2);
  });

  test('vorhandene gleiche Rezepte werden genutzt, nichts doppelt', () {
    final plan = _plan(
      _shared(),
      library: _data.recipes,
      existing: _data.mealPlan,
    );
    expect(plan.newRecipes, isEmpty);
    expect(plan.meals, isEmpty);
    expect(plan.alreadyPlanned, 2);
  });

  test('anders zusammengesetzt gilt als neues Rezept', () {
    final changed = _recipes['pizza']!.copyWith(
      ingredients: <Ingredient>[ing('z', 'Pizza', 2, 'pack')],
    );
    final plan = _plan(
      _shared(),
      library: <Recipe>[_recipes['r-pasta']!, changed],
      target: DateTime(2026, 10, 12),
    );
    expect(plan.newRecipes.single.recipe.name, 'TK-Pizza');
    expect(plan.meals.map((m) => m.isNew), <bool>[false, true]);
  });

  test('dazulegen oder ersetzen', () {
    final existing = <PlannedMealEntry>[
      entry('mine', _monday, 'dinner', 'andere', 1),
      entry('other', _monday, 'lunch', 'andere', 1),
    ];
    final added = _plan(_shared(), existing: existing);
    expect(added.removeEntryIds, isEmpty);
    expect(added.meals.first.entry.position, 1);
    final replaced = _plan(_shared(), existing: existing, replace: true);
    expect(replaced.removeEntryIds, <String>['mine']);
    expect(replaced.meals.first.entry.position, 0);
  });

  test('unbekannte Mahlzeit wird Abendbrot, kaputte Einträge fallen weg', () {
    final bytes = const WeekExchange().export(
      weekStart: _monday,
      entries: <PlannedMealEntry>[entry('x', _monday, 'brunch', 'pizza', 1)],
      recipes: _recipes,
    );
    final json = jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;
    (json['meals']! as List<Object?>)
      ..add(<String, Object?>{'day': 9, 'slot': 'x', 'recipe': 'pizza'})
      ..add('Unsinn');
    final week = const WeekExchange().parse(utf8.encode(jsonEncode(json)));
    expect(week.meals, hasLength(1));
    expect(_plan(week).meals.single.entry.slotId, 'dinner');
  });

  test('fremde Dateien werden abgewiesen', () {
    final recipes = const RecipeExchange().export(
      _data.recipes,
      variant: ExchangeVariant.minimal,
    );
    expect(RecipeExchange.formatOf(recipes), RecipeExchange.formatName);
    expect(
      () => const WeekExchange().parse(recipes),
      throwsA(
        isA<ExchangeException>().having(
          (e) => e.code,
          'code',
          ExchangeErrorCode.notARecipeFile,
        ),
      ),
    );
    expect(RecipeExchange.formatOf(utf8.encode('hallo')), isNull);
  });
}
