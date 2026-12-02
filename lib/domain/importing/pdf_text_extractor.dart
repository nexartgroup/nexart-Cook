import 'dart:io' show ZLibDecoder;
import 'dart:math' as math;
import 'dart:typed_data';

/// Warum aus einem PDF kein Text gewonnen werden konnte.
enum PdfExtractError {
  /// Keine lesbare PDF-Datei (kein `%PDF-`, beschädigt, keine Seiten).
  invalid,

  /// Das PDF ist verschlüsselt (`/Encrypt`); es wird nicht entschlüsselt.
  encrypted,

  /// Das PDF enthält keine Textebene (z. B. gescannte Seiten). Die Oberfläche
  /// bietet dann den Foto-/OCR-Weg an.
  noText,
}

class PdfExtractException implements Exception {
  const PdfExtractException(this.code, [this.detail]);

  final PdfExtractError code;

  /// Technischer Hinweis für Logs, nicht für die Anzeige.
  final String? detail;

  @override
  String toString() =>
      'PdfExtractException(${code.name}${detail == null ? '' : ': $detail'})';
}

/// Reiner Dart-Textextraktor für PDF-Dateien (Rezepte aus Browsern, Word,
/// Druckern). Liefert Fliesstext mit Zeilenumbrüchen in Lesereihenfolge, den
/// anschliessend `RecipeTextParser` verarbeitet.
///
/// Unterstützt: klassische xref-Tabellen, Cross-Reference-Streams,
/// Object-Streams, defekte xref (Neuaufbau durch Scan), Flate/ASCIIHex/
/// ASCII85/LZW/RunLength mit PNG-/TIFF-Predictor, Seitenbaum, Content-Streams,
/// Textoperatoren, `/ToUnicode`-CMaps, Standard-Kodierungen
/// (WinAnsi/MacRoman/Standard + `/Differences`), Type0/Identity-H-Fonts,
/// Formular-XObjects, mehrspaltige Layouts (einfache Spaltenerkennung) und
/// Tabellenzeilen.
///
/// Nicht unterstützt: Entschlüsselung, OCR, Schriften ohne Unicode-Zuordnung
/// (Subset-Fonts ohne `/ToUnicode` liefern dann keinen Text, also `noText`).
abstract final class PdfTextExtractor {
  /// Standardobergrenze für gelesene Seiten.
  static const int defaultMaxPages = 300;

  /// Extrahiert den Text aller Seiten (höchstens [maxPages]). Wirft
  /// [PdfExtractException] mit [PdfExtractError.invalid], [PdfExtractError.encrypted]
  /// oder [PdfExtractError.noText].
  static String extract(Uint8List bytes, {int maxPages = defaultMaxPages}) {
    final doc = _PdfDocument.open(bytes);
    final pages = doc.pages(maxPages);
    if (pages.isEmpty) {
      throw const PdfExtractException(
        PdfExtractError.invalid,
        'keine Seiten gefunden',
      );
    }
    final fonts = _FontCache(doc);
    final pageLines = <List<String>>[];
    var failed = 0;
    for (final page in pages) {
      try {
        final lines = _PageReader(doc, fonts).read(page);
        if (lines.isNotEmpty) pageLines.add(_dropPageNumbers(lines));
      } on PdfExtractException {
        rethrow;
      } catch (_) {
        failed++;
      }
    }
    final text = _normalize(pageLines.map((l) => l.join('\n')).join('\n\n'));
    if (text.isEmpty || !_looksLikeText(text)) {
      if (text.isEmpty && failed == pages.length) {
        throw const PdfExtractException(
          PdfExtractError.invalid,
          'Seiten nicht lesbar',
        );
      }
      throw const PdfExtractException(PdfExtractError.noText);
    }
    return text;
  }

  static final RegExp _pageNumberLine = RegExp(
    r'^(?:(?:seite|page|s\.)\s*\d+(?:\s*(?:von|of|/)\s*\d+)?|\d+\s*/\s*\d+|-\s*\d+\s*-)$',
    caseSensitive: false,
  );

  /// Entfernt reine Seitenzahl-Zeilen am Anfang oder Ende einer Seite.
  static List<String> _dropPageNumbers(List<String> lines) {
    final out = List<String>.of(lines);
    while (out.isNotEmpty && out.last.isEmpty) {
      out.removeLast();
    }
    if (out.length > 3 && _pageNumberLine.hasMatch(out.last.trim())) {
      out.removeLast();
    }
    if (out.length > 3 && _pageNumberLine.hasMatch(out.first.trim())) {
      out.removeAt(0);
    }
    return out;
  }

  static bool _looksLikeText(String text) {
    var letters = 0;
    var nonSpace = 0;
    var alnum = 0;
    for (final r in text.runes) {
      if (r <= 32) continue;
      nonSpace++;
      final isLetter =
          (r >= 0x41 && r <= 0x5A) ||
          (r >= 0x61 && r <= 0x7A) ||
          (r >= 0xC0 && r != 0xD7 && r != 0xF7 && r < 0x2000) ||
          r >= 0x3040 && r < 0xA000;
      if (isLetter) {
        letters++;
        alnum++;
      } else if (r >= 0x30 && r <= 0x39) {
        alnum++;
      }
    }
    if (alnum < 2) return false;
    // Unlesbarer Zeichensalat aus Schriften ohne Unicode-Zuordnung.
    return nonSpace < 20 || letters * 10 >= nonSpace * 3;
  }

  static const Map<String, String> _ligatures = <String, String>{
    '\uFB00': 'ff',
    '\uFB01': 'fi',
    '\uFB02': 'fl',
    '\uFB03': 'ffi',
    '\uFB04': 'ffl',
    '\uFB05': 'st',
    '\uFB06': 'st',
    '\u0132': 'IJ',
    '\u0133': 'ij',
  };

  /// Private-Use-Zeichen von Symbol-/Wingdings-Aufzählungen (Word).
  static const Map<int, String> _privateUse = <int, String>{
    0xF0B7: '•',
    0xF0A7: '▪',
    0xF0FC: '✓',
    0xF0D8: '•',
    0xF076: '•',
    0xF0A8: '•',
    0xF020: ' ',
    0xF02D: '-',
  };

  static final RegExp _spaces = RegExp(
    '[ \t\u{A0}\u{1680}\u{2000}-\u{200A}\u{202F}\u{205F}\u{3000}]+',
  );

  static String _normalize(String raw) {
    final buf = StringBuffer();
    for (final r in raw.runes) {
      if (r == 10) {
        buf.write('\n');
      } else if (r == 0xAD) {
        buf.write('\u00AD'); // weicher Trennstrich: unten zeilenweise behandelt
      } else if (r < 32 ||
          (r >= 0x7F && r < 0xA0) ||
          r == 0xFFFD ||
          r == 0xFFFF ||
          r == 0xFFFE ||
          (r >= 0x200B && r <= 0x200F) ||
          r == 0xFEFF) {
        buf.write(r == 9 ? ' ' : '');
      } else if (r >= 0xE000 && r <= 0xF8FF) {
        buf.write(_privateUse[r] ?? '');
      } else if (r >= 0xFB00 && r <= 0xFB06 || r == 0x132 || r == 0x133) {
        buf.write(_ligatures[String.fromCharCode(r)]);
      } else {
        buf.writeCharCode(r);
      }
    }
    final lines = <String>[];
    var blank = false;
    for (final line in buf.toString().split('\n')) {
      var t = line.replaceAll(_spaces, ' ').trim();
      // Weicher Trennstrich am Zeilenende ist ein sichtbarer Bindestrich.
      if (t.endsWith('\u00AD')) t = '${t.substring(0, t.length - 1)}-';
      t = t.replaceAll('\u00AD', '');
      if (t.isEmpty) {
        blank = lines.isNotEmpty;
        continue;
      }
      if (blank) lines.add('');
      blank = false;
      lines.add(t);
    }
    return lines.join('\n').trim();
  }
}

// ======================================================================
// Objektmodell und Parser
// ======================================================================

class _Name {
  const _Name(this.value);
  final String value;
}

class _Ref {
  const _Ref(this.id, this.gen);
  final int id;
  final int gen;
}

class _Op {
  const _Op(this.name);
  final String name;
}

class _Special {
  const _Special(this.name);
  final String name;
}

const _Special _eof = _Special('eof');
const _Special _closeDict = _Special('>>');
const _Special _closeArray = _Special(']');

class _PdfString {
  const _PdfString(this.bytes);
  final Uint8List bytes;
}

class _PdfStream {
  _PdfStream(this.dict, this.raw);
  final Map<String, Object?> dict;
  final Uint8List raw;
  Uint8List? decoded;
  bool failed = false;
}

