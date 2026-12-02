import '../importing/duration_parser.dart';
import '../importing/ingredient_line_parser.dart';
import '../importing/recipe_draft.dart';
import '../importing/recipe_text_parser.dart';
import '../recipes/ingredient_key.dart';
import '../units/quantity.dart';
import '../units/unit_def.dart';
import 'product_info.dart';
import 'product_text_analyzer.dart';

/// Texte, die in ein importiertes Produkt-Rezept geschrieben werden und aus
/// der Oberfläche (Sprache) kommen.
class ProductDraftTexts {
  const ProductDraftTexts({
    required this.missingStep,
    required this.servingsNote,
    required this.ingredientsNote,
  });

  /// Einziger Schritt, wenn keine Zubereitung gefunden wurde.
  final String missingStep;

  /// "Laut Packung für 3 Portionen."
  final String Function(int servings) servingsNote;

  /// "Zutaten des Produkts: ...".
  final String Function(String ingredients) ingredientsNote;
}

/// Was Vorder- und Rückseite einer Packung zusammen hergeben.
class ProductAnalysis {
  const ProductAnalysis({
    this.needs = const <ParsedIngredient>[],
    this.steps = const <String>[],
    this.servings,
  });

  /// Zutaten mit Menge, die man zum Produkt dazu braucht (ohne Doppelte).
  final List<ParsedIngredient> needs;

  /// Schritte der Zubereitung.
  final List<String> steps;

  /// "Für 3 Portionen" auf der Packung.
  final int? servings;
}

/// Baut aus einem Produkt (Open Food Facts) und dem erkannten Text der
/// Packung ein Rezept: Das Produkt selbst ist die erste Zutat (1 Packung), dazu
/// kommen die Zutaten, die man laut Packung braucht, und die Zubereitung mit
/// Zeitangaben als Schritte.
///
/// Beispiel "Fix für Tomaten-Bolognese": Menge 1 Packung, Zutaten "250 g
/// Spaghetti" und "200 g gemischtes Hackfleisch", zwei Schritte, der zweite mit
/// einem Timer über fünf Minuten.
class ProductRecipeBuilder {
  const ProductRecipeBuilder();

  /// Wörter, an denen man erkennt, dass ein Schritt das Produkt verbraucht
  /// ("Beutelinhalt einrühren").
  static final RegExp _productWords = RegExp(
    r'\b(?:beutel\w*|tüte\w*|packung\w*|päckchen\w*|inhalt\w*|pulver\w*|würzmischung\w*|sauce\w*|soße\w*|'
    r'terrine\w*|becher\w*|fix\w*|mischung\w*|produkt\w*|deckel\w*)',
    caseSensitive: false,
  );

  /// Zubereitung und Zutaten aus den Texten beider Seiten. Die Rückseite hat
  /// Vorrang; fehlt dort etwas, hilft die Vorderseite (manche Packungen drucken
  /// die Zubereitung vorn).
  static ProductAnalysis analyze({
    String frontText = '',
    String backText = '',
  }) {
    final back = ProductTextAnalyzer.analyze(backText);
    final front = ProductTextAnalyzer.analyze(frontText);
    final stepLines = back.stepLines.isNotEmpty
        ? back.stepLines
        : front.stepLines;
    final needs = <ParsedIngredient>[];
    final seen = <String>{};
    for (final line in <String>[...back.needLines, ...front.needLines]) {
      for (final parsed in IngredientLineParser.parse(line)) {
        if (!parsed.amountDetected) continue;
        if (seen.add(IngredientKey.of(parsed.name))) needs.add(parsed);
      }
    }
    return ProductAnalysis(
      needs: needs,
      steps: stepLines.isEmpty
          ? const <String>[]
          : const RecipeTextParser().stepsFromLines(stepLines),
      servings: back.servings ?? front.servings,
    );
  }

