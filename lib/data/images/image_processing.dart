import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../storage_exception.dart';

/// Ergebnis der Bildaufbereitung.
class ProcessedImage {
  const ProcessedImage({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

/// Parameter für die Aufbereitung (isolate-tauglich: nur einfache Werte).
class ImageProcessingRequest {
  const ImageProcessingRequest(
    this.bytes, {
    this.maxSide = 1600,
    this.quality = 82,
  });

  final Uint8List bytes;
  final int maxSide;
  final int quality;
}

/// Dekodiert ein Bild, korrigiert die EXIF-Ausrichtung, verkleinert es auf
/// höchstens [ImageProcessingRequest.maxSide] Pixel an der längsten Seite und
/// kodiert es als JPEG. Läuft synchron und ist für `compute` gedacht.
ProcessedImage processImageSync(ImageProcessingRequest request) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(request.bytes);
  } catch (_) {
    // Beschädigte Dateien lassen den Dekoder teils mit RangeError & Co.
    // scheitern; für den Benutzer ist das schlicht ein unlesbares Bild.
    decoded = null;
  }
  if (decoded == null) {
    throw const StorageException(
      StorageErrorCode.imageFailed,
      details: 'Bild nicht lesbar',
    );
  }
  var image = img.bakeOrientation(decoded);
  final longest = image.width > image.height ? image.width : image.height;
  if (longest > request.maxSide) {
    image = image.width >= image.height
        ? img.copyResize(
            image,
            width: request.maxSide,
            interpolation: img.Interpolation.average,
          )
        : img.copyResize(
            image,
            height: request.maxSide,
            interpolation: img.Interpolation.average,
          );
  }
  // Transparenz auf Weiß flachrechnen, damit JPEG keine schwarzen Flächen bekommt.
  if (image.hasAlpha) {
    final background = img.Image(
      width: image.width,
      height: image.height,
      numChannels: 3,
    );
    img.fill(background, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(background, image);
    image = background;
  }
  final jpeg = Uint8List.fromList(
    img.encodeJpg(image, quality: request.quality),
  );
  return ProcessedImage(bytes: jpeg, width: image.width, height: image.height);
}