bool _isWs(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

bool _isDelim(int c) =>
    c == 0x28 ||
    c == 0x29 ||
    c == 0x3C ||
    c == 0x3E ||
    c == 0x5B ||
    c == 0x5D ||
    c == 0x7B ||
    c == 0x7D ||
    c == 0x2F ||
    c == 0x25;

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

int _hexValue(int c) {
  if (c >= 0x30 && c <= 0x39) return c - 0x30;
  if (c >= 0x41 && c <= 0x46) return c - 0x41 + 10;
  if (c >= 0x61 && c <= 0x66) return c - 0x61 + 10;
  return -1;
}

int _indexOf(Uint8List data, List<int> pattern, int start, [int? end]) {
  final limit = math.min(end ?? data.length, data.length) - pattern.length;
  final first = pattern[0];
  for (var i = math.max(start, 0); i <= limit; i++) {
    if (data[i] != first) continue;
    var j = 1;
    while (j < pattern.length && data[i + j] == pattern[j]) {
      j++;
    }
    if (j == pattern.length) return i;
  }
  return -1;
}

int _lastIndexOf(Uint8List data, List<int> pattern, [int? from]) {
  var i = math.min(from ?? data.length, data.length) - pattern.length;
  while (i >= 0) {
    if (data[i] == pattern[0]) {
      var j = 1;
      while (j < pattern.length && data[i + j] == pattern[j]) {
        j++;
      }
      if (j == pattern.length) return i;
    }
    i--;
  }
  return -1;
}

final List<int> _kPdfHeader = '%PDF-'.codeUnits;
final List<int> _kStartxref = 'startxref'.codeUnits;
final List<int> _kEndstream = 'endstream'.codeUnits;
final List<int> _kTrailer = 'trailer'.codeUnits;

/// Liest PDF-Objekte (und Inhalts-Stream-Token) aus Bytes.
class _Parser {
  _Parser(this.data, {int start = 0, this.refs = true}) : pos = start;

  final Uint8List data;
  int pos;

  /// Ob `N G R` als Verweis gelesen wird (nicht in Content-Streams).
  final bool refs;

  void skipWs() {
    final n = data.length;
    while (pos < n) {
      final c = data[pos];
      if (_isWs(c)) {
        pos++;
      } else if (c == 0x25) {
        while (pos < n && data[pos] != 10 && data[pos] != 13) {
          pos++;
        }
      } else {
        break;
      }
    }
  }

  /// Nächstes Token: Objekt, [_Op] (Schlüsselwort), [_Special] oder `null`.
  Object? next([int depth = 0]) {
    skipWs();
    final n = data.length;
    if (pos >= n) return _eof;
    final c = data[pos];
    switch (c) {
      case 0x2F:
        return _name();
      case 0x28:
        return _literalString();
      case 0x3C:
        if (pos + 1 < n && data[pos + 1] == 0x3C) {
          pos += 2;
          return _dict(depth);
        }
        return _hexString();
      case 0x3E:
        if (pos + 1 < n && data[pos + 1] == 0x3E) {
          pos += 2;
          return _closeDict;
        }
        pos++;
        return const _Op('>');
      case 0x5B:
        pos++;
        return _array(depth);
      case 0x5D:
        pos++;
        return _closeArray;
      case 0x29:
      case 0x7B:
      case 0x7D:
        pos++;
        return _Op(String.fromCharCode(c));
    }
    if (_isDigit(c) || c == 0x2B || c == 0x2D || c == 0x2E) return _number();
    return _keyword();
  }

  Object? _keyword() {
    final start = pos;
    final n = data.length;
    while (pos < n && !_isWs(data[pos]) && !_isDelim(data[pos])) {
      pos++;
    }
    if (pos == start) pos++;
    final word = String.fromCharCodes(data, start, pos);
    switch (word) {
      case 'true':
        return true;
      case 'false':
        return false;
      case 'null':
        return null;
    }
    return _Op(word);
  }

  Object? _number() {
    final n = data.length;
    var p = pos;
    var negative = false;
    while (p < n && (data[p] == 0x2B || data[p] == 0x2D)) {
      if (data[p] == 0x2D) negative = true;
      p++;
    }
    var intPart = 0;
    var digits = 0;
    while (p < n && _isDigit(data[p])) {
      if (intPart < 1000000000000000) intPart = intPart * 10 + (data[p] - 0x30);
      p++;
      digits++;
    }
    var isReal = false;
    var frac = 0.0;
    if (p < n && data[p] == 0x2E) {
      isReal = true;
      p++;
      var scale = 0.1;
      while (p < n && _isDigit(data[p])) {
        frac += (data[p] - 0x30) * scale;
        scale /= 10;
        p++;
        digits++;
      }
    }
    if (digits == 0) {
      // Kein Zahlenanfang (z. B. einzelnes "-"): als Schlüsselwort behandeln.
      return _keyword();
    }
    pos = p;
    if (isReal) return negative ? -(intPart + frac) : intPart + frac;
    final value = negative ? -intPart : intPart;
    if (refs && value >= 0 && !negative) {
      final save = pos;
      var q = pos;
      while (q < n && _isWs(data[q])) {
        q++;
      }
      final genStart = q;
      var gen = 0;
      while (q < n && _isDigit(data[q]) && q - genStart < 10) {
        gen = gen * 10 + (data[q] - 0x30);
        q++;
      }
      if (q > genStart) {
        var r = q;
        while (r < n && _isWs(data[r])) {
          r++;
        }
        if (r > q &&
            r < n &&
            data[r] == 0x52 &&
            (r + 1 >= n || _isWs(data[r + 1]) || _isDelim(data[r + 1]))) {
          pos = r + 1;
          return _Ref(value, gen);
        }
      }
      pos = save;
    }
    return value;
  }

  _Name _name() {
    pos++;
    final n = data.length;
    final start = pos;
    var hasEscape = false;
    while (pos < n && !_isWs(data[pos]) && !_isDelim(data[pos])) {
      if (data[pos] == 0x23) hasEscape = true;
      pos++;
    }
    if (!hasEscape) return _Name(String.fromCharCodes(data, start, pos));
    final out = <int>[];
    for (var i = start; i < pos; i++) {
      if (data[i] == 0x23 && i + 2 < pos) {
        final h = _hexValue(data[i + 1]);
        final l = _hexValue(data[i + 2]);
        if (h >= 0 && l >= 0) {
          out.add(h * 16 + l);
          i += 2;
          continue;
        }
      }
      out.add(data[i]);
    }
    return _Name(String.fromCharCodes(out));
  }

  _PdfString _literalString() {
    pos++;
    final n = data.length;
    final out = <int>[];
    var depth = 1;
    while (pos < n) {
      final c = data[pos++];
      if (c == 0x5C) {
        if (pos >= n) break;
        final e = data[pos++];
        switch (e) {
          case 0x6E:
            out.add(10);
          case 0x72:
            out.add(13);
          case 0x74:
            out.add(9);
          case 0x62:
            out.add(8);
          case 0x66:
            out.add(12);
          case 13:
            if (pos < n && data[pos] == 10) pos++;
          case 10:
            break;
          default:
            if (e >= 0x30 && e <= 0x37) {
              var v = e - 0x30;
              var count = 1;
              while (count < 3 &&
                  pos < n &&
                  data[pos] >= 0x30 &&
                  data[pos] <= 0x37) {
                v = v * 8 + (data[pos] - 0x30);
                pos++;
                count++;
              }
              out.add(v & 0xFF);
            } else {
              out.add(e);
            }
        }
      } else if (c == 0x28) {
        depth++;
        out.add(c);
      } else if (c == 0x29) {
        depth--;
        if (depth == 0) break;
        out.add(c);
      } else {
        out.add(c);
      }
    }
    return _PdfString(Uint8List.fromList(out));
  }

  _PdfString _hexString() {
    pos++;
    final n = data.length;
    final out = <int>[];
    var high = -1;
    while (pos < n) {
      final c = data[pos++];
      if (c == 0x3E) break;
      final v = _hexValue(c);
      if (v < 0) continue;
      if (high < 0) {
        high = v;
      } else {
        out.add(high * 16 + v);
        high = -1;
      }
    }
    if (high >= 0) out.add(high * 16);
    return _PdfString(Uint8List.fromList(out));
  }

  List<Object?> _array(int depth) {
    final list = <Object?>[];
    if (depth > 60) return list;
    while (true) {
      final v = next(depth + 1);
      if (identical(v, _eof) ||
          identical(v, _closeArray) ||
          identical(v, _closeDict)) {
        break;
      }
      if (v is _Op) {
        if (v.name == 'endobj' || v.name == 'endstream') break;
        continue;
      }
      list.add(v);
    }
    return list;
  }

  Map<String, Object?> _dict(int depth) {
    final map = <String, Object?>{};
    if (depth > 60) return map;
    while (true) {
      final k = next(depth + 1);
      if (identical(k, _eof) || identical(k, _closeDict)) break;
      if (k is _Op &&
          (k.name == 'endobj' || k.name == 'stream' || k.name == 'endstream')) {
        break;
      }
      if (k is! _Name) continue;
      final v = next(depth + 1);
      if (identical(v, _eof)) break;
      if (identical(v, _closeDict)) {
        map[k.value] = null;
        break;
      }
      map[k.value] = (v is _Op || v is _Special) ? null : v;
    }
    return map;
  }
}

class _XrefEntry {
  const _XrefEntry(this.type, this.a, this.b);

  /// 0 = frei, 1 = direkt (a = Offset), 2 = komprimiert (a = Object-Stream, b = Index).
  final int type;
  final int a;
  final int b;
}

// ======================================================================
// Dokument: xref, Objekte, Streams, Seitenbaum
// ======================================================================

class _PageRef {
  const _PageRef(this.dict, this.resources);
  final Map<String, Object?> dict;
  final Map<String, Object?>? resources;
}

class _PdfDocument {
  _PdfDocument._(this.data);

  final Uint8List data;
  final Map<int, _XrefEntry> xref = <int, _XrefEntry>{};
  Map<String, Object?> trailer = <String, Object?>{};
  final Map<int, Object?> _cache = <int, Object?>{};
  final Map<int, Map<int, Object?>> _objStms = <int, Map<int, Object?>>{};
  final Set<int> _resolving = <int>{};
  bool _rebuilt = false;

  static _PdfDocument open(Uint8List bytes) {
    final header = _indexOf(
      bytes,
      _kPdfHeader,
      0,
      math.min(bytes.length, 1024),
    );
    if (header < 0) {
      throw const PdfExtractException(
        PdfExtractError.invalid,
        'kein PDF-Header',
      );
    }
    final data = header == 0 ? bytes : Uint8List.sublistView(bytes, header);
    final doc = _PdfDocument._(data);
    try {
      doc._readXrefChain();
    } catch (_) {
      doc.xref.clear();
      doc.trailer = <String, Object?>{};
      doc._rebuild();
    }
    if (doc.trailer['Encrypt'] != null) {
      throw const PdfExtractException(PdfExtractError.encrypted);
    }
    var ok = false;
    try {
      ok = doc._validateRoot();
    } catch (_) {
      ok = false;
    }
    if (!ok && !doc._rebuilt) {
      doc._rebuild();
      if (doc.trailer['Encrypt'] != null) {
        throw const PdfExtractException(PdfExtractError.encrypted);
      }
    }
    return doc;
  }

  bool _validateRoot() {
    final root = asDict(trailer['Root']);
    if (root == null) return false;
    return asDict(root['Pages']) != null;
  }

  // ---- Zugriffshelfer ----------------------------------------------

  Object? resolve(Object? value) {
    var v = value;
    for (var i = 0; i < 32 && v is _Ref; i++) {
      v = getObject(v.id);
    }
    return v is _Ref ? null : v;
  }

  Map<String, Object?>? asDict(Object? value) {
    final v = resolve(value);
    if (v is Map<String, Object?>) return v;
    if (v is _PdfStream) return v.dict;
    return null;
  }

  List<Object?>? asList(Object? value) {
    final v = resolve(value);
    return v is List<Object?> ? v : null;
  }

  num? asNum(Object? value) {
    final v = resolve(value);
    return v is num ? v : null;
  }

  int? asInt(Object? value) => asNum(value)?.toInt();

  String? asName(Object? value) {
    final v = resolve(value);
    return v is _Name ? v.value : null;
  }

  _PdfStream? asStream(Object? value) {
    final v = resolve(value);
    return v is _PdfStream ? v : null;
  }

  // ---- Objekte laden -------------------------------------------------

  Object? getObject(int id) {
    if (_cache.containsKey(id)) return _cache[id];
    final entry = xref[id];
    if (entry == null) return null;
    Object? value;
    if (entry.type == 0) {
      value = null;
    } else if (entry.type == 1) {
      ({int id, int gen, Object? value})? parsed;
      try {
        parsed = _parseIndirectAt(entry.a);
      } catch (_) {
        parsed = null;
      }
      if (parsed == null || parsed.id != id) {
        if (!_rebuilt) {
          _rebuild();
          return getObject(id);
        }
        value = null;
      } else {
        value = parsed.value;
      }
    } else {
      value = _objStmMembers(entry.a)[id];
    }
    _cache[id] = value;
    return value;
  }

  ({int id, int gen, Object? value})? _parseIndirectAt(int offset) {
    if (offset < 0 || offset >= data.length) return null;
    final p = _Parser(data, start: offset);
    final id = p.next();
    final gen = p.next();
    final keyword = p.next();
    if (id is! int || gen is! int || keyword is! _Op || keyword.name != 'obj') {
      return null;
    }
    var value = p.next();
    if (value is _Special || value is _Op) value = null;
    if (value is Map<String, Object?>) {
      final save = p.pos;
      final t = p.next();
      if (t is _Op && t.name == 'stream') {
        value = _readStream(value, p.pos, id);
      } else {
        p.pos = save;
      }
    }
    return (id: id, gen: gen, value: value);
  }

  _PdfStream _readStream(
    Map<String, Object?> dict,
    int afterKeyword,
    int ownId,
  ) {
    final n = data.length;
    var s = afterKeyword;
    if (s < n && data[s] == 13) {
      s++;
      if (s < n && data[s] == 10) s++;
    } else if (s < n && data[s] == 10) {
      s++;
    }
    int? length;
    if (_resolving.add(ownId)) {
      try {
        length = asInt(dict['Length']);
      } finally {
        _resolving.remove(ownId);
      }
    }
    var end = -1;
    if (length != null && length >= 0 && s + length <= n) {
      var q = s + length;
      var skipped = 0;
      while (q < n && _isWs(data[q]) && skipped < 4) {
        q++;
        skipped++;
      }
      if (q + _kEndstream.length <= n &&
          _indexOf(data, _kEndstream, q, q + _kEndstream.length) == q) {
        end = s + length;
      }
    }
    if (end < 0) {
      final e = _indexOf(data, _kEndstream, s);
      if (e < 0) {
        end = n;
      } else {
        end = e;
        if (end > s && data[end - 1] == 10) end--;
        if (end > s && data[end - 1] == 13) end--;
      }
    }
    return _PdfStream(dict, Uint8List.sublistView(data, s, math.max(s, end)));
  }

  Map<int, Object?> _objStmMembers(int streamId) {
    final cached = _objStms[streamId];
    if (cached != null) return cached;
    final members = <int, Object?>{};
    _objStms[streamId] = members;
    try {
      final stream = asStream(_Ref(streamId, 0));
      if (stream == null) return members;
      final bytes = decodeStream(stream);
      if (bytes == null) return members;
      final count = asInt(stream.dict['N']) ?? 0;
      final first = asInt(stream.dict['First']) ?? 0;
      final header = _Parser(bytes, refs: false);
      final pairs = <(int, int)>[];
      for (var i = 0; i < count; i++) {
        final objNum = header.next();
        final offset = header.next();
        if (objNum is! int || offset is! int) break;
        pairs.add((objNum, offset));
      }
      for (final (objNum, offset) in pairs) {
        if (first + offset >= bytes.length) continue;
        final value = _Parser(bytes, start: first + offset).next();
        members[objNum] = (value is _Special || value is _Op) ? null : value;
      }
    } catch (_) {
      // Unlesbarer Object-Stream: Mitglieder bleiben leer.
    }
    return members;
  }

  // ---- xref lesen ----------------------------------------------------

  void _readXrefChain() {
    final tail = _lastIndexOf(data, _kStartxref);
    if (tail < 0) throw const FormatException('startxref fehlt');
    final offset = _Parser(
      data,
      start: tail + _kStartxref.length,
      refs: false,
    ).next();
    if (offset is! int) throw const FormatException('startxref ohne Offset');
    final seen = <int>{};
    final queue = <int>[offset];
    Map<String, Object?>? first;
    while (queue.isNotEmpty) {
      final at = queue.removeAt(0);
      if (at < 0 || at >= data.length || !seen.add(at)) continue;
      final section = _readXrefSection(at);
      first ??= section;
      final stm = asNum(section['XRefStm'])?.toInt();
      if (stm != null) queue.insert(0, stm);
      final prev = asNum(section['Prev'])?.toInt();
      if (prev != null) queue.add(prev);
      if (seen.length > 500) break;
    }
    if (first == null) throw const FormatException('keine xref');
    trailer = first;
    if (xref.isEmpty) throw const FormatException('leere xref');
  }

  Map<String, Object?> _readXrefSection(int offset) {
    final p = _Parser(data, start: offset, refs: false);
    p.skipWs();
    final at = p.pos;
    if (at + 4 <= data.length &&
        data[at] == 0x78 &&
        data[at + 1] == 0x72 &&
        data[at + 2] == 0x65 &&
        data[at + 3] == 0x66) {
      p.pos = at + 4;
      return _readXrefTable(p);
    }
    final parsed = _parseIndirectAt(at);
    final value = parsed?.value;
    if (value is _PdfStream) {
      return _readXrefStream(value);
    }
    throw const FormatException('keine xref-Sektion');
  }

  Map<String, Object?> _readXrefTable(_Parser p) {
    while (true) {
      final t = p.next();
      if (t is _Op && t.name == 'trailer') {
        final dict = p.next();
        if (dict is Map<String, Object?>) return dict;
        throw const FormatException('trailer ohne Dictionary');
      }
      if (t is! int) throw const FormatException('xref-Eintrag erwartet');
      final count = p.next();
      if (count is! int || count < 0) {
        throw const FormatException('xref-Anzahl');
      }
      var start = t;
      for (var i = 0; i < count; i++) {
        final off = p.next();
        final gen = p.next();
        final kind = p.next();
        if (off is! int || gen is! int || kind is! _Op) {
          throw const FormatException('xref-Zeile');
        }
        // Häufiger Fehler: Unterabschnitt beginnt bei 1, obwohl Objekt 0 folgt.
        if (i == 0 &&
            start == 1 &&
            kind.name == 'f' &&
            off == 0 &&
            gen == 65535) {
          start = 0;
        }
        final id = start + i;
        xref.putIfAbsent(
          id,
          () => kind.name == 'n'
              ? _XrefEntry(1, off, gen)
              : _XrefEntry(0, 0, gen),
        );
      }
    }
  }

  Map<String, Object?> _readXrefStream(_PdfStream stream) {
    final dict = stream.dict;
    final w = asList(dict['W'])?.map((e) => asInt(e) ?? 0).toList();
    if (w == null || w.length < 3) {
      throw const FormatException('xref-Stream ohne W');
    }
    final size = asInt(dict['Size']) ?? 0;
    final index =
        asList(dict['Index'])?.map((e) => asInt(e) ?? 0).toList() ??
        <int>[0, size];
    final bytes = decodeStream(stream);
    if (bytes == null) throw const FormatException('xref-Stream nicht lesbar');
    final rowLength = w[0] + w[1] + w[2];
    if (rowLength <= 0) throw const FormatException('xref-Stream Zeilenlänge');
    var pos = 0;
    int field(int width) {
      var v = 0;
      for (var i = 0; i < width; i++) {
        v = (v << 8) | bytes[pos + i];
      }
      pos += width;
      return v;
    }

    for (var k = 0; k + 1 < index.length; k += 2) {
      final start = index[k];
      final count = index[k + 1];
      for (var i = 0; i < count; i++) {
        if (pos + rowLength > bytes.length) break;
        final type = w[0] == 0 ? 1 : field(w[0]);
        final f2 = field(w[1]);
        final f3 = field(w[2]);
        final id = start + i;
        switch (type) {
          case 0:
            xref.putIfAbsent(id, () => _XrefEntry(0, 0, f3));
          case 1:
            xref.putIfAbsent(id, () => _XrefEntry(1, f2, f3));
          case 2:
            xref.putIfAbsent(id, () => _XrefEntry(2, f2, f3));
        }
      }
    }
    return dict;
  }

  // ---- xref neu aufbauen ------------------------------------------------

  /// Sucht im ganzen Dokument nach `N G obj` und baut daraus die xref neu auf.
  void _rebuild() {
    _rebuilt = true;
    trailer = <String, Object?>{};
    xref.clear();
    _cache.clear();
    _objStms.clear();
    final n = data.length;
    final markers = <int>[];
    final marker1 = '/ObjStm'.codeUnits;
    final marker2 = '/XRef'.codeUnits;
    for (var i = 1; i + 3 <= n; i++) {
      if (data[i] != 0x6F || data[i + 1] != 0x62 || data[i + 2] != 0x6A) {
        continue;
      }
      if (i + 3 < n && !_isWs(data[i + 3]) && !_isDelim(data[i + 3])) continue;
      var p = i - 1;
      if (!_isWs(data[p])) continue;
      while (p >= 0 && _isWs(data[p])) {
        p--;
      }
      final genEnd = p;
      while (p >= 0 && _isDigit(data[p])) {
        p--;
      }
      if (p == genEnd || p < 0 || !_isWs(data[p])) continue;
      final gen = int.tryParse(String.fromCharCodes(data, p + 1, genEnd + 1));
      while (p >= 0 && _isWs(data[p])) {
        p--;
      }
      final idEnd = p;
      while (p >= 0 && _isDigit(data[p])) {
        p--;
      }
      if (p == idEnd || idEnd - p > 10) continue;
      final id = int.tryParse(String.fromCharCodes(data, p + 1, idEnd + 1));
      if (id == null || gen == null) continue;
      xref[id] = _XrefEntry(1, p + 1, gen);
      final lookEnd = math.min(n, i + 300);
      if (_indexOf(data, marker1, i, lookEnd) >= 0 ||
          _indexOf(data, marker2, i, lookEnd) >= 0) {
        markers.add(id);
      }
    }

    final trailers = <Map<String, Object?>>[];
    var from = 0;
    while (true) {
      final t = _indexOf(data, _kTrailer, from);
      if (t < 0) break;
      from = t + _kTrailer.length;
      final dict = _Parser(data, start: from).next();
      if (dict is Map<String, Object?>) trailers.add(dict);
    }
    final objStmIds = <int>[];
    for (final id in markers) {
      final value = getObject(id);
      if (value is! _PdfStream) continue;
      final type = asName(value.dict['Type']);
      if (type == 'XRef') {
        trailers.add(value.dict);
      } else if (type == 'ObjStm') {
        objStmIds.add(id);
      }
    }
    for (final t in trailers) {
      for (final key in const <String>['Root', 'Info', 'Encrypt', 'ID']) {
        if (t[key] != null) trailer[key] = t[key];
      }
    }
    if (trailer['Encrypt'] != null) return;

    for (final stmId in objStmIds) {
      final members = _objStmMembers(stmId);
      var index = 0;
      for (final objNum in members.keys) {
        final existing = xref[objNum];
        if (existing == null || existing.type != 1) {
          xref[objNum] = _XrefEntry(2, stmId, index);
        }
        index++;
      }
    }
    _cache.clear();
    if (!_validateRoot()) {
      final catalog = _findByType(
        'Catalog',
      ).where((e) => asDict(e.$2['Pages']) != null).toList();
      if (catalog.isNotEmpty) trailer['Root'] = _Ref(catalog.last.$1, 0);
    }
  }

  /// Alle Objekte mit `/Type /<type>`, nach Objektnummer sortiert.
  List<(int, Map<String, Object?>)> _findByType(String type) {
    final result = <(int, Map<String, Object?>)>[];
    final ids = xref.keys.toList()..sort();
    final marker = '/$type'.codeUnits;
    for (final id in ids) {
      final entry = xref[id]!;
      if (entry.type == 1) {
        final end = math.min(data.length, entry.a + 400);
        if (_indexOf(data, marker, entry.a, end) < 0) continue;
      } else if (entry.type != 2) {
        continue;
      }
      final dict = asDict(_Ref(id, 0));
      if (dict != null && asName(dict['Type']) == type) result.add((id, dict));
    }
    return result;
  }

  // ---- Seiten --------------------------------------------------------

  List<_PageRef> pages(int maxPages) {
    final out = <_PageRef>[];
    final visited = <int>{};
    void walk(Object? node, Map<String, Object?>? inherited, int depth) {
      if (out.length >= maxPages || depth > 40) return;
      if (node is _Ref && !visited.add(node.id)) return;
      final dict = asDict(node);
      if (dict == null) return;
      final resources = asDict(dict['Resources']) ?? inherited;
      final kids = asList(dict['Kids']);
      if (kids != null && asName(dict['Type']) != 'Page') {
        for (final kid in kids) {
          walk(kid, resources, depth + 1);
        }
      } else {
        out.add(_PageRef(dict, resources));
      }
    }

    try {
      final root = asDict(trailer['Root']);
      walk(root?['Pages'], null, 0);
    } catch (_) {
      out.clear();
    }
    if (out.isEmpty) {
      if (!_rebuilt) {
        _rebuild();
        return pages(maxPages);
      }
      for (final (_, dict) in _findByType('Page')) {
        if (out.length >= maxPages) break;
        out.add(_PageRef(dict, _inheritedResources(dict)));
      }
    }
    return out;
  }

  Map<String, Object?>? _inheritedResources(Map<String, Object?> page) {
    var node = page;
    for (var i = 0; i < 20; i++) {
      final r = asDict(node['Resources']);
      if (r != null) return r;
      final parent = asDict(node['Parent']);
      if (parent == null) return null;
      node = parent;
    }
    return null;
  }

  /// Alle Content-Streams einer Seite, mit Zeilenumbruch verbunden.
  Uint8List pageContent(Map<String, Object?> page) {
    final contents = resolve(page['Contents']);
    final streams = <_PdfStream>[];
    if (contents is _PdfStream) {
      streams.add(contents);
    } else if (contents is List<Object?>) {
      for (final item in contents) {
        final s = asStream(item);
        if (s != null) streams.add(s);
      }
    }
    final out = BytesBuilder(copy: false);
    for (final s in streams) {
      final bytes = decodeStream(s);
      if (bytes == null) continue;
      out
        ..add(bytes)
        ..addByte(10);
    }
    return out.takeBytes();
  }

  // ---- Stream-Dekodierung -------------------------------------------------

  Uint8List? decodeStream(_PdfStream stream) {
    final cached = stream.decoded;
    if (cached != null) return cached;
    if (stream.failed) return null;
    try {
      final filterObj = resolve(stream.dict['Filter']);
      final filters = <String>[];
      if (filterObj is _Name) {
        filters.add(filterObj.value);
      } else if (filterObj is List<Object?>) {
        for (final f in filterObj) {
          final name = asName(f);
          if (name != null) filters.add(name);
        }
      }
      final parmsObj = resolve(stream.dict['DecodeParms'] ?? stream.dict['DP']);
      final parms = <Map<String, Object?>?>[];
      if (parmsObj is Map<String, Object?>) {
        parms.add(parmsObj);
      } else if (parmsObj is List<Object?>) {
        for (final p in parmsObj) {
          parms.add(asDict(p));
        }
      }
      Uint8List? data = stream.raw;
      for (var i = 0; i < filters.length && data != null; i++) {
        final parm = i < parms.length ? parms[i] : null;
        data = _applyFilter(filters[i], data, parm);
      }
      if (data == null) {
        stream.failed = true;
        return null;
      }
      stream.decoded = data;
      return data;
    } catch (_) {
      stream.failed = true;
      return null;
    }
  }

  Uint8List? _applyFilter(
    String name,
    Uint8List input,
    Map<String, Object?>? parm,
  ) {
    switch (name) {
      case 'FlateDecode':
      case 'Fl':
        return _predict(_inflate(input), parm);
      case 'LZWDecode':
      case 'LZW':
        final early = asInt(parm?['EarlyChange']) ?? 1;
        return _predict(_lzwDecode(input, early != 0), parm);
      case 'ASCIIHexDecode':
      case 'AHx':
        return _asciiHexDecode(input);
      case 'ASCII85Decode':
      case 'A85':
        return _ascii85Decode(input);
      case 'RunLengthDecode':
      case 'RL':
        return _runLengthDecode(input);
      case 'Crypt':
        return input;
    }
    // DCT/JPX/CCITT/JBIG2 (Bilder) werden nicht benötigt.
    return null;
  }

  Uint8List _predict(Uint8List data, Map<String, Object?>? parm) {
    final predictor = asInt(parm?['Predictor']) ?? 1;
    if (predictor <= 1) return data;
    final colors = math.max(1, asInt(parm?['Colors']) ?? 1);
    final bpc = asInt(parm?['BitsPerComponent']) ?? 8;
    final columns = math.max(1, asInt(parm?['Columns']) ?? 1);
    final rowBytes = (colors * bpc * columns + 7) ~/ 8;
    final bpp = math.max(1, (colors * bpc + 7) ~/ 8);
    if (predictor == 2) {
      if (bpc != 8) return data;
      final out = Uint8List.fromList(data);
      for (var row = 0; row + rowBytes <= out.length; row += rowBytes) {
        for (var i = colors; i < rowBytes; i++) {
          out[row + i] = (out[row + i] + out[row + i - colors]) & 0xFF;
        }
      }
      return out;
    }
    final rows = data.length ~/ (rowBytes + 1);
    final out = Uint8List(rows * rowBytes);
    for (var r = 0; r < rows; r++) {
      final filter = data[r * (rowBytes + 1)];
      final src = r * (rowBytes + 1) + 1;
      final dst = r * rowBytes;
      final prev = dst - rowBytes;
      for (var i = 0; i < rowBytes; i++) {
        final x = data[src + i];
        final a = i >= bpp ? out[dst + i - bpp] : 0;
        final b = r > 0 ? out[prev + i] : 0;
        final c = (r > 0 && i >= bpp) ? out[prev + i - bpp] : 0;
        int v;
        switch (filter) {
          case 1:
            v = x + a;
          case 2:
            v = x + b;
          case 3:
            v = x + ((a + b) >> 1);
          case 4:
            final p = a + b - c;
            final pa = (p - a).abs();
            final pb = (p - b).abs();
            final pc = (p - c).abs();
            v = x + ((pa <= pb && pa <= pc) ? a : (pb <= pc ? b : c));
          default:
            v = x;
        }
        out[dst + i] = v & 0xFF;
      }
    }
    return out;
  }
}

/// Flate-Dekodierung; bei beschädigten oder abgeschnittenen Daten bleibt der
/// bis dahin lesbare Teil erhalten.
Uint8List _inflate(Uint8List input) {
  try {
    final out = ZLibDecoder().convert(input);
    return out is Uint8List ? out : Uint8List.fromList(out);
  } catch (_) {
    // weiter mit Teil-Dekodierung
  }
  final sink = _CollectSink();
  try {
    final conv = ZLibDecoder().startChunkedConversion(sink);
    const chunk = 1024;
    for (var i = 0; i < input.length; i += chunk) {
      conv.add(
        Uint8List.sublistView(input, i, math.min(i + chunk, input.length)),
      );
    }
    conv.close();
  } catch (_) {
    // Rest ignorieren
  }
  return sink.bytes.takeBytes();
}

class _CollectSink implements Sink<List<int>> {
  final BytesBuilder bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> data) => bytes.add(data);

  @override
  void close() {}
}