  RecipeDraft build({
    ProductInfo? product,
    String frontText = '',
    String backText = '',
    String? nameOverride,
    String? source,
    required ProductDraftTexts texts,
  }) {
    final override = nameOverride?.trim() ?? '';
    // Die Packung heißt, wie die Datenbank sie nennt (so findet sie der Vorrat
    // wieder); nur ohne Datenbankeintrag gelten der eingegebene Name oder der
    // erkannte Text der Vorderseite. Das Rezept darf anders heißen.
    final known = product?.displayName.trim() ?? '';
    final productName = known.isNotEmpty
        ? known
        : (override.isNotEmpty
              ? override
              : ProductTextAnalyzer.guessName(frontText));
    final name = override.isNotEmpty ? override : productName;

    final analysis = analyze(frontText: frontText, backText: backText);
    final steps = <DraftStep>[
      for (final text in analysis.steps)
        DraftStep(text: text, timerSeconds: DurationParser.firstSeconds(text)),
    ];
    final servings = analysis.servings;

    final warnings = <ImportWarning>[];
    if (name.isEmpty) {
      warnings.add(const ImportWarning(ImportWarningCode.titleNotFound));
    }
    if (steps.isEmpty) {
      warnings.add(const ImportWarning(ImportWarningCode.noStepsFound));
      steps.add(DraftStep(text: texts.missingStep));
    }
    final viaOcr = backText.trim().isNotEmpty || frontText.trim().isNotEmpty;
    if (viaOcr) {
      warnings.add(const ImportWarning(ImportWarningCode.partialExtraction));
    }

    final ingredients = <DraftIngredient>[];
    final seen = <String>{};
    if (productName.isNotEmpty) {
      seen.add(IngredientKey.of(productName));
      ingredients.add(
        DraftIngredient(
          name: productName,
          amount: 1,
          unitId: UnitIds.pack,
          stepIndex: _productStep(steps),
        ),
      );
    }
    for (final need in analysis.needs) {
      if (!seen.add(IngredientKey.of(need.name))) continue;
      ingredients.add(
        DraftIngredient(
          name: need.name,
          amount: need.amount,
          unitId: need.unitId,
          note: need.note,
          stepIndex: _stepMentioning(need.name, steps),
        ),
      );
    }
    if (ingredients.isEmpty) {
      warnings.add(const ImportWarning(ImportWarningCode.noIngredientsFound));
    }

    final notes = <String>[
      if (servings != null) texts.servingsNote(servings),
      if (_ingredientsOf(product) case final text?) texts.ingredientsNote(text),
    ];
    final seconds = steps.fold<int>(0, (sum, s) => sum + (s.timerSeconds ?? 0));

    final amount = yieldOf(product);

    return RecipeDraft(
      name: name,
      notes: notes.isEmpty ? null : notes.join('\n'),
      source: source,
      yieldAmount: amount.amount,
      yieldUnitId: amount.unitId,
      durationMinutes: seconds > 0 ? (seconds / 60).ceil() : null,
      ingredients: ingredients,
      steps: steps,
      warnings: warnings,
    );
  }

  /// Was eine Packung hergibt: so viele Stück, wie die Mengenangabe nennt
  /// ("2 x 340 g" ergibt 2 Stück), sonst 1 Packung. Aus Art oder Gewicht wird
  /// keine Stückzahl geraten: Hinter einer "Pizza" mit 480 g können auch 19
  /// Pizzabrötchen stecken.
  static Quantity yieldOf(ProductInfo? product) {
    final count = product?.pack.count;
    if (count != null) return Quantity(count.toDouble(), UnitIds.piece);
    return const Quantity(1, UnitIds.pack);
  }

  /// Die Zutatenliste des Produkts, gekürzt, damit die Notiz lesbar bleibt.
  static String? _ingredientsOf(ProductInfo? product) {
    final text = product?.ingredientsText?.trim() ?? '';
    if (text.isEmpty) return null;
    return text.length > 600 ? '${text.substring(0, 597)}...' : text;
  }

  /// Schritt, der das Produkt verbraucht: der erste, der von Beutel, Inhalt,
  /// Packung o. Ä. spricht, sonst der erste.
  static int _productStep(List<DraftStep> steps) {
    for (var i = 0; i < steps.length; i++) {
      if (_productWords.hasMatch(steps[i].text)) return i;
    }
    return 0;
  }

  /// Erster Schritt, der die Zutat nennt. Verglichen werden die Wörter des
  /// Namens von hinten (das Grundwort steht im Deutschen am Ende: "gemischtes
  /// Hackfleisch"), auch als Wortteil ("Hackfleisch" in "Hackfleischsoße").
  static int? _stepMentioning(String name, List<DraftStep> steps) {
    final words = IngredientKey.of(
      name,
    ).split(' ').where((w) => w.length >= 3).toList().reversed;
    for (final word in words) {
      for (var i = 0; i < steps.length; i++) {
        final text = IngredientKey.normalizeText(steps[i].text);
        final tokens = text.split(' ').map(IngredientKey.of).toSet();
        if (tokens.contains(word) ||
            tokens.any((t) => t.length > word.length && t.startsWith(word))) {
          return i;
        }
      }
    }
    return null;
  }
}
