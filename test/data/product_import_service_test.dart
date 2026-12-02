import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexart_cook/core/background.dart';
import 'package:nexart_cook/data/services/ocr_engine.dart';
import 'package:nexart_cook/data/services/product_import_service.dart';
import 'package:nexart_cook/data/services/product_lookup.dart';
import 'package:nexart_cook/data/services/recipe_import_service.dart';
import 'package:nexart_cook/data/storage_exception.dart';
import 'package:nexart_cook/domain/products/product_info.dart';
import '../support/barcode_images.dart';
import '../support/fakes.dart';

const String _code = '4006381333931';

Uint8List _photoWithBarcode() =>
    barcodePhoto(_code, width: 1600, height: 1200, left: 1000, top: 800);

Uint8List _blank() =>
    Uint8List.fromList(img.encodePng(img.Image(width: 40, height: 40)));

ProductImportService _service(FakeOcrEngine ocr, {FakeProductLookup? lookup}) =>
    ProductImportService(
      lookup: lookup ?? FakeProductLookup(),
      ocr: ocr,
      runner: inlineRunner,
    );

Future<ImportErrorCode> _errorOf(Future<Object?> future) async {
  try {
    await future;
  } on ImportException catch (e) {
    return e.code;
  }
  fail('Es wurde keine ImportException geworfen.');
}

void main() {
  test('liest Text und Strichcode aus demselben Foto', () async {
    final ocr = FakeOcrEngine()..text = 'Zubereitung\n1. Rühren.';
    final photo = await _service(ocr).readPhoto(_photoWithBarcode());
    expect(photo.text, contains('Zubereitung'));
    expect(photo.barcode, _code);
    expect(ocr.calls, 1);
  });

  test('ohne Strichcode im Bild gelten die Ziffern aus dem Text', () async {
    final ocr = FakeOcrEngine()..text = 'Nestlé\nEAN 4 006381 333931\n';
    final photo = await _service(ocr).readPhoto(_blank());
    expect(photo.barcode, _code);
    expect(photo.text, contains('Nestlé'));
  });

  test('Text ohne Strichcode', () async {
    final ocr = FakeOcrEngine()..text = 'nur Text';
    final photo = await _service(ocr).readPhoto(_blank());
    expect(photo.barcode, isNull);
    expect(photo.text, 'nur Text');
  });

  test(
    'der Strichcode genügt, auch wenn die Texterkennung nichts liefert',
    () async {
      final ocr = FakeOcrEngine()..text = '';
      final photo = await _service(ocr).readPhoto(_photoWithBarcode());
      expect(photo.barcode, _code);
      expect(photo.text, isEmpty);
    },
  );

  test(
    'Strichcode im Bild trotz fehlender oder fehlgeschlagener Texterkennung',
    () async {
      final unavailable = FakeOcrEngine()..available = false;
      expect(
        (await _service(unavailable).readPhoto(_photoWithBarcode())).barcode,
        _code,
      );
      final failing = FakeOcrEngine()
        ..error = const OcrException(OcrErrorCode.failed);
      expect(
        (await _service(failing).readPhoto(_photoWithBarcode())).barcode,
        _code,
      );
    },
  );

  test('weder Text noch Strichcode: der Grund wird gemeldet', () async {
    expect(
      await _errorOf(
        _service(FakeOcrEngine()..text = '  ').readPhoto(_blank()),
      ),
      ImportErrorCode.ocrNoText,
    );
    expect(
      await _errorOf(
        _service(FakeOcrEngine()..available = false).readPhoto(_blank()),
      ),
      ImportErrorCode.ocrUnavailable,
    );
    expect(
      await _errorOf(
        _service(
          FakeOcrEngine()..error = const OcrException(OcrErrorCode.unavailable),
        ).readPhoto(_blank()),
      ),
      ImportErrorCode.ocrUnavailable,
    );
    expect(
      await _errorOf(
        _service(
          FakeOcrEngine()..error = const OcrException(OcrErrorCode.failed),
        ).readPhoto(_blank()),
      ),
      ImportErrorCode.ocrFailed,
    );
  });

  test('kein Bild: Fehler statt Absturz', () async {
    expect(
      await _errorOf(
        _service(FakeOcrEngine()).readPhoto(Uint8List.fromList(<int>[1, 2, 3])),
      ),
      ImportErrorCode.ocrFailed,
    );
  });

  group('readBarcode', () {
    test(
      'liest die Streifen im Bild, ohne die Texterkennung zu brauchen',
      () async {
        final ocr = FakeOcrEngine();
        expect(await _service(ocr).readBarcode(_photoWithBarcode()), _code);
        expect(ocr.calls, 0);
      },
    );

    test(
      'Ziffern unter dem Strichcode, wenn die Streifen nicht lesbar sind',
      () async {
        final ocr = FakeOcrEngine()..text = 'EAN 4 006381 333931';
        expect(await _service(ocr).readBarcode(_blank()), _code);
        expect(ocr.calls, 1);
      },
    );

    test(
      'nichts Lesbares: noBarcode, auch ohne oder mit defekter Texterkennung',
      () async {
        expect(
          await _errorOf(
            _service(
              FakeOcrEngine()..text = 'Nettogewicht 250 g',
            ).readBarcode(_blank()),
          ),
          ImportErrorCode.noBarcode,
        );
        expect(
          await _errorOf(
            _service(FakeOcrEngine()..available = false).readBarcode(_blank()),
          ),
          ImportErrorCode.noBarcode,
        );
        expect(
          await _errorOf(
            _service(
              FakeOcrEngine()..error = const OcrException(OcrErrorCode.failed),
            ).readBarcode(_blank()),
          ),
          ImportErrorCode.noBarcode,
        );
      },
    );

    test('eine Datei, die kein Bild ist, wird als solche gemeldet', () async {
      expect(
        _service(FakeOcrEngine()).readBarcode(Uint8List.fromList(<int>[1, 2])),
        throwsA(isA<StorageException>()),
      );
    });
  });

  test('lookup reicht an die Datenbank durch', () async {
    final lookup = FakeProductLookup()
      ..products[_code] = const ProductInfo(barcode: _code, name: 'Fix');
    final service = _service(FakeOcrEngine(), lookup: lookup);
    expect((await service.lookup(_code))!.name, 'Fix');
    expect(await service.lookup('96385074'), isNull);
    expect(lookup.requested, <String>[_code, '96385074']);
    lookup.error = const ProductLookupException(ProductLookupError.offline);
    expect(service.lookup(_code), throwsA(isA<ProductLookupException>()));
  });

  test('ocrAvailable folgt der Texterkennung', () async {
    final ocr = FakeOcrEngine();
    expect(await _service(ocr).ocrAvailable, isTrue);
    ocr.available = false;
    expect(await _service(ocr).ocrAvailable, isFalse);
  });
}
