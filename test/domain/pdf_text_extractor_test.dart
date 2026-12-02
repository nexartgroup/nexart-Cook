import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/importing/pdf_text_extractor.dart';
import 'package:nexart_cook/domain/importing/recipe_text_parser.dart';

// ---------------------------------------------------------------------
// Hilfen zum Bauen handgeschriebener PDFs
// ---------------------------------------------------------------------

enum Xref { classic, brokenOffsets, missing, badStartxref }

class Pdf {
  final Map<int, List<int>> _bodies = <int, List<int>>{};

  void obj(int id, String body) => _bodies[id] = latin1.encode(body);

  void stream(int id, String entries, List<int> data) {
    _bodies[id] = <int>[
      ...latin1.encode('<< $entries /Length ${data.length} >>\nstream\n'),
      ...data,
      ...latin1.encode('\nendstream'),
    ];
  }

  Uint8List build({
    Xref xref = Xref.classic,
    int root = 1,
    String trailerExtra = '',
    String prefix = '',
  }) {
    final out = BytesBuilder();
    void write(String s) => out.add(latin1.encode(s));
    write(prefix);
    final start = out.length;
    write('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n');
    final ids = _bodies.keys.toList()..sort();
    final offsets = <int, int>{};
    for (final id in ids) {
      offsets[id] = out.length - start;
      write('$id 0 obj\n');
      out.add(_bodies[id]!);
      write('\nendobj\n');
    }
    final xrefPos = out.length - start;
    final size = ids.last + 1;
    if (xref == Xref.missing) {
      write('%%EOF\n');
      return out.takeBytes();
    }
    final shift = xref == Xref.brokenOffsets ? 13 : 0;
    write('xref\n0 $size\n');
    for (var i = 0; i < size; i++) {
      final off = offsets[i];
      write(
        off == null
            ? '0000000000 65535 f \n'
            : '${(off + shift).toString().padLeft(10, '0')} 00000 n \n',
      );
    }
    write('trailer\n<< /Size $size /Root $root 0 R $trailerExtra >>\n');
    write(
      'startxref\n${xref == Xref.badStartxref ? 999999 : xrefPos}\n%%EOF\n',
    );
    return out.takeBytes();
  }
}

const String helvetica =
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>';

/// Einseitiges PDF mit [content] als Seiteninhalt und Schrift /F1 (Objekt 5).
Pdf basicDoc(String content, {String font = helvetica}) {
  final pdf = Pdf()
    ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
    ..obj(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>')
    ..obj(
      3,
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>',
    )
    ..stream(4, '', latin1.encode(content))
    ..obj(5, font);
  return pdf;
}

Uint8List simplePdf(
  String content, {
  String font = helvetica,
  Xref xref = Xref.classic,
  String trailerExtra = '',
}) =>
    basicDoc(content, font: font).build(xref: xref, trailerExtra: trailerExtra);

String extract(Uint8List bytes) => PdfTextExtractor.extract(bytes);

PdfExtractError? errorOf(Uint8List bytes) {
  try {
    PdfTextExtractor.extract(bytes);
    return null;
  } on PdfExtractException catch (e) {
    return e.code;
  }
}

/// Text einer Zeile: `BT /F1 12 Tf x y Td (text) Tj ET`.
String line(double x, double y, String text, {int size = 12}) =>
    'BT /F1 $size Tf $x $y Td ($text) Tj ET\n';

// Kodierer für Filter-Tests.
String asciiHex(List<int> data) =>
    '${data.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}>';

String ascii85(List<int> data) {
  final sb = StringBuffer();
  for (var i = 0; i < data.length; i += 4) {
    final n = math.min(4, data.length - i);
    var v = 0;
    for (var k = 0; k < 4; k++) {
      v = (v << 8) | (k < n ? data[i + k] : 0);
    }
    if (n == 4 && v == 0) {
      sb.write('z');
      continue;
    }
    final chars = List<int>.filled(5, 0);
    for (var k = 4; k >= 0; k--) {
      chars[k] = v % 85;
      v ~/= 85;
    }
    sb.write(String.fromCharCodes(chars.take(n + 1).map((c) => c + 33)));
  }
  sb.write('~>');
  return sb.toString();
}

List<int> runLength(List<int> data) {
  final out = <int>[];
  for (var i = 0; i < data.length; i += 128) {
    final chunk = data.sublist(i, math.min(i + 128, data.length));
    out
      ..add(chunk.length - 1)
      ..addAll(chunk);
  }
  out.add(128);
  return out;
}

/// LZW (EarlyChange 1) für kurze Eingaben (bleibt bei 9-Bit-Codes).
List<int> lzw(List<int> data) {
  expect(data.length, lessThan(240));
  final out = <int>[];
  var bitBuffer = 0;
  var bitCount = 0;
  void emit(int code) {
    bitBuffer = (bitBuffer << 9) | code;
    bitCount += 9;
    while (bitCount >= 8) {
      out.add((bitBuffer >> (bitCount - 8)) & 0xFF);
      bitCount -= 8;
    }
    bitBuffer &= (1 << bitCount) - 1;
  }

  final table = <String, int>{};
  var next = 258;
  emit(256);
  var w = '';
  for (final b in data) {
    final wc = w + String.fromCharCode(b);
    if (wc.length == 1 || table.containsKey(wc)) {
      w = wc;
    } else {
      emit(w.length == 1 ? w.codeUnitAt(0) : table[w]!);
      table[wc] = next++;
      w = String.fromCharCode(b);
    }
  }
  if (w.isNotEmpty) emit(w.length == 1 ? w.codeUnitAt(0) : table[w]!);
  emit(257);
  if (bitCount > 0) out.add((bitBuffer << (8 - bitCount)) & 0xFF);
  return out;
}

/// PDF 1.5: Objekt-Stream (Flate) + Cross-Reference-Stream mit PNG-Predictor.
Uint8List xrefStreamPdf({
  String text = 'Objektstrom Text',
  String xrefExtra = '',
}) {
  const bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>',
    5: '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
  };
  final header = StringBuffer();
  final body = StringBuffer();
  for (final id in bodies.keys) {
    header.write('$id ${body.length} ');
    body.write('${bodies[id]}\n');
  }
  final objStm = zlib.encode(latin1.encode('$header$body'));
  final content = zlib.encode(
    latin1.encode('BT /F1 12 Tf 72 700 Td ($text) Tj ET'),
  );

  final out = BytesBuilder();
  void write(String s) => out.add(latin1.encode(s));
  write('%PDF-1.5\n%\xE2\xE3\xCF\xD3\n');
  final off4 = out.length;
  write(
    '4 0 obj\n<< /Filter /FlateDecode /Length ${content.length} >>\nstream\n',
  );
  out.add(content);
  write('\nendstream\nendobj\n');
  final off6 = out.length;
  write(
    '6 0 obj\n<< /Type /ObjStm /N 4 /First ${header.length} /Filter /FlateDecode /Length ${objStm.length} >>\nstream\n',
  );
  out.add(objStm);
  write('\nendstream\nendobj\n');
  final off7 = out.length;

  // Zeilen: Typ (1 Byte), Feld 2 (4 Byte), Feld 3 (2 Byte).
  List<int> row(int type, int a, int b) => <int>[
    type,
    (a >> 24) & 255,
    (a >> 16) & 255,
    (a >> 8) & 255,
    a & 255,
    (b >> 8) & 255,
    b & 255,
  ];
  final rows = <List<int>>[
    row(0, 0, 65535),
    row(2, 6, 0),
    row(2, 6, 1),
    row(2, 6, 2),
    row(1, off4, 0),
    row(2, 6, 3),
    row(1, off6, 0),
    row(1, off7, 0),
  ];
  final filtered = <int>[];
  var prev = List<int>.filled(7, 0);
  for (final r in rows) {
    filtered.add(2); // PNG "Up"
    for (var i = 0; i < 7; i++) {
      filtered.add((r[i] - prev[i]) & 0xFF);
    }
    prev = r;
  }
  final xrefData = zlib.encode(filtered);
  write(
    '7 0 obj\n<< /Type /XRef /Size 8 /W [1 4 2] /Root 1 0 R $xrefExtra /Filter /FlateDecode '
    '/DecodeParms << /Predictor 12 /Columns 7 >> /Length ${xrefData.length} >>\nstream\n',
  );
  out.add(xrefData);
  write('\nendstream\nendobj\nstartxref\n$off7\n%%EOF\n');
  return out.takeBytes();
}