Uint8List _asciiHexDecode(Uint8List input) {
  final out = BytesBuilder();
  var high = -1;
  for (final c in input) {
    if (c == 0x3E) break;
    final v = _hexValue(c);
    if (v < 0) continue;
    if (high < 0) {
      high = v;
    } else {
      out.addByte(high * 16 + v);
      high = -1;
    }
  }
  if (high >= 0) out.addByte(high * 16);
  return out.takeBytes();
}

Uint8List _ascii85Decode(Uint8List input) {
  final out = BytesBuilder();
  var i = 0;
  if (input.length >= 2 && input[0] == 0x3C && input[1] == 0x7E) i = 2;
  final group = List<int>.filled(5, 0);
  var count = 0;
  for (; i < input.length; i++) {
    final c = input[i];
    if (c == 0x7E) break;
    if (_isWs(c)) continue;
    if (c == 0x7A && count == 0) {
      out.add(const <int>[0, 0, 0, 0]);
      continue;
    }
    if (c < 0x21 || c > 0x75) continue;
    group[count++] = c - 0x21;
    if (count == 5) {
      var v = 0;
      for (final g in group) {
        v = v * 85 + g;
      }
      out
        ..addByte((v >> 24) & 0xFF)
        ..addByte((v >> 16) & 0xFF)
        ..addByte((v >> 8) & 0xFF)
        ..addByte(v & 0xFF);
      count = 0;
    }
  }
  if (count > 1) {
    for (var k = count; k < 5; k++) {
      group[k] = 84;
    }
    var v = 0;
    for (final g in group) {
      v = v * 85 + g;
    }
    final bytes = <int>[
      (v >> 24) & 0xFF,
      (v >> 16) & 0xFF,
      (v >> 8) & 0xFF,
      v & 0xFF,
    ];
    out.add(bytes.sublist(0, count - 1));
  }
  return out.takeBytes();
}

