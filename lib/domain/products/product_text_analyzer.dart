import '../importing/ingredient_line_parser.dart';

/// Was aus dem Text einer Packungsrückseite (Texterkennung) für ein Rezept
/// taugt.
class ProductText {
  const ProductText({
    this.needLines = const <String>[],
    this.stepLines = const <String>[],
    this.servings,
  });

  static const ProductText empty = ProductText();

  /// Zeilen mit Menge, die man zum Produkt dazu braucht ("250 g Spaghetti").
  final List<String> needLines;

  /// Rohzeilen der Zubereitung.
  final List<String> stepLines;

  /// "Für 4 Portionen".
  final int? servings;

  bool get isEmpty => needLines.isEmpty && stepLines.isEmpty;
}

/// Sucht auf dem erkannten Text einer Packung die Zubereitung und die Zutaten,
/// die man zusätzlich braucht. Alles andere (Nährwerte, Zutatenliste des
/// Produkts, Allergene, Hersteller) bleibt außen vor.
///
/// Die Erkennung ist heuristisch und für Packungen wie "Fix für Tomaten-
/// Bolognese" oder "5-Minuten-Terrine" gedacht: Überschriften wie "Das brauchen
/// Sie" oder "Zubereitung" gliedern den Text; fehlen sie, werden nummerierte
/// Zeilen und Sätze mit Kochverben als Zubereitung gelesen. Das Ergebnis prüft
/// der Benutzer immer im Rezept-Editor.
abstract final class ProductTextAnalyzer {
  static final RegExp _servings = RegExp(
    r'für\s+(\d{1,2})\s*(?:portionen?|personen?|pers\.?)(?![a-zäöüß])',
    caseSensitive: false,
  );

  static final RegExp _needHeading = RegExp(
    r'^(?:das\s+brauchen\s+sie|sie\s+benötigen|ihr\s+benötigt|du\s+brauchst|ihr\s+braucht|sie\s+brauchen|'
    r'zusätzlich(?:e)?\s+(?:zutaten|benötigt(?:e)?(?:\s+zutaten)?)|außerdem\s+(?:benötigt|brauchen\s+sie)|'
    r'zutaten\s+für\s+\d+\s*(?:portionen?|personen?)|'
    r'für\s+\d+\s*(?:portionen?|personen?)(?:\s+(?:benötigen|brauchen)\s+sie)?|'
    r'you\s+(?:will\s+)?need|additional\s+ingredients)(?![a-zäöüß])\s*[:\-–]?\s*(.*)$',
    caseSensitive: false,
  );

  static final RegExp _prepHeading = RegExp(
    r'^(?:zubereitung(?:s(?:empfehlung|hinweise?|anleitung|vorschlag|art|tipp))?|so\s+(?:wird|gelingt)(?:.)?s(?:\s+gemacht)?|'
    r'so\s+geht(?:.)?s|anleitung|gebrauchsanweisung|preparation|directions|cooking\s+instructions|instructions|method)'
    r'(?![a-zäöüß])\s*[:\-–]?\s*(.*)$',
    caseSensitive: false,
  );

  static final RegExp _plainIngredientHeading = RegExp(
    r'^(?:zutaten|ingredients)\s*[:\-–]\s*(.*)$',
    caseSensitive: false,
  );

  static final RegExp _stopHeading = RegExp(
    r'^(?:durchschnittliche\s+nährwerte|nährwert|nutrition|allergen|enthält\b|kann\s+spuren|aufbewahr|lagerung|'
    r'mindestens\s+haltbar|haltbar|hergestellt|hersteller|verbraucherservice|kontakt|www\.|©|bitte\s+(?:die\s+)?verpackung|'
    r'entsorg|nettofüllmenge|brennwert|energie\b|kohlenhydrate|eiweiß|salz\s+\d)',
    caseSensitive: false,
  );

  static final RegExp _amountStart = RegExp(
    r'^(?:ca\.?\s*)?\d+(?:[.,]\d+)?\s*(?:g|kg|mg|ml|cl|dl|l|el|tl|stück|stk\.?|prise|bund|dose|dosen|packung|päckchen|zehe|zehen|tasse|scheiben?|becher)\b',
    caseSensitive: false,
  );

  /// "1. ", "2) " – Punkt oder Klammer, danach Text. "2-3 Min." und "1,5 l"
  /// zählen nicht.
  static final RegExp _numbered = RegExp(r'^(\d{1,2})\s*[.)]\s+(\S.*)$');

