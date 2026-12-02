import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/recipes/name_suggestions.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

void main() {
  final pasta = recipe(
    id: 'r1',
    name: 'Pasta mit Tomatensoße',
    ingredients: <Ingredient>[
      ing('a', 'Nudeln', 250, 'g', category: 'pantry'),
      ing('b', 'Tomaten', 400, 'g', category: 'produce'),
      ing('c', 'Zwiebel', 1, 'piece', category: 'produce'),
    ],
  );
  final soup = recipe(
    id: 'r2',
    name: 'Zwiebelsuppe',
    ingredients: <Ingredient>[
      ing('d', 'Zwiebeln', 3, 'piece', category: 'produce'),
      ing('e', 'Tomaten', 1, 'kg', category: 'produce'),
      ing('f', 'Brühe', 500, 'ml', category: 'pantry'),
    ],
  );
  final pantry = <PantryItem>[
    const PantryItem(id: 'p1', name: 'Mehl', quantity: Quantity(1, 'kg')),
    const PantryItem(id: 'p2', name: 'nudeln', quantity: Quantity(500, 'g')),
  ];
  final manual = <ManualShoppingItem>[
    ManualShoppingItem(
      id: 'm1',
      name: 'Käse',
      categoryId: 'dairy',
      quantity: const Quantity(200, 'g'),
      createdAt: testNow,
    ),
  ];

  List<NameSuggestion> build() => NameSuggestions.build(
    recipes: <Recipe>[pasta, soup],
    pantry: pantry,
    manualItems: manual,
  );

  group('Vorschläge sammeln', () {
    test('Zutaten aus Rezepten, frühere Einträge und Rezeptnamen', () {
      final names = build().map((s) => s.name).toList();
      expect(
        names,
        containsAll(<String>[
          'Nudeln',
          'Tomaten',
          'Zwiebel',
          'Brühe',
          'Mehl',
          'Käse',
          'Pasta mit Tomatensoße',
          'Zwiebelsuppe',
        ]),
      );
    });

    test('gleiche Zutat in anderer Schreibweise zählt einmal', () {
      final all = build();
      expect(
        all
            .where((s) => s.name.toLowerCase().startsWith('zwiebel'))
            .map((s) => s.name),
        containsAll(<String>['Zwiebel', 'Zwiebelsuppe']),
      );
      expect(all.where((s) => s.name.toLowerCase() == 'nudeln'), hasLength(1));
      // Die Schreibweise aus dem Rezept hat Vorrang vor der aus dem Vorrat.
      expect(
        all.firstWhere((s) => s.name.toLowerCase() == 'nudeln').name,
        'Nudeln',
      );
    });

    test('Art: Zutat vor früherem Eintrag vor Rezeptname', () {
      final all = {for (final s in build()) s.name: s.kind};
      expect(all['Nudeln'], SuggestionKind.ingredient);
      expect(all['Mehl'], SuggestionKind.earlier);
      expect(all['Käse'], SuggestionKind.earlier);
      expect(all['Zwiebelsuppe'], SuggestionKind.recipe);
    });

    test(
      'übliche Einheit und Warengruppe stammen aus den häufigsten Angaben',
      () {
        final tomaten = build().firstWhere((s) => s.name == 'Tomaten');
        // zweimal g/kg gemischt: gleich häufig, die erste gewinnt
        expect(tomaten.unitId, isIn(<String>['g', 'kg']));
        expect(tomaten.categoryId, 'produce');
        final kaese = build().firstWhere((s) => s.name == 'Käse');
        expect(kaese.unitId, 'g');
        expect(kaese.categoryId, 'dairy');
      },
    );

    test('ohne Daten gibt es keine Vorschläge', () {
      expect(NameSuggestions.build(recipes: const <Recipe>[]), isEmpty);
    });
  });

  group('Vorschläge zur Eingabe', () {
    final all = build();
    List<String> match(String query, {int limit = 6}) => NameSuggestions.match(
      all,
      query,
      limit: limit,
    ).map((s) => s.name).toList();

    test('leere Eingabe: nichts', () {
      expect(match(''), isEmpty);
      expect(match('   '), isEmpty);
    });

    test(
      'Wortanfang vor Wortmitte; ohne Groß-/Kleinschreibung und Umlaute',
      () {
        expect(match('tom').first, 'Tomaten');
        expect(match('KAS').first, 'Käse');
        expect(match('bruh').first, 'Brühe');
      },
    );

    test(
      'beginnt der Name mit der Eingabe, steht er vor Treffern in späteren Wörtern',
      () {
        // "Tomatensoße" steckt im Rezeptnamen, "Tomaten" beginnt damit.
        final result = match('tomat');
        expect(result.first, 'Tomaten');
        expect(result, contains('Pasta mit Tomatensoße'));
      },
    );

    test('Zutaten vor Rezeptnamen bei gleichem Treffergrad', () {
      final result = match('zwiebel');
      expect(
        result.indexOf('Zwiebel'),
        lessThan(result.indexOf('Zwiebelsuppe')),
      );
    });

    test('ist die Eingabe schon der ganze Name, kommt kein Vorschlag dazu', () {
      expect(match('Mehl'), isEmpty);
      expect(match('mehl'), isEmpty);
    });

    test('Begrenzung der Anzahl', () {
      expect(match('e', limit: 3), hasLength(3));
    });

    test('nichts passt: leer', () {
      expect(match('xyz'), isEmpty);
    });
  });
}
