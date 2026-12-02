import '../recipes/ingredient_key.dart';
import '../units/unit_def.dart';
import 'unit_aliases.dart';

/// Ergebnis der Zerlegung einer Zutatenzeile.
class ParsedIngredient {
  const ParsedIngredient({
    required this.name,
    required this.amount,
    required this.unitId,
    this.note,
    this.amountDetected = true,
  });

  final String name;
  final double amount;
  final String unitId;
  final String? note;

  /// `false`, wenn keine Menge im Text stand (Menge 1 wurde angenommen).
  final bool amountDetected;

  @override
  String toString() =>
      'ParsedIngredient($amount $unitId $name${note == null ? '' : ' [$note]'})';
}

/// Zerlegt Zutatenzeilen wie "500 g Mehl", "½ Bund Petersilie" oder
/// "2 Knoblauchzehen" in Menge, Einheit, Name und Hinweis.
abstract final class IngredientLineParser {
  static const Map<String, double> _fractionGlyphs = <String, double>{
    '½': 0.5,
    '¼': 0.25,
    '¾': 0.75,
    '⅓': 1 / 3,
    '⅔': 2 / 3,
    '⅛': 0.125,
    '⅜': 0.375,
    '⅝': 0.625,
    '⅞': 0.875,
    '⅕': 0.2,
    '⅖': 0.4,
    '⅗': 0.6,
    '⅘': 0.8,
  };

  static const Set<String> _prefixWords = <String>{
    'ca',
    'circa',
    'etwa',
    'ungefähr',
    'ungefaehr',
    'approx',
    'about',
    'around',
    'rund',
  };

  static const Set<String> _sizeWords = <String>{
    'kleine',
    'kleiner',
    'kleines',
    'kleinen',
    'große',
    'grosse',
    'großer',
    'grosser',
    'großes',
    'mittelgroße',
    'mittelgrosse',
    'mittelgroßer',
    'mittlere',
    'mittlerer',
    'gehäufte',
    'gehäufter',
    'gehäuftes',
    'gestrichene',
    'gestrichener',
    'gestrichenes',
    'gehaeufte',
    'gehaeufter',
    'small',
    'large',
    'medium',
    'heaped',
    'level',
    'scant',
    'generous',
  };

  static const Set<String> _tasteWords = <String>{
    'nach geschmack',
    'to taste',
    'nach belieben',
    'etwas',
    'ein wenig',
    'a bit',
    'a little',
  };

  /// Zerlegt eine Zeile. Liefert eine Liste, weil Zeilen wie "Salz und Pfeffer"
  /// zwei Zutaten ergeben.
  static List<ParsedIngredient> parse(String rawLine) {
    final line = _cleanLine(rawLine);
    if (line.isEmpty) return const <ParsedIngredient>[];
    // Überschriften wie "Für den Teig:" sind keine Zutaten.
    if (line.endsWith(':') && !RegExp(r'\d').hasMatch(line)) {
      return const <ParsedIngredient>[];
    }

    final amountResult = _parseAmount(line);
    if (amountResult == null) return _parseWithoutAmount(line);

    var amount = amountResult.value;
    final rest = line.substring(amountResult.end).trim();

    // Einheit: optional nach Größenwörtern ("1 kleine Dose").
    final tokens = _tokens(rest);
    var index = 0;
    while (index < tokens.length &&
        _sizeWords.contains(tokens[index].toLowerCase())) {
      index++;
    }
    var unitId = UnitIds.none;
    var consumed = 0;
    if (index < tokens.length) {
      final candidate = UnitAliases.lookup(_stripTrailingPunct(tokens[index]));
      if (candidate != null) {
        unitId = candidate;
        consumed = index + 1;
      }
    }
    // Größenwörter ohne Einheit bleiben Teil des Namens ("2 große Zwiebeln").
    final nameTokens = consumed > 0 ? tokens.sublist(consumed) : tokens;
    var nameText = nameTokens.join(' ');

    // "2 Knoblauchzehen" / "3 cloves garlic" ohne separate Einheit.
    if (unitId == UnitIds.none && nameTokens.isNotEmpty) {
      final first = nameTokens.first;
      final lower = first.toLowerCase();
      final cloveMatch = RegExp(r'^(.+?)(zehe|zehen)$').firstMatch(lower);
      if (cloveMatch != null && cloveMatch.group(1)!.length >= 3) {
        unitId = UnitIds.clove;
        final base = first.substring(0, cloveMatch.group(1)!.length);
        nameText = <String>[base, ...nameTokens.skip(1)].join(' ');
      }
    }

    nameText = _stripLeadingFiller(nameText);
    final split = _splitNote(nameText);
    if (split.name.isEmpty) {
      // Nur eine Menge, kein Name ("400 g") → keine Zutat.
      return const <ParsedIngredient>[];
    }
    amount = amount <= 0 ? 1 : amount;
    return <ParsedIngredient>[
      ParsedIngredient(
        name: _capitalize(split.name),
        amount: amount,
        unitId: unitId,
        note: split.note,
      ),
    ];
  }