Uint8List _runLengthDecode(Uint8List input) {
  final out = BytesBuilder();
  var i = 0;
  while (i < input.length) {
    final len = input[i++];
    if (len == 128) break;
    if (len < 128) {
      final end = math.min(input.length, i + len + 1);
      out.add(Uint8List.sublistView(input, i, end));
      i = end;
    } else {
      if (i >= input.length) break;
      final b = input[i++];
      for (var k = 0; k < 257 - len; k++) {
        out.addByte(b);
      }
    }
  }
  return out.takeBytes();
}

Uint8List _lzwDecode(Uint8List input, bool earlyChange) {
  final out = BytesBuilder();
  final table = List<List<int>?>.filled(4096, null);
  for (var i = 0; i < 256; i++) {
    table[i] = <int>[i];
  }
  var nextCode = 258;
  var bits = 9;
  var bitBuffer = 0;
  var bitCount = 0;
  List<int>? previous;
  final early = earlyChange ? 1 : 0;
  for (final byte in input) {
    bitBuffer = (bitBuffer << 8) | byte;
    bitCount += 8;
    while (bitCount >= bits) {
      final code = (bitBuffer >> (bitCount - bits)) & ((1 << bits) - 1);
      bitCount -= bits;
      bitBuffer &= (1 << bitCount) - 1;
      if (code == 256) {
        nextCode = 258;
        bits = 9;
        previous = null;
        continue;
      }
      if (code == 257) return out.takeBytes();
      List<int> entry;
      final known = table[code];
      if (known != null && code < nextCode) {
        entry = known;
      } else if (previous != null) {
        entry = <int>[...previous, previous.first];
      } else {
        return out.takeBytes();
      }
      out.add(entry);
      if (previous != null && nextCode < 4096) {
        table[nextCode++] = <int>[...previous, entry.first];
      }
      previous = entry;
      if (nextCode + early >= 2048) {
        bits = 12;
      } else if (nextCode + early >= 1024) {
        bits = 11;
      } else if (nextCode + early >= 512) {
        bits = 10;
      } else {
        bits = 9;
      }
    }
  }
  return out.takeBytes();
}

// ======================================================================
// Schriften
// ======================================================================

class _CMapData {
  final Map<int, String> map = <int, String>{};
  final List<(int, int, List<int>)> ranges = <(int, int, List<int>)>[];
  int? codeBytes;
}

String _utf16(Uint8List bytes) {
  final units = <int>[];
  if (bytes.length == 1) return String.fromCharCode(bytes[0]);
  for (var i = 0; i + 1 < bytes.length; i += 2) {
    units.add((bytes[i] << 8) | bytes[i + 1]);
  }
  return String.fromCharCodes(units);
}

int _codeOf(Uint8List bytes) {
  var v = 0;
  for (final b in bytes) {
    v = (v << 8) | b;
  }
  return v;
}

_CMapData _parseCMap(Uint8List data) {
  final cmap = _CMapData();
  final p = _Parser(data, refs: false);
  var guard = 0;
  while (guard++ < 2000000) {
    final t = p.next();
    if (identical(t, _eof)) break;
    if (t is! _Op) continue;
    switch (t.name) {
      case 'begincodespacerange':
        while (true) {
          final lo = p.next();
          if (lo is! _PdfString) break;
          final hi = p.next();
          if (hi is! _PdfString) break;
          cmap.codeBytes = math.max(cmap.codeBytes ?? 0, lo.bytes.length);
        }
      case 'beginbfchar':
        while (true) {
          final src = p.next();
          if (src is! _PdfString) break;
          final dst = p.next();
          if (dst is _PdfString) {
            cmap.map[_codeOf(src.bytes)] = _utf16(dst.bytes);
          } else if (dst is _Name) {
            // Glyphname als Ziel (selten)
            final g = _glyphToUnicode(dst.value);
            if (g != null) cmap.map[_codeOf(src.bytes)] = g;
          } else {
            break;
          }
        }
      case 'beginbfrange':
        while (true) {
          final lo = p.next();
          if (lo is! _PdfString) break;
          final hi = p.next();
          if (hi is! _PdfString) break;
          final dst = p.next();
          final from = _codeOf(lo.bytes);
          final to = _codeOf(hi.bytes);
          if (dst is List<Object?>) {
            for (var i = 0; i < dst.length && from + i <= to; i++) {
              final d = dst[i];
              if (d is _PdfString) cmap.map[from + i] = _utf16(d.bytes);
            }
          } else if (dst is _PdfString) {
            final units = _utf16(dst.bytes).codeUnits;
            if (units.isEmpty || to < from) continue;
            if (to - from <= 512) {
              for (var c = from; c <= to; c++) {
                final u = List<int>.of(units);
                u[u.length - 1] = (u.last + (c - from)) & 0xFFFF;
                cmap.map[c] = String.fromCharCodes(u);
              }
            } else {
              cmap.ranges.add((from, to, units));
            }
          } else {
            break;
          }
        }
    }
  }
  return cmap;
}

