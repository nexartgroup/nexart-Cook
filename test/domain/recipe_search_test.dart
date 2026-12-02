import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/recipes/category_guesser.dart';
import 'package:nexart_cook/domain/recipes/ingredient_key.dart';
import 'package:nexart_cook/domain/recipes/recipe_search.dart';

import '../support/builders.dart';

void main() {
  final recipes = <Recipe>[
    recipe(
      id: 'spaghetti',
      name: 'Spaghetti Carbonara',
      ingredients: <Ingredient>[
        ing('1', 'Spaghetti', 400, 'g'),
        ing('2', 'Eier', 3, 'piece'),
        ing('3', 'Speck', 150, 'g'),
      ],
      tags: <String>['Pasta', 'schnell'],
    ),
    recipe(
      id: 'gemuese',
      name: 'Gemüsepfanne',
      ingredients: <Ingredient>[
        ing('1', 'Paprika', 2, 'piece'),
        ing('2', 'Zucchini', 1, 'piece'),
      ],
      tags: <String>['vegan', 'schnell'],
      dietIds: <String>['vegan'],
    ),
    recipe(
      id: 'kaesespaetzle',
      name: 'Käsespätzle',
      ingredients: <Ingredient>[
        ing('1', 'Mehl', 300, 'g'),
        ing('2', 'Käse', 200, 'g'),
      ],
      tags: <String>['Pasta', 'vegetarisch'],
      dietIds: <String>['vegetarian'],
    ),
    recipe(
      id: 'satay',
      name: 'Hähnchen Satay',
      ingredients: <Ingredient>[
        ing('1', 'Hähnchen', 500, 'g'),
        ing('2', 'Erdnussbutter', 3, 'tbsp'),
      ],
      tags: <String>['Grill'],
    ),
  ];
  final index = RecipeSearchIndex(recipes);

  Person person(
    String id, {
    List<String> diets = const [],
    List<String> restrictions = const [],
  }) => Person(
    id: id,
    householdId: 'h',
    name: id,
    dietIds: diets,
    restrictions: restrictions,
  );

  group('Suche', () {
    test('Rezeptname (Teilwort, ohne Umlaute und Groß/Klein)', () {
      expect(index.search('carbo'), ['spaghetti']);
      expect(index.search('KASESPATZLE'), ['kaesespaetzle']);
      expect(index.search('gemüse'), ['gemuese']);
    });

    test('Zutaten', () {
      expect(index.search('paprika'), ['gemuese']);
      expect(index.search('käse'), ['kaesespaetzle']);
      expect(index.search('speck'), ['spaghetti']);
    });

    test('Tags', () {
      expect(index.search('pasta').toSet(), {'spaghetti', 'kaesespaetzle'});
      expect(index.search('grill'), ['satay']);
    });

    test('freier Text (Schritte, Beschreibung)', () {
      final r = recipe(
        id: 'x',
        name: 'Etwas',
        steps: <RecipeStep>[step('s', 'Im Ofen knusprig backen')],
      );
      expect(RecipeSearchIndex([r]).search('knusprig'), ['x']);
    });

    test('mehrere Suchwörter müssen alle vorkommen', () {
      expect(index.search('spaghetti speck'), ['spaghetti']);
      expect(index.search('spaghetti paprika'), isEmpty);
    });

    test('Namenstreffer stehen vor Zutatentreffern', () {
      final list = RecipeSearchIndex([
        recipe(
          id: 'a',
          name: 'Zitronenkuchen',
          ingredients: <Ingredient>[ing('1', 'Mehl', 1, 'g')],
        ),
        recipe(id: 'b', name: 'Mehlspeise'),
      ]);
      expect(list.search('mehl'), ['b', 'a']);
    });

    test('leere Suche liefert alle Rezepte alphabetisch', () {
      expect(index.search(''), [
        'gemuese',
        'satay',
        'kaesespaetzle',
        'spaghetti',
      ]);
    });

    test('nichts gefunden', () {
      expect(index.search('quatsch'), isEmpty);
    });
  });

  group('Filter (kombinierbar)', () {
    test('Tag-Filter', () {
      expect(
        index.search('', filter: const RecipeFilter(tags: {'schnell'})).toSet(),
        {'spaghetti', 'gemuese'},
      );
      expect(
        index.search(
          '',
          filter: const RecipeFilter(tags: {'pasta', 'schnell'}),
        ),
        ['spaghetti'],
      );
    });

    test(
      'Ernährungsfilter berücksichtigt Implikation (vegan ⊂ vegetarisch)',
      () {
        expect(
          index
              .search('', filter: const RecipeFilter(dietIds: {'vegetarian'}))
              .toSet(),
          {'gemuese', 'kaesespaetzle'},
        );
        expect(
          index.search('', filter: const RecipeFilter(dietIds: {'vegan'})),
          ['gemuese'],
        );
      },
    );

    test('Suche + Tag + Ernährung kombiniert', () {
      final result = index.search(
        'pfanne',
        filter: const RecipeFilter(tags: {'schnell'}, dietIds: {'vegan'}),
      );
      expect(result, ['gemuese']);
      final none = index.search(
        'pfanne',
        filter: const RecipeFilter(tags: {'grill'}),
      );
      expect(none, isEmpty);
    });

    test('Profilfilter: Ernährungsform der Person', () {
      final vegetarian = person('v', diets: ['vegetarian']);
      final result = index.search(
        '',
        filter: RecipeFilter(profiles: [vegetarian]),
      );
      expect(result.toSet(), {'gemuese', 'kaesespaetzle'});
    });

    test('Profilfilter: Einschränkung (Erdnüsse) schließt Rezept aus', () {
      final allergic = person('a', restrictions: ['Erdnüsse']);
      final result = index.search(
        '',
        filter: RecipeFilter(profiles: [allergic]),
      );
      expect(result.contains('satay'), isFalse);
      expect(result.length, 3);
    });

    test('Suchergebnisse respektieren aktive Profilfilter', () {
      final allergic = person('a', restrictions: ['Erdnuss']);
      expect(index.search('hähnchen'), ['satay']);
      expect(
        index.search('hähnchen', filter: RecipeFilter(profiles: [allergic])),
        isEmpty,
      );
    });

    test('mehrere Profile: Rezept muss für ALLE geeignet sein', () {
      final v = person('v', diets: ['vegetarian']);
      final cheeseFree = person('k', restrictions: ['Käse']);
      final result = index.search(
        '',
        filter: RecipeFilter(profiles: [v, cheeseFree]),
      );
      expect(result, ['gemuese']);
    });

    test('Favoriten und Maximaldauer', () {
      final r = [
        recipe(
          id: 'a',
          name: 'A',
          steps: <RecipeStep>[step('s', 'x', timer: 600)],
        ).copyWith(favorite: true),
        recipe(
          id: 'b',
          name: 'B',
          steps: <RecipeStep>[step('s', 'x', timer: 3600)],
        ),
        recipe(id: 'c', name: 'C'),
      ];
      final idx = RecipeSearchIndex(r);
      expect(idx.search('', filter: const RecipeFilter(favoritesOnly: true)), [
        'a',
      ]);
      expect(idx.search('', filter: const RecipeFilter(maxMinutes: 30)), ['a']);
    });

    test('Tag-Häufigkeiten', () {
      final counts = index.tagCounts;
      expect(counts['schnell'], 2);
      expect(counts['pasta'], 2);
    });
  });

  test('Performance: 5000 Rezepte', () {
    final many = <Recipe>[
      for (var i = 0; i < 5000; i++)
        recipe(
          id: 'r$i',
          name: 'Rezept Nummer $i',
          ingredients: <Ingredient>[
            ing('1', 'Zutat ${i % 50}', 1, 'g'),
            ing('2', 'Salz', 1, 'pinch'),
          ],
          tags: <String>['tag${i % 30}'],
        ),
    ];
    final sw = Stopwatch()..start();
    final idx = RecipeSearchIndex(many);
    final build = sw.elapsedMilliseconds;
    sw.reset();
    final hits = idx.search(
      'zutat 7',
      filter: const RecipeFilter(tags: {'tag7'}),
    );
    sw.stop();
    expect(hits, isNotEmpty);
    expect(build, lessThan(2000));
    expect(sw.elapsedMilliseconds, lessThan(300));
  });

  group('IngredientKey', () {
    test('Singular und Plural führen zum selben Schlüssel', () {
      for (final pair in [
        ['Zwiebel', 'Zwiebeln'],
        ['Tomate', 'Tomaten'],
        ['Karotte', 'Karotten'],
        ['Kartoffel', 'Kartoffeln'],
        ['Ei', 'Eier'],
        ['Möhre', 'Möhren'],
        ['onion', 'onions'],
        ['egg', 'eggs'],
        ['Käse', 'KÄSE'],
      ]) {
        expect(
          IngredientKey.of(pair[0]),
          IngredientKey.of(pair[1]),
          reason: pair.toString(),
        );
      }
    });

    test('verschiedene Zutaten bleiben verschieden', () {
      expect(IngredientKey.of('Mehl'), isNot(IngredientKey.of('Zucker')));
      expect(IngredientKey.of('Reis'), isNot(IngredientKey.of('Reisessig')));
    });

    test('Klammerzusätze werden ignoriert', () {
      expect(IngredientKey.of('Eier (Größe M)'), IngredientKey.of('Eier'));
    });
  });

  group('CategoryGuesser', () {
    test('typische Zutaten', () {
      expect(CategoryGuesser.guess('Tomaten'), 'produce');
      expect(CategoryGuesser.guess('Milch'), 'dairy');
      expect(CategoryGuesser.guess('Hackfleisch'), 'meat_fish');
      expect(CategoryGuesser.guess('TK-Pizza'), 'frozen');
      expect(CategoryGuesser.guess('Mehl'), 'pantry');
      expect(CategoryGuesser.guess('Olivenöl'), 'spices');
      expect(CategoryGuesser.guess('Salz'), 'spices');
      expect(CategoryGuesser.guess('Spaghetti'), 'pantry');
      expect(CategoryGuesser.guess('Brötchen'), 'bakery');
      expect(CategoryGuesser.guess('Mineralwasser'), 'beverages');
      expect(CategoryGuesser.guess('Kokosmilch'), 'canned');
      expect(CategoryGuesser.guess('garlic'), 'produce');
      expect(CategoryGuesser.guess('Irgendwas Komisches'), 'other');
    });
  });
}
