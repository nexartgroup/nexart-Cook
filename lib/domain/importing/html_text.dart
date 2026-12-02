/// Kleine HTML-Hilfen ohne Abhängigkeiten: Entities dekodieren und eine
/// Webseite in lesbaren Text mit Zeilenumbrüchen umwandeln.
///
/// Kein vollständiger HTML-Parser. Die Funktionen sind bewusst tolerant:
/// kaputtes oder unvollständiges HTML führt nie zu einer Ausnahme.
abstract final class HtmlText {
  static final RegExp _entity = RegExp(
    r'&(?:#[xX]([0-9a-fA-F]{1,6})|#(\d{1,7})|([A-Za-z][A-Za-z0-9]{1,31}));',
  );

  /// Ersetzt benannte (`&auml;`) und numerische (`&#228;`, `&#xE4;`) Entities.
  /// Unbekannte oder ungültige Entities bleiben unverändert stehen.
  static String decodeEntities(String input) {
    if (!input.contains('&')) return input;
    return input.replaceAllMapped(_entity, (m) {
      final hex = m.group(1);
      final dec = m.group(2);
      if (hex != null || dec != null) {
        final code = int.tryParse(hex ?? dec!, radix: hex != null ? 16 : 10);
        final decoded = code == null ? null : _fromCodePoint(code);
        return decoded ?? m.group(0)!;
      }
      return _named[m.group(3)!] ?? m.group(0)!;
    });
  }

  static String? _fromCodePoint(int code) {
    if (code == 0 || code > 0x10FFFF || (code >= 0xD800 && code <= 0xDFFF)) {
      return null;
    }
    // HTML interpretiert 128-159 als Windows-1252 (z. B. &#150; = Halbgeviertstrich).
    if (code >= 0x80 && code <= 0x9F) {
      final mapped = _windows1252[code];
      if (mapped != null) return String.fromCharCode(mapped);
    }
    return String.fromCharCode(code);
  }

  static const Set<String> _removedBlocks = <String>{
    'noscript', 'svg', 'nav', 'header', 'footer', 'form', //
    'head',
    'template',
    'iframe',
    'button',
    'select',
    'textarea',
    'object',
    'canvas',
  };

  // Tags, die eine Zeile abschliessen und beginnen.
  static final RegExp _blockTag = RegExp(
    r'</?(?:p|div|br|hr|h[1-6]|ul|ol|li|dl|dt|dd|tr|table|thead|tbody|tfoot|caption|section|article|aside|main|'
    r'blockquote|pre|figure|figcaption|fieldset|address|details|summary|center|legend)\b[^>]*>',
    caseSensitive: false,
  );
  static final RegExp _cellTag = RegExp(
    r'</?(?:td|th)\b[^>]*>',
    caseSensitive: false,
  );
  static final RegExp _anyTag = RegExp(r'</?[A-Za-z][^>]*>');
  static final RegExp _rawText = RegExp(
    r'<(script|style)\b[^>]*>[\s\S]*?(?:</\1\s*>|$)',
    caseSensitive: false,
  );
  static final RegExp _comment = RegExp(r'<!--[\s\S]*?(?:-->|$)');
  static final RegExp _cdata = RegExp(r'<!\[CDATA\[[\s\S]*?\]\]>');
  static final RegExp _doctype = RegExp(r'<![A-Za-z][^>]*>');
  static final RegExp _processing = RegExp(r'<\?[\s\S]*?\?>');
  static final RegExp _sourceWhitespace = RegExp(r'[ \t\r\n\f\u000B]+');
  static final RegExp _lineSpaces = RegExp(
    '[ \t\u{A0}\u{2000}-\u{200A}\u{202F}\u{205F}\u{3000}]+',
  );
  static final RegExp _invisible = RegExp(
    '[\u{200B}\u{200C}\u{200D}\u{2060}\u{FEFF}\u{AD}]',
  );

