import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/importing/html_recipe_parser.dart';
import 'package:nexart_cook/domain/importing/html_text.dart';
import 'package:nexart_cook/domain/importing/recipe_draft.dart';

String page(String body, {String head = ''}) =>
    '<!DOCTYPE html><html lang="de"><head><meta charset="utf-8"><title>Seite</title>$head</head><body>$body</body></html>';

String ldPage(String json) => page(
  '<p>Inhalt</p>',
  head: '<script type="application/ld+json">$json</script>',
);

Iterable<ImportWarningCode> codes(RecipeDraft d) =>
    d.warnings.map((w) => w.code);

void main() {
  const parser = HtmlRecipeParser();

  group('HtmlText.decodeEntities', () {
    test('benannte Entities', () {
      expect(
        HtmlText.decodeEntities(
          'Mac &amp; Cheese &lt;lecker&gt; &quot;Hallo&quot;',
        ),
        'Mac & Cheese <lecker> "Hallo"',
      );
      expect(
        HtmlText.decodeEntities('K&auml;se &Ouml;l Gr&uuml;&szlig;e'),
        'Käse Öl Grüße',
      );
      expect(HtmlText.decodeEntities('20&nbsp;g'), '20\u{A0}g');
      expect(
        HtmlText.decodeEntities(
          '180&deg;C 5&euro; &frac12; TL &ndash; &hellip;',
        ),
        '180°C 5€ ½ TL – …',
      );
      expect(
        HtmlText.decodeEntities('&rsquo;s &bdquo;Text&ldquo;'),
        '’s „Text“',
      );
    });

    test('numerische Entities (dezimal und hexadezimal)', () {
      expect(
        HtmlText.decodeEntities('&#228;&#246;&#252; &#x00E4; &#X20AC; &#8217;'),
        'äöü ä € ’',
      );
      expect(HtmlText.decodeEntities('&#128512;'), '\u{1F600}');
      // Windows-1252-Bereich wie im Browser.
      expect(HtmlText.decodeEntities('&#150;'), '–');
    });

    test('unbekannte und ungültige Entities bleiben stehen', () {
      expect(
        HtmlText.decodeEntities('&foo; &#0; &#xD800; &#99999999; AT&T & Co'),
        '&foo; &#0; &#xD800; &#99999999; AT&T & Co',
      );
    });

    test('nur ein Durchlauf: &amp;lt; wird zu &lt;', () {
      expect(HtmlText.decodeEntities('&amp;lt;'), '&lt;');
    });
  });

  group('HtmlText.toPlainText', () {
    test(
      'entfernt script, style, nav, header, footer, noscript, svg, form',
      () {
        final text = HtmlText.toPlainText('''
<html><head><title>Titel</title><style>body{color:red}</style></head><body>
<header><h1>Kopf</h1></header>
<nav><ul><li>Start</li><li>Rezepte</li></ul></nav>
<script>var a = "<p>nein</p>"; if (a < 3) {}</script>
<noscript>Bitte JavaScript aktivieren</noscript>
<svg><text>Icon</text></svg>
<form><input name="q"><button>Suchen</button> Suchformular</form>
<main><h2>Rezept</h2><p>Nur das hier.</p></main>
<footer>Impressum</footer>
</body></html>''');
        expect(text, 'Rezept\nNur das hier.');
      },
    );

    test('Blocktags und li ergeben eigene Zeilen, Inline-Tags nicht', () {
      final text = HtmlText.toPlainText(
        '<h1>Suppe</h1><p>Eine <b>sehr</b> gute<br>Suppe</p><ul><li>200 g Mehl</li><li>1 <i>Ei</i></li></ul><div>Ende</div>',
      );
      expect(text, 'Suppe\nEine sehr gute\nSuppe\n200 g Mehl\n1 Ei\nEnde');
    });

    test(
      'Quelltext-Umbrüche sind nur Leerraum, Tabellenzellen stehen in einer Zeile',
      () {
        final text = HtmlText.toPlainText('''
<p>Das ist
   ein umbrochener
   Absatz.</p>
<table><tr><td>200 g</td><td>Mehl</td></tr>
<tr><td>2</td><th>Eier</th></tr></table>''');
        expect(text, 'Das ist ein umbrochener Absatz.\n200 g Mehl\n2 Eier');
      },
    );

    test('Entities, Kommentare und geschützte Leerzeichen', () {
      final text = HtmlText.toPlainText(
        '<p>20&nbsp;g&nbsp;&nbsp;Butter <!-- Kommentar <p>x</p> --> &amp; 180&deg;C</p>',
      );
      expect(text, '20 g Butter & 180°C');
    });

    test('Entities werden nach dem Entfernen der Tags dekodiert', () {
      expect(
        HtmlText.toPlainText('<p>&lt;b&gt;fett&lt;/b&gt;</p>'),
        '<b>fett</b>',
      );
      expect(
        HtmlText.toPlainText('<p>5 < 10 und 3 > 2</p>'),
        '5 < 10 und 3 > 2',
      );
    });

    test('verschachtelte und nicht geschlossene Elemente', () {
      expect(
        HtmlText.toPlainText('<nav>a<nav>b</nav>c</nav><p>Text</p>'),
        'Text',
      );
      expect(
        HtmlText.toPlainText('<p>Vorher</p><nav>offen<p>Rest</p>'),
        'Vorher\noffen\nRest',
      );
    });

    test('Seite komplett in einem form wird nicht verworfen', () {
      final text = HtmlText.toPlainText(
        '<form><h1>Rezept</h1><p>${'Lange Zeile ' * 5}</p></form>',
      );
      expect(text, startsWith('Rezept'));
    });

    test('keine Leerzeilen, Ränder getrimmt', () {
      expect(
        HtmlText.toPlainText('  <p>a</p>\n\n\n<p></p><p></p><p>b</p>  '),
        'a\nb',
      );
      expect(HtmlText.toPlainText(''), '');
    });
  });

  group('looksLikeHtml', () {
    test('erkennt HTML-Dokumente und Ausschnitte', () {
      expect(
        HtmlRecipeParser.looksLikeHtml('<!DOCTYPE html><html></html>'),
        isTrue,
      );
      expect(HtmlRecipeParser.looksLikeHtml('  <html lang="de">'), isTrue);
      expect(HtmlRecipeParser.looksLikeHtml('<div><p>Text</p></div>'), isTrue);
      expect(
        HtmlRecipeParser.looksLikeHtml(
          '<script type="application/ld+json">{}</script>',
        ),
        isTrue,
      );
    });

    test('reiner Text ist kein HTML', () {
      expect(
        HtmlRecipeParser.looksLikeHtml('Spaghetti\nZutaten\n200 g Mehl'),
        isFalse,
      );
      expect(
        HtmlRecipeParser.looksLikeHtml('Bei x < 5 und y > 3 backen'),
        isFalse,
      );
      expect(HtmlRecipeParser.looksLikeHtml('Mit <b> einzelnem Tag'), isFalse);
      expect(HtmlRecipeParser.looksLikeHtml(''), isFalse);
    });
  });

  group('JSON-LD', () {
    test('einfaches Recipe mit allen Feldern', () {
      final draft = parser.parse(
        ldPage('''
{
  "@context": "https://schema.org",
  "@type": "Recipe",
  "name": "Spaghetti Aglio e Olio",
  "description": "Schnell &amp; einfach.",
  "image": ["https://example.com/a.jpg", "https://example.com/b.jpg"],
  "recipeYield": "2 Portionen",
  "prepTime": "PT10M",
  "cookTime": "PT15M",
  "recipeCategory": "Hauptgericht",
  "recipeCuisine": "Italienisch",
  "keywords": "Pasta, schnell, vegan",
  "suitableForDiet": "https://schema.org/VeganDiet",
  "recipeIngredient": ["250 g Spaghetti", "4 Knoblauchzehen", "6 EL Olivenöl", "Salz"],
  "recipeInstructions": [
    {"@type": "HowToStep", "text": "Spaghetti in Salzwasser 10 Minuten bissfest kochen."},
    {"@type": "HowToStep", "text": "Knoblauch in Olivenöl 3 Minuten anbraten und alles mischen."}
  ]
}'''),
        sourceUrl: 'https://example.com/rezept',
      );
      expect(draft.name, 'Spaghetti Aglio e Olio');
      expect(draft.description, 'Schnell & einfach.');
      expect(draft.source, 'https://example.com/rezept');
      expect(draft.imageUrl, 'https://example.com/a.jpg');
      expect(draft.yieldAmount, 2);
      expect(draft.yieldUnitId, 'portion');
      expect(draft.durationMinutes, 25);
      expect(draft.tags, [
        'Hauptgericht',
        'Italienisch',
        'Pasta',
        'schnell',
        'vegan',
      ]);
      expect(draft.dietIds, ['vegan']);
      expect(draft.ingredients.map((i) => i.name), [
        'Spaghetti',
        'Knoblauch',
        'Olivenöl',
        'Salz',
      ]);
      expect(draft.ingredients[0].amount, 250);
      expect(draft.ingredients[0].unitId, 'g');
      expect(draft.ingredients[1].unitId, 'clove');
      expect(draft.ingredients[2].unitId, 'tbsp');
      expect(draft.ingredients[3].amountDetected, isFalse);
      expect(draft.steps.length, 2);
      expect(draft.steps[0].timerSeconds, 600);
      expect(draft.steps[1].timerSeconds, 180);
      expect(codes(draft), [ImportWarningCode.amountMissing]);
      expect(draft.warnings.single.detail, 'Salz');
    });

    test('@graph mit mehreren Knoten, @type als Liste', () {
      final draft = parser.parse(
        ldPage('''
{"@context":"https://schema.org","@graph":[
  {"@type":"WebSite","name":"Kochblog"},
  {"@type":"Organization","name":"Kochblog GmbH"},
  {"@type":["Recipe","NewsArticle"],"name":"Pfannkuchen","recipeIngredient":["250 g Mehl","3 Eier"],
   "recipeInstructions":"Alles verrühren.\\nIn der Pfanne ausbacken."},
  {"@type":"BreadcrumbList","itemListElement":[]}
]}'''),
      );
      expect(draft.name, 'Pfannkuchen');
      expect(draft.ingredients.length, 2);
      expect(draft.steps.map((s) => s.text), [
        'Alles verrühren.',
        'In der Pfanne ausbacken.',
      ]);
    });

    test('Array auf oberster Ebene und Recipe in mainEntity verschachtelt', () {
      final draft = parser.parse(
        ldPage(
          '''
[{"@type":"WebPage","name":"Seite","mainEntity":{"@type":"https://schema.org/Recipe","name":"Brot",
  "recipeIngredient":["500 g Mehl"],"recipeInstructions":["Kneten.","Backen."]}}]''',
        ),
      );
      expect(draft.name, 'Brot');
      expect(draft.steps.length, 2);
    });

    test('mehrere Recipe-Knoten: der vollständigste gewinnt', () {
      final draft = parser.parse(
        page(
          '',
          head: '''
<script type="application/ld+json">{"@type":"Recipe","name":"Teaser"}</script>
<script type="application/ld+json">{"@type":"Recipe","name":"Voll","recipeIngredient":["1 Ei"],"recipeInstructions":["Braten."]}</script>''',
        ),
      );
      expect(draft.name, 'Voll');
    });

    test('HowToSection mit itemListElement und HowToStep', () {
      final draft = parser.parse(
        ldPage('''
{"@type":"Recipe","name":"Kuchen","recipeIngredient":["200 g Mehl"],
 "recipeInstructions":[
  {"@type":"HowToSection","name":"Teig","itemListElement":[
     {"@type":"HowToStep","name":"Schritt 1","text":"Mehl und Zucker mischen."},
     {"@type":"HowToStep","text":"Eier unterrühren."}]},
  {"@type":"HowToSection","name":"Backen","itemListElement":[
     {"@type":"HowToStep","text":"Bei 180 °C 45 Minuten backen."}]}
 ]}'''),
      );
      expect(draft.steps.map((s) => s.text), [
        'Mehl und Zucker mischen.',
        'Eier unterrühren.',
        'Bei 180 °C 45 Minuten backen.',
      ]);
      expect(draft.steps[2].timerSeconds, 2700);
    });

    test('HowToStep nur mit name, Verweise per @id und Nummerierung', () {
      final draft = parser.parse(
        ldPage('''
{"@graph":[
 {"@type":"Recipe","name":"Salat","recipeIngredient":["1 Kopf Salat"],
  "recipeInstructions":[{"@id":"#s1"},{"@id":"#s2"},{"@type":"HowToStep","name":"Servieren."}]},
 {"@id":"#s1","@type":"HowToStep","text":"1. Salat waschen."},
 {"@id":"#s2","@type":"HowToStep","text":"Schritt 2: Salat anmachen."}
]}'''),
      );
      expect(draft.steps.map((s) => s.text), [
        'Salat waschen.',
        'Salat anmachen.',
        'Servieren.',
      ]);
    });

    test('Anleitung als String mit Zeilenumbrüchen, HTML und Nummerierung', () {
      final draft = parser.parse(
        ldPage(
          r'''
{"@type":"Recipe","name":"Suppe","recipeIngredient":["1 l Brühe"],
 "recipeInstructions":"1. Brühe aufkochen.\n2. Gemüse 15 Minuten garen.\n\n3. Pürieren."}''',
        ),
      );
      expect(draft.steps.map((s) => s.text), [
        'Brühe aufkochen.',
        'Gemüse 15 Minuten garen.',
        'Pürieren.',
      ]);
      expect(draft.steps[1].timerSeconds, 900);

      final html = parser.parse(
        ldPage(
          '''
{"@type":"Recipe","name":"Suppe","recipeIngredient":["1 l Brühe"],
 "recipeInstructions":"<ol><li>Brühe aufkochen.</li><li>Gem&uuml;se garen.</li></ol>"}''',
        ),
      );
      expect(html.steps.map((s) => s.text), [
        'Brühe aufkochen.',
        'Gemüse garen.',
      ]);
    });

    test('ein langer Anleitungsabsatz wird satzweise geteilt', () {
      const sentence =
          'Die Zwiebeln in Ringe schneiden und in der Pfanne goldbraun anbraten.';
      final draft = parser.parse(
        ldPage(
          '{"@type":"Recipe","name":"X","recipeIngredient":["1 Zwiebel"],"recipeInstructions":"${List.filled(6, sentence).join(' ')}"}',
        ),
      );
      expect(draft.steps.length, greaterThan(1));
    });

    test('Portionen: String, Zahl, Liste, Stück', () {
      RecipeDraft withYield(String value) => parser.parse(
        ldPage(
          '{"@type":"Recipe","name":"X","recipeYield":$value,"recipeIngredient":["1 Ei"],"recipeInstructions":["Braten."]}',
        ),
      );

      var d = withYield('"4 Portionen"');
      expect((d.yieldAmount, d.yieldUnitId), (4.0, 'portion'));
      d = withYield('4');
      expect((d.yieldAmount, d.yieldUnitId), (4.0, 'portion'));
      d = withYield('6.5');
      expect(d.yieldAmount, 6.5);
      d = withYield('["4", "4 Portionen"]');
      expect((d.yieldAmount, d.yieldUnitId), (4.0, 'portion'));
      d = withYield('["12", "12 Stück"]');
      expect((d.yieldAmount, d.yieldUnitId), (12.0, 'piece'));
      d = withYield('"Makes 12 cookies"');
      expect((d.yieldAmount, d.yieldUnitId), (12.0, 'piece'));
      d = withYield('"Serves 4"');
      expect((d.yieldAmount, d.yieldUnitId), (4.0, 'portion'));
      d = withYield('"für 4-6 Personen"');
      expect((d.yieldAmount, d.yieldUnitId), (4.0, 'portion'));
      d = withYield('"1 Springform (26 cm)"');
      expect(d.yieldAmount, 1);
      d = withYield('"Springform 26 cm"');
      expect(d.yieldAmount, isNull);
      expect(codes(d), contains(ImportWarningCode.yieldNotFound));
      d = withYield('"viele"');
      expect(d.yieldAmount, isNull);
    });

    test('ISO-8601-Dauern: Gesamtzeit hat Vorrang, sonst Summe', () {
      int? minutes(String times) => parser
          .parse(
            ldPage(
              '{"@type":"Recipe","name":"X",$times"recipeIngredient":["1 Ei"],"recipeInstructions":["Braten."]}',
            ),
          )
          .durationMinutes;

      expect(
        minutes('"totalTime":"PT1H30M","prepTime":"PT10M","cookTime":"PT15M",'),
        90,
      );
      expect(minutes('"prepTime":"PT10M","cookTime":"PT1H5M",'), 75);
      expect(minutes('"cookTime":"PT45M",'), 45);
      expect(minutes('"totalTime":"P0DT2H",'), 120);
      expect(minutes('"totalTime":"P0Y0M0DT0H20M0S",'), 20);
      expect(minutes('"totalTime":"PT0S","prepTime":"PT20M",'), 20);
      expect(minutes('"totalTime":"PT90S",'), 2);
      expect(minutes('"totalTime":"20 Minuten",'), 20);
      expect(minutes('"totalTime":"Quatsch",'), isNull);
      expect(minutes(''), isNull);
    });

    test('HTML-Entities in Namen, Zutaten und Schritten', () {
      final draft = parser.parse(
        ldPage(
          '''
{"@type":"Recipe","name":"K&auml;sesp&auml;tzle &amp;amp; Zwiebeln",
 "recipeIngredient":["200 g M&#252;hle&nbsp;Mehl","2 EL &Ouml;l (kalt&#8209;gepresst)"],
 "recipeInstructions":[{"@type":"HowToStep","text":"Bei 180&deg;C backen &amp; 5 Min. ruhen."}]}''',
        ),
      );
      expect(draft.name, 'Käsespätzle & Zwiebeln');
      expect(draft.ingredients[0].name, 'Mühle Mehl');
      expect(draft.ingredients[1].name, 'Öl');
      expect(draft.steps.single.text, 'Bei 180°C backen & 5 Min. ruhen.');
      expect(draft.steps.single.timerSeconds, 300);
    });

    test('keywords als Liste, doppelte und zu lange Tags entfallen', () {
      final draft = parser.parse(
        ldPage('''
{"@type":"Recipe","name":"X","recipeCategory":["Dessert","Backen"],"keywords":["Backen","Kuchen, Schokolade","${'Sehr ' * 10}langer Tag"],
 "recipeIngredient":["1 Ei"],"recipeInstructions":["Backen."]}'''),
      );
      expect(draft.tags, ['Dessert', 'Backen', 'Kuchen', 'Schokolade']);
    });

    test('suitableForDiet: Liste und verschiedene Formen', () {
      final draft = parser.parse(
        ldPage('''
{"@type":"Recipe","name":"X","suitableForDiet":["https://schema.org/VegetarianDiet","GlutenFreeDiet","http://schema.org/LowLactoseDiet","https://schema.org/HalalDiet","https://schema.org/LowCalorieDiet"],
 "recipeIngredient":["1 Ei"],"recipeInstructions":["Backen."]}'''),
      );
      expect(draft.dietIds, [
        'vegetarian',
        'gluten_free',
        'lactose_free',
        'halal',
      ]);
    });

    test('Bild: Objekt, relative URL, ungültige Werte', () {
      RecipeDraft withImage(String image, {String? url}) => parser.parse(
        ldPage(
          '{"@type":"Recipe","name":"X","image":$image,"recipeIngredient":["1 Ei"],"recipeInstructions":["Backen."]}',
        ),
        sourceUrl: url,
      );
      expect(
        withImage(
          '{"@type":"ImageObject","url":"https://example.com/x.jpg"}',
        ).imageUrl,
        'https://example.com/x.jpg',
      );
      expect(
        withImage(
          '"/bilder/x.jpg"',
          url: 'https://example.com/rezepte/a',
        ).imageUrl,
        'https://example.com/bilder/x.jpg',
      );
      expect(
        withImage('"//cdn.example.com/x.jpg"').imageUrl,
        'https://cdn.example.com/x.jpg',
      );
      expect(withImage('"bilder/x.jpg"').imageUrl, isNull);
      expect(withImage('"data:image/png;base64,AAAA"').imageUrl, isNull);
    });

    test('vollständiges JSON-LD erzeugt keine Fallback-Warnung', () {
      final draft = parser.parse(
        ldPage(
          '{"@type":"Recipe","name":"X","recipeYield":2,"recipeIngredient":["1 Ei"],"recipeInstructions":["Braten."]}',
        ),
      );
      expect(draft.warnings, isEmpty);
    });

    test('Rezept wird zu einem gültigen Recipe', () {
      final draft = parser.parse(
        ldPage(
          '''
{"@type":"Recipe","name":"Omelett","recipeYield":"2","recipeIngredient":["4 Eier","1 EL Butter"],
 "recipeInstructions":["Die Eier verquirlen.","In Butter 2 Minuten braten."]}''',
        ),
      );
      final recipe = draft.toRecipe();
      expect(recipe.name, 'Omelett');
      expect(recipe.ingredients.length, 2);
      expect(recipe.steps.length, 2);
      expect(recipe.steps[1].timerSeconds, 120);
    });
  });

  group('Microdata-Fallback', () {
    test('itemprop-Felder werden gelesen, Warnung partialExtraction', () {
      final draft = parser.parse(
        page('''
<div itemscope itemtype="http://schema.org/Recipe">
  <h1 itemprop="name">Linsensuppe</h1>
  <img itemprop="image" src="/img/suppe.jpg">
  <meta itemprop="recipeYield" content="4 Portionen">
  <time itemprop="prepTime" datetime="PT15M">15 Min.</time>
  <time itemprop="cookTime" datetime="PT30M">30 Min.</time>
  <span itemprop="author" itemscope itemtype="http://schema.org/Person"><span itemprop="name">Oma</span></span>
  <ul>
    <li itemprop="recipeIngredient">250 g Linsen</li>
    <li itemprop="ingredients"><span>2</span> <span>Karotten</span></li>
    <li itemprop="recipeIngredient">1 l Gem&uuml;sebr&uuml;he</li>
  </ul>
  <div itemprop="recipeInstructions">
    <ol><li>Linsen 20 Minuten kochen.</li><li>Karotten zugeben.</li></ol>
  </div>
</div>'''),
        sourceUrl: 'https://example.com/suppe',
      );
      expect(draft.name, 'Linsensuppe');
      expect(draft.yieldAmount, 4);
      expect(draft.durationMinutes, 45);
      expect(draft.imageUrl, 'https://example.com/img/suppe.jpg');
      expect(draft.ingredients.map((i) => i.name), [
        'Linsen',
        'Karotten',
        'Gemüsebrühe',
      ]);
      expect(draft.ingredients[1].amount, 2);
      expect(draft.steps.map((s) => s.text), [
        'Linsen 20 Minuten kochen.',
        'Karotten zugeben.',
      ]);
      expect(draft.steps[0].timerSeconds, 1200);
      expect(codes(draft), [ImportWarningCode.partialExtraction]);
    });

    test('einzelne Elemente pro Schritt (HowToStep mit itemprop text)', () {
      final draft = parser.parse(
        page('''
<article itemscope itemtype="https://schema.org/Recipe">
  <h2 itemprop="name">Rührei</h2>
  <p itemprop="recipeIngredient">3 Eier</p>
  <p itemprop="recipeIngredient">Salz</p>
  <div itemprop="recipeInstructions" itemscope itemtype="https://schema.org/HowToStep">
    <span itemprop="name">Schritt 1</span>
    <div itemprop="text">Eier verquirlen.</div>
  </div>
  <div itemprop="recipeInstructions" itemscope itemtype="https://schema.org/HowToStep">
    <div itemprop="text">In der Pfanne stocken lassen.</div>
  </div>
</article>'''),
      );
      expect(draft.name, 'Rührei');
      expect(draft.ingredients.length, 2);
      expect(draft.steps.map((s) => s.text), [
        'Eier verquirlen.',
        'In der Pfanne stocken lassen.',
      ]);
    });

    test('ohne itemtype-Container: itemprop auf der ganzen Seite', () {
      final draft = parser.parse(
        page('''
<h1 itemprop="name">Toast</h1>
<span itemprop="recipeIngredient">2 Scheiben Brot</span>
<p itemprop="recipeInstructions">Brot toasten.</p>'''),
      );
      expect(draft.name, 'Toast');
      expect(draft.ingredients.single.unitId, 'slice');
      expect(draft.steps.single.text, 'Brot toasten.');
    });

    test('JSON-LD ohne Zutaten wird durch Microdata ergänzt', () {
      final draft = parser.parse(
        page(
          '''
<span itemprop="recipeIngredient">2 Eier</span><p itemprop="recipeInstructions">Kochen.</p>''',
          head:
              '<script type="application/ld+json">{"@type":"Recipe","name":"Eier","recipeYield":"2"}</script>',
        ),
      );
      expect(draft.name, 'Eier');
      expect(draft.yieldAmount, 2);
      expect(draft.ingredients.single.name, 'Eier');
      expect(draft.steps.single.text, 'Kochen.');
      expect(codes(draft), contains(ImportWarningCode.partialExtraction));
    });
  });

  group('Text-Fallback', () {
    const article = '''
<html><head><title>Pfannkuchen - Rezept | Kochblog</title></head><body>
<nav><a href="/">Start</a> <a href="/rezepte">Rezepte</a></nav>
<header><h1>Pfannkuchen</h1></header>
<main>
  <p>Für 4 Portionen</p>
  <h2>Zutaten</h2>
  <ul><li>250 g Mehl</li><li>3 Eier</li><li>1 Prise Salz</li></ul>
  <h2>Zubereitung</h2>
  <ol><li>Alle Zutaten zu einem glatten Teig verrühren.</li><li>Den Teig 5 Minuten ruhen lassen.</li><li>In einer heißen Pfanne goldbraun ausbacken.</li></ol>
</main>
<footer>Impressum</footer>
</body></html>''';

    test('Seite ohne strukturierte Daten wird über den Textparser gelesen', () {
      final draft = parser.parse(
        article,
        sourceUrl: 'https://example.com/pfannkuchen',
      );
      expect(draft.name, 'Pfannkuchen');
      expect(draft.yieldAmount, 4);
      expect(draft.ingredients.map((i) => i.name), ['Mehl', 'Eier', 'Salz']);
      expect(draft.ingredients.first.amount, 250);
      expect(draft.steps.length, 3);
      expect(draft.steps[1].timerSeconds, 300);
      expect(draft.source, 'https://example.com/pfannkuchen');
      expect(codes(draft), contains(ImportWarningCode.partialExtraction));
      expect(codes(draft), isNot(contains(ImportWarningCode.noStepsFound)));
    });

    test(
      'Titel stammt aus <title> (ohne Seitenname), wenn keine Überschrift existiert',
      () {
        final draft = parser.parse(
          page(
            '''
<p>Zutaten</p><ul><li>2 Eier</li></ul><p>Zubereitung</p><p>Die Eier in der Pfanne braten.</p>''',
          ).replaceFirst(
            '<title>Seite</title>',
            '<title>Spiegelei | Kochblog</title>',
          ),
        );
        expect(draft.name, 'Spiegelei');
        expect(draft.ingredients.single.name, 'Eier');
      },
    );

    test('Titel aus og:title', () {
      final draft = parser.parse(
        page(
          '<p>Zutaten</p><ul><li>2 Eier</li></ul>',
          head: '<meta property="og:title" content="Rührei &amp; Speck">',
        ),
      );
      expect(draft.name, 'Rührei & Speck');
    });

    test('zu langer Text wird abgeschnitten und gemeldet', () {
      final huge = '<p>Zutaten</p><ul>${'<li>1 Ei</li>' * 40000}</ul>';
      final draft = parser.parse(page(huge));
      expect(codes(draft), contains(ImportWarningCode.textTruncated));
      expect(draft.ingredients, isNotEmpty);
    });
  });

  group('kaputte und leere Seiten', () {
    test('kaputtes JSON-LD fällt auf den Text zurück, ohne zu werfen', () {
      final draft = parser.parse(
        page(
          '''
<h1>Gulasch</h1><h2>Zutaten</h2><ul><li>500 g Rindfleisch</li><li>2 Zwiebeln</li></ul>
<h2>Zubereitung</h2><p>Das Fleisch 90 Minuten schmoren lassen.</p>''',
          head:
              '<script type="application/ld+json">{"@type": "Recipe", "name": "Gulasch", "recipeIngredient": [</script>',
        ),
      );
      expect(draft.name, 'Gulasch');
      expect(draft.ingredients.length, 2);
      expect(draft.steps.single.timerSeconds, 5400);
      expect(codes(draft), contains(ImportWarningCode.partialExtraction));
    });

    test(
      'behebbares JSON-LD: Zeilenumbrüche in Strings und überzählige Kommas',
      () {
        final draft = parser.parse(
          ldPage(
            '{"@type": "Recipe", "name": "Tee",\n "recipeIngredient": ["200 ml Wasser",],\n "recipeInstructions": "Aufgießen.\nZiehen lassen.",}',
          ),
        );
        expect(draft.name, 'Tee');
        expect(draft.ingredients.single.name, 'Wasser');
        expect(draft.steps.length, 2);
        expect(
          draft.warnings.map((w) => w.code),
          isNot(contains(ImportWarningCode.partialExtraction)),
        );
      },
    );

    test('JSON-LD mit CDATA-/Kommentar-Hülle und Entity-kodiertem JSON', () {
      final wrapped = parser.parse(
        ldPage(
          '<!-- {"@type":"Recipe","name":"Hülle","recipeIngredient":["1 Ei"],"recipeInstructions":["Braten."]} -->',
        ),
      );
      expect(wrapped.name, 'Hülle');
      final encoded = parser.parse(
        ldPage(
          '{&quot;@type&quot;:&quot;Recipe&quot;,&quot;name&quot;:&quot;Kodiert&quot;,&quot;recipeIngredient&quot;:[&quot;1 Ei&quot;],&quot;recipeInstructions&quot;:[&quot;Braten.&quot;]}',
        ),
      );
      expect(encoded.name, 'Kodiert');
    });

    test('JSON-LD ohne Recipe (nur WebSite) → Text-Fallback', () {
      final draft = parser.parse(ldPage('{"@type":"WebSite","name":"Blog"}'));
      expect(draft.ingredients, isEmpty);
      expect(
        codes(draft),
        containsAll([
          ImportWarningCode.noIngredientsFound,
          ImportWarningCode.noStepsFound,
        ]),
      );
    });

    test('leere Seite und Nicht-HTML liefern Hinweise statt Absturz', () {
      for (final input in <String>[
        '',
        '   \n',
        '<html></html>',
        '<html><body></body></html>',
        '<<<>>>',
        'x' * 100,
      ]) {
        final draft = parser.parse(input, sourceUrl: 'https://example.com');
        expect(draft.ingredients, isEmpty, reason: input);
        expect(draft.steps, isEmpty, reason: input);
        expect(
          codes(draft),
          containsAll([
            ImportWarningCode.noIngredientsFound,
            ImportWarningCode.noStepsFound,
          ]),
          reason: input,
        );
        expect(draft.source, 'https://example.com', reason: input);
      }
      final empty = parser.parse('');
      expect(
        codes(empty),
        containsAll([
          ImportWarningCode.titleNotFound,
          ImportWarningCode.noIngredientsFound,
          ImportWarningCode.noStepsFound,
        ]),
      );
      expect(empty.isEmpty, isTrue);
    });

    test('abgeschnittenes HTML mit offenen Tags wirft nicht', () {
      final draft = parser.parse(
        '<html><body><div><script type="application/ld+json">{"@type":"Recipe"',
      );
      expect(
        draft.isEmpty,
        isTrue,
      ); // unvollständiges script verschluckt den Rest wie im Browser
      final open = parser.parse(
        '<div><nav><ul><li>Zutaten<li>2 Eier<p>Zubereitung<p>Braten',
      );
      expect(open, isNotNull);
    });

    test('große Seite wird zügig verarbeitet', () {
      final sw = Stopwatch()..start();
      final filler =
          '<div class="x"><p>Ein Absatz mit etwas Text &amp; Entities.</p><a href="#">Link</a></div>' *
          8000;
      parser.parse(
        page(
          '$filler<h2>Zutaten</h2><ul><li>2 Eier</li></ul><h2>Zubereitung</h2><p>Braten.</p>',
        ),
      );
      expect(sw.elapsedMilliseconds, lessThan(3000));
    });
  });
}
