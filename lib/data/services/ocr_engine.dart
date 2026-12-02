import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum OcrErrorCode {
  /// Die Texterkennung ist auf diesem Gerät nicht verfügbar.
  unavailable,

  /// Die Erkennung ist fehlgeschlagen (Bild unlesbar, Modell fehlt …).
  failed,
}

class OcrException implements Exception {
  const OcrException(this.code, {this.details});

  final OcrErrorCode code;
  final String? details;

  @override
  String toString() =>
      'OcrException($code${details == null ? '' : ', $details'})';
}

/// Texterkennung für Fotos von Rezepten – vollständig auf dem Gerät.
abstract interface class OcrEngine {
  Future<bool> isAvailable();

  /// Erkennt Text im (bereits verkleinerten) Bild. [language]: `deu`, `eng`
  /// oder `deu+eng`.
  Future<String> recognize(Uint8List imageBytes, {String language = 'deu+eng'});
}

/// Tesseract über einen Android-MethodChannel (siehe `OcrChannel.kt`).
class MethodChannelOcrEngine implements OcrEngine {
  MethodChannelOcrEngine({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'de.nexart.nexart_cook/ocr';

  final MethodChannel _channel;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String> recognize(
    Uint8List imageBytes, {
    String language = 'deu+eng',
  }) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'ocr'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, 'scan.jpg'));
    try {
      await file.writeAsBytes(imageBytes, flush: true);
      final text = await _channel.invokeMethod<String>(
        'recognize',
        <String, Object?>{'imagePath': file.path, 'language': language},
      );
      return text ?? '';
    } on MissingPluginException {
      throw const OcrException(OcrErrorCode.unavailable);
    } on PlatformException catch (e) {
      throw OcrException(
        OcrErrorCode.failed,
        details: '${e.code}: ${e.message}',
      );
    } finally {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // Temporäre Datei bleibt höchstens bis zum nächsten Systemaufräumen.
      }
    }
  }
}
