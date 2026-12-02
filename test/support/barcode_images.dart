import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing_lib/zxing.dart' as zx;

/// Zeichnet den Strichcode auf eine "Packung" (gelbe Fläche mit weißem Etikett)
/// und liefert ein JPEG, wie es die Kamera-App liefern könnte.
Uint8List barcodePhoto(
  String code, {
  zx.BarcodeFormat format = zx.BarcodeFormat.ean13,
  int width = 2000,
  int height = 1500,
  int barcodeWidth = 480,
  int left = 1300,
  int top = 900,
  num rotate = 0,
  bool quarterTurn = false,
}) {
  final matrix = zx.MultiFormatWriter().encode(code, format, barcodeWidth, 160);
  final canvas = img.Image(width: width, height: height, numChannels: 3);
  img.fill(canvas, color: img.ColorRgb8(236, 226, 170));
  // Weißes Etikett mit Ruhezone, darauf der Strichcode.
  img.fillRect(
    canvas,
    x1: left - 40,
    y1: top - 30,
    x2: left + matrix.width + 40,
    y2: top + matrix.height + 30,
    color: img.ColorRgb8(255, 255, 255),
  );
  for (var x = 0; x < matrix.width; x++) {
    for (var y = 0; y < matrix.height; y++) {
      if (matrix.get(x, y)) {
        canvas.setPixelRgb(left + x, top + y, 20, 20, 20);
      }
    }
  }
  var result = canvas;
  if (quarterTurn) result = img.copyRotate(result, angle: 90);
  if (rotate != 0) {
    result = img.copyRotate(
      result,
      angle: rotate,
      interpolation: img.Interpolation.linear,
    );
  }
  return Uint8List.fromList(img.encodeJpg(result, quality: 85));
}
