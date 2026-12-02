import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing_lib/common.dart';
import 'package:zxing_lib/zxing.dart';

import '../../domain/products/barcode.dart';

/// Liest den Strichcode (EAN-13, EAN-8, UPC-A) aus einem Foto. Das passiert
/// vollständig in Dart: ohne Netz und ohne Kamera-Zugriff, nur auf einem Bild,
/// das der Benutzer gewählt hat. Läuft synchron und ist für `compute` gedacht.
///
/// Probiert mehrere Größen und beide Ausrichtungen, weil ein Strichcode auf dem
/// Foto einer ganzen Packung nur einen kleinen Teil des Bildes einnimmt und
/// die Packung gedreht fotografiert sein kann.
abstract final class BarcodeImageDecoder {
  /// Längste Bildseite je Versuch (nie größer als das Foto selbst).
  static const List<int> _sides = <int>[1600, 1000, 2400, 700];

  static const DecodeHint _hint = DecodeHint(
    possibleFormats: <BarcodeFormat>[
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
    ],
    tryHarder: true,
  );

  /// Gültige Nummer im Bild oder `null`.
  static String? decode(Uint8List imageBytes) {
    img.Image? decoded;
    try {
      decoded = img.decodeImage(imageBytes);
    } catch (_) {
      decoded = null;
    }
    if (decoded == null) return null;
    final base = img.bakeOrientation(decoded);
    final longest = math.max(base.width, base.height);
    final tried = <int>{};
    for (final side in _sides) {
      final target = math.min(side, longest);
      if (!tried.add(target)) continue;
      final image = target == longest
          ? base
          : (base.width >= base.height
                ? img.copyResize(
                    base,
                    width: target,
                    interpolation: img.Interpolation.average,
                  )
                : img.copyResize(
                    base,
                    height: target,
                    interpolation: img.Interpolation.average,
                  ));
      final gray = _luminance(image);
      final found =
          _attempt(gray, image.width, image.height) ??
          _attempt(
            _rotate(gray, image.width, image.height),
            image.height,
            image.width,
          );
      if (found != null) return found;
    }
    return null;
  }

  static String? _attempt(Uint8List luminance, int width, int height) {
    final source = RGBLuminanceSource.orig(width, height, luminance);
    for (final bitmap in <BinaryBitmap>[
      BinaryBitmap(HybridBinarizer(source)),
      BinaryBitmap(GlobalHistogramBinarizer(source)),
    ]) {
      try {
        final result = MultiFormatReader().decode(bitmap, _hint);
        final code = Barcode.normalize(result.text);
        if (code != null) return code;
      } catch (_) {
        // Nichts gefunden (NotFound, Prüfsumme, Format) – nächster Versuch.
      }
    }
    return null;
  }

  /// Helligkeit je Pixel (grünbetont wie in ZXing).
  static Uint8List _luminance(img.Image image) {
    final rgb = image
        .convert(format: img.Format.uint8, numChannels: 3)
        .getBytes(order: img.ChannelOrder.rgb);
    final out = Uint8List(image.width * image.height);
    for (var i = 0, p = 0; i < out.length; i++, p += 3) {
      out[i] = (rgb[p] + (rgb[p + 1] << 1) + rgb[p + 2]) >> 2;
    }
    return out;
  }

  /// Um 90° im Uhrzeigersinn gedreht (Breite und Höhe tauschen).
  static Uint8List _rotate(Uint8List source, int width, int height) {
    final out = Uint8List(source.length);
    for (var y = 0; y < height; y++) {
      final row = y * width;
      for (var x = 0; x < width; x++) {
        out[x * height + (height - 1 - y)] = source[row + x];
      }
    }
    return out;
  }
}