class _WidthRange {
  const _WidthRange(this.first, this.last, this.width);
  final int first;
  final int last;
  final double width;
}

class _Font {
  _Font({
    required this.twoByte,
    this.toUnicode,
    this.encoding,
    this.directUnicode = false,
    this.skipUnmapped = false,
    this.widths,
    this.firstChar = 0,
    this.missingWidth = 0,
    this.widthScale = 1,
    this.cidWidths,
    this.cidRanges,
    this.defaultWidth = 1000,
    this.stdTable,
    this.fixedPitch = false,
  });

  final bool twoByte;
  final _CMapData? toUnicode;
  final List<String?>? encoding;
  final bool directUnicode;
  final bool skipUnmapped;
  final List<double>? widths;
  final int firstChar;
  final double missingWidth;
  final double widthScale;
  final Map<int, double>? cidWidths;
  final List<_WidthRange>? cidRanges;
  final double defaultWidth;
  final List<int>? stdTable;
  final bool fixedPitch;

  /// Zeichenbreite in 1/1000 der Schriftgrösse.
  double width(int code) {
    if (twoByte) {
      final w = cidWidths?[code];
      if (w != null) return w;
      final ranges = cidRanges;
      if (ranges != null) {
        for (final r in ranges) {
          if (code >= r.first && code <= r.last) return r.width;
        }
      }
      return defaultWidth;
    }
    final ws = widths;
    if (ws != null) {
      final i = code - firstChar;
      if (i >= 0 && i < ws.length) return ws[i] * widthScale;
      return missingWidth;
    }
    if (fixedPitch) return 600;
    final table = stdTable;
    if (table != null && code >= 32 && code <= 126) {
      return table[code - 32].toDouble();
    }
    return defaultWidth;
  }

  /// Unicode-Text zu einem Zeichencode oder `null`, wenn unbekannt.
  String? decode(int code) {
    final cmap = toUnicode;
    if (cmap != null) {
      final direct = cmap.map[code];
      if (direct != null) return direct;
      for (final (from, to, units) in cmap.ranges) {
        if (code >= from && code <= to) {
          final u = List<int>.of(units);
          u[u.length - 1] = (u.last + (code - from)) & 0xFFFF;
          return String.fromCharCodes(u);
        }
      }
    }
    if (twoByte) {
      return directUnicode && code >= 0x20 ? String.fromCharCode(code) : null;
    }
    if (skipUnmapped) return null;
    final e = encoding;
    if (e != null && code < e.length) return e[code];
    return null;
  }
}

class _FontCache {
  _FontCache(this.doc);

  final _PdfDocument doc;
  final Map<int, _Font?> _byId = <int, _Font?>{};
  final Map<Object, _Font?> _byDict = Map<Object, _Font?>.identity();

  _Font? lookup(Map<String, Object?>? resources, String name) {
    final fonts = doc.asDict(resources?['Font']);
    final entry = fonts?[name];
    if (entry == null) return null;
    try {
      if (entry is _Ref) {
        if (_byId.containsKey(entry.id)) return _byId[entry.id];
        final font = _build(doc.asDict(entry));
        _byId[entry.id] = font;
        return font;
      }
      final dict = doc.asDict(entry);
      if (dict == null) return null;
      if (_byDict.containsKey(dict)) return _byDict[dict];
      final font = _build(dict);
      _byDict[dict] = font;
      return font;
    } catch (_) {
      return null;
    }
  }

  _CMapData? _loadToUnicode(Map<String, Object?> dict) {
    final stream = doc.asStream(dict['ToUnicode']);
    if (stream == null) return null;
    final bytes = doc.decodeStream(stream);
    if (bytes == null) return null;
    return _parseCMap(bytes);
  }

  _Font? _build(Map<String, Object?>? dict) {
    if (dict == null) return null;
    final subtype = doc.asName(dict['Subtype']);
    final toUnicode = _loadToUnicode(dict);
    if (subtype == 'Type0') return _buildType0(dict, toUnicode);
    return _buildSimple(dict, subtype, toUnicode);
  }

  _Font _buildType0(Map<String, Object?> dict, _CMapData? toUnicode) {
    var twoByte = true;
    var direct = false;
    final encoding = doc.resolve(dict['Encoding']);
    if (encoding is _Name) {
      final n = encoding.value;
      if (n.contains('UCS2') || n.contains('UTF16')) direct = true;
    } else if (encoding is _PdfStream) {
      final bytes = doc.decodeStream(encoding);
      if (bytes != null) {
        final cmap = _parseCMap(bytes);
        if (cmap.codeBytes == 1) twoByte = false;
      }
    }
    final descendants = doc.asList(dict['DescendantFonts']);
    final desc = descendants == null || descendants.isEmpty
        ? null
        : doc.asDict(descendants.first);
    final widths = <int, double>{};
    final ranges = <_WidthRange>[];
    var dw = 1000.0;
    if (desc != null) {
      dw = doc.asNum(desc['DW'])?.toDouble() ?? 1000;
      final w = doc.asList(desc['W']);
      if (w != null) {
        var i = 0;
        while (i < w.length) {
          final first = doc.asInt(w[i]);
          if (first == null || i + 1 >= w.length) break;
          final second = doc.resolve(w[i + 1]);
          if (second is List<Object?>) {
            for (var k = 0; k < second.length; k++) {
              final v = doc.asNum(second[k]);
              if (v != null) widths[first + k] = v.toDouble();
            }
            i += 2;
          } else if (i + 2 < w.length) {
            final last = doc.asInt(second);
            final v = doc.asNum(w[i + 2]);
            if (last != null && v != null) {
              ranges.add(_WidthRange(first, last, v.toDouble()));
            }
            i += 3;
          } else {
            break;
          }
        }
      }
    }
    return _Font(
      twoByte: twoByte,
      toUnicode: toUnicode,
      directUnicode: direct,
      cidWidths: widths,
      cidRanges: ranges,
      defaultWidth: dw,
    );
  }

  _Font _buildSimple(
    Map<String, Object?> dict,
    String? subtype,
    _CMapData? toUnicode,
  ) {
    final baseFont = (doc.asName(dict['BaseFont']) ?? '').toLowerCase();
    final isSymbol =
        baseFont.contains('zapfdingbats') ||
        RegExp(r'(^|[+,-])symbol').hasMatch(baseFont);

    var base = _winAnsi;
    final encObj = doc.resolve(dict['Encoding']);
    Object? differences;
    if (encObj is _Name) {
      base = _baseEncoding(encObj.value) ?? _winAnsi;
    } else if (encObj is Map<String, Object?>) {
      final be = doc.asName(encObj['BaseEncoding']);
      if (be != null) base = _baseEncoding(be) ?? _winAnsi;
      differences = encObj['Differences'];
    }
    var encoding = base;
    final diff = doc.asList(differences);
    if (diff != null) {
      encoding = List<String?>.of(base);
      var code = 0;
      for (final item in diff) {
        final v = doc.resolve(item);
        if (v is num) {
          code = v.toInt();
        } else if (v is _Name) {
          if (code >= 0 && code < 256) {
            encoding[code] = _glyphToUnicode(v.value);
          }
          code++;
        }
      }
    }

    // Breiten
    List<double>? widths;
    var first = 0;
    var missing = 0.0;
    var scale = 1.0;
    final ws = doc.asList(dict['Widths']);
    if (ws != null) {
      first = doc.asInt(dict['FirstChar']) ?? 0;
      widths = <double>[for (final w in ws) doc.asNum(w)?.toDouble() ?? 0];
      final descriptor = doc.asDict(dict['FontDescriptor']);
      missing = doc.asNum(descriptor?['MissingWidth'])?.toDouble() ?? 0;
      if (subtype == 'Type3') {
        final matrix = doc.asList(dict['FontMatrix']);
        final a = matrix == null || matrix.isEmpty
            ? null
            : doc.asNum(matrix.first);
        scale = a == null ? 1 : a.toDouble() * 1000;
      }
    }
    final fixed =
        baseFont.contains('courier') ||
        baseFont.contains('mono') ||
        baseFont.contains('consolas');
    final serif =
        baseFont.contains('times') ||
        baseFont.contains('serif') ||
        baseFont.contains('georgia') ||
        baseFont.contains('garamond');
    return _Font(
      twoByte: false,
      toUnicode: toUnicode,
      encoding: encoding,
      skipUnmapped: isSymbol,
      widths: widths,
      firstChar: first,
      missingWidth: missing,
      widthScale: scale,
      defaultWidth: serif ? 500 : 556,
      stdTable: serif ? _timesWidths : _helveticaWidths,
      fixedPitch: fixed,
    );
  }

  static List<String?>? _baseEncoding(String name) {
    switch (name) {
      case 'WinAnsiEncoding':
        return _winAnsi;
      case 'MacRomanEncoding':
        return _macRoman;
      case 'StandardEncoding':
        return _standard;
    }
    return null;
  }
}

// ======================================================================
// Kodierungen und Glyphennamen
// ======================================================================

String? _glyphToUnicode(String name) {
  var n = name;
  final dot = n.indexOf('.');
  if (dot == 0) return null;
  if (dot > 0) n = n.substring(0, dot);
  final direct = _glyphNames[n];
  if (direct != null) return direct;
  if (n.length == 1) return n;
  if (n.contains('_')) {
    final out = StringBuffer();
    for (final part in n.split('_')) {
      final u = _glyphToUnicode(part);
      if (u == null) return null;
      out.write(u);
    }
    return out.toString();
  }
  final uni = RegExp(r'^uni((?:[0-9A-Fa-f]{4})+)$').firstMatch(n);
  if (uni != null) {
    final hex = uni.group(1)!;
    final units = <int>[
      for (var i = 0; i < hex.length; i += 4)
        int.parse(hex.substring(i, i + 4), radix: 16),
    ];
    return String.fromCharCodes(units);
  }
  final u = RegExp(r'^u([0-9A-Fa-f]{4,6})$').firstMatch(n);
  if (u != null) {
    final cp = int.parse(u.group(1)!, radix: 16);
    if (cp <= 0x10FFFF && !(cp >= 0xD800 && cp <= 0xDFFF)) {
      return String.fromCharCode(cp);
    }
  }
  return null;
}

final List<String?> _winAnsi = _buildWinAnsi();
final List<String?> _macRoman = _buildMacRoman();
final List<String?> _standard = _buildStandard();

List<String?> _asciiBase() {
  final table = List<String?>.filled(256, null);
  for (var c = 32; c < 127; c++) {
    table[c] = String.fromCharCode(c);
  }
  return table;
}

