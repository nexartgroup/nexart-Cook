/// Liest Mengen aus Benutzereingaben: `1,5`, `1.5`, `1/2`, `1 1/2`, `½`, `1½`.
abstract final class AmountParser {
  static const Map<String, double> _glyphs = <String, double>{
    '½': 0.5,
    '¼': 0.25,
    '¾': 0.75,
    '⅓': 1 / 3,
    '⅔': 2 / 3,
    '⅛': 0.125,
    '⅜': 0.375,
    '⅝': 0.625,
    '⅞': 0.875,
  };

  /// Liefert `null` bei leerer oder nicht lesbarer Eingabe. Negative Werte
  /// und Nicht-Zahlen werden abgelehnt; die Prüfung auf "größer als 0"
  /// übernimmt der Aufrufer.
  static double? parse(String input) {
    var text = input.trim();
    if (text.isEmpty) return null;
    text = text.replaceAll(RegExp(r'\s+'), ' ');

    var glyphValue = 0.0;
    final glyphMatch = RegExp('[${_glyphs.keys.join()}]').firstMatch(text);
    if (glyphMatch != null) {
      glyphValue = _glyphs[glyphMatch.group(0)]!;
      text = text.replaceFirst(glyphMatch.group(0)!, '').trim();
      if (text.isEmpty) return glyphValue;
    }

    final mixed = RegExp(r'^(\d+) (\d+)\s*/\s*(\d+)$').firstMatch(text);
    if (mixed != null) {
      final denominator = double.parse(mixed.group(3)!);
      if (denominator == 0) return null;
      return double.parse(mixed.group(1)!) +
          double.parse(mixed.group(2)!) / denominator;
    }
    final fraction = RegExp(r'^(\d+)\s*/\s*(\d+)$').firstMatch(text);
    if (fraction != null) {
      final denominator = double.parse(fraction.group(2)!);
      if (denominator == 0) return null;
      return double.parse(fraction.group(1)!) / denominator + glyphValue;
    }
    // Dezimalzahl mit Komma oder Punkt; Tausendertrennzeichen werden nicht
    // geraten ("1.000" gilt als 1,0), damit Eingaben vorhersehbar bleiben.
    final decimal = RegExp(r'^(\d+)(?:[.,](\d+))?$').firstMatch(text);
    if (decimal != null) {
      final whole = decimal.group(1)!;
      final frac = decimal.group(2);
      final value = double.parse(frac == null ? whole : '$whole.$frac');
      return value + glyphValue;
    }
    return null;
  }
}
