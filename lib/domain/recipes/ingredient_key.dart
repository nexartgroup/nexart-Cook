/// Normalisiert Zutatennamen, damit "Zwiebel" und "Zwiebeln" oder
/// "Käse"/"kaese" in der Einkaufsliste zusammengeführt werden können.
abstract final class IngredientKey {
  static const Map<String, String> _irregular = <String, String>{
    'eier': 'ei',
    'eggs': 'egg',
    'tomatoes': 'tomato',
    'potatoes': 'potato',
    'kartoffeln': 'kartoffel',
  };

  /// Sucht-/Vergleichsform: Kleinbuchstaben, ohne Umlaute/Akzente, ohne
  /// Klammerzusätze.
  static String normalizeText(String input) {
    var s = input.toLowerCase();
    s = s.replaceAll(RegExp(r'\([^)]*\)'), ' ');
    const map = <String, String>{
      'ä': 'a',
      'ö': 'o',
      'ü': 'u',
      'ß': 'ss',
      'à': 'a',
      'á': 'a',
      'â': 'a',
      'ã': 'a',
      'å': 'a',
      'è': 'e',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'ì': 'i',
      'í': 'i',
      'î': 'i',
      'ï': 'i',
      'ò': 'o',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ù': 'u',
      'ú': 'u',
      'û': 'u',
      'ç': 'c',
      'ñ': 'n',
      'ý': 'y',
    };
    final buffer = StringBuffer();
    for (final rune in s.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(map[ch] ?? ch);
    }
    return buffer.toString().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  /// Schlüssel einer Zutat für Aggregation und Vorratsabgleich.
  static String of(String name) {
    final words = normalizeText(name).split(' ').where((w) => w.isNotEmpty);
    return words.map(_stem).join(' ');
  }

  static String _stem(String word) {
    final irregular = _irregular[word];
    if (irregular != null) return irregular;
    var w = word;
    // Englische Mehrzahl (onions, eggs); deutsche Wörter auf -s bleiben
    // unverändert (Lachs, Reis, Mais, Couscous).
    if (w.length >= 4 &&
        w.endsWith('s') &&
        !w.endsWith('ss') &&
        !w.endsWith('us') &&
        !w.endsWith('is') &&
        !w.endsWith('as') &&
        !w.endsWith('hs') &&
        !w.endsWith('xs')) {
      w = w.substring(0, w.length - 1);
    }
    if (w.length >= 5) {
      if (w.endsWith('en')) {
        w = w.substring(0, w.length - 2);
      } else if (w.endsWith('ln') || w.endsWith('rn')) {
        w = w.substring(0, w.length - 1);
      } else if (w.endsWith('e')) {
        w = w.substring(0, w.length - 1);
      }
    }
    return w;
  }
}