List<String?> _buildWinAnsi() {
  final t = _asciiBase();
  const high = <int>[
    0x20AC,
    0x2022,
    0x201A,
    0x0192,
    0x201E,
    0x2026,
    0x2020,
    0x2021,
    0x02C6,
    0x2030,
    0x0160,
    0x2039,
    0x0152,
    0x2022,
    0x017D,
    0x2022, //
    0x2022,
    0x2018,
    0x2019,
    0x201C,
    0x201D,
    0x2022,
    0x2013,
    0x2014,
    0x02DC,
    0x2122,
    0x0161,
    0x203A,
    0x0153,
    0x2022,
    0x017E,
    0x0178,
  ];
  for (var i = 0; i < high.length; i++) {
    t[0x80 + i] = String.fromCharCode(high[i]);
  }
  t[0x7F] = '\u2022';
  t[0xA0] = ' ';
  for (var c = 0xA1; c <= 0xFF; c++) {
    t[c] = String.fromCharCode(c);
  }
  t[0xAD] = '-';
  return t;
}

List<String?> _buildMacRoman() {
  final t = _asciiBase();
  const high =
      'ÄÅÇÉÑÖÜáàâäãåçéè'
      'êëíìîïñóòôöõúùûü'
      '†°¢£§•¶ß®©™´¨≠ÆØ'
      '∞±≤≥¥µ∂∑∏π∫ªºΩæø'
      '¿¡¬√ƒ≈∆«»… ÀÃÕŒœ'
      '–—“”‘’÷◊ÿŸ⁄€‹›\uFB01\uFB02'
      '‡·‚„‰ÂÊÁËÈÍÎÏÌÓÔ'
      '\uF8FFÒÚÛÙıˆ˜¯˘˙˚¸˝˛ˇ';
  final units = high.runes.toList();
  for (var i = 0; i < units.length && 0x80 + i < 256; i++) {
    final ch = String.fromCharCode(units[i]);
    t[0x80 + i] = ch == '\u00A0' ? ' ' : (units[i] == 0xF8FF ? null : ch);
  }
  return t;
}

List<String?> _buildStandard() {
  final t = _asciiBase();
  t[0x27] = '’';
  t[0x60] = '‘';
  const map = <int, int>{
    0xA1: 0xA1,
    0xA2: 0xA2,
    0xA3: 0xA3,
    0xA4: 0x2044,
    0xA5: 0xA5,
    0xA6: 0x192,
    0xA7: 0xA7,
    0xA8: 0xA4,
    0xA9: 0x27,
    0xAA: 0x201C,
    0xAB: 0xAB,
    0xAC: 0x2039,
    0xAD: 0x203A,
    0xAE: 0xFB01,
    0xAF: 0xFB02,
    0xB1: 0x2013,
    0xB2: 0x2020,
    0xB3: 0x2021,
    0xB4: 0xB7,
    0xB6: 0xB6,
    0xB7: 0x2022,
    0xB8: 0x201A,
    0xB9: 0x201E,
    0xBA: 0x201D,
    0xBB: 0xBB,
    0xBC: 0x2026,
    0xBD: 0x2030,
    0xBF: 0xBF,
    0xC1: 0x60,
    0xC2: 0xB4,
    0xC3: 0x2C6,
    0xC4: 0x2DC,
    0xC5: 0xAF,
    0xC6: 0x2D8,
    0xC7: 0x2D9,
    0xC8: 0xA8,
    0xCA: 0x2DA,
    0xCB: 0xB8,
    0xCD: 0x2DD,
    0xCE: 0x2DB,
    0xCF: 0x2C7,
    0xD0: 0x2014,
    0xE1: 0xC6,
    0xE3: 0xAA,
    0xE8: 0x141,
    0xE9: 0xD8,
    0xEA: 0x152,
    0xEB: 0xBA,
    0xF1: 0xE6,
    0xF5: 0x131,
    0xF8: 0x142,
    0xF9: 0xF8,
    0xFA: 0x153,
    0xFB: 0xDF,
  };
  map.forEach((code, cp) => t[code] = String.fromCharCode(cp));
  return t;
}

const List<int> _helveticaWidths = <int>[
  278,
  278,
  355,
  556,
  556,
  889,
  667,
  191,
  333,
  333,
  389,
  584,
  278,
  333,
  278,
  278, //
  556,
  556,
  556,
  556,
  556,
  556,
  556,
  556,
  556,
  556,
  278,
  278,
  584,
  584,
  584,
  556,
  1015,
  667,
  667,
  722,
  722,
  667,
  611,
  778,
  722,
  278,
  500,
  667,
  556,
  833,
  722,
  778,
  667,
  778,
  722,
  667,
  611,
  722,
  667,
  944,
  667,
  667,
  611,
  278,
  278,
  278,
  469,
  556,
  333,
  556,
  556,
  500,
  556,
  556,
  278,
  556,
  556,
  222,
  222,
  500,
  222,
  833,
  556,
  556,
  556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500, 334, 260, 334, 584,
];

const List<int> _timesWidths = <int>[
  250,
  333,
  408,
  500,
  500,
  833,
  778,
  180,
  333,
  333,
  500,
  564,
  250,
  333,
  250,
  278, //
  500,
  500,
  500,
  500,
  500,
  500,
  500,
  500,
  500,
  500,
  278,
  278,
  564,
  564,
  564,
  444,
  921,
  722,
  667,
  667,
  722,
  611,
  556,
  722,
  722,
  333,
  389,
  722,
  611,
  889,
  722,
  722,
  556,
  722,
  667,
  556,
  611,
  722,
  722,
  944,
  722,
  722,
  611,
  333,
  278,
  333,
  469,
  500,
  333,
  444,
  500,
  444,
  500,
  444,
  333,
  500,
  500,
  278,
  278,
  500,
  278,
  778,
  500,
  500,
  500, 500, 333, 389, 278, 500, 500, 722, 500, 500, 444, 480, 200, 480, 541,
];

final Map<String, String> _glyphNames = _buildGlyphNames();

Map<String, String> _buildGlyphNames() {
  final map = <String, String>{
    'space': ' ',
    'nbspace': ' ',
    'nonbreakingspace': ' ',
    'sfthyphen': '',
    'softhyphen': '',
    'exclam': '!',
    'quotedbl': '"',
    'numbersign': '#',
    'dollar': r'$',
    'percent': '%',
    'ampersand': '&',
    'quotesingle': "'",
    'parenleft': '(',
    'parenright': ')',
    'asterisk': '*',
    'plus': '+',
    'comma': ',',
    'hyphen': '-',
    'minus': '−',
    'period': '.',
    'slash': '/',
    'colon': ':',
    'semicolon': ';',
    'less': '<',
    'equal': '=',
    'greater': '>',
    'question': '?',
    'at': '@',
    'bracketleft': '[',
    'backslash': r'\',
    'bracketright': ']',
    'asciicircum': '^',
    'underscore': '_',
    'grave': '`',
    'braceleft': '{',
    'bar': '|',
    'braceright': '}',
    'asciitilde': '~',
    'zero': '0',
    'one': '1',
    'two': '2',
    'three': '3',
    'four': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8',
    'nine': '9',
    'exclamdown': '¡',
    'cent': '¢',
    'sterling': '£',
    'currency': '¤',
    'yen': '¥',
    'brokenbar': '¦',
    'section': '§',
    'dieresis': '¨',
    'copyright': '©',
    'ordfeminine': 'ª',
    'guillemotleft': '«',
    'logicalnot': '¬',
    'registered': '®',
    'macron': '¯',
    'degree': '°',
    'plusminus': '±',
    'twosuperior': '²',
    'threesuperior': '³',
    'acute': '´',
    'mu': 'µ',
    'paragraph': '¶',
    'periodcentered': '·',
    'cedilla': '¸',
    'onesuperior': '¹',
    'ordmasculine': 'º',
    'guillemotright': '»',
    'onequarter': '¼',
    'onehalf': '½',
    'threequarters': '¾',
    'questiondown': '¿',
    'Agrave': 'À',
    'Aacute': 'Á',
    'Acircumflex': 'Â',
    'Atilde': 'Ã',
    'Adieresis': 'Ä',
    'Aring': 'Å',
    'AE': 'Æ',
    'Ccedilla': 'Ç',
    'Egrave': 'È',
    'Eacute': 'É',
    'Ecircumflex': 'Ê',
    'Edieresis': 'Ë',
    'Igrave': 'Ì',
    'Iacute': 'Í',
    'Icircumflex': 'Î',
    'Idieresis': 'Ï',
    'Eth': 'Ð',
    'Ntilde': 'Ñ',
    'Ograve': 'Ò',
    'Oacute': 'Ó',
    'Ocircumflex': 'Ô',
    'Otilde': 'Õ',
    'Odieresis': 'Ö',
    'multiply': '×',
    'Oslash': 'Ø',
    'Ugrave': 'Ù',
    'Uacute': 'Ú',
    'Ucircumflex': 'Û',
    'Udieresis': 'Ü',
    'Yacute': 'Ý',
    'Thorn': 'Þ',
    'germandbls': 'ß',
    'agrave': 'à',
    'aacute': 'á',
    'acircumflex': 'â',
    'atilde': 'ã',
    'adieresis': 'ä',
    'aring': 'å',
    'ae': 'æ',
    'ccedilla': 'ç',
    'egrave': 'è',
    'eacute': 'é',
    'ecircumflex': 'ê',
    'edieresis': 'ë',
    'igrave': 'ì',
    'iacute': 'í',
    'icircumflex': 'î',
    'idieresis': 'ï',
    'eth': 'ð',
    'ntilde': 'ñ',
    'ograve': 'ò',
    'oacute': 'ó',
    'ocircumflex': 'ô',
    'otilde': 'õ',
    'odieresis': 'ö',
    'divide': '÷',
    'oslash': 'ø',
    'ugrave': 'ù',
    'uacute': 'ú',
    'ucircumflex': 'û',
    'udieresis': 'ü',
    'yacute': 'ý',
    'thorn': 'þ',
    'ydieresis': 'ÿ',
    'Euro': '€',
    'euro': '€',
    'bullet': '•',
    'endash': '–',
    'emdash': '—',
    'quoteleft': '‘',
    'quoteright': '’',
    'quotedblleft': '“',
    'quotedblright': '”',
    'quotesinglbase': '‚',
    'quotedblbase': '„',
    'dagger': '†',
    'daggerdbl': '‡',
    'ellipsis': '…',
    'perthousand': '‰',
    'guilsinglleft': '‹',
    'guilsinglright': '›',
    'fi': 'fi',
    'fl': 'fl',
    'ff': 'ff',
    'ffi': 'ffi',
    'ffl': 'ffl',
    'trademark': '™',
    'OE': 'Œ',
    'oe': 'œ',
    'Scaron': 'Š',
    'scaron': 'š',
    'Zcaron': 'Ž',
    'zcaron': 'ž',
    'Ydieresis': 'Ÿ',
    'florin': 'ƒ',
    'circumflex': 'ˆ',
    'tilde': '˜',
    'fraction': '⁄',
    'Lslash': 'Ł',
    'lslash': 'ł',
    'dotlessi': 'ı',
    'ring': '˚',
    'caron': 'ˇ',
    'breve': '˘',
    'dotaccent': '˙',
    'hungarumlaut': '˝',
    'ogonek': '˛',
    'onethird': '⅓',
    'twothirds': '⅔',
    'oneeighth': '⅛',
    'threeeighths': '⅜',
    'fiveeighths': '⅝',
    'seveneighths': '⅞',
    'approxequal': '≈',
    'lessequal': '≤',
    'greaterequal': '≥',
    'notequal': '≠',
    'infinity': '∞',
    'arrowright': '→',
    'arrowleft': '←',
    'checkmark': '✓',
    'Ccaron': 'Č',
    'ccaron': 'č',
    'Rcaron': 'Ř',
    'rcaron': 'ř',
    'Ecaron': 'Ě',
    'ecaron': 'ě',
    'Dcaron': 'Ď',
    'dcaron': 'ď',
    'Ncaron': 'Ň',
    'ncaron': 'ň',
    'Tcaron': 'Ť',
    'tcaron': 'ť',
    'Uring': 'Ů',
    'uring': 'ů',
    'Aogonek': 'Ą',
    'aogonek': 'ą',
    'Eogonek': 'Ę',
    'eogonek': 'ę',
    'Cacute': 'Ć',
    'cacute': 'ć',
    'Nacute': 'Ń',
    'nacute': 'ń',
    'Sacute': 'Ś',
    'sacute': 'ś',
    'Zacute': 'Ź',
    'zacute': 'ź',
    'Zdotaccent': 'Ż',
    'zdotaccent': 'ż',
    'Gbreve': 'Ğ',
    'gbreve': 'ğ',
    'Idotaccent': 'İ',
    'Scedilla': 'Ş',
    'scedilla': 'ş',
    'Odblacute': 'Ő',
    'odblacute': 'ő',
    'Udblacute': 'Ű',
    'udblacute': 'ű',
    'Ocircumflexhook': 'Ổ',
    'Euro1': '€',
    'circlecopyrt': '©',
  };
  for (var c = 0x41; c <= 0x5A; c++) {
    map[String.fromCharCode(c)] = String.fromCharCode(c);
  }
  for (var c = 0x61; c <= 0x7A; c++) {
    map[String.fromCharCode(c)] = String.fromCharCode(c);
  }
  return map;
}

