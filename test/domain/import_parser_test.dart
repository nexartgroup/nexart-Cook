import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/importing/duration_parser.dart';
import 'package:nexart_cook/domain/importing/ingredient_line_parser.dart';
import 'package:nexart_cook/domain/importing/recipe_draft.dart';
import 'package:nexart_cook/domain/importing/recipe_text_parser.dart';
import 'package:nexart_cook/domain/recipes/recipe_validation.dart';

ParsedIngredient one(String line) {
  final result = IngredientLineParser.parse(line);
  expect(result.length, 1, reason: line);
  return result.single;
}

void expectIng(
  String line,
  double amount,
  String unit,
  String name, {
  String? note,
}) {
  final p = one(line);
  expect(p.amount, closeTo(amount, 1e-6), reason: '$line → ${p.amount}');
  expect(p.unitId, unit, reason: line);
  expect(p.name, name, reason: line);
  expect(p.note, note, reason: line);
}

void main() {
  group('Zutatenzeilen', () {
    test('Standardformen (de)', () {
      expectIng('500 g Mehl', 500, 'g', 'Mehl');
      expectIng('500g Mehl', 500, 'g', 'Mehl');
      expectIng('300 ml Milch', 300, 'ml', 'Milch');
      expectIng('2 EL Olivenöl', 2, 'tbsp', 'Olivenöl');
      expectIng('2 EL. Olivenöl', 2, 'tbsp', 'Olivenöl');
      expectIng('1 TL Salz', 1, 'tsp', 'Salz');
      expectIng('1 Packung Nudeln', 1, 'pack', 'Nudeln');
      expectIng('2 Stück Pizza', 2, 'piece', 'Pizza');
      expectIng('1 Prise Zucker', 1, 'pinch', 'Zucker');
      expectIng('1 Bund Petersilie', 1, 'bunch', 'Petersilie');
      expectIng('1 Dose Tomaten', 1, 'can', 'Tomaten');
      expectIng('3 Scheiben Brot', 3, 'slice', 'Brot');
      expectIng('1 Tasse Reis', 1, 'cup', 'Reis');
      expectIng('1 Liter Wasser', 1, 'l', 'Wasser');
      expectIng('0,5 l Milch', 0.5, 'l', 'Milch');
      expectIng('1.5 kg Kartoffeln', 1.5, 'kg', 'Kartoffeln');
    });

    test('ohne Einheit', () {
      expectIng('3 Eier', 3, 'none', 'Eier');
      expectIng('1 Zwiebel', 1, 'none', 'Zwiebel');
      expectIng('2 große Zwiebeln', 2, 'none', 'Große Zwiebeln');
    });

    test('Knoblauchzehen und ähnliche zusammengesetzte Einheiten', () {
      expectIng('2 Knoblauchzehen', 2, 'clove', 'Knoblauch');
      expectIng('2 Zehen Knoblauch', 2, 'clove', 'Knoblauch');
      expectIng('3 cloves garlic', 3, 'clove', 'Garlic');
    });

    test('Brüche und gemischte Zahlen', () {
      expectIng('1/2 TL Salz', 0.5, 'tsp', 'Salz');
      expectIng('½ Bund Petersilie', 0.5, 'bunch', 'Petersilie');
      expectIng('1 1/2 Tassen Milch', 1.5, 'cup', 'Milch');
      expectIng('1½ EL Honig', 1.5, 'tbsp', 'Honig');
      expectIng('1 ½ EL Honig', 1.5, 'tbsp', 'Honig');
      expectIng('¾ l Brühe', 0.75, 'l', 'Brühe');
    });

    test('Bereiche nehmen den oberen Wert', () {
      expectIng('2-3 Zwiebeln', 3, 'none', 'Zwiebeln');
      expectIng('2 bis 3 EL Öl', 3, 'tbsp', 'Öl');
      expectIng('1–2 TL Zimt', 2, 'tsp', 'Zimt');
    });

    test('Hinweise werden als Notiz abgetrennt', () {
      expectIng('3 Eier (Größe M)', 3, 'none', 'Eier', note: 'Größe M');
      expectIng('400 g Tomaten, gehackt', 400, 'g', 'Tomaten', note: 'gehackt');
      expectIng(
        '2 Zwiebeln, fein gehackt',
        2,
        'none',
        'Zwiebeln',
        note: 'fein gehackt',
      );
      expectIng('1 Dose Tomaten (400 g)', 1, 'can', 'Tomaten', note: '400 g');
    });

    test('Präfixe und Füllwörter', () {
      expectIng('ca. 200 ml Milch', 200, 'ml', 'Milch');
      expectIng('etwa 2 EL Zucker', 2, 'tbsp', 'Zucker');
      expectIng('200 g von der Butter', 200, 'g', 'Der Butter');
      expectIng('1 gehäufter EL Zucker', 1, 'tbsp', 'Zucker');
    });

    test('Aufzählungszeichen werden entfernt', () {
      expectIng('- 500 g Mehl', 500, 'g', 'Mehl');
      expectIng('• 2 EL Öl', 2, 'tbsp', 'Öl');
      expectIng('☐ 1 Zwiebel', 1, 'none', 'Zwiebel');
    });

    test('englische Zeilen', () {
      expectIng('1 cup flour', 1, 'cup', 'Flour');
      expectIng('2 tbsp olive oil', 2, 'tbsp', 'Olive oil');
      expectIng('1/2 tsp salt', 0.5, 'tsp', 'Salt');
      expectIng('1 pinch of sugar', 1, 'pinch', 'Sugar');
      expectIng('2 slices bacon', 2, 'slice', 'Bacon');
      expectIng('1 lb potatoes', 1, 'none', 'Lb potatoes');
    });

    test('ohne Menge: Salz nach Geschmack → Prise', () {
      final p = one('Salz nach Geschmack');
      expect(p.name, 'Salz');
      expect(p.amountDetected, isFalse);
      expect(p.unitId, 'pinch');
      final q = one('Wasser');
      expect(q.amountDetected, isFalse);
      expect(q.amount, 1);
      expect(q.unitId, 'none');
    });

    test('"Salz und Pfeffer" ergibt zwei Zutaten', () {
      final result = IngredientLineParser.parse('Salz und Pfeffer');
      expect(result.map((r) => r.name), ['Salz', 'Pfeffer']);
      expect(IngredientLineParser.parse('Salz, Pfeffer').map((r) => r.name), [
        'Salz',
        'Pfeffer',
      ]);
    });

    test('Überschriften, leere Zeilen und reine Mengen sind keine Zutaten', () {
      expect(IngredientLineParser.parse('Für den Teig:'), isEmpty);
      expect(IngredientLineParser.parse('   '), isEmpty);
      expect(IngredientLineParser.parse('400 g'), isEmpty);
    });
  });

  group('Zeitangaben', () {
    int? sec(String s) => DurationParser.firstSeconds(s);
    test('Minuten, Stunden, Sekunden', () {
      expect(sec('20 Minuten kochen'), 1200);
      expect(sec('nach 5 Min. wenden'), 300);
      expect(sec('1 Stunde ruhen lassen'), 3600);
      expect(sec('30 Sek. rösten'), 30);
      expect(sec('15 minutes'), 900);
      expect(sec('2 hours'), 7200);
      expect(sec('0,5 Std.'), 1800);
    });

    test('Bereiche nehmen den oberen Wert', () {
      expect(sec('5-7 Minuten'), 420);
      expect(sec('10 bis 12 Min.'), 720);
    });

    test('zusammengesetzte Angaben', () {
      expect(sec('1 Std. 30 Min. backen'), 5400);
      expect(sec('1 Stunde und 15 Minuten'), 4500);
    });

    test('Umgangssprache', () {
      expect(sec('eine halbe Stunde ziehen lassen'), 1800);
      expect(sec('eine Viertelstunde'), 900);
    });

    test('keine Zeit im Text', () {
      expect(sec('Zwiebeln schälen'), isNull);
      expect(sec('bei 180 °C backen'), isNull);
      expect(sec('2 Minzblätter'), isNull);
    });

    test('nur die erste Angabe zählt', () {
      expect(sec('5 Min. anbraten, dann 10 Min. köcheln'), 300);
    });

    test('ISO-8601', () {
      expect(DurationParser.fromIso8601('PT1H30M'), 5400);
      expect(DurationParser.fromIso8601('PT45M'), 2700);
      expect(DurationParser.fromIso8601('P0DT20M'), 1200);
      expect(DurationParser.fromIso8601('PT0S'), isNull);
      expect(DurationParser.fromIso8601('quatsch'), isNull);
      expect(DurationParser.fromIso8601(null), isNull);
    });
  });

  group('RecipeTextParser', () {
    const parser = RecipeTextParser();

    const german = '''
Spaghetti Aglio e Olio

Portionen: 2
Zubereitungszeit: 25 Minuten

Zutaten
250 g Spaghetti
4 Knoblauchzehen
6 EL Olivenöl
1 TL Chiliflocken
Salz
1 Bund Petersilie

Zubereitung
1. Spaghetti in reichlich Salzwasser 10 Minuten bissfest kochen.
2. Knoblauch in dünne Scheiben schneiden und in Olivenöl bei mittlerer Hitze 3 Minuten anbraten.
3. Chiliflocken zugeben, Spaghetti abgießen und mit etwas Nudelwasser unter den Knoblauch mischen.
4. Mit Petersilie und Salz abschmecken und sofort servieren.
''';

    test(
      'deutsches Rezept: Name, Portionen, Dauer, Zutaten, Schritte, Timer',
      () {
        final draft = parser.parse(german);
        expect(draft.name, 'Spaghetti Aglio e Olio');
        expect(draft.yieldAmount, 2);
        expect(draft.yieldUnitId, 'portion');
        expect(draft.durationMinutes, 25);
        expect(draft.ingredients.map((i) => i.name), [
          'Spaghetti',
          'Knoblauch',
          'Olivenöl',
          'Chiliflocken',
          'Salz',
          'Petersilie',
        ]);
        expect(draft.ingredients[0].amount, 250);
        expect(draft.ingredients[0].unitId, 'g');
        expect(draft.ingredients[1].unitId, 'clove');
        expect(draft.ingredients[1].amount, 4);
        expect(draft.ingredients[2].unitId, 'tbsp');
        expect(draft.ingredients[4].amountDetected, isFalse);
        expect(draft.steps.length, 4);
        expect(draft.steps[0].text, startsWith('Spaghetti in reichlich'));
        expect(draft.steps[0].timerSeconds, 600);
        expect(draft.steps[1].timerSeconds, 180);
        expect(draft.steps[2].timerSeconds, isNull);
        expect(
          draft.warnings.map((w) => w.code),
          contains(ImportWarningCode.amountMissing),
        );
        expect(
          draft.warnings.map((w) => w.code),
          isNot(contains(ImportWarningCode.noStepsFound)),
        );
      },
    );

    test(
      'Entwurf wird zu einem Rezept mit Zuordnung der erwähnten Zutaten',
      () {
        final recipe = parser.parse(german).toRecipe();
        expect(recipe.name, 'Spaghetti Aglio e Olio');
        expect(recipe.yieldQuantity.amount, 2);
        expect(recipe.ingredients.length, 6);
        final result = const RecipeValidator().validate(recipe);
        // Struktur ist gültig; erwähnte Zutaten sind verbraucht.
        expect(result.isValid, isTrue);
        final knoblauch = recipe.ingredients.firstWhere(
          (i) => i.name == 'Knoblauch',
        );
        final stepWithGarlic = recipe.steps.indexWhere(
          (s) => s.uses.any((u) => u.ingredientId == knoblauch.id),
        );
        expect(stepWithGarlic, 1);
        // Kategorien werden geraten.
        expect(
          recipe.ingredients.firstWhere((i) => i.name == 'Olivenöl').categoryId,
          'spices',
        );
        expect(
          recipe.ingredients
              .firstWhere((i) => i.name == 'Petersilie')
              .categoryId,
          'produce',
        );
        expect(recipe.steps[0].timerSeconds, 600);
      },
    );

    test('englisches Rezept', () {
      const text = '''
Pancakes
Serves 4
Prep time: 10 minutes
Cook time: 15 minutes

Ingredients
1 cup flour
2 tbsp sugar
1 tsp baking powder
1 cup milk
1 egg

Directions
Mix the dry ingredients. Whisk in the milk and the egg until smooth.
Fry in a hot pan for 2 minutes per side.
''';
      final draft = parser.parse(text);
      expect(draft.name, 'Pancakes');
      expect(draft.yieldAmount, 4);
      expect(draft.durationMinutes, 25);
      expect(draft.ingredients.length, 5);
      expect(draft.ingredients.first.unitId, 'cup');
      expect(draft.steps.length, 2);
      expect(draft.steps[1].timerSeconds, 120);
    });

    test('Menge als Stück: "Menge: 2 Stück"', () {
      final draft = parser.parse(
        'TK-Pizza\nMenge: 2 Stück\n\nZutaten\n1 Packung TK-Pizza\n\nZubereitung\nPizza 12 Minuten backen.',
      );
      expect(draft.name, 'TK-Pizza');
      expect(draft.yieldAmount, 2);
      expect(draft.yieldUnitId, 'piece');
      expect(draft.steps.single.timerSeconds, 720);
    });

    test('ohne Abschnittsmarker: Zeilen werden heuristisch zugeordnet', () {
      const text = '''
Rührei
2 Eier
1 EL Butter
Salz
Die Eier verquirlen und in der heißen Butter unter Rühren stocken lassen. Mit Salz würzen.
''';
      final draft = parser.parse(text);
      expect(draft.name, 'Rührei');
      expect(draft.ingredients.map((i) => i.name), contains('Eier'));
      expect(draft.ingredients.map((i) => i.name), contains('Butter'));
      expect(draft.steps, isNotEmpty);
    });

    test('Zeilenumbrüche mitten im Satz (PDF/OCR) werden zusammengeführt', () {
      const text = '''
Suppe
Zutaten
1 l Brühe
Zubereitung
Die Brühe aufkochen und das Gemüse
darin 15 Minuten weich garen. Danach
pürieren.
''';
      final draft = parser.parse(text);
      expect(draft.steps.length, 1);
      expect(draft.steps.single.text, contains('Gemüse darin 15 Minuten'));
      expect(draft.steps.single.timerSeconds, 900);
    });

    test('langer Absatz ohne Nummerierung wird satzweise geteilt', () {
      final sentence =
          'Die Zwiebeln in Ringe schneiden und in der Pfanne goldbraun anbraten.';
      final text =
          'Name\nZutaten\n1 Zwiebel\nZubereitung\n${List.filled(6, sentence).join(' ')}';
      final draft = parser.parse(text);
      expect(draft.steps.length, greaterThan(1));
    });

    test('Quelle und Tags', () {
      final draft = parser.parse(
        'Kuchen\nQuelle: Oma Erna\nTags: Backen, Dessert\nZutaten\n200 g Mehl\nZubereitung\nBacken.',
      );
      expect(draft.source, 'Oma Erna');
      expect(draft.tags, ['Backen', 'Dessert']);
    });

    test('Zutaten auf einer Zeile: "Zutaten: 2 Eier; 1 EL Öl"', () {
      final draft = parser.parse(
        'Omelett\nZutaten: 2 Eier; 1 EL Öl\nZubereitung: Braten.',
      );
      expect(draft.ingredients.length, 2);
      expect(draft.steps.single.text, 'Braten.');
    });

    test('leerer oder unbrauchbarer Text liefert Hinweise statt Absturz', () {
      final empty = parser.parse('   \n\n');
      expect(empty.isEmpty, isTrue);
      expect(
        empty.warnings.map((w) => w.code),
        containsAll([
          ImportWarningCode.titleNotFound,
          ImportWarningCode.noIngredientsFound,
          ImportWarningCode.noStepsFound,
        ]),
      );
      final gibberish = parser.parse('#@!% ??? 123');
      expect(gibberish.ingredients, isEmpty);
    });

    test('Gesamtzeit hat Vorrang vor Teilzeiten', () {
      final draft = parser.parse(
        'X\nArbeitszeit: 20 Min.\nGesamtzeit: 1 Std. 10 Min.\nZutaten\n1 Ei\nZubereitung\nKochen.',
      );
      expect(draft.durationMinutes, 70);
    });

    test(
      'Zeitbereich und Dezimalzahl am Zeilenanfang sind keine Schrittnummer',
      () {
        final draft = parser.parse(
          'X\nZutaten\n1 Ei\nZubereitung\n1. Wasser aufkochen.\n'
          '5-7 Min. köcheln lassen.\n1.5 l Wasser nachgießen.\n2. Servieren.',
        );
        expect(draft.steps.map((s) => s.text), <String>[
          'Wasser aufkochen. 5-7 Min. köcheln lassen. 1.5 l Wasser nachgießen.',
          'Servieren.',
        ]);
      },
    );
  });
}
