import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/importing/recipe_draft.dart';
import 'package:nexart_cook/domain/products/product_info.dart';
import 'package:nexart_cook/domain/products/product_recipe_builder.dart';
import 'package:nexart_cook/domain/products/product_text_analyzer.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/domain/units/unit_def.dart';

const ProductDraftTexts _texts = ProductDraftTexts(
  missingStep: 'Zubereitung laut Packung.',
  servingsNote: _servings,
  ingredientsNote: _ingredients,
);

String _servings(int n) => 'Laut Packung für $n Portionen.';
String _ingredients(String text) => 'Zutaten des Produkts: $text';

/// Rückseite einer Würzmischung, so wie die Texterkennung sie liefert.
const String _maggiBack = '''
Das brauchen Sie:
250 g Spaghetti
200 g gemischtes Hackfleisch
300 ml Wasser
So wird's gemacht:
1. Spaghetti kochen. Hackfleisch in heißem Öl anbraten.
2. 300 ml Wasser zugießen, Beutelinhalt einrühren und ca. 5 Min. bei mittlerer Hitze kochen. Gelegentlich umrühren.
Zutaten: Stärke, Salz, Zucker, Tomatenpulver (13 %), Gewürze.
Durchschnittliche Nährwerte pro 100 g
Brennwert 1350 kJ
Salz 45 g
Hergestellt von Nestlé Deutschland AG
4 006381 333931
''';

const String _terrineBack = '''
Zubereitung:
1. Deckel bis zur Markierung öffnen.
2. Mit kochendem Wasser bis zur Markierung auffüllen.
3. Gut umrühren und 5 Minuten ziehen lassen.
4. Nochmals umrühren und genießen.
Zutaten: Nudeln (Weizenmehl, Salz), Gemüse, Gewürze.
Nährwerte je 100 g: Energie 1500 kJ
''';

ProductInfo _maggi() => const ProductInfo(
  barcode: '4006381333931',
  name: 'Fix für Tomaten-Bolognese',
  brand: 'Maggi',
  quantity: '42 g',
  ingredientsText: 'Stärke, Salz, Zucker',
);