// ======================================================================
// Seiteninhalt: Textoperatoren
// ======================================================================

class _Run {
  const _Run(this.x0, this.x1, this.y, this.size, this.text);
  final double x0;
  final double x1;
  final double y;
  final double size;
  final String text;
}

/// Textabschnitt in Seitenkoordinaten; [dir] ist die Schreibrichtung in
/// Viertelumdrehungen (0 = waagerecht, 1 = aufwärts, 2 = kopfüber, 3 = abwärts).
class _RawRun {
  const _RawRun(
    this.x0,
    this.y0,
    this.x1,
    this.y1,
    this.size,
    this.text,
    this.dir,
  );
  final double x0;
  final double y0;
  final double x1;
  final double y1;
  final double size;
  final String text;
  final int dir;

  /// Dreht so, dass die Schreibrichtung nach rechts zeigt.
  _Run toReading() {
    final double a;
    final double b;
    final double y;
    switch (dir) {
      case 1:
        a = y0;
        b = y1;
        y = -x0;
      case 2:
        a = -x0;
        b = -x1;
        y = -y0;
      case 3:
        a = -y0;
        b = -y1;
        y = x0;
      default:
        a = x0;
        b = x1;
        y = y0;
    }
    return _Run(math.min(a, b), math.max(a, b), y, size, text);
  }
}

const List<double> _identity = <double>[1, 0, 0, 1, 0, 0];

List<double> _mul(List<double> a, List<double> b) => <double>[
  a[0] * b[0] + a[1] * b[2],
  a[0] * b[1] + a[1] * b[3],
  a[2] * b[0] + a[3] * b[2],
  a[2] * b[1] + a[3] * b[3],
  a[4] * b[0] + a[5] * b[2] + b[4],
  a[4] * b[1] + a[5] * b[3] + b[5],
];

class _TextState {
  _TextState(this.ctm);

  List<double> ctm;
  List<double> tm = _identity;
  List<double> tlm = _identity;
  _Font? font;
  double size = 0;
  double tc = 0;
  double tw = 0;
  double th = 1;
  double tl = 0;
  double rise = 0;

  _TextState clone() {
    final c = _TextState(ctm)
      ..tm = tm
      ..tlm = tlm
      ..font = font
      ..size = size
      ..tc = tc
      ..tw = tw
      ..th = th
      ..tl = tl
      ..rise = rise;
    return c;
  }
}

class _PageReader {
  _PageReader(this.doc, this.fonts);

  final _PdfDocument doc;
  final _FontCache fonts;
  final List<_RawRun> _runs = <_RawRun>[];
  int _budget = 3000000;

  List<String> read(_PageRef page) {
    final content = doc.pageContent(page.dict);
    _interpret(content, page.resources, _identity, 0);
    // Schreibrichtungen getrennt layouten; die häufigste zuerst (gedrehte Seiten).
    final groups = <int, List<_Run>>{};
    final weight = <int, int>{};
    for (final r in _runs) {
      (groups[r.dir] ??= <_Run>[]).add(r.toReading());
      weight[r.dir] = (weight[r.dir] ?? 0) + r.text.length;
    }
    final order = groups.keys.toList()
      ..sort((a, b) => weight[b]!.compareTo(weight[a]!));
    final lines = <String>[];
    for (final dir in order) {
      final part = _layout(groups[dir]!);
      if (part.isEmpty) continue;
      if (lines.isNotEmpty) lines.add('');
      lines.addAll(part);
    }
    return lines;
  }

  void _interpret(
    Uint8List content,
    Map<String, Object?>? resources,
    List<double> baseCtm,
    int depth,
  ) {
    final parser = _Parser(content, refs: false);
    var s = _TextState(baseCtm);
    final stack = <_TextState>[];
    final operands = <Object?>[];

    double? n(int i) {
      if (i < 0 || i >= operands.length) return null;
      final v = operands[i];
      return v is num ? v.toDouble() : null;
    }

    void moveLine(double tx, double ty) {
      s.tlm = _mul(<double>[1, 0, 0, 1, tx, ty], s.tlm);
      s.tm = s.tlm;
    }

    while (true) {
      final t = parser.next();
      if (identical(t, _eof)) break;
      if (t is! _Op) {
        if (t is! _Special) {
          if (operands.length >= 64) operands.clear();
          operands.add(t);
        }
        continue;
      }
      if (--_budget < 0) return;
      final count = operands.length;
      switch (t.name) {
        case 'q':
          if (stack.length < 200) stack.add(s.clone());
        case 'Q':
          if (stack.isNotEmpty) s = stack.removeLast();
        case 'cm':
          if (count >= 6) {
            final m = <double>[
              for (var i = count - 6; i < count; i++) n(i) ?? 0,
            ];
            s.ctm = _mul(m, s.ctm);
          }
        case 'BT':
          s.tm = _identity;
          s.tlm = _identity;
        case 'Tf':
          if (count >= 2 && operands[count - 2] is _Name) {
            s.font = fonts.lookup(
              resources,
              (operands[count - 2]! as _Name).value,
            );
            s.size = n(count - 1) ?? s.size;
          }
        case 'Tc':
          s.tc = n(count - 1) ?? s.tc;
        case 'Tw':
          s.tw = n(count - 1) ?? s.tw;
        case 'Tz':
          s.th = (n(count - 1) ?? 100) / 100;
        case 'TL':
          s.tl = n(count - 1) ?? s.tl;
        case 'Ts':
          s.rise = n(count - 1) ?? s.rise;
        case 'Td':
          if (count >= 2) moveLine(n(count - 2) ?? 0, n(count - 1) ?? 0);
        case 'TD':
          if (count >= 2) {
            s.tl = -(n(count - 1) ?? 0);
            moveLine(n(count - 2) ?? 0, n(count - 1) ?? 0);
          }
        case 'Tm':
          if (count >= 6) {
            final m = <double>[
              for (var i = count - 6; i < count; i++) n(i) ?? 0,
            ];
            s.tm = m;
            s.tlm = m;
          }
        case 'T*':
          moveLine(0, -s.tl);
        case 'Tj':
          if (count >= 1) _show(s, <Object?>[operands[count - 1]]);
        case 'TJ':
          if (count >= 1 && operands[count - 1] is List<Object?>) {
            _show(s, operands[count - 1]! as List<Object?>);
          }
        case "'":
          moveLine(0, -s.tl);
          if (count >= 1) _show(s, <Object?>[operands[count - 1]]);
        case '"':
          if (count >= 3) {
            s.tw = n(count - 3) ?? s.tw;
            s.tc = n(count - 2) ?? s.tc;
            moveLine(0, -s.tl);
            _show(s, <Object?>[operands[count - 1]]);
          }
        case 'Do':
          if (count >= 1 && operands[count - 1] is _Name && depth < 8) {
            _doForm(s, resources, (operands[count - 1]! as _Name).value, depth);
          }
        case 'BI':
          _skipInlineImage(parser);
      }
      operands.clear();
    }
  }

  void _doForm(
    _TextState s,
    Map<String, Object?>? resources,
    String name,
    int depth,
  ) {
    final xobjects = doc.asDict(resources?['XObject']);
    final form = doc.asStream(xobjects?[name]);
    if (form == null || doc.asName(form.dict['Subtype']) != 'Form') return;
    final bytes = doc.decodeStream(form);
    if (bytes == null) return;
    final matrixList = doc.asList(form.dict['Matrix']);
    var matrix = _identity;
    if (matrixList != null && matrixList.length >= 6) {
      matrix = <double>[
        for (var i = 0; i < 6; i++) doc.asNum(matrixList[i])?.toDouble() ?? 0,
      ];
    }
    final res = doc.asDict(form.dict['Resources']) ?? resources;
    _interpret(bytes, res, _mul(matrix, s.ctm), depth + 1);
  }

  /// Überspringt `BI ... ID <Daten> EI`.
  void _skipInlineImage(_Parser p) {
    final data = p.data;
    // Schlüssel/Wert-Paare bis "ID".
    var guard = 0;
    while (guard++ < 200) {
      final t = p.next();
      if (identical(t, _eof)) return;
      if (t is _Op && t.name == 'ID') break;
    }
    var i = p.pos;
    if (i < data.length && _isWs(data[i])) i++;
    final n = data.length;
    while (i + 1 < n) {
      if (data[i] == 0x45 &&
          data[i + 1] == 0x49 &&
          (i == 0 || _isWs(data[i - 1])) &&
          (i + 2 >= n || _isWs(data[i + 2]))) {
        // Plausibilitätsprüfung: danach folgt wieder Text (Operatoren).
        var ok = true;
        for (var k = i + 2; k < math.min(n, i + 12); k++) {
          final c = data[k];
          if (c > 127 || (c < 32 && !_isWs(c))) {
            ok = false;
            break;
          }
        }
        if (ok) {
          p.pos = i + 2;
          return;
        }
      }
      i++;
    }
    p.pos = n;
  }

