import '../models/catalog.dart';
import '../units/unit_def.dart';
import 'duration_parser.dart';
import 'ingredient_line_parser.dart';
import 'recipe_draft.dart';

/// Erkennt Rezeptname, Zutaten, Mengen, Einheiten, Zubereitung, Timer,
/// Portionen und Dauer in freiem Text (Einfügen, PDF, Foto-OCR, Webseite).
///
/// Die Erkennung ist heuristisch; das Ergebnis ist deshalb immer ein
/// bearbeitbarer [RecipeDraft], der vor dem Speichern geprüft wird.
class RecipeTextParser {
  const RecipeTextParser();

  static final RegExp _ingredientHeader = RegExp(
    r'^(?:zutaten(?:liste)?|ingredients?|du brauchst|das brauchst du|einkaufsliste|what you need)(?![a-zäöüß])\s*(?:für[^:]*)?:?\s*(.*)$',
    caseSensitive: false,
  );
  static final RegExp _stepHeader = RegExp(
    r'^(?:zubereitung(?:sschritte)?|anleitung|so geht(?:.)?s|so wird(?:.)?s gemacht|arbeitsschritte|'
    r'directions?|instructions?|method|preparation|steps?|vorbereitung und zubereitung)(?![a-zäöüß])\s*:?\s*(.*)$',
    caseSensitive: false,
  );
  // Nach der Zahl: ")" oder ":" oder "." (nicht vor einer Ziffer: "1.5 l"),
  // ein Strich nur mit Leerzeichen danach ("1 - Zwiebeln", nicht "5-7 Min.").
  static final RegExp _stepNumber = RegExp(
    r'^(?:schritt|step)?\s*(\d{1,2})\s*(?:[.](?!\d)|[):]|[\-–](?=\s))\s*(.*)$',
    caseSensitive: false,
  );
  static final RegExp _sourceLine = RegExp(
    r'^(?:quelle|source|von|rezept von|recipe by)\s*:\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _tagsLine = RegExp(
    r'^(?:tags?|schlagwörter|schlagworte|kategorie|kategorien|category|categories|keywords)\s*:\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _timeLabel = RegExp(
    r'^(gesamtzeit|gesamtdauer|total time|zubereitungszeit|arbeitszeit|prep(?:aration)? time|'
    r'kochzeit|backzeit|cook(?:ing)? time|dauer|zeit|ruhezeit)\s*[:\-]?\s*(.*)$',
    caseSensitive: false,
  );
  static final RegExp _url = RegExp(r'^https?://\S+$', caseSensitive: false);

  RecipeDraft parse(String text, {String? source}) {
    final lines = _normalizeLines(text);
    if (lines.isEmpty) {
      return RecipeDraft(
        source: source,
        warnings: const <ImportWarning>[
          ImportWarning(ImportWarningCode.titleNotFound),
          ImportWarning(ImportWarningCode.noIngredientsFound),
          ImportWarning(ImportWarningCode.noStepsFound),
        ],
      );
    }

    var name = '';
    String? parsedSource = source;
    final tags = <String>[];
    double? yieldAmount;
    var yieldUnit = UnitIds.portion;
    final timeLines = <({String label, int seconds})>[];
    final ingredientLines = <String>[];
    final stepLines = <String>[];
    final description = <String>[];

    var section = _Section.header;
    var sawIngredientHeader = false;
    var sawStepHeader = false;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];

      final ingMatch = _ingredientHeader.firstMatch(line);
      if (ingMatch != null && _isHeaderLine(line)) {
        section = _Section.ingredients;
        sawIngredientHeader = true;
        final rest = ingMatch.group(1)?.trim() ?? '';
        if (rest.isNotEmpty) ingredientLines.addAll(_splitInlineList(rest));
        continue;
      }
      final stepMatch = _stepHeader.firstMatch(line);
      if (stepMatch != null && _isHeaderLine(line)) {
        section = _Section.steps;
        sawStepHeader = true;
        final rest = stepMatch.group(1)?.trim() ?? '';
        if (rest.isNotEmpty) stepLines.add(rest);
        continue;
      }