  // ------------------------------------------------------------------

  static List<ParsedIngredient> _parseWithoutAmount(String line) {
    final base = _stripLeadingFiller(line);
    final split = _splitNote(base);
    if (split.name.isEmpty) return const <ParsedIngredient>[];

    final lowerAll = base.toLowerCase();
    final seasoning = _tasteWords.any(lowerAll.contains);

    // "Salz und Pfeffer" / "Salz, Pfeffer" → zwei Zutaten. Geteilt wird vor der
    // Hinweis-Abtrennung, damit Listen nach dem Komma nicht als Hinweis enden.
    final withoutParens = base.replaceAll(RegExp(r'\([^)]*\)'), ' ');
    final parts = withoutParens
        .split(RegExp(r'\s+(?:und|and|&)\s+|\s*,\s*'))
        .map(_removeTasteWords)
        .where((p) => p.isNotEmpty)
        .toList();
    final canSplit =
        parts.length > 1 &&
        parts.every((p) => p.split(RegExp(r'\s+')).length <= 3);

    ParsedIngredient make(String name, String? note) => ParsedIngredient(
      name: _capitalize(_removeTasteWords(name)),
      amount: 1,
      unitId: seasoning ? UnitIds.pinch : UnitIds.none,
      note: note,
      amountDetected: false,
    );

    if (canSplit) {
      final parenNote = _parenNotes(base);
      return <ParsedIngredient>[
        for (var i = 0; i < parts.length; i++)
          make(parts[i], i == parts.length - 1 ? parenNote : null),
      ];
    }
    return <ParsedIngredient>[make(split.name, split.note)];
  }