  /// Zeigt Text (Tj: ein String; TJ: Strings und Verschiebungen).
  void _show(_TextState s, List<Object?> items) {
    final font = s.font;
    final fs = s.size;
    final th = s.th;
    final trm = _mul(s.tm, s.ctm);
    final vScale = math.sqrt(trm[2] * trm[2] + trm[3] * trm[3]);
    final size = fs.abs() * (vScale == 0 ? 1 : vScale);
    var offset = 0.0;
    var runStart = 0.0;
    final buf = StringBuffer();

    void flush() {
      final text = buf.toString();
      buf.clear();
      if (text.trim().isEmpty || size < 1) return;
      final x0 = runStart * trm[0] + s.rise * trm[2] + trm[4];
      final y0 = runStart * trm[1] + s.rise * trm[3] + trm[5];
      final x1 = offset * trm[0] + s.rise * trm[2] + trm[4];
      final y1 = offset * trm[1] + s.rise * trm[3] + trm[5];
      if (!x0.isFinite || !y0.isFinite || !x1.isFinite || !y1.isFinite) return;
      final turns = (math.atan2(trm[1], trm[0]) / (math.pi / 2)).round();
      _runs.add(_RawRun(x0, y0, x1, y1, size, text, ((turns % 4) + 4) % 4));
    }

    void glyph(int code, bool isSpace) {
      final w = font?.width(code) ?? 500;
      final ch = font?.decode(code);
      if (ch != null) buf.write(ch);
      offset += (w / 1000 * fs + s.tc + (isSpace ? s.tw : 0)) * th;
    }

    for (final item in items) {
      if (item is _PdfString) {
        final b = item.bytes;
        if (font != null && font.twoByte) {
          for (var i = 0; i + 1 < b.length; i += 2) {
            glyph((b[i] << 8) | b[i + 1], false);
          }
        } else {
          for (final code in b) {
            glyph(code, code == 32);
          }
        }
      } else if (item is num) {
        final adjust = -item.toDouble() / 1000 * fs * th;
        final em = fs.abs() * th.abs();
        if (adjust > 1.5 * em) {
          // Grosse Lücke (Tabulator/Spalte): neuer Abschnitt.
          flush();
          offset += adjust;
          runStart = offset;
        } else {
          if (adjust >= 0.22 * em) {
            final current = buf.toString();
            if (current.isNotEmpty && !_endsWithSpace(current)) buf.write(' ');
          }
          offset += adjust;
        }
      }
    }
    flush();
    s.tm = <double>[
      s.tm[0],
      s.tm[1],
      s.tm[2],
      s.tm[3],
      s.tm[4] + offset * s.tm[0],
      s.tm[5] + offset * s.tm[1],
    ];
  }

  static bool _endsWithSpace(String s) {
    final c = s.codeUnitAt(s.length - 1);
    return c == 32 || c == 0xA0;
  }
}

// ======================================================================
// Layout: Zeilen, Spalten, Tabellen
// ======================================================================

class _Cell {
  _Cell(this.x0, this.x1, this.runs);
  double x0;
  double x1;
  final List<_Run> runs;
}

class _Row {
  _Row(this.y, this.size, this.runs, this.cells);
  final double y;
  final double size;
  final List<_Run> runs;
  final List<_Cell> cells;
}

double _median(List<double> values) {
  if (values.isEmpty) return 0;
  final sorted = List<double>.of(values)..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
}

List<String> _layout(List<_Run> all) {
  if (all.isEmpty) return const <String>[];
  final rows = _buildRows(all);
  return _arrange(rows);
}

List<_Row> _buildRows(List<_Run> all) {
  final sorted = List<_Run>.of(all)
    ..sort((a, b) {
      final c = b.y.compareTo(a.y);
      return c != 0 ? c : a.x0.compareTo(b.x0);
    });
  final groups = <List<_Run>>[];
  List<_Run>? current;
  var currentY = 0.0;
  var currentSize = 0.0;
  for (final r in sorted) {
    if (current != null &&
        (currentY - r.y).abs() <= 0.45 * math.max(currentSize, r.size)) {
      current.add(r);
      currentSize = math.max(currentSize, r.size);
    } else {
      current = <_Run>[r];
      currentY = r.y;
      currentSize = r.size;
      groups.add(current);
    }
  }
  final rows = <_Row>[];
  for (final group in groups) {
    group.sort((a, b) => a.x0.compareTo(b.x0));
    // Doppelt gezeichneten Text (Pseudo-Fettdruck) entfernen.
    final runs = <_Run>[];
    for (final r in group) {
      if (runs.isNotEmpty) {
        final p = runs.last;
        if (p.text == r.text &&
            (r.x0 - p.x0).abs() < 0.1 * r.size &&
            (r.y - p.y).abs() < 0.1 * r.size) {
          continue;
        }
      }
      runs.add(r);
    }
    var size = 0.0;
    var y = runs.first.y;
    for (final r in runs) {
      if (r.size > size) {
        size = r.size;
        y = r.y;
      }
    }
    final cells = <_Cell>[];
    for (final r in runs) {
      final last = cells.isEmpty ? null : cells.last;
      if (last != null &&
          r.x0 - last.x1 <= math.max(r.size, last.runs.last.size)) {
        last.runs.add(r);
        last.x1 = math.max(last.x1, r.x1);
      } else {
        cells.add(_Cell(r.x0, r.x1, <_Run>[r]));
      }
    }
    rows.add(_Row(y, size, runs, cells));
  }
  return rows;
}

String _joinRuns(List<_Run> runs) {
  final out = StringBuffer();
  _Run? prev;
  var last = '';
  for (final r in runs) {
    if (prev != null && out.isNotEmpty) {
      final gap = r.x0 - prev.x1;
      final ref = math.max(prev.size, r.size);
      final needsSpace = gap > 0.17 * ref;
      final lastCode = last.codeUnitAt(last.length - 1);
      final startsWithSpace =
          r.text.codeUnitAt(0) == 32 || r.text.codeUnitAt(0) == 0xA0;
      if (needsSpace &&
          lastCode != 32 &&
          lastCode != 0xA0 &&
          !startsWithSpace) {
        out.write(' ');
      }
    }
    out.write(r.text);
    last = r.text;
    prev = r;
  }
  return out.toString();
}

/// Sammelt Zeilen und fügt Absatzabstände als Leerzeilen ein.
class _LineSink {
  _LineSink(this.pitch);

  final double pitch;
  final List<String> lines = <String>[];
  double? _prevY;

  void startBlock() {
    if (lines.isNotEmpty && lines.last.isNotEmpty) lines.add('');
    _prevY = null;
  }

  void add(String text, double y) {
    final prev = _prevY;
    if (prev != null &&
        prev - y > 1.5 * pitch &&
        lines.isNotEmpty &&
        lines.last.isNotEmpty) {
      lines.add('');
    }
    lines.add(text);
    _prevY = y;
  }
}

List<String> _arrange(List<_Row> rows) {
  final diffs = <double>[];
  for (var i = 1; i < rows.length; i++) {
    final d = rows[i - 1].y - rows[i].y;
    if (d > 0.5) diffs.add(d);
  }
  final sizes = <double>[for (final r in rows) r.size];
  final pitch = diffs.isEmpty ? 1.2 * _median(sizes) : _median(diffs);
  final sink = _LineSink(pitch);

  final gutters = _findGutters(rows, _median(sizes));
  if (gutters.isEmpty) {
    for (final r in rows) {
      sink.add(_joinRuns(r.runs), r.y);
    }
    return sink.lines;
  }

  bool crosses(_Row r) {
    for (final c in r.cells) {
      for (final g in gutters) {
        if (c.x0 < g.$2 - 0.5 && c.x1 > g.$1 + 0.5) return true;
      }
    }
    return false;
  }

  int columnOf(_Cell c) {
    final center = (c.x0 + c.x1) / 2;
    var k = 0;
    for (final g in gutters) {
      if ((g.$1 + g.$2) / 2 < center) k++;
    }
    return k;
  }

  var i = 0;
  while (i < rows.length) {
    final spanning = crosses(rows[i]);
    var j = i;
    while (j < rows.length && crosses(rows[j]) == spanning) {
      j++;
    }
    final band = rows.sublist(i, j);
    i = j;
    if (spanning) {
      for (final r in band) {
        sink.add(_joinRuns(r.runs), r.y);
      }
      continue;
    }
    // Spaltenband: Tabelle (Zeilen bleiben zusammen) oder echte Spalten?
    final perRow = <List<int>>[
      for (final r in band)
        <int>{for (final c in r.cells) columnOf(c)}.toList()..sort(),
    ];
    final multi = perRow.where((c) => c.length >= 2).length;
    var asColumns = multi / band.length < 0.75;
    if (!asColumns) {
      // Fliessspalten gleicher Länge sehen wie Tabellen aus: Zeilenbreite prüfen.
      final widthsByColumn = <int, List<double>>{};
      final spanByColumn = <int, List<double>>{};
      for (final r in band) {
        for (final c in r.cells) {
          final k = columnOf(c);
          (widthsByColumn[k] ??= <double>[]).add(c.x1 - c.x0);
          final span = spanByColumn[k] ??= <double>[
            double.infinity,
            -double.infinity,
          ];
          span[0] = math.min(span[0], c.x0);
          span[1] = math.max(span[1], c.x1);
        }
      }
      var flowing = widthsByColumn.length >= 2;
      widthsByColumn.forEach((k, widths) {
        final span = spanByColumn[k]![1] - spanByColumn[k]![0];
        if (widths.length < 5 || span <= 0 || _median(widths) / span < 0.8) {
          flowing = false;
        }
      });
      asColumns = flowing;
    }
    if (!asColumns) {
      for (final r in band) {
        sink.add(_joinRuns(r.runs), r.y);
      }
      continue;
    }
    final columnCount = gutters.length + 1;
    for (var k = 0; k < columnCount; k++) {
      var started = false;
      for (final r in band) {
        final runs = <_Run>[
          for (final c in r.cells)
            if (columnOf(c) == k) ...c.runs,
        ];
        if (runs.isEmpty) continue;
        if (!started) {
          sink.startBlock();
          started = true;
        }
        sink.add(_joinRuns(runs), r.y);
      }
    }
    sink.startBlock();
  }
  while (sink.lines.isNotEmpty && sink.lines.last.isEmpty) {
    sink.lines.removeLast();
  }
  return sink.lines;
}

/// Senkrechte Leerstreifen, die (fast) keine Zeile kreuzt und die beidseitig
/// Text haben, als `(von, bis)`.
List<(double, double)> _findGutters(List<_Row> rows, double medianSize) {
  if (rows.length < 6) return const <(double, double)>[];
  final events = <(double, int)>[];
  var minX = double.infinity;
  var maxX = -double.infinity;
  for (final r in rows) {
    for (final c in r.cells) {
      events.add((c.x0, 1));
      events.add((c.x1, -1));
      minX = math.min(minX, c.x0);
      maxX = math.max(maxX, c.x1);
    }
  }
  events.sort((a, b) {
    final c = a.$1.compareTo(b.$1);
    return c != 0 ? c : b.$2.compareTo(a.$2);
  });
  final tolerance = math.max(2, (rows.length * 0.12).floor());
  final minWidth = math.max(1.5 * medianSize, 12.0);
  final found = <(double, double)>[];
  var count = 0;
  double? gapStart;
  for (var i = 0; i < events.length; i++) {
    count += events[i].$2;
    final x = events[i].$1;
    if (count <= tolerance && x > minX + 0.5 && x < maxX - 0.5) {
      gapStart ??= x;
    } else if (gapStart != null) {
      if (x - gapStart >= minWidth) found.add((gapStart, x));
      gapStart = null;
    }
  }
  final valid = <(double, double)>[];
  for (final g in found) {
    // Zeilen, die die Mitte des Streifens überdecken, sind spaltenübergreifend
    // (Überschriften); der Streifen wird auf den Raum zwischen den übrigen
    // Zeilen verengt.
    final mid = (g.$1 + g.$2) / 2;
    var leftEdge = -double.infinity;
    var rightEdge = double.infinity;
    var left = 0;
    var right = 0;
    for (final r in rows) {
      if (r.cells.any((c) => c.x0 < mid && c.x1 > mid)) continue;
      var hasLeft = false;
      var hasRight = false;
      for (final c in r.cells) {
        if (c.x1 <= mid) {
          leftEdge = math.max(leftEdge, c.x1);
          hasLeft = true;
        } else {
          rightEdge = math.min(rightEdge, c.x0);
          hasRight = true;
        }
      }
      if (hasLeft) left++;
      if (hasRight) right++;
    }
    if (left >= 3 && right >= 3 && rightEdge - leftEdge >= minWidth) {
      valid.add((leftEdge, rightEdge));
    }
  }
  return valid;
}