      final sourceMatch = _sourceLine.firstMatch(line);
      if (sourceMatch != null) {
        parsedSource = sourceMatch.group(1)!.trim();
        continue;
      }
      final tagsMatch = _tagsLine.firstMatch(line);
      if (tagsMatch != null) {
        tags.addAll(
          tagsMatch
              .group(1)!
              .split(RegExp(r'[,;|]'))
              .map((t) => t.trim())
              .where((t) => t.isNotEmpty && t.length <= 30),
        );
        continue;
      }
      final timeMatch = _timeLabel.firstMatch(line);
      if (timeMatch != null && line.length <= 80) {
        final seconds = DurationParser.firstSeconds(timeMatch.group(2) ?? '');
        if (seconds != null) {
          timeLines.add((
            label: timeMatch.group(1)!.toLowerCase(),
            seconds: seconds,
          ));
          continue;
        }
      }
      if (parsedSource == null && _url.hasMatch(line)) {
        parsedSource = line;
        continue;
      }
      final yieldMatch = _detectYield(line);
      if (yieldMatch != null && line.length <= 80 && yieldAmount == null) {
        yieldAmount = yieldMatch.amount;
        yieldUnit = yieldMatch.unitId;
        // Reine Portionszeilen gehören nicht in Zutaten/Schritte.
        if (_isPureYieldLine(line)) continue;
      }