  /// Wandelt HTML in Fliesstext: Skripte, Stile, Navigation, Kopf-/Fusszeilen,
  /// Formulare, SVG u. ä. entfallen; Blockelemente (`p`, `div`, `h1`, `br`,
  /// `tr` ...) und jedes `li` ergeben eigene Zeilen, Tabellenzellen werden mit
  /// Leerzeichen verbunden. Entities werden dekodiert, Leerraum normalisiert;
  /// es entstehen keine Leerzeilen.
  static String toPlainText(String html) {
    var text = _strip(html, removeForms: true);
    // Seiten, die komplett in ein <form> gepackt sind (z. B. ASP.NET), nicht verlieren.
    if (text.length < 40 &&
        RegExp(r'<form\b', caseSensitive: false).hasMatch(html)) {
      final retry = _strip(html, removeForms: false);
      if (retry.length >= text.length * 4 && retry.length > text.length) {
        text = retry;
      }
    }
    return text;
  }

  static String _strip(String html, {required bool removeForms}) {
    var s = html
        .replaceAll(_comment, ' ')
        .replaceAll(_cdata, ' ')
        .replaceAll(_processing, ' ');
    // script/style enthalten Rohtext und enden wie im Browser spätestens am Dokumentende.
    s = s.replaceAll(_rawText, ' ');
    for (final tag in _removedBlocks) {
      if (tag == 'form' && !removeForms) continue;
      s = _removeElement(s, tag);
    }
    s = s.replaceAll(_doctype, ' ');
    // Quelltext-Umbrüche sind in HTML nur Leerraum; erst danach Blockgrenzen setzen.
    s = s.replaceAll(_sourceWhitespace, ' ');
    s = s.replaceAll(_blockTag, '\n').replaceAll(_cellTag, ' ');
    s = s.replaceAll(_anyTag, ' ');
    s = decodeEntities(s);
    return _normalizeWhitespace(s);
  }

  /// Entfernt `<tag ...>...</tag>` samt Inhalt (auch verschachtelt). Ein nicht
  /// geschlossenes Tag verwirft nur das Tag selbst, der Inhalt bleibt Text.
  static String _removeElement(String s, String tag) {
    final pattern = RegExp('<(/?)$tag(?=[\\s/>])[^>]*>', caseSensitive: false);
    if (!pattern.hasMatch(s)) return s;
    final out = StringBuffer();
    var written = 0;
    var depth = 0;
    var start = 0;
    for (final m in pattern.allMatches(s)) {
      final closing = m.group(1) == '/';
      if (depth == 0) {
        if (closing || m.group(0)!.endsWith('/>')) continue;
        start = m.start;
        depth = 1;
      } else if (closing) {
        depth--;
        if (depth == 0) {
          out
            ..write(s.substring(written, start))
            ..write(' ');
          written = m.end;
        }
      } else if (!m.group(0)!.endsWith('/>')) {
        depth++;
      }
    }
    out.write(s.substring(written));
    return out.toString();
  }

  static String _normalizeWhitespace(String s) {
    return s
        .replaceAll('\r', '\n')
        .replaceAll(_invisible, '')
        .split('\n')
        .map((l) => l.replaceAll(_lineSpaces, ' ').trim())
        .where((l) => l.isNotEmpty)
        .join('\n');
  }

  static const Map<int, int> _windows1252 = <int, int>{
    0x80: 0x20AC,
    0x82: 0x201A,
    0x83: 0x0192,
    0x84: 0x201E,
    0x85: 0x2026,
    0x86: 0x2020,
    0x87: 0x2021,
    0x88: 0x02C6,
    0x89: 0x2030,
    0x8A: 0x0160,
    0x8B: 0x2039,
    0x8C: 0x0152,
    0x8E: 0x017D,
    0x91: 0x2018,
    0x92: 0x2019,
    0x93: 0x201C,
    0x94: 0x201D,
    0x95: 0x2022,
    0x96: 0x2013,
    0x97: 0x2014,
    0x98: 0x02DC,
    0x99: 0x2122,
    0x9A: 0x0161,
    0x9B: 0x203A,
    0x9C: 0x0153,
    0x9E: 0x017E,
    0x9F: 0x0178,
  };