void main() {
  group('ProductTextAnalyzer', () {
    test('Überschriften: Zutaten, die man braucht, und Zubereitung', () {
      final text = ProductTextAnalyzer.analyze(_maggiBack);
      // Wasser kauft man nicht ein.
      expect(text.needLines, <String>[
        '250 g Spaghetti',
        '200 g gemischtes Hackfleisch',
      ]);
      expect(text.stepLines, hasLength(2));
      expect(text.stepLines.first, startsWith('1. Spaghetti kochen.'));
      expect(text.stepLines.last, contains('ca. 5 Min.'));
      // Zutatenliste, Nährwerte und Hersteller sind keine Schritte.
      expect(text.stepLines.join(' '), isNot(contains('Stärke')));
      expect(text.stepLines.join(' '), isNot(contains('Nestlé')));
      expect(text.stepLines.join(' '), isNot(contains('4 006381')));
    });

    test('Zutaten in einer Zeile mit Kommas', () {
      final text = ProductTextAnalyzer.analyze('''
Sie benötigen: 500 g Hackfleisch, 1 Zwiebel, 250 ml Wasser
Zubereitung: Hackfleisch anbraten.
Pulver einrühren und 10 Minuten köcheln.
''');
      expect(text.needLines, <String>['500 g Hackfleisch', '1 Zwiebel']);
      expect(text.stepLines, hasLength(2));
    });

    test('Überschriftenvarianten', () {
      for (final heading in <String>[
        'So wird\'s gemacht',
        'SO WIRD’S GEMACHT:',
        'Zubereitung :',
        'Zubereitungsempfehlung',
        'Anleitung',
        'So geht\'s',
      ]) {
        final text = ProductTextAnalyzer.analyze(
          '$heading\n1. Wasser aufkochen.\n2. Inhalt einrühren und 3 Min. ziehen lassen.\n',
        );
        expect(text.stepLines, hasLength(2), reason: heading);
        expect(text.stepLines.first, startsWith('1.'), reason: heading);
      }
    });

    test('Portionsangabe wird erkannt', () {
      expect(
        ProductTextAnalyzer.analyze(
          'Für 3 Portionen\nZubereitung\n1. Rühren.',
        ).servings,
        3,
      );
      expect(ProductTextAnalyzer.analyze('für 2 Personen').servings, 2);
      expect(ProductTextAnalyzer.analyze('Ohne Angabe').servings, isNull);
    });

    test('ohne Überschriften: nummerierte Zeilen und Sätze mit Kochverben', () {
      final text = ProductTextAnalyzer.analyze('''
Spaghetti
250 g Spaghetti
1. Wasser zum Kochen bringen.
2. Inhalt einrühren und 5 Min. kochen.
Mindestens haltbar bis Ende: siehe Packung
''');
      expect(text.stepLines, hasLength(2));
      expect(text.needLines, <String>['250 g Spaghetti']);
    });

    test('Zeile mit Menge und Verb ist ein Schritt, keine Zutat', () {
      final text = ProductTextAnalyzer.analyze('''
Für 3 Portionen
250 g Spaghetti nach Packungsanleitung kochen.
300 ml Wasser zugießen, Beutelinhalt einrühren, 5 Min. kochen.
''');
      expect(text.needLines, isEmpty);
      expect(text.stepLines, hasLength(2));
    });

    test('1 EL Öl zum Braten bleibt eine Zutat', () {
      final text = ProductTextAnalyzer.analyze('''
Das brauchen Sie:
200 g Hackfleisch
1 EL Öl zum Braten
Zubereitung:
Hackfleisch anbraten.
''');
      expect(text.needLines, <String>[
        '200 g Hackfleisch',
        '1 EL Öl zum Braten',
      ]);
      expect(text.stepLines, <String>['Hackfleisch anbraten.']);
    });

    test('nummerierte Liste nach der Zutatenliste ist die Zubereitung', () {
      final text = ProductTextAnalyzer.analyze('''
Zutaten: Stärke, Salz, Zucker
Gewürze, Aroma.
1. Wasser kochen.
2. Einrühren.
''');
      expect(text.needLines, isEmpty);
      expect(text.stepLines, hasLength(2));
    });

    test('leerer und unbrauchbarer Text', () {
      expect(ProductTextAnalyzer.analyze('').isEmpty, isTrue);
      expect(ProductTextAnalyzer.analyze('  \n \n').isEmpty, isTrue);
      expect(
        ProductTextAnalyzer.analyze(
          'Nettogewicht 42 g\nBitte recyceln',
        ).isEmpty,
        isTrue,
      );
    });

    test('Name aus dem Text der Vorderseite', () {
      expect(
        ProductTextAnalyzer.guessName(
          'NEU!\nMAGGI\nfix für\nTomaten-Bolognese\n'
          'Würzmischung für Pasta-Sauce mit Tomaten und Hackfleisch\n42 g',
        ),
        'MAGGI fix für Tomaten-Bolognese',
      );
      expect(ProductTextAnalyzer.guessName('42 g\n'), isEmpty);
      expect(ProductTextAnalyzer.guessName(''), isEmpty);
    });

    test('am Zeilenende getrennte Wörter werden zusammengefügt', () {
      expect(
        ProductTextAnalyzer.guessName('MAGGI\nfix für\nTomaten-\nBolognese\n'),
        'MAGGI fix für Tomaten-Bolognese',
      );
      final text = ProductTextAnalyzer.analyze(
        'Zubereitung:\nBeutelinhalt in den Back-\nofen geben und 10 Min. garen.\n',
      );
      expect(text.stepLines.join(' '), contains('Backofen geben'));
      // Ein Strich mit Leerzeichen ist ein Gedankenstrich, keine Trennung.
      final dash = ProductTextAnalyzer.analyze(
        'Zubereitung:\nWasser aufkochen -\nInhalt einrühren.\n',
      );
      expect(dash.stepLines, hasLength(2));
    });

    test('Leitungswasser wird nicht als Zutat gezählt', () {
      expect(ProductTextAnalyzer.isTapWater('Wasser'), isTrue);
      expect(ProductTextAnalyzer.isTapWater(' kaltes Wasser '), isTrue);
      expect(ProductTextAnalyzer.isTapWater('Mineralwasser'), isFalse);
    });
  });

  group('ProductRecipeBuilder', () {
    test('Stückzahl nur, wenn die Mengenangabe sie nennt', () {
      Quantity yieldFor(String? quantity) => ProductRecipeBuilder.yieldOf(
        ProductInfo(
          barcode: '1',
          name: 'Pizza',
          quantity: quantity,
          categories: const <String>['en:pizzas'],
        ),
      );
      expect(yieldFor('680 g (2 x 340 g)'), const Quantity(2, UnitIds.piece));
      expect(yieldFor('1pcs'), const Quantity(1, UnitIds.piece));
      expect(yieldFor('480 g'), const Quantity(1, UnitIds.pack));
      expect(yieldFor(null), const Quantity(1, UnitIds.pack));
      expect(
        ProductRecipeBuilder.yieldOf(null),
        const Quantity(1, UnitIds.pack),
      );
    });

    const builder = ProductRecipeBuilder();

    test('Fertigtüte: Beispiel MAGGI Fix für Tomaten-Bolognese', () {
      final draft = builder.build(
        product: _maggi(),
        backText: _maggiBack,
        source: 'Open Food Facts, Barcode 4006381333931',
        texts: _texts,
      );
      expect(draft.name, 'Maggi Fix für Tomaten-Bolognese');
      expect(draft.yieldAmount, 1);
      expect(draft.yieldUnitId, UnitIds.pack);
      expect(draft.source, 'Open Food Facts, Barcode 4006381333931');

      expect(draft.ingredients.map((i) => i.name), <String>[
        'Maggi Fix für Tomaten-Bolognese',
        'Spaghetti',
        'Gemischtes Hackfleisch',
      ]);
      final product = draft.ingredients[0];
      expect(product.amount, 1);
      expect(product.unitId, UnitIds.pack);
      final spaghetti = draft.ingredients[1];
      expect(spaghetti.amount, 250);
      expect(spaghetti.unitId, UnitIds.g);
      final mince = draft.ingredients[2];
      expect(mince.amount, 200);
      expect(mince.unitId, UnitIds.g);

      expect(draft.steps, hasLength(2));
      expect(
        draft.steps[0].text,
        'Spaghetti kochen. Hackfleisch in heißem Öl anbraten.',
      );
      expect(draft.steps[0].timerSeconds, isNull);
      expect(
        draft.steps[1].text,
        '300 ml Wasser zugießen, Beutelinhalt einrühren und ca. 5 Min. bei '
        'mittlerer Hitze kochen. Gelegentlich umrühren.',
      );
      expect(draft.steps[1].timerSeconds, 300);
      expect(draft.durationMinutes, 5);

      // Beutel in Schritt 2, Spaghetti und Hackfleisch in Schritt 1.
      expect(product.stepIndex, 1);
      expect(spaghetti.stepIndex, 0);
      expect(mince.stepIndex, 0);
      expect(draft.notes, 'Zutaten des Produkts: Stärke, Salz, Zucker');
      expect(
        draft.warnings.map((w) => w.code),
        isNot(contains(ImportWarningCode.noStepsFound)),
      );
    });

    test('als Rezept gespeichert: Zutaten sind den Schritten zugeordnet', () {
      final recipe = builder
          .build(product: _maggi(), backText: _maggiBack, texts: _texts)
          .toRecipe(now: DateTime(2026, 10, 6));
      expect(recipe.steps, hasLength(2));
      final byName = <String, String>{
        for (final i in recipe.ingredients) i.name: i.id,
      };
      final firstUses = recipe.steps[0].uses.map((u) => u.ingredientId);
      final secondUses = recipe.steps[1].uses.map((u) => u.ingredientId);
      expect(firstUses, contains(byName['Spaghetti']));
      expect(firstUses, contains(byName['Gemischtes Hackfleisch']));
      expect(secondUses, contains(byName['Maggi Fix für Tomaten-Bolognese']));
      // Jede Zutat wird genau einmal verbraucht.
      expect(firstUses.length + secondUses.length, 3);
    });

    test('Terrine: das Produkt und seine Zubereitung mit Timer', () {
      final draft = builder.build(
        product: const ProductInfo(
          barcode: '4006381333931',
          name: '5 Minuten Terrine Nudeln',
          brand: 'Knorr',
        ),
        backText: _terrineBack,
        texts: _texts,
      );
      expect(draft.name, 'Knorr 5 Minuten Terrine Nudeln');
      expect(draft.ingredients, hasLength(1));
      expect(draft.ingredients.single.unitId, UnitIds.pack);
      expect(draft.steps, hasLength(4));
      expect(draft.steps[0].text, 'Deckel bis zur Markierung öffnen.');
      expect(draft.steps[2].text, 'Gut umrühren und 5 Minuten ziehen lassen.');
      expect(draft.steps[2].timerSeconds, 300);
      expect(draft.durationMinutes, 5);
      // Der Deckel gehört zum Produkt.
      expect(draft.ingredients.single.stepIndex, 0);
    });

    test('ohne Zubereitung: Platzhalter-Schritt und Warnung', () {
      final draft = builder.build(product: _maggi(), texts: _texts);
      expect(draft.steps.single.text, 'Zubereitung laut Packung.');
      expect(
        draft.warnings.map((w) => w.code),
        contains(ImportWarningCode.noStepsFound),
      );
      // Nur Open Food Facts: keine Texterkennung, also keine Fehlerwarnung.
      expect(
        draft.warnings.map((w) => w.code),
        isNot(contains(ImportWarningCode.partialExtraction)),
      );
      expect(draft.ingredients, hasLength(1));
    });

    test('nur Fotos: Name aus der Vorderseite, Hinweis auf Texterkennung', () {
      final draft = builder.build(
        frontText: 'MAGGI\nfix für\nTomaten-Bolognese\n',
        backText: _maggiBack,
        texts: _texts,
      );
      expect(draft.name, 'MAGGI fix für Tomaten-Bolognese');
      expect(draft.ingredients, hasLength(3));
      expect(draft.steps, hasLength(2));
      expect(
        draft.warnings.map((w) => w.code),
        contains(ImportWarningCode.partialExtraction),
      );
      expect(draft.notes, isNull);
    });

    test('eingegebener Name benennt das Rezept, die Packung behält ihren', () {
      final draft = builder.build(
        product: _maggi(),
        nameOverride: '  Bolognese aus der Tüte ',
        backText: _maggiBack,
        texts: _texts,
      );
      expect(draft.name, 'Bolognese aus der Tüte');
      expect(draft.ingredients.first.name, 'Maggi Fix für Tomaten-Bolognese');
    });

    test(
      'ohne Datenbankeintrag gilt der eingegebene Name auch für die Packung',
      () {
        final draft = builder.build(
          nameOverride: 'Tomaten-Bolognese Fix',
          backText: _maggiBack,
          texts: _texts,
        );
        expect(draft.name, 'Tomaten-Bolognese Fix');
        expect(draft.ingredients.first.name, 'Tomaten-Bolognese Fix');
      },
    );

    test('ohne Namen: Warnung, keine Produktzutat', () {
      final draft = builder.build(backText: _terrineBack, texts: _texts);
      expect(draft.name, isEmpty);
      expect(draft.ingredients, isEmpty);
      final codes = draft.warnings.map((w) => w.code);
      expect(codes, contains(ImportWarningCode.titleNotFound));
      expect(codes, contains(ImportWarningCode.noIngredientsFound));
      expect(draft.steps, hasLength(4));
    });

    test('Portionsangabe der Packung steht in der Notiz, Menge bleibt 1', () {
      final draft = builder.build(
        product: _maggi(),
        backText: 'Für 3 Portionen\nZubereitung\n1. Wasser kochen.\n2. Rühren.',
        texts: _texts,
      );
      expect(draft.yieldAmount, 1);
      expect(draft.notes, contains('Laut Packung für 3 Portionen.'));
    });

    test('lange Zutatenliste des Produkts wird gekürzt', () {
      final draft = builder.build(
        product: ProductInfo(
          barcode: '4006381333931',
          name: 'Fix',
          ingredientsText: 'Zutat ' * 200,
        ),
        texts: _texts,
      );
      expect(draft.notes!.length, lessThan(700));
      expect(draft.notes, endsWith('...'));
    });

    test('doppelte Zutaten und das Produkt selbst werden nicht wiederholt', () {
      final draft = builder.build(
        product: _maggi(),
        backText: '''
Das brauchen Sie:
250 g Spaghetti
250 g Spaghetti
Zubereitung:
Spaghetti kochen.
''',
        texts: _texts,
      );
      expect(
        draft.ingredients.where((i) => i.name == 'Spaghetti'),
        hasLength(1),
      );
    });

    test('Schritte ohne Nummern und Zeilenumbrüche mitten im Satz', () {
      final draft = builder.build(
        product: _maggi(),
        backText: '''
Zubereitung:
Beutelinhalt in 400 ml kaltes Wasser
einrühren, aufkochen und 3 Min. köcheln lassen.
Gelegentlich umrühren.
''',
        texts: _texts,
      );
      expect(draft.steps.first.text, startsWith('Beutelinhalt in 400 ml'));
      expect(draft.steps.first.text, contains('einrühren, aufkochen'));
      expect(draft.steps.first.timerSeconds, 180);
    });
  });
}