  static String? _parenNotes(String text) {
    final notes = RegExp(r'\(([^)]*)\)')
        .allMatches(text)
        .map((m) => m.group(1)!.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    return notes.isEmpty ? null : notes.join(', ');
  }

  static String _removeTasteWords(String text) {
    var result = text;
    for (final w in _tasteWords) {
      result = result.replaceAll(
        RegExp('(?<!\\p{L})$w(?!\\p{L})', caseSensitive: false, unicode: true),
        '',
      );
    }
    return result.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _cleanLine(String raw) {
    var line = raw.trim();
    line = line.replaceFirst(RegExp(r'^[\-–—•*·▪■□☐☑✓○●•]+\s*'), '');
    // Nummerierung "1." vor einer Zutat nicht verwechseln: nur "1)" oder "(1)".
    line = line.replaceFirst(RegExp(r'^\(?\d{1,2}\)\s+(?=\D)'), '');
    return line.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static List<String> _tokens(String text) =>
      text.split(' ').where((t) => t.isNotEmpty).toList();

  static String _stripTrailingPunct(String token) =>
      token.replaceAll(RegExp(r'[,;:]+$'), '');

  static String _stripLeadingFiller(String text) {
    var t = text.trim();
    t = t.replaceFirst(
      RegExp(r'^(?:von|vom|of|à)\s+', caseSensitive: false),
      '',
    );
    return t.trim();
  }

  static String _capitalize(String s) {
    final t = s.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }

  /// Trennt Hinweise ab: Klammerzusätze und Teil nach dem ersten Komma.
  static ({String name, String? note}) _splitNote(String text) {
    final notes = <String>[];
    var name = text;
    final parens = RegExp(r'\(([^)]*)\)').allMatches(name).toList();
    for (final m in parens) {
      final inner = m.group(1)!.trim();
      if (inner.isNotEmpty) notes.add(inner);
    }
    name = name.replaceAll(RegExp(r'\([^)]*\)'), ' ');
    final comma = name.indexOf(',');
    if (comma >= 0) {
      final after = name.substring(comma + 1).trim();
      if (after.isNotEmpty) notes.add(after);
      name = name.substring(0, comma);
    }
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    name = name.replaceAll(RegExp(r'[:;\-–]+$'), '').trim();
    return (name: name, note: notes.isEmpty ? null : notes.join(', '));
  }

  // ------------------------------------------------------------------
  // Mengen
  // ------------------------------------------------------------------

  static ({double value, int end})? _parseAmount(String line) {
    var pos = 0;
    // Präfix "ca." / "etwa".
    final prefix = RegExp(r'^([A-Za-zäöüÄÖÜ]+)\.?\s+').firstMatch(line);
    if (prefix != null &&
        _prefixWords.contains(prefix.group(1)!.toLowerCase())) {
      pos = prefix.end;
    }
    final first = _parseNumber(line, pos);
    if (first == null) return null;
    var value = first.value;
    var end = first.end;

    // Bereich "2-3", "2 bis 3", "2 to 3" → oberer Wert.
    final range = RegExp(
      r'^\s*(?:-|–|—|bis|to)\s*',
    ).firstMatch(line.substring(end));
    if (range != null) {
      final second = _parseNumber(line, end + range.end);
      if (second != null) {
        value = second.value > value ? second.value : value;
        end = second.end;
      }
    }
    return (value: value, end: end);
  }

  static ({double value, int end})? _parseNumber(String s, int start) {
    if (start >= s.length) return null;
    var i = start;

    double? readFractionGlyph() {
      if (i < s.length && _fractionGlyphs.containsKey(s[i])) {
        final v = _fractionGlyphs[s[i]]!;
        i++;
        return v;
      }
      return null;
    }

    final glyphOnly = readFractionGlyph();
    if (glyphOnly != null) return (value: glyphOnly, end: i);

    final intMatch = RegExp(r'^\d+(?:[.,]\d+)?').firstMatch(s.substring(i));
    if (intMatch == null) return null;
    final text = intMatch.group(0)!;
    // "250g" erlaubt, "2x" nicht; Zahl direkt gefolgt von Buchstaben wird
    // als Menge+Einheit gelesen.
    var value = double.parse(text.replaceAll(',', '.'));
    i += text.length;

    // Bruch "1/2".
    final slash = RegExp(r'^\s*/\s*(\d+)').firstMatch(s.substring(i));
    if (slash != null && !text.contains(RegExp(r'[.,]'))) {
      final denominator = double.parse(slash.group(1)!);
      if (denominator > 0) {
        value = value / denominator;
        i += slash.end;
        return (value: value, end: i);
      }
    }
    // Gemischte Zahl "1 1/2" und "1 ½" / "1½".
    final mixed = RegExp(r'^\s+(\d+)\s*/\s*(\d+)').firstMatch(s.substring(i));
    if (mixed != null && !text.contains(RegExp(r'[.,]'))) {
      final denominator = double.parse(mixed.group(2)!);
      if (denominator > 0) {
        value += double.parse(mixed.group(1)!) / denominator;
        i += mixed.end;
        return (value: value, end: i);
      }
    }
    final saved = i;
    while (i < s.length && s[i] == ' ') {
      i++;
    }
    final glyph = readFractionGlyph();
    if (glyph != null) return (value: value + glyph, end: i);
    i = saved;
    return (value: value, end: i);
  }

  /// Schlüssel für Vergleiche (z. B. Erwähnung einer Zutat in Schritten).
  static String keyOf(String name) => IngredientKey.of(name);
}