      switch (section) {
        case _Section.header:
          if (name.isEmpty && _looksLikeTitle(line)) {
            name = _cleanTitle(line);
          } else if (!sawIngredientHeader && !sawStepHeader) {
            // Ohne Abschnittsmarker später klassifizieren.
            description.add(line);
          }
        case _Section.ingredients:
          ingredientLines.add(line);
        case _Section.steps:
          stepLines.add(line);
      }
    }

    // Ohne Abschnittsmarker: Zeilen heuristisch zuordnen.
    if (!sawIngredientHeader && !sawStepHeader) {
      final classified = _classifyUnmarked(description);
      ingredientLines.addAll(classified.ingredients);
      stepLines.addAll(classified.steps);
      description
        ..clear()
        ..addAll(classified.other);
    } else if (!sawIngredientHeader) {
      // Nur Zubereitung markiert: Zutaten stehen davor.
      final classified = _classifyUnmarked(description);
      ingredientLines.addAll(classified.ingredients);
      description
        ..clear()
        ..addAll(classified.other);
    } else if (!sawStepHeader) {
      // Nur Zutaten markiert: Rest nach der letzten Zutat ist Zubereitung.
      final split = _splitIngredientsAndTrailingSteps(ingredientLines);
      ingredientLines
        ..clear()
        ..addAll(split.ingredients);
      stepLines.addAll(split.steps);
    }

    final ingredients = <DraftIngredient>[];
    final warnings = <ImportWarning>[];
    for (final line in ingredientLines) {
      for (final parsed in IngredientLineParser.parse(line)) {
        ingredients.add(
          DraftIngredient(
            name: parsed.name,
            amount: parsed.amount,
            unitId: parsed.unitId,
            note: parsed.note,
            amountDetected: parsed.amountDetected,
          ),
        );
        if (!parsed.amountDetected) {
          warnings.add(
            ImportWarning(ImportWarningCode.amountMissing, detail: parsed.name),
          );
        }
      }
    }

    final steps = <DraftStep>[
      for (final text in _buildSteps(stepLines))
        DraftStep(text: text, timerSeconds: DurationParser.firstSeconds(text)),
    ];

    if (name.isEmpty) {
      warnings.insert(0, const ImportWarning(ImportWarningCode.titleNotFound));
    }
    if (ingredients.isEmpty) {
      warnings.add(const ImportWarning(ImportWarningCode.noIngredientsFound));
    }
    if (steps.isEmpty) {
      warnings.add(const ImportWarning(ImportWarningCode.noStepsFound));
    }
    if (yieldAmount == null) {
      warnings.add(const ImportWarning(ImportWarningCode.yieldNotFound));
    }

    return RecipeDraft(
      name: name,
      description: description.isEmpty ? null : _descriptionText(description),
      source: parsedSource,
      yieldAmount: yieldAmount,
      yieldUnitId: yieldUnit,
      durationMinutes: _totalMinutes(timeLines),
      tags: tags,
      dietIds: const <String>[],
      ingredients: ingredients,
      steps: steps,
      warnings: warnings,
    );
  }

  // ------------------------------------------------------------------

  List<String> _normalizeLines(String text) {
    final cleaned = text
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(' ', ' ')
        .replaceAll('​', '')
        .replaceAll('­', '');
    return cleaned
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();
  }

  bool _isHeaderLine(String line) => line.length <= 60 || line.contains(':');

  bool _looksLikeTitle(String line) {
    if (line.length > 100) return false;
    if (RegExp(r'^\d').hasMatch(line)) return false;
    if (line.endsWith('.') && line.length > 50) return false;
    return true;
  }

  String _cleanTitle(String line) => line
      .replaceFirst(
        RegExp(r'^(?:rezept|recipe)\s*[:\-–]\s*', caseSensitive: false),
        '',
      )
      .trim();

  List<String> _splitInlineList(String text) =>
      text.split(RegExp(r'\s*[;•]\s*')).where((p) => p.isNotEmpty).toList();

  String _descriptionText(List<String> lines) {
    final text = lines.join(' ').trim();
    return text.length > 400 ? '${text.substring(0, 397)}...' : text;
  }

  ({double amount, String unitId})? _detectYield(String line) {
    final lower = line.toLowerCase();
    final patterns = <(RegExp, String)>[
      (
        RegExp(
          r'(?:für|for|serves|servings?|portionen|portion|personen|ergibt|makes|yield|menge)\s*:?\s*(?:ca\.?\s*)?(\d+(?:[.,]\d+)?)\s*(portionen?|personen?|persons?|people|servings?|stück|stk\.?|pieces?|pcs|cookies|muffins|brötchen|pizzen|pizzas)?',
        ),
        '',
      ),
      (
        RegExp(
          r'(\d+(?:[.,]\d+)?)\s*(portionen?|personen?|servings?|stück|pieces?)\b',
        ),
        '',
      ),
    ];
    for (final (regex, _) in patterns) {
      final m = regex.firstMatch(lower);
      if (m == null) continue;
      final amount = double.tryParse(m.group(1)!.replaceAll(',', '.'));
      if (amount == null || amount <= 0 || amount > 500) continue;
      final unitWord = m.groupCount >= 2 ? (m.group(2) ?? '') : '';
      final isPiece = RegExp(
        r'stück|stk|piece|pcs|cookies|muffins|brötchen|pizza',
      ).hasMatch(unitWord);
      // "Für 4" ohne weitere Angabe nur akzeptieren, wenn die Zeile kurz ist.
      if (unitWord.isEmpty && lower.length > 30) continue;
      return (
        amount: amount,
        unitId: isPiece ? UnitIds.piece : UnitIds.portion,
      );
    }
    return null;
  }

  bool _isPureYieldLine(String line) => line.length <= 40;

  int? _totalMinutes(List<({String label, int seconds})> lines) {
    if (lines.isEmpty) return null;
    for (final l in lines) {
      if (l.label.startsWith('gesamt') || l.label.startsWith('total')) {
        return (l.seconds / 60).ceil();
      }
    }
    final sum = lines.fold<int>(0, (s, l) => s + l.seconds);
    return (sum / 60).ceil();
  }

  ({List<String> ingredients, List<String> steps, List<String> other})
  _classifyUnmarked(List<String> lines) {
    final ingredients = <String>[];
    final steps = <String>[];
    final other = <String>[];
    var inSteps = false;
    for (final line in lines) {
      final numbered =
          _stepNumber.hasMatch(line) && !_looksLikeAmountStart(line);
      final looksIng = _looksLikeIngredient(line);
      if (!inSteps && looksIng) {
        ingredients.add(line);
      } else if (numbered || _looksLikeStep(line) || inSteps) {
        inSteps = true;
        steps.add(line);
      } else {
        other.add(line);
      }
    }
    return (ingredients: ingredients, steps: steps, other: other);
  }

  bool _looksLikeAmountStart(String line) => RegExp(
    r'^\d+(?:[.,]\d+)?\s*(?:g|kg|ml|l|el|tl|stück|prise|bund|dose|packung|zehe|zehen|tasse|cup|tbsp|tsp)\b',
    caseSensitive: false,
  ).hasMatch(line);

  bool _looksLikeIngredient(String line) {
    if (line.length > 80) return false;
    final parsed = IngredientLineParser.parse(line);
    if (parsed.isEmpty) return false;
    return parsed.first.amountDetected && !_stepNumber.hasMatch(line) ||
        _looksLikeAmountStart(line);
  }

  bool _looksLikeStep(String line) =>
      line.length > 60 || (line.endsWith('.') && line.split(' ').length >= 4);

  ({List<String> ingredients, List<String> steps})
  _splitIngredientsAndTrailingSteps(List<String> lines) {
    var firstStep = lines.length;
    for (var i = 0; i < lines.length; i++) {
      if (_looksLikeStep(lines[i]) && !_looksLikeIngredient(lines[i])) {
        firstStep = i;
        break;
      }
    }
    return (
      ingredients: lines.sublist(0, firstStep),
      steps: lines.sublist(firstStep),
    );
  }

  /// Für Importe, die ihre Zubereitungszeilen selbst zusammensuchen
  /// (Produktpackungen): gleiche Schrittbildung wie beim Text-Import.
  List<String> stepsFromLines(List<String> rawLines) => _buildSteps(rawLines);

  /// Wandelt rohe Zeilen in Schritte um: nummerierte Punkte, Umbrüche mitten
  /// im Satz werden zusammengeführt, lange Absätze satzweise geteilt.
  List<String> _buildSteps(List<String> rawLines) {
    if (rawLines.isEmpty) return const <String>[];
    final numbered = rawLines.where((l) => _stepNumber.hasMatch(l)).length;

    final blocks = <String>[];
    if (numbered >= 2 || (numbered == 1 && rawLines.length == 1)) {
      String? current;
      for (final line in rawLines) {
        final m = _stepNumber.firstMatch(line);
        if (m != null) {
          if (current != null) blocks.add(current);
          current = m.group(2)!.trim();
        } else if (current != null) {
          current = '$current $line';
        } else {
          blocks.add(line);
        }
      }
      if (current != null) blocks.add(current);
    } else {
      // Zeilenumbrüche mitten im Satz (PDF/OCR) zusammenführen.
      String? current;
      for (final line in rawLines) {
        if (current == null) {
          current = line;
          continue;
        }
        final endsSentence = RegExp(r'[.!?:]["”)]?$').hasMatch(current);
        final startsLower = RegExp(r'^[a-zäöüß]').hasMatch(line);
        if (!endsSentence && startsLower) {
          current = '$current $line';
        } else {
          blocks.add(current);
          current = line;
        }
      }
      if (current != null) blocks.add(current);
    }

    final steps = <String>[];
    for (final block in blocks) {
      final cleaned = block.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (cleaned.isEmpty) continue;
      if (cleaned.length > 220) {
        steps.addAll(_splitSentences(cleaned));
      } else {
        steps.add(cleaned);
      }
    }
    return steps;
  }

  List<String> _splitSentences(String paragraph) {
    final parts = paragraph
        .split(RegExp(r'(?<=[.!?])\s+(?=[A-ZÄÖÜ0-9])'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    // Kurze Sätze mit dem nächsten zusammenfassen.
    final result = <String>[];
    var buffer = '';
    for (final part in parts) {
      buffer = buffer.isEmpty ? part : '$buffer $part';
      if (buffer.length >= 60) {
        result.add(buffer);
        buffer = '';
      }
    }
    if (buffer.isNotEmpty) {
      if (result.isNotEmpty && buffer.length < 30) {
        result[result.length - 1] = '${result.last} $buffer';
      } else {
        result.add(buffer);
      }
    }
    return result;
  }
}

enum _Section { header, ingredients, steps }

/// Wird vom Importer genutzt, um erkannte Ernährungsformen zu mappen.
String? dietFromText(String text) {
  final t = text.toLowerCase();
  if (t.contains('vegan')) return DietCatalog.vegan;
  if (t.contains('vegetar')) return DietCatalog.vegetarian;
  if (t.contains('glutenfrei') ||
      t.contains('gluten-free') ||
      t.contains('glutenfree')) {
    return DietCatalog.glutenFree;
  }
  if (t.contains('laktosefrei') ||
      t.contains('lactose-free') ||
      t.contains('lactosefree')) {
    return DietCatalog.lactoseFree;
  }
  return null;
}
