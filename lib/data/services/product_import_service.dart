import 'dart:async';
import 'dart:typed_data';

import '../../core/background.dart';
import '../../domain/products/barcode.dart';
import '../../domain/products/product_info.dart';
import '../images/barcode_image_decoder.dart';
import '../images/image_processing.dart';
import '../storage_exception.dart';
import 'ocr_engine.dart';
import 'product_lookup.dart';
import 'recipe_import_service.dart';

/// Was ein Foto von einer Verpackung ergibt: der erkannte Text und, falls
/// lesbar, die Nummer des Strichcodes.
class ProductPhoto {
  const ProductPhoto({required this.text, this.barcode});

  final String text;

  /// Gültige Nummer, gelesen aus dem Strichcode im Bild oder aus den Ziffern
  /// darunter.
  final String? barcode;
}

ProcessedImage _prepareTask(Uint8List bytes) =>
    processImageSync(ImageProcessingRequest(bytes, maxSide: 2600, quality: 92));

String? _decodeBarcodeTask(Uint8List bytes) =>
    BarcodeImageDecoder.decode(bytes);

/// Alles rund um den Produkt-Import: Fotos von Verpackungen lesen (Text und
/// Strichcode, beides auf dem Gerät) und Produkte über den Strichcode
/// nachschlagen.
class ProductImportService {
  ProductImportService({
    required ProductLookup lookup,
    required OcrEngine ocr,
    BackgroundRunner runner = isolateRunner,
  }) : _lookup = lookup,
       _ocr = ocr,
       _runner = runner;

  final ProductLookup _lookup;
  final OcrEngine _ocr;
  final BackgroundRunner _runner;

  /// Ob die Texterkennung auf diesem Gerät bereitsteht.
  Future<bool> get ocrAvailable => _ocr.isAvailable();

  /// Schlägt den Strichcode nach (Internet; nur die Nummer wird gesendet).
  /// `null`, wenn die Datenbank das Produkt nicht kennt. Wirft
  /// [ProductLookupException].
  Future<ProductInfo?> lookup(String barcode) => _lookup.lookup(barcode);

  /// Liest die Nummer des Strichcodes aus einem Foto, das nur den Strichcode
  /// zeigt: zuerst die Streifen im Bild, dann die Ziffern darunter per
  /// Texterkennung. Wirft [ImportException] mit [ImportErrorCode.noBarcode],
  /// wenn nichts Gültiges lesbar ist, und [StorageException], wenn die Datei
  /// kein Bild ist.
  Future<String> readBarcode(Uint8List imageBytes) async {
    final prepared = await _runner<Uint8List, ProcessedImage>(
      _prepareTask,
      imageBytes,
    );
    final code = await _runner<Uint8List, String?>(
      _decodeBarcodeTask,
      prepared.bytes,
    );
    if (code != null) return code;
    if (await _ocr.isAvailable()) {
      try {
        final candidates = Barcode.findAll(
          await _ocr.recognize(prepared.bytes, language: 'eng'),
        );
        if (candidates.isNotEmpty) return candidates.first;
      } on OcrException {
        // Ohne Texterkennung bleibt es beim "nicht gefunden".
      }
    }
    throw const ImportException(ImportErrorCode.noBarcode);
  }

  /// Liest ein Foto: Text per lokaler Texterkennung und den Strichcode. Der
  /// Strichcode wird im Bild gesucht und, falls dort nicht lesbar, in den
  /// Ziffern des erkannten Textes. Fehlt beides, wird [ImportException] mit dem
  /// Grund geworfen.
  Future<ProductPhoto> readPhoto(Uint8List imageBytes) async {
    final ProcessedImage prepared;
    try {
      prepared = await _runner<Uint8List, ProcessedImage>(
        _prepareTask,
        imageBytes,
      );
    } on StorageException {
      throw const ImportException(ImportErrorCode.ocrFailed);
    }
    // Läuft parallel zur Texterkennung; ein Fehler heißt nur "kein Strichcode".
    final barcodeInImage = _runner<Uint8List, String?>(
      _decodeBarcodeTask,
      prepared.bytes,
    ).then<String?>((code) => code, onError: (Object _) => null);

    var text = '';
    ImportErrorCode? problem;
    if (await _ocr.isAvailable()) {
      try {
        text = await _ocr.recognize(prepared.bytes);
      } on OcrException catch (e) {
        problem = e.code == OcrErrorCode.unavailable
            ? ImportErrorCode.ocrUnavailable
            : ImportErrorCode.ocrFailed;
      }
    } else {
      problem = ImportErrorCode.ocrUnavailable;
    }

    var barcode = await barcodeInImage;
    if (barcode == null) {
      final candidates = Barcode.findAll(text);
      barcode = candidates.isEmpty ? null : candidates.first;
    }
    if (text.trim().isEmpty && barcode == null) {
      throw ImportException(problem ?? ImportErrorCode.ocrNoText);
    }
    return ProductPhoto(text: text, barcode: barcode);
  }
}