  static final RegExp _instruction = RegExp(
    r'\b(?:(?:auf|ab|an|durch|weiter|vor)?koch(?:en|t|e)|köchel\w*|\w*rühr\w*|zugieß\w*|zugiess\w*|aufgieß\w*|'
    r'aufgiess\w*|übergieß\w*|übergiess\w*|erhitz\w*|anbrat\w*|brat\w*|\w*misch\w*|vermeng\w*|hinzufüg\w*|'
    r'zugeb\w*|zugib\w*|ziehen\s+lassen|quellen\s+lassen|abgieß\w*|abgiess\w*|garen|gart|back\w*|schütt\w*|'
    r'(?:auf|ein)?füll(?:en|e|t)|öffn\w*|entfern\w*|erwärm\w*|mikrowelle|bringen|streu\w*|dünst\w*|schmor\w*|'
    r'anschwitz\w*|anrichten|servier\w*|abschmeck\w*|würz\w*)\b',
    caseSensitive: false,
  );

  static final RegExp _duration = RegExp(
    r'\d+(?:[.,]\d+)?\s*(?:-|–|bis)?\s*(?:\d+(?:[.,]\d+)?\s*)?(?:minuten?|min\.?|std\.?|stunden?|sek\.?|sekunden?)',
    caseSensitive: false,
  );

  static final RegExp _noiseTitle = RegExp(
    r'^(?:neu|new|jetzt|aktion|sonderangebot|mit|für|ohne|nur)\W*$',
    caseSensitive: false,
  );

  /// Zutaten, die man nicht einkauft: Leitungswasser.
  static bool isTapWater(String name) => RegExp(
    r'^(?:wasser|kaltes wasser|heißes wasser|kochendes wasser|warmes wasser|water)$',
    caseSensitive: false,
  ).hasMatch(name.trim());

  static ProductText analyze(String text) {
    final lines = _lines(text);
    if (lines.isEmpty) return ProductText.empty;

    int? servings;
    final needLines = <String>[];
    final stepLines = <String>[];
    var mode = _Mode.none;
    var sawPrepHeading = false;

    void addStep(String line) {
      // Reine Zahlen und Zeichen (Strichcode, Rauschen) sind keine Schritte.
      if (RegExp(r'[A-Za-zÄÖÜäöüß]').allMatches(line).length < 3) return;
      stepLines.add(line);
    }

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final short = line.length <= 80;

      final servingsMatch = _servings.firstMatch(line);
      if (servingsMatch != null && servings == null) {
        servings = int.tryParse(servingsMatch.group(1)!);
      }

      if (short) {
        final need = _needHeading.firstMatch(line);
        if (need != null) {
          mode = _Mode.need;
          _addNeed(needLines, need.group(1) ?? '');
          continue;
        }
        final prep = _prepHeading.firstMatch(line);
        if (prep != null) {
          mode = _Mode.prep;
          sawPrepHeading = true;
          final rest = (prep.group(1) ?? '').trim();
          if (rest.isNotEmpty) addStep(rest);
          continue;
        }
        final plain = _plainIngredientHeading.firstMatch(line);
        if (plain != null) {
          // "Zutaten:" ist meist die Zutatenliste des Produkts; beginnt sie mit
          // einer Menge, sind es die Zutaten, die man braucht.
          final rest = (plain.group(1) ?? '').trim();
          final probe = rest.isNotEmpty
              ? rest
              : (i + 1 < lines.length ? lines[i + 1] : '');
          if (_amountStart.hasMatch(probe)) {
            mode = _Mode.need;
            _addNeed(needLines, rest);
          } else {
            mode = _Mode.stop;
          }
          continue;
        }
        if (_stopHeading.hasMatch(line)) {
          mode = _Mode.stop;
          continue;
        }
      }

      final numbered = _numbered.firstMatch(line);
      switch (mode) {
        case _Mode.need:
          if (numbered != null || _isInstructionSentence(line)) {
            mode = _Mode.prep;
            sawPrepHeading = true;
            addStep(line);
          } else {
            _addNeed(needLines, line);
          }
        case _Mode.prep:
          addStep(line);
        case _Mode.none:
          if (numbered != null || _isInstructionSentence(line)) {
            addStep(line);
          } else if (_amountStart.hasMatch(line) && short) {
            _addNeed(needLines, line);
          }
        case _Mode.stop:
          // Eine nummerierte Liste nach der Zutatenliste ist die Zubereitung.
          if (numbered != null && numbered.group(1) == '1') {
            mode = _Mode.prep;
            sawPrepHeading = true;
            addStep(line);
          }
      }
    }