  static const Map<String, String> _named = <String, String>{
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'nbsp': '\u{A0}',
    'ensp': '\u{2002}',
    'emsp': '\u{2003}',
    'thinsp': '\u{2009}',
    'shy': '\u{AD}',
    'zwnj': '\u{200C}', 'zwj': '\u{200D}',
    // Deutsche Umlaute.
    'auml': 'ä',
    'ouml': 'ö',
    'uuml': 'ü',
    'Auml': 'Ä',
    'Ouml': 'Ö',
    'Uuml': 'Ü',
    'szlig': 'ß',
    // Weitere Buchstaben.
    'agrave': 'à',
    'aacute': 'á',
    'acirc': 'â',
    'atilde': 'ã',
    'aring': 'å',
    'aelig': 'æ',
    'ccedil': 'ç', 'egrave': 'è', 'eacute': 'é', 'ecirc': 'ê', 'euml': 'ë',
    'igrave': 'ì', 'iacute': 'í', 'icirc': 'î', 'iuml': 'ï', 'ntilde': 'ñ',
    'ograve': 'ò', 'oacute': 'ó', 'ocirc': 'ô', 'otilde': 'õ', 'oslash': 'ø',
    'ugrave': 'ù', 'uacute': 'ú', 'ucirc': 'û', 'yacute': 'ý', 'yuml': 'ÿ',
    'Agrave': 'À',
    'Aacute': 'Á',
    'Acirc': 'Â',
    'Atilde': 'Ã',
    'Aring': 'Å',
    'AElig': 'Æ',
    'Ccedil': 'Ç', 'Egrave': 'È', 'Eacute': 'É', 'Ecirc': 'Ê', 'Euml': 'Ë',
    'Igrave': 'Ì', 'Iacute': 'Í', 'Icirc': 'Î', 'Iuml': 'Ï', 'Ntilde': 'Ñ',
    'Ograve': 'Ò', 'Oacute': 'Ó', 'Ocirc': 'Ô', 'Otilde': 'Õ', 'Oslash': 'Ø',
    'Ugrave': 'Ù', 'Uacute': 'Ú', 'Ucirc': 'Û', 'Yacute': 'Ý',
    'oelig': 'œ',
    'OElig': 'Œ',
    'scaron': 'š',
    'Scaron': 'Š',
    'zcaron': 'ž',
    'Zcaron': 'Ž',
    // Zeichen, die in Rezepten vorkommen.
    'euro': '€',
    'cent': '¢',
    'pound': '£',
    'yen': '¥',
    'curren': '¤',
    'deg': '°',
    'frac12': '½',
    'frac14': '¼',
    'frac34': '¾',
    'plusmn': '±',
    'times': '×',
    'divide': '÷',
    'sup1': '¹',
    'sup2': '²',
    'sup3': '³',
    'micro': 'µ',
    'permil': '‰',
    'prime': '′',
    'Prime': '″',
    'ndash': '–',
    'mdash': '—',
    'hellip': '…',
    'bull': '•',
    'middot': '·',
    'sect': '§',
    'para': '¶',
    'copy': '©', 'reg': '®', 'trade': '™', 'laquo': '«', 'raquo': '»',
    'lsquo': '‘',
    'rsquo': '’',
    'sbquo': '‚',
    'ldquo': '“',
    'rdquo': '”',
    'bdquo': '„',
    'lsaquo': '‹',
    'rsaquo': '›',
    'iexcl': '¡',
    'iquest': '¿',
    'ordm': 'º',
    'ordf': 'ª',
    'larr': '←',
    'rarr': '→',
    'uarr': '↑',
    'darr': '↓',
    'check': '✓',
    'hearts': '♥',
    'frac13': '⅓',
    'frac23': '⅔',
    'frac15': '⅕',
    'frac18': '⅛',
    'minus': '−',
    'asymp': '≈',
    'le': '≤', 'ge': '≥', 'ne': '≠', 'infin': '∞', 'dagger': '†', 'Dagger': '‡',
  };
}