File fixture(String name) => File('test/fixtures/pdf/$name');

Uint8List fixtureBytes(String name) => fixture(name).readAsBytesSync();

void main() {
  group('Fehlercodes', () {
    test('Müll-Bytes, leere Datei und Nicht-PDF sind invalid', () {
      expect(errorOf(Uint8List(0)), PdfExtractError.invalid);
      expect(
        errorOf(
          Uint8List.fromList(
            utf8.encode('Das ist kein PDF, sondern ein Rezept.'),
          ),
        ),
        PdfExtractError.invalid,
      );
      final rng = math.Random(42);
      expect(
        errorOf(
          Uint8List.fromList(List<int>.generate(4000, (_) => rng.nextInt(256))),
        ),
        PdfExtractError.invalid,
      );
      expect(
        errorOf(
          Uint8List.fromList(latin1.encode('<html><body>Rezept</body></html>')),
        ),
        PdfExtractError.invalid,
      );
    });

    test('PDF-Kopf ohne Inhalt oder mit Müll danach ist invalid', () {
      expect(
        errorOf(Uint8List.fromList(latin1.encode('%PDF-1.4\n%%EOF\n'))),
        PdfExtractError.invalid,
      );
      final rng = math.Random(7);
      final junk = <int>[
        ...latin1.encode('%PDF-1.4\n'),
        ...List<int>.generate(3000, (_) => rng.nextInt(256)),
      ];
      expect(errorOf(Uint8List.fromList(junk)), PdfExtractError.invalid);
    });

    test('verschlüsseltes PDF (/Encrypt im Trailer) wird erkannt', () {
      final pdf = basicDoc('BT /F1 12 Tf 72 700 Td (Geheim) Tj ET')
        ..obj(
          6,
          '<< /Filter /Standard /V 1 /R 2 /O (0123456789012345678901234567890!) /U (0123456789012345678901234567890!) /P -4 >>',
        );
      expect(
        errorOf(pdf.build(trailerExtra: '/Encrypt 6 0 R')),
        PdfExtractError.encrypted,
      );
      // auch bei defekter xref und ohne startxref (Trailer wird gesucht)
      expect(
        errorOf(
          pdf.build(xref: Xref.brokenOffsets, trailerExtra: '/Encrypt 6 0 R'),
        ),
        PdfExtractError.encrypted,
      );
      expect(
        errorOf(
          pdf.build(xref: Xref.badStartxref, trailerExtra: '/Encrypt 6 0 R'),
        ),
        PdfExtractError.encrypted,
      );
    });

    test('verschlüsseltes PDF mit Cross-Reference-Stream', () {
      expect(
        errorOf(xrefStreamPdf(xrefExtra: '/Encrypt 9 0 R')),
        PdfExtractError.encrypted,
      );
    });

    test('Bild-only-PDF ohne Textebene: noText', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>')
        ..obj(
          3,
          '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /XObject << /Im0 5 0 R >> >> /Contents 4 0 R >>',
        )
        ..stream(4, '', latin1.encode('q 595 0 0 842 0 0 cm /Im0 Do Q'))
        ..stream(
          5,
          '/Type /XObject /Subtype /Image /Width 2 /Height 2 /ColorSpace /DeviceGray /BitsPerComponent 8 /Filter /DCTDecode',
          <int>[0xFF, 0xD8, 1, 2, 3, 0xFF, 0xD9],
        );
      expect(errorOf(pdf.build()), PdfExtractError.noText);
    });

    test('Seite ohne Inhalt und Seite mit leerem Text: noText', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>')
        ..obj(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] >>');
      expect(errorOf(pdf.build()), PdfExtractError.noText);
      expect(
        errorOf(simplePdf('BT /F1 12 Tf 72 700 Td ( ) Tj ET')),
        PdfExtractError.noText,
      );
    });

    test(
      'Type0-Schrift ohne ToUnicode liefert keinen Zeichensalat, sondern noText',
      () {
        final pdf = basicDoc(
          'BT /F1 12 Tf 72 700 Td <00240025002600270028> Tj ET',
          font:
              '<< /Type /Font /Subtype /Type0 /BaseFont /X /Encoding /Identity-H /DescendantFonts [6 0 R] >>',
        )..obj(6, '<< /Type /Font /Subtype /CIDFontType2 /BaseFont /X /DW 600 >>');
        expect(errorOf(pdf.build()), PdfExtractError.noText);
      },
    );

    test('ausgewählte Fehler tragen Code und lesbare Beschreibung', () {
      const e = PdfExtractException(PdfExtractError.encrypted, 'x');
      expect(e.code, PdfExtractError.encrypted);
      expect(e.toString(), contains('encrypted'));
      expect(
        const PdfExtractException(PdfExtractError.noText).toString(),
        'PdfExtractException(noText)',
      );
    });
  });

  group('Struktur', () {
    test('klassische xref-Tabelle', () {
      expect(
        extract(simplePdf('BT /F1 12 Tf 72 700 Td (Hallo Welt) Tj ET')),
        'Hallo Welt',
      );
    });

    test(
      'defekte xref: falsche Offsets werden durch Scan nach "N G obj" ersetzt',
      () {
        expect(
          extract(
            simplePdf(
              'BT /F1 12 Tf 72 700 Td (Hallo Welt) Tj ET',
              xref: Xref.brokenOffsets,
            ),
          ),
          'Hallo Welt',
        );
      },
    );

    test('startxref zeigt ins Leere', () {
      expect(
        extract(
          simplePdf(
            'BT /F1 12 Tf 72 700 Td (Hallo Welt) Tj ET',
            xref: Xref.badStartxref,
          ),
        ),
        'Hallo Welt',
      );
    });

    test('weder xref noch Trailer: Katalog wird gesucht', () {
      expect(
        extract(
          simplePdf(
            'BT /F1 12 Tf 72 700 Td (Hallo Welt) Tj ET',
            xref: Xref.missing,
          ),
        ),
        'Hallo Welt',
      );
    });

    test('Müll vor dem PDF-Kopf (Offsets zählen ab %PDF-)', () {
      final bytes = basicDoc(
        'BT /F1 12 Tf 72 700 Td (Hallo Welt) Tj ET',
      ).build(prefix: 'GARBAGE\r\n\r\n');
      expect(extract(bytes), 'Hallo Welt');
    });

    test('Cross-Reference-Stream, Object-Stream und PNG-Predictor', () {
      expect(extract(xrefStreamPdf()), 'Objektstrom Text');
    });

    test('Object-Stream ohne brauchbare xref (Scan findet /ObjStm)', () {
      final bytes = xrefStreamPdf();
      // xref-Stream zerstören: letzte Bytes (startxref) abschneiden und Offset verfälschen.
      final broken = Uint8List.fromList(bytes);
      final text = latin1.decode(broken);
      final at = text.lastIndexOf('startxref');
      for (var i = at; i < broken.length; i++) {
        broken[i] = 0x20;
      }
      expect(extract(broken), 'Objektstrom Text');
    });

    test(
      'Seiten stehen in der Reihenfolge des Seitenbaums (nicht der Objektnummern)',
      () {
        final pdf = Pdf()
          ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
          ..obj(
            2,
            '<< /Type /Pages /Kids [4 0 R 3 0 R] /Count 2 /Resources << /Font << /F1 5 0 R >> >> >>',
          )
          ..obj(
            3,
            '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 6 0 R >>',
          )
          ..obj(
            4,
            '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 7 0 R >>',
          )
          ..obj(5, helvetica)
          ..stream(6, '', latin1.encode(line(72, 700, 'Zweite Seite')))
          ..stream(7, '', latin1.encode(line(72, 700, 'Erste Seite')));
        expect(extract(pdf.build()), 'Erste Seite\n\nZweite Seite');
      },
    );

    test('verschachtelter Seitenbaum mit vererbten Ressourcen', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(
          2,
          '<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 3 /Resources << /Font << /F1 9 0 R >> >> >>',
        )
        ..obj(
          3,
          '<< /Type /Pages /Parent 2 0 R /Kids [5 0 R 6 0 R] /Count 2 >>',
        )
        ..obj(4, '<< /Type /Page /Parent 2 0 R /Contents 8 0 R >>')
        ..obj(5, '<< /Type /Page /Parent 3 0 R /Contents 10 0 R >>')
        ..obj(6, '<< /Type /Page /Parent 3 0 R /Contents 11 0 R >>')
        ..stream(8, '', latin1.encode(line(72, 700, 'Seite C')))
        ..obj(9, helvetica)
        ..stream(10, '', latin1.encode(line(72, 700, 'Seite A')))
        ..stream(11, '', latin1.encode(line(72, 700, 'Seite B')));
      expect(extract(pdf.build()), 'Seite A\n\nSeite B\n\nSeite C');
    });

    test('Seitenbaum zerstört: Seiten werden über /Type /Page gefunden', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 99 0 R >>')
        ..obj(
          3,
          '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>',
        )
        ..stream(4, '', latin1.encode(line(72, 700, 'Notfall')))
        ..obj(5, helvetica);
      expect(extract(pdf.build()), 'Notfall');
    });

    test('Inhalt aus mehreren Streams (Array) wird zusammengefügt', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>')
        ..obj(
          3,
          '<< /Type /Page /Parent 2 0 R /Resources << /Font << /F1 5 0 R >> >> /Contents [4 0 R 6 0 R] >>',
        )
        ..stream(4, '', latin1.encode('BT /F1 12 Tf 72 700 Td (Teil A) Tj'))
        ..obj(5, helvetica)
        ..stream(
          6,
          '',
          latin1.encode('ET BT /F1 12 Tf 72 680 Td (Teil B) Tj ET'),
        );
      expect(extract(pdf.build()), 'Teil A\nTeil B');
    });

    test('Text in Formular-XObjects (Do) mit Matrix', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>')
        ..obj(
          3,
          '<< /Type /Page /Parent 2 0 R /Resources << /XObject << /Fm0 4 0 R >> >> /Contents 6 0 R >>',
        )
        ..stream(
          4,
          '/Type /XObject /Subtype /Form /BBox [0 0 600 800] /Matrix [1 0 0 1 0 -100] /Resources << /Font << /F1 5 0 R >> >>',
          latin1.encode('BT /F1 12 Tf 72 800 Td (Im Formular) Tj ET'),
        )
        ..obj(5, helvetica)
        ..stream(6, '', latin1.encode('q /Fm0 Do Q'));
      expect(extract(pdf.build()), 'Im Formular');
    });

    test('defekte Seite stört die übrigen Seiten nicht', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(
          2,
          '<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 2 /Resources << /Font << /F1 5 0 R >> >> >>',
        )
        ..obj(3, '<< /Type /Page /Parent 2 0 R /Contents 6 0 R >>')
        ..obj(4, '<< /Type /Page /Parent 2 0 R /Contents 7 0 R >>')
        ..obj(5, helvetica)
        ..stream(6, '/Filter /FlateDecode', <int>[1, 2, 3, 4, 5])
        ..stream(7, '', latin1.encode(line(72, 700, 'Gesunde Seite')));
      expect(extract(pdf.build()), 'Gesunde Seite');
    });

    test('maxPages begrenzt die gelesenen Seiten', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(
          2,
          '<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 2 /Resources << /Font << /F1 5 0 R >> >> >>',
        )
        ..obj(3, '<< /Type /Page /Parent 2 0 R /Contents 6 0 R >>')
        ..obj(4, '<< /Type /Page /Parent 2 0 R /Contents 7 0 R >>')
        ..obj(5, helvetica)
        ..stream(6, '', latin1.encode(line(72, 700, 'Eins')))
        ..stream(7, '', latin1.encode(line(72, 700, 'Zwei')));
      expect(PdfTextExtractor.extract(pdf.build(), maxPages: 1), 'Eins');
    });
  });

  group('Filter', () {
    const content = 'BT /F1 12 Tf 72 700 Td (Gefiltert) Tj ET';

    Uint8List build(String filter, List<int> data) {
      final pdf = basicDoc('')..stream(4, '/Filter $filter', data);
      return pdf.build();
    }

    test(
      'FlateDecode',
      () => expect(
        extract(build('/FlateDecode', zlib.encode(latin1.encode(content)))),
        'Gefiltert',
      ),
    );

    test(
      'ASCIIHexDecode',
      () => expect(
        extract(
          build(
            '/ASCIIHexDecode',
            latin1.encode(asciiHex(latin1.encode(content))),
          ),
        ),
        'Gefiltert',
      ),
    );

    test('ASCII85Decode (inkl. z und Rest-Gruppe)', () {
      expect(
        extract(
          build(
            '/ASCII85Decode',
            latin1.encode(ascii85(latin1.encode(content))),
          ),
        ),
        'Gefiltert',
      );
      expect(
        extract(
          build(
            '/ASCII85Decode',
            latin1.encode(ascii85(latin1.encode('$content\n   '))),
          ),
        ),
        'Gefiltert',
      );
    });

    test(
      'LZWDecode',
      () => expect(
        extract(build('/LZWDecode', lzw(latin1.encode(content)))),
        'Gefiltert',
      ),
    );

    test(
      'RunLengthDecode',
      () => expect(
        extract(build('/RunLengthDecode', runLength(latin1.encode(content)))),
        'Gefiltert',
      ),
    );

    test('Filterkette ASCII85 + Flate', () {
      final data = latin1.encode(ascii85(zlib.encode(latin1.encode(content))));
      expect(
        extract(build('[/ASCII85Decode /FlateDecode]', data)),
        'Gefiltert',
      );
    });

    test('abgeschnittener Flate-Stream: lesbarer Anfang bleibt erhalten', () {
      final lines = StringBuffer();
      for (var i = 0; i < 400; i++) {
        lines.write(
          line(72, 800 - i * 1.5, 'Zeile Nummer $i mit etwas Fuelltext'),
        );
      }
      final packed = zlib.encode(latin1.encode(lines.toString()));
      final cut = packed.sublist(0, packed.length * 3 ~/ 4);
      final text = extract(build('/FlateDecode', cut));
      expect(text, startsWith('Zeile Nummer 0 mit etwas Fuelltext'));
      expect(text, contains('Zeile Nummer 100 mit etwas Fuelltext'));
    });

    test('Stream-Länge falsch angegeben: endstream wird gesucht', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>')
        ..obj(
          3,
          '<< /Type /Page /Parent 2 0 R /Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>',
        )
        ..obj(4, '<< /Length 3 >>\nstream\n$content\nendstream')
        ..obj(5, helvetica);
      expect(extract(pdf.build()), 'Gefiltert');
    });

    test('Länge als indirekte Referenz', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>')
        ..obj(
          3,
          '<< /Type /Page /Parent 2 0 R /Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>',
        )
        ..obj(4, '<< /Length 6 0 R >>\nstream\n$content\nendstream')
        ..obj(5, helvetica)
        ..obj(6, '${content.length}');
      expect(extract(pdf.build()), 'Gefiltert');
    });
  });

  group('Schriften und Zeichensätze', () {
    test('WinAnsi mit Umlauten, ß, €, ° und ½ (oktale Escapes)', () {
      final text = extract(
        simplePdf(
          line(
            72,
            700,
            r'K\344sesp\344tzle \200 3,50 \260C \275 TL Gr\374\337e \326l',
          ),
        ),
      );
      expect(text, 'Käsespätzle € 3,50 °C ½ TL Grüße Öl');
    });

    test('Zeichen in Klammern, Escapes und Hex-Strings', () {
      final content =
          'BT /F1 12 Tf 72 700 Td (a \\(b\\) \\\\ c (nested) d) Tj 0 -14 Td <48616C6C6F20> Tj <5> Tj ET';
      expect(extract(simplePdf(content)), 'a (b) \\ c (nested) d\nHallo P');
    });

    test('MacRoman', () {
      final font =
          '<< /Type /Font /Subtype /Type1 /BaseFont /Times-Roman /Encoding /MacRomanEncoding >>';
      expect(
        extract(
          simplePdf(
            line(72, 700, r'\212 \232 \237 \247 \200 \201 \237'),
            font: font,
          ),
        ),
        'ä ö ü ß Ä Å ü',
      );
    });

    test('/Differences mit Glyphnamen (Umlaute, Ligatur, Euro, uniXXXX)', () {
      final font =
          '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding << /Type /Encoding /BaseEncoding /WinAnsiEncoding '
          '/Differences [65 /Adieresis /Odieresis /Udieresis 97 /germandbls /fi /Euro /uni00E9 /f_f_i /a.alt] >> >>';
      expect(
        extract(simplePdf(line(72, 700, 'ABC abcdefg'), font: font)),
        'ÄÖÜ ßfi€éffiag',
      );
    });

    test('Standard-Kodierung ohne WinAnsi', () {
      final font =
          '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /StandardEncoding >>';
      expect(
        extract(simplePdf(line(72, 700, r'Stra\373e \256sch'), font: font)),
        'Straße fisch',
      );
    });

    test(
      'ohne /Encoding gilt WinAnsi, undefinierte Codes werden zum Aufzählungspunkt',
      () {
        final font = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>';
        expect(
          extract(simplePdf(line(72, 700, r'\177 Punkt \344'), font: font)),
          '• Punkt ä',
        );
      },
    );

    test(
      'Symbol-/ZapfDingbats-Schriften liefern keine Buchstaben als Aufzählungszeichen',
      () {
        final pdf =
            basicDoc(
                'BT /F2 12 Tf 72 700 Td (l) Tj /F1 12 Tf 90 700 Td (Zutat) Tj ET',
              )
              ..obj(
                3,
                '<< /Type /Page /Parent 2 0 R /Resources << /Font << /F1 5 0 R /F2 6 0 R >> >> /Contents 4 0 R >>',
              )
              ..obj(
                6,
                '<< /Type /Font /Subtype /Type1 /BaseFont /ZapfDingbats >>',
              );
        expect(extract(pdf.build()), 'Zutat');
      },
    );

    Pdf cidDoc(String content, String cmap, {String widths = '/DW 500'}) {
      return basicDoc(
          content,
          font:
              '<< /Type /Font /Subtype /Type0 /BaseFont /Test /Encoding /Identity-H /DescendantFonts [6 0 R] /ToUnicode 7 0 R >>',
        )
        ..obj(
          6,
          '<< /Type /Font /Subtype /CIDFontType2 /BaseFont /Test /CIDSystemInfo << /Registry (Adobe) /Ordering (Identity) /Supplement 0 >> $widths >>',
        )
        ..stream(7, '', latin1.encode(cmap));
    }

    const cmap = '''
/CIDInit /ProcSet findresource begin
12 dict begin
begincmap
/CMapName /Adobe-Identity-UCS def
/CMapType 2 def
1 begincodespacerange
<0000> <FFFF>
endcodespacerange
5 beginbfchar
<0001> <0048>
<0002> <00E4>
<0003> <FB01>
<0004> <F0B7>
<0005> <D83CDF5D>
endbfchar
2 beginbfrange
<0010> <0012> <0041>
<0020> <0022> [<0058> <00590059> <005A>]
endbfrange
endcmap
CMapName currentdict /CMap defineresource pop
end
end
''';

    test(
      'Type0/Identity-H mit ToUnicode: bfchar, bfrange, Array-Form, Ligatur, Aufzählungszeichen',
      () {
        final bytes = cidDoc(
          'BT /F1 12 Tf 72 700 Td <0001 0002> Tj 0 -14 Td <0003> Tj 0 -14 Td <001000110012 00200021 0022> Tj 0 -14 Td <0004> Tj <0001> Tj 0 -14 Td <0005> Tj ET',
          cmap,
        ).build();
        expect(extract(bytes), 'Hä\nfi\nABCXYYZ\n•H\n\u{1F35D}');
      },
    );

    test(
      'ToUnicode-Bereich über mehr als 512 Codes bleibt als Bereich erhalten',
      () {
        const bigMap = '''
begincmap
1 begincodespacerange
<0000> <FFFF>
endcodespacerange
1 beginbfrange
<0000> <FFFF> <0000>
endbfrange
endcmap
''';
        final bytes = cidDoc(
          'BT /F1 12 Tf 72 700 Td <00480065006C006C006F00E4> Tj ET',
          bigMap,
        ).build();
        expect(extract(bytes), 'Helloä');
      },
    );

    test(
      'CID-Breiten (/W) bestimmen Leerzeichen zwischen getrennten Wörtern',
      () {
        // Zwei Tj hintereinander: "H" (Breite 1000) direkt gefolgt vom nächsten Wort → ohne Lücke.
        final bytes = cidDoc(
          'BT /F1 10 Tf 72 700 Td <0001> Tj <0002> Tj ET',
          cmap,
          widths: '/DW 500 /W [1 [1000]]',
        ).build();
        expect(extract(bytes), 'Hä');
      },
    );

    test('Predefined Unicode-CMap (UCS2) ohne ToUnicode', () {
      final bytes =
          (basicDoc(
                'BT /F1 12 Tf 72 700 Td <004800E4006C006C006F> Tj ET',
                font:
                    '<< /Type /Font /Subtype /Type0 /BaseFont /Test /Encoding /UniJIS-UCS2-H /DescendantFonts [6 0 R] >>',
              )..obj(
                6,
                '<< /Type /Font /Subtype /CIDFontType0 /BaseFont /Test /DW 1000 >>',
              ))
              .build();
      expect(extract(bytes), 'Hällo');
    });

    test(
      'Ligaturzeichen (U+FB01 ...) werden aufgelöst, Silbentrennung bleibt erhalten',
      () {
        final font =
            '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding << /Type /Encoding /Differences [1 /fi /fl /ffi /ff] >> /ToUnicode 6 0 R >>';
        final pdf =
            basicDoc(
              line(72, 700, '\\001ne \\002ie\\005 Zu-') +
                  line(72, 686, 'bereitung \\003'),
              font: font,
            )..stream(
              6,
              '',
              latin1.encode(
                'begincmap 1 begincodespacerange <00> <FF> endcodespacerange 4 beginbfchar <01> <FB01> <02> <FB02> <03> <FB03> <04> <FB00> endbfchar endcmap',
              ),
            );
        expect(extract(pdf.build()), 'fine flie Zu-\nbereitung ffi');
      },
    );

    test('Type3-Schrift mit /Differences und Breiten', () {
      final font =
          '<< /Type /Font /Subtype /Type3 /FontBBox [0 0 1000 1000] /FontMatrix [0.001 0 0 0.001 0 0] /CharProcs << >> '
          '/Encoding << /Type /Encoding /Differences [65 /A /B] >> /FirstChar 65 /LastChar 66 /Widths [600 600] >>';
      expect(extract(simplePdf(line(72, 700, 'ABAB'), font: font)), 'ABAB');
    });
  });

  group('Textoperatoren und Layout', () {
    test('Td, TD, T*, TL, \' und " ergeben Zeilen in Lesereihenfolge', () {
      const content = '''
BT /F1 12 Tf 14 TL 72 700 Td (Zeile eins) Tj T* (Zeile zwei) Tj (Zeile drei) ' 5 2 (Zeile vier) " 0 -14 TD (Zeile fünf) Tj ET
''';
      expect(
        extract(simplePdf(content.replaceAll('fünf', r'f\374nf'))),
        'Zeile eins\nZeile zwei\nZeile drei\nZeile vier\nZeile fünf',
      );
    });

    test(
      'Tm positioniert absolut, Zeilen werden nach Y sortiert (unten gezeichnet zuerst)',
      () {
        const content =
            'BT /F1 12 Tf 1 0 0 1 72 100 Tm (unten) Tj ET BT /F1 12 Tf 1 0 0 1 72 700 Tm (oben) Tj ET BT /F1 12 Tf 1 0 0 1 72 400 Tm (mitte) Tj ET';
        expect(extract(simplePdf(content)), 'oben\nmitte\nunten');
      },
    );

    test('CTM (cm) mit gespiegelter Y-Achse wie bei Browser-PDFs', () {
      const content =
          'q 1 0 0 -1 0 842 cm BT /F1 12 Tf 1 0 0 -1 72 100 Tm (oben) Tj ET BT /F1 12 Tf 1 0 0 -1 72 200 Tm (unten) Tj ET Q';
      expect(extract(simplePdf(content)), 'oben\nunten');
    });

    test('q/Q stellen die Transformation wieder her', () {
      const content =
          'q 1 0 0 1 0 -300 cm BT /F1 12 Tf 72 700 Td (verschoben) Tj ET Q BT /F1 12 Tf 72 500 Td (normal) Tj ET';
      expect(extract(simplePdf(content)), 'normal\nverschoben');
    });

    test(
      'TJ: kleine Kerning-Werte bleiben im Wort, grosse negative Werte sind Leerzeichen',
      () {
        expect(
          extract(
            simplePdf(
              'BT /F1 12 Tf 72 700 Td [(He) 30 (llo) -400 (Wel) 20 (t)] TJ ET',
            ),
          ),
          'Hello Welt',
        );
        expect(
          extract(
            simplePdf('BT /F1 12 Tf 72 700 Td [(A) -150 (B) -230 (C)] TJ ET'),
          ),
          'AB C',
        );
      },
    );

    test('TJ mit sehr grosser Lücke trennt Zellen (Tabulator)', () {
      expect(
        extract(
          simplePdf('BT /F1 12 Tf 72 700 Td [(200 g) -9000 (Mehl)] TJ ET'),
        ),
        '200 g Mehl',
      );
    });

    test(
      'Wörter in getrennten Tj-Aufrufen: Lücke erzeugt Leerzeichen, nahtloser Anschluss nicht',
      () {
        // Helvetica: "Hel" = 722+556+222 = 1500 → bei 12 pt exakt 18 pt breit.
        const joined = 'BT /F1 12 Tf 72 700 Td (Hel) Tj (lo) Tj ET';
        expect(extract(simplePdf(joined)), 'Hello');
        const spaced =
            'BT /F1 12 Tf 72 700 Td (Hel) Tj 1 0 0 1 95 700 Tm (lo) Tj ET';
        expect(extract(simplePdf(spaced)), 'Hel lo');
      },
    );

    test(
      'Zeichen- und Wortabstand (Tc, Tw) und horizontale Skalierung (Tz) gehen in die Breite ein',
      () {
        const content = 'BT /F1 12 Tf 2 Tc 72 700 Td (ab) Tj 50 Tz (cd) Tj ET';
        expect(extract(simplePdf(content)), 'abcd');
      },
    );

    test(
      'mehrere Läufe auf einer Zeile werden nach X sortiert und mit Leerzeichen verbunden',
      () {
        const content =
            'BT /F1 12 Tf 1 0 0 1 200 700 Tm (250 g) Tj 1 0 0 1 72 700 Tm (Mehl) Tj ET';
        expect(extract(simplePdf(content)), 'Mehl 250 g');
      },
    );

    test('Hoch-/Tiefstellung bleibt in derselben Zeile (Ts)', () {
      const content =
          'BT /F1 12 Tf 72 700 Td (m) Tj /F1 8 Tf 4 Ts (2) Tj 0 Ts /F1 12 Tf ( Wasser) Tj ET';
      expect(extract(simplePdf(content)), 'm2 Wasser');
    });

    test('Absatzabstand wird als Leerzeile ausgegeben', () {
      final content =
          line(72, 700, 'Erste Zeile') +
          line(72, 686, 'Zweite Zeile') +
          line(72, 672, 'Dritte Zeile') +
          line(72, 630, 'Neuer Absatz');
      expect(
        extract(simplePdf(content)),
        'Erste Zeile\nZweite Zeile\nDritte Zeile\n\nNeuer Absatz',
      );
    });

    test(
      'doppelt gezeichneter Text (Pseudo-Fettdruck) erscheint nur einmal, "rr" bleibt',
      () {
        expect(
          extract(
            simplePdf(
              '${line(72, 700, 'Fett')}${line(72.4, 700, 'Fett')}${line(72, 686, 'Currypulver')}',
            ),
          ),
          'Fett\nCurrypulver',
        );
        expect(
          extract(
            simplePdf(
              'BT /F1 12 Tf 72 700 Td (Cur) Tj (r) Tj (r) Tj (y) Tj ET',
            ),
          ),
          'Currry',
        );
      },
    );

    test('unsichtbarer Text (Tr 3, OCR-Schicht) wird gelesen', () {
      expect(
        extract(
          simplePdf('BT 3 Tr /F1 12 Tf 72 700 Td (Gescannter Text) Tj ET'),
        ),
        'Gescannter Text',
      );
    });

    test(
      'um 90 Grad gedrehter Text (Querformat-Scan) wird in Leserichtung gelesen',
      () {
        const content =
            'BT /F1 12 Tf 0 1 -1 0 486 100 Tm (Erste Zeile) Tj ET BT /F1 12 Tf 0 1 -1 0 500 100 Tm (Zweite Zeile) Tj ET';
        expect(extract(simplePdf(content)), 'Erste Zeile\nZweite Zeile');
      },
    );

    test(
      'kurzer gedrehter Randtext stört den waagerechten Haupttext nicht',
      () {
        final content =
            '${line(72, 700, 'Linsensuppe')}${line(72, 686, '200 g Linsen')}'
            'BT /F1 8 Tf 0 1 -1 0 20 300 Tm (Rezept von Oma) Tj ET';
        final text = extract(simplePdf(content));
        expect(text.startsWith('Linsensuppe\n200 g Linsen'), isTrue);
        expect(text, contains('Rezept von Oma'));
      },
    );

    test('Inline-Bilder (BI/ID/EI) werden übersprungen', () {
      final content =
          'q 10 0 0 10 0 0 cm BI /W 2 /H 2 /CS /G /BPC 8 ID \x01\x02 EI\x03\x04 EI Q\n${line(72, 700, 'Nach dem Bild')}';
      expect(extract(simplePdf(content)), 'Nach dem Bild');
    });

    test('Seitenzahl-Zeilen am Seitenanfang/-ende werden entfernt', () {
      final page =
          '${line(72, 700, 'Rezept')}${line(72, 686, 'Zutaten')}${line(72, 672, '200 g Mehl')}${line(72, 658, 'Backen')}${line(300, 40, 'Seite 1 von 2')}';
      expect(extract(simplePdf(page)), 'Rezept\nZutaten\n200 g Mehl\nBacken');
      final slash =
          '${line(72, 700, 'Rezept')}${line(72, 686, 'Zutaten')}${line(72, 672, '200 g Mehl')}${line(72, 658, 'Backen')}${line(300, 40, '1/2')}';
      expect(extract(simplePdf(slash)), 'Rezept\nZutaten\n200 g Mehl\nBacken');
      // Ein Bruch mitten im Text bleibt erhalten.
      final fraction =
          '${line(72, 700, 'Rezept')}${line(72, 686, '1/2')}${line(72, 672, 'Salz')}${line(72, 658, 'Pfeffer')}${line(72, 644, 'Backen')}';
      expect(
        extract(simplePdf(fraction)),
        'Rezept\n1/2\nSalz\nPfeffer\nBacken',
      );
    });

    test('zwei Textspalten werden nacheinander gelesen (linke zuerst)', () {
      final sb = StringBuffer(line(72, 780, 'Zweispaltiges Rezept'));
      for (var i = 0; i < 8; i++) {
        sb.write(line(72, 740 - i * 14, 'Linke Spalte Zeile ${i + 1} Text'));
        sb.write(line(320, 740 - i * 14, 'Rechte Spalte Zeile ${i + 1} Text'));
      }
      final lines = extract(
        simplePdf(sb.toString()),
      ).split('\n').where((l) => l.isNotEmpty).toList();
      expect(lines.first, 'Zweispaltiges Rezept');
      expect(lines.sublist(1, 9), [
        for (var i = 1; i <= 8; i++) 'Linke Spalte Zeile $i Text',
      ]);
      expect(lines.sublist(9), [
        for (var i = 1; i <= 8; i++) 'Rechte Spalte Zeile $i Text',
      ]);
    });

    test('Tabelle (Menge | Zutat) bleibt zeilenweise zusammen', () {
      final sb = StringBuffer(line(72, 780, 'Zutaten'));
      const rows = <List<String>>[
        ['200 g', 'Mehl'],
        ['3', 'Eier'],
        ['1 l', 'Milch'],
        ['1 Prise', 'Salz'],
        ['2 EL', 'Butter'],
        ['100 g', 'Zucker'],
        ['1 TL', 'Zimt'],
      ];
      for (var i = 0; i < rows.length; i++) {
        sb.write(line(72, 750 - i * 16, rows[i][0]));
        sb.write(line(250, 750 - i * 16, rows[i][1]));
      }
      final lines = extract(
        simplePdf(sb.toString()),
      ).split('\n').where((l) => l.isNotEmpty).toList();
      expect(lines, ['Zutaten', ...rows.map((r) => '${r[0]} ${r[1]}')]);
    });

    test('Überschrift über zwei Spalten trennt Spaltenblöcke', () {
      final sb = StringBuffer(line(72, 800, 'Titel über beide Spalten'));
      for (var i = 0; i < 6; i++) {
        sb.write(line(72, 760 - i * 14, 'Links Absatz Zeile ${i + 1} Text'));
        sb.write(line(320, 760 - i * 14, 'Rechts Absatz Zeile ${i + 1} Text'));
      }
      sb.write(
        line(72, 640, 'Fusszeile über die ganze Breite des Dokuments hinweg'),
      );
      final lines = extract(
        simplePdf(sb.toString()),
      ).split('\n').where((l) => l.isNotEmpty).toList();
      expect(lines.first, 'Titel über beide Spalten');
      expect(
        lines.last,
        'Fusszeile über die ganze Breite des Dokuments hinweg',
      );
      expect(
        lines.indexOf('Links Absatz Zeile 6 Text'),
        lessThan(lines.indexOf('Rechts Absatz Zeile 1 Text')),
      );
    });

    test(
      'Textzeilen ohne erkennbare Spalten (nur wenige Zeilen) bleiben zeilenweise',
      () {
        final content =
            line(72, 700, 'Links') +
            line(300, 700, 'Rechts') +
            line(72, 680, 'Unten links') +
            line(300, 680, 'Unten rechts');
        expect(
          extract(simplePdf(content)),
          'Links Rechts\nUnten links Unten rechts',
        );
      },
    );
  });

  group('Browser-PDFs (Chromium) und Rezeptparser', () {
    const parser = RecipeTextParser();

    test('einspaltiges deutsches Rezept: Umlaute, ½, °C, €, Ligaturen', () {
      final text = extract(fixtureBytes('rezept_de_einspaltig.pdf'));
      expect(text, startsWith('Käsespätzle mit Röstzwiebeln\n'));
      expect(text, contains('ca. 3,50 € pro Portion'));
      expect(text, contains('½ TL Salz'));
      expect(text, contains('3 große Zwiebeln'));
      expect(text, contains('Pfifferlinge nach Belieben'));
      expect(text, contains('feine Ringe'));
      expect(text, contains('bei 180 °C goldbraun rösten.'));
      expect(text, contains('Spätzlepresse'));
      expect(text, isNot(contains('\u{FB01}')));
      expect(text, isNot(contains('\u{FFFD}')));

      final draft = parser.parse(text);
      expect(draft.name, 'Käsespätzle mit Röstzwiebeln');
      expect(draft.yieldAmount, 4);
      expect(draft.durationMinutes, 45);
      expect(draft.ingredients.length, 9);
      expect(draft.ingredients.first.name, 'Mehl');
      expect(draft.ingredients.first.amount, 400);
      expect(draft.ingredients.first.unitId, 'g');
      final salz = draft.ingredients.firstWhere((i) => i.name == 'Salz');
      expect(salz.amount, 0.5);
      expect(salz.unitId, 'tsp');
      expect(
        draft.ingredients.map((i) => i.name),
        containsAll(['Eier', 'Wasser', 'Geriebener Bergkäse', 'Muskat']),
      );
      expect(draft.steps.length, 4);
      expect(draft.steps[0].text, startsWith('Mehl, Eier, Salz und Wasser'));
      expect(draft.steps[0].timerSeconds, 600);
      expect(draft.steps[1].text, contains('etwa 3 Minuten ziehen lassen'));
      expect(draft.steps[1].timerSeconds, 180);
      expect(draft.steps[3].timerSeconds, 900);
    });

    test('englisches Rezept mit Zutatentabelle', () {
      final text = extract(fixtureBytes('rezept_en_tabelle.pdf'));
      expect(text, contains('1 cup all-purpose flour'));
      expect(text, contains('½ tsp salt'));
      expect(text, contains('3 tbsp melted butter'));
      expect(text, contains('350 °F'));

      final draft = parser.parse(text);
      expect(draft.name, 'Fluffy Pancakes');
      expect(draft.yieldAmount, 4);
      expect(draft.durationMinutes, 25);
      expect(draft.ingredients.length, 7);
      expect(draft.ingredients.first.name, 'All-purpose flour');
      expect(draft.ingredients.first.unitId, 'cup');
      expect(draft.ingredients[3].amount, 0.5);
      expect(draft.ingredients[3].unitId, 'tsp');
      expect(draft.steps.length, 4);
      expect(draft.steps[3].timerSeconds, 120);
    });

    test(
      'zweispaltiges Layout: Zutaten und Zubereitung bleiben getrennt lesbar',
      () {
        final text = extract(fixtureBytes('rezept_de_zweispaltig.pdf'));
        expect(
          text.indexOf('Salz und Pfeffer'),
          lessThan(text.indexOf('Zubereitung')),
        );
        expect(text, contains('Currypulver'));
        expect(text, contains('mittlerer'));
        expect(text, isNot(contains('Cur ypulver')));

        final draft = parser.parse(text);
        expect(draft.name, 'Kürbissuppe mit Ingwer');
        expect(draft.yieldAmount, 4);
        expect(draft.durationMinutes, 40);
        expect(
          draft.ingredients.length,
          10,
        ); // "Salz und Pfeffer" ergibt zwei Zutaten
        expect(draft.ingredients.first.name, 'Hokkaido-Kürbis');
        expect(draft.ingredients.first.amount, 800);
        expect(draft.ingredients[2].unitId, 'clove');
        expect(draft.steps.length, 4);
        expect(draft.steps[1].timerSeconds, 180);
        expect(draft.steps[2].timerSeconds, 1200);
        expect(draft.steps[0].text, contains('Würfel schneiden'));
      },
    );

    test('Entwurf aus dem PDF lässt sich in ein Rezept umwandeln', () {
      final draft = parser.parse(
        extract(fixtureBytes('rezept_de_einspaltig.pdf')),
      );
      final recipe = draft.toRecipe();
      expect(recipe.name, 'Käsespätzle mit Röstzwiebeln');
      expect(recipe.ingredients.length, 9);
      expect(recipe.steps.length, 4);
    });

    test('Dateigrösse der Fixtures bleibt klein', () {
      for (final f in Directory(
        'test/fixtures/pdf',
      ).listSync().whereType<File>()) {
        expect(f.lengthSync(), lessThan(100 * 1024), reason: f.path);
      }
    });

    test('beschädigte Kopien der Fixtures werfen nur PdfExtractException', () {
      final rng = math.Random(2026);
      for (final name in <String>[
        'rezept_en_tabelle.pdf',
        'rezept_de_einspaltig.pdf',
      ]) {
        final original = fixtureBytes(name);
        for (var round = 0; round < 12; round++) {
          final bytes = Uint8List.fromList(original);
          for (var k = 0; k < 20; k++) {
            bytes[rng.nextInt(bytes.length)] = rng.nextInt(256);
          }
          final data = round.isEven
              ? bytes
              : Uint8List.sublistView(
                  bytes,
                  0,
                  bytes.length * (30 + rng.nextInt(60)) ~/ 100,
                );
          try {
            PdfTextExtractor.extract(data);
          } on PdfExtractException {
            // erlaubt
          }
        }
      }
    });
  });

  group('Leistung', () {
    test('20 Seiten Fliesstext in unter einer Sekunde', () {
      final pdf = Pdf()
        ..obj(1, '<< /Type /Catalog /Pages 2 0 R >>')
        ..obj(5, helvetica);
      final kids = <String>[];
      for (var p = 0; p < 20; p++) {
        final sb = StringBuffer();
        for (var i = 0; i < 45; i++) {
          sb.write(
            'BT /F1 11 Tf 72 ${800 - i * 16} Td [(Zeile $i auf Seite $p: Mehl und Zucker) -300 (werden mit Butter) -300 (verr\\374hrt, bis ein Teig entsteht.)] TJ ET\n',
          );
        }
        final pageId = 10 + p * 2;
        kids.add('$pageId 0 R');
        pdf
          ..obj(
            pageId,
            '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 5 0 R >> >> /Contents ${pageId + 1} 0 R >>',
          )
          ..stream(
            pageId + 1,
            '/Filter /FlateDecode',
            zlib.encode(latin1.encode(sb.toString())),
          );
      }
      pdf.obj(2, '<< /Type /Pages /Kids [${kids.join(' ')}] /Count 20 >>');
      final bytes = pdf.build();
      final sw = Stopwatch()..start();
      final text = extract(bytes);
      sw.stop();
      expect(text.split('\n').where((l) => l.isNotEmpty).length, 20 * 45);
      expect(
        text,
        contains(
          'Zeile 44 auf Seite 19: Mehl und Zucker werden mit Butter verrührt, bis ein Teig entsteht.',
        ),
      );
      expect(sw.elapsedMilliseconds, lessThan(1000));
    });
  });
}