    if (!sawPrepHeading && stepLines.length < 2) {
      stepLines
        ..clear()
        ..addAll(_guessSteps(lines));
    }
    return ProductText(
      needLines: needLines,
      stepLines: stepLines,
      servings: servings,
    );
  }

  /// Name des Produkts aus dem Text der Vorderseite: die ersten Zeilen, die wie
  /// eine Bezeichnung aussehen ("MAGGI", "fix für", "Tomaten-Bolognese").
  static String guessName(String text) {
    final parts = <String>[];
    for (final line in _lines(text).take(8)) {
      final letters = RegExp(r'[A-Za-zÄÖÜäöüß]').allMatches(line).length;
      final plausible =
          letters >= 2 &&
          line.length <= 40 &&
          !_amountStart.hasMatch(line) &&
          !_noiseTitle.hasMatch(line) &&
          !RegExp(
            r'\d+\s*(?:g|ml|kg|l)\b',
            caseSensitive: false,
          ).hasMatch(line) &&
          !line.endsWith('.');
      if (!plausible) {
        if (parts.isNotEmpty) break;
        continue;
      }
      parts.add(line);
      if (parts.length == 3) break;
    }
    return parts.join(' ').trim();
  }

  /// Ein ganzer Satz einer Zubereitung ("250 g Spaghetti nach Packungsanleitung
  /// kochen."), im Unterschied zu einer Zutatenzeile ("1 EL Öl zum Braten").
  static bool _isInstructionSentence(String line) {
    if (!RegExp(r'[.!]$').hasMatch(line)) return false;
    if (line.split(' ').length < 4) return false;
    return _instruction.hasMatch(line);
  }

  static List<String> _guessSteps(List<String> lines) {
    final numbered = lines.where(_numbered.hasMatch).toList();
    if (numbered.length >= 2) return numbered;
    final guessed = <String>[];
    for (final line in lines) {
      if (_stopHeading.hasMatch(line)) continue;
      if (line.length < 15) continue;
      if (_instruction.hasMatch(line) || _duration.hasMatch(line)) {
        guessed.add(line);
      }
    }
    return guessed;
  }

  static void _addNeed(List<String> target, String text) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;
    // Kommaliste in einer Zeile: "250 g Spaghetti, 200 g Hackfleisch".
    for (final part in _splitList(cleaned)) {
      final parsed = IngredientLineParser.parse(part);
      if (parsed.isEmpty) continue;
      final first = parsed.first;
      if (!first.amountDetected || first.name.trim().isEmpty) continue;
      if (isTapWater(first.name)) continue;
      target.add(part.replaceFirst(RegExp(r'[.;]+$'), '').trim());
    }
  }

  static List<String> _splitList(String text) {
    final parts = <String>[];
    var depth = 0;
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      if (ch == '(') depth++;
      if (ch == ')' && depth > 0) depth--;
      if ((ch == ',' || ch == ';') && depth == 0) {
        parts.add(buffer.toString().trim());
        buffer.clear();
      } else {
        buffer.write(ch);
      }
    }
    parts.add(buffer.toString().trim());
    return parts.where((p) => p.isNotEmpty).toList();
  }

  static List<String> _lines(String text) => _joinHyphenated(
    text
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u00AD', '')
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList(),
  );

  /// Fügt am Zeilenende getrennte Wörter wieder zusammen: "Tomaten-" und
  /// "Bolognese" werden "Tomaten-Bolognese", "Back-" und "ofen" werden
  /// "Backofen" (kleiner Anfangsbuchstabe heißt: Silbentrennung).
  static List<String> _joinHyphenated(List<String> lines) {
    final result = <String>[];
    for (final line in lines) {
      if (result.isNotEmpty &&
          RegExp(r'[A-Za-zÄÖÜäöüß]-$').hasMatch(result.last) &&
          RegExp(r'^[A-Za-zÄÖÜäöüß]').hasMatch(line)) {
        final previous = result.removeLast();
        final lower = RegExp(r'^[a-zäöüß]').hasMatch(line);
        result.add(
          lower
              ? previous.substring(0, previous.length - 1) + line
              : previous + line,
        );
      } else {
        result.add(line);
      }
    }
    return result;
  }
}

enum _Mode { none, need, prep, stop }
