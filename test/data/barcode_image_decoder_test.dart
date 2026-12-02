import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexart_cook/data/images/barcode_image_decoder.dart';
import 'package:zxing_lib/zxing.dart' as zx;

import '../support/barcode_images.dart';

const String _ean13 = '4006381333931';
const String _ean8 = '96385074';

void main() {
  group('BarcodeImageDecoder', () {
    test('EAN-13 auf dem Foto einer Packung', () {
      expect(BarcodeImageDecoder.decode(barcodePhoto(_ean13)), _ean13);
    });

    test('EAN-8', () {
      expect(
        BarcodeImageDecoder.decode(
          barcodePhoto(_ean8, format: zx.BarcodeFormat.ean8, barcodeWidth: 330),
        ),
        _ean8,
      );
    });

    test('Packung um eine Vierteldrehung gedreht', () {
      expect(
        BarcodeImageDecoder.decode(barcodePhoto(_ean13, quarterTurn: true)),
        _ean13,
      );
    });

    test('leicht schief fotografiert', () {
      expect(
        BarcodeImageDecoder.decode(barcodePhoto(_ean13, rotate: 6)),
        _ean13,
      );
    });

    test('kleiner Strichcode auf großem Foto (hohe Auflösung)', () {
      expect(
        BarcodeImageDecoder.decode(
          barcodePhoto(
            _ean13,
            width: 3000,
            height: 2250,
            barcodeWidth: 420,
            left: 2000,
            top: 1500,
          ),
        ),
        _ean13,
      );
    });

    test('Foto ohne Strichcode, kein Bild und leere Eingabe: null', () {
      final blank = img.Image(width: 800, height: 600, numChannels: 3);
      img.fill(blank, color: img.ColorRgb8(240, 240, 240));
      expect(
        BarcodeImageDecoder.decode(
          Uint8List.fromList(img.encodeJpg(blank, quality: 80)),
        ),
        isNull,
      );
      expect(
        BarcodeImageDecoder.decode(Uint8List.fromList(<int>[1, 2, 3, 4])),
        isNull,
      );
      expect(BarcodeImageDecoder.decode(Uint8List(0)), isNull);
    });
  });
}
