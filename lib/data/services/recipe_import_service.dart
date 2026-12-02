import 'dart:async';
import 'dart:typed_data';

import '../../core/background.dart';
import '../../domain/importing/html_recipe_parser.dart';
import '../../domain/importing/pdf_text_extractor.dart';
import '../../domain/importing/recipe_draft.dart';
import '../../domain/importing/recipe_text_parser.dart';
import '../images/image_processing.dart';
import '../storage_exception.dart';
import 'ocr_engine.dart';
import 'web_fetcher.dart';

enum ImportErrorCode {
  /// Kein verwertbarer Text.
  empty,
  pdfEncrypted,
  pdfNoText,
  pdfInvalid,
  ocrUnavailable,
  ocrFailed,
  ocrNoText,

  /// Im Foto steht kein lesbarer Strichcode (Produkt-Import).
  noBarcode,
}

class ImportException implements Exception {
  const ImportException(this.code);

  final ImportErrorCode code;

  @override
  String toString() => 'ImportException($code)';
}

class _TextParseRequest {
  const _TextParseRequest(this.text, this.source);

  final String text;
  final String? source;
}

RecipeDraft _parseTextTask(_TextParseRequest request) {
  if (HtmlRecipeParser.looksLikeHtml(request.text)) {
    return const HtmlRecipeParser().parse(
      request.text,
      sourceUrl: request.source,
    );
  }
  return const RecipeTextParser().parse(request.text, source: request.source);
}

RecipeDraft _parseHtmlTask(_TextParseRequest request) =>
    const HtmlRecipeParser().parse(request.text, sourceUrl: request.source);

String _pdfTask(Uint8List bytes) => PdfTextExtractor.extract(bytes);

ProcessedImage _ocrPrepTask(Uint8List bytes) =>
    processImageSync(ImageProcessingRequest(bytes, maxSide: 2600, quality: 92));

/// Erzeugt aus Text, PDF, Weblink und Foto einen bearbeitbaren
/// [RecipeDraft]. Das Ergebnis wird nie ungeprüft gespeichert: der Benutzer
/// kontrolliert es im Rezept-Editor.
class RecipeImportService {
  RecipeImportService({
    required WebFetcher web,
    required OcrEngine ocr,
    BackgroundRunner runner = isolateRunner,
  }) : _web = web,
       _ocr = ocr,
       _runner = runner;

  final WebFetcher _web;
  final OcrEngine _ocr;
  final BackgroundRunner _runner;

  /// Ob die Texterkennung auf diesem Gerät bereitsteht.
  Future<bool> get ocrAvailable => _ocr.isAvailable();

  /// Eingefügter Text (auch kopiertes HTML wird erkannt).
  Future<RecipeDraft> fromText(String text, {String? source}) async {
    if (text.trim().isEmpty) throw const ImportException(ImportErrorCode.empty);
    return _runner<_TextParseRequest, RecipeDraft>(
      _parseTextTask,
      _TextParseRequest(text, source),
    );
  }

  /// PDF-Datei mit Textebene. Gescannte PDFs ohne Text liefern
  /// [ImportErrorCode.pdfNoText]; die Oberfläche bietet dann den Foto-Import an.
  Future<RecipeDraft> fromPdf(Uint8List bytes, {String? fileName}) async {
    final String text;
    try {
      text = await _runner<Uint8List, String>(_pdfTask, bytes);
    } on PdfExtractException catch (e) {
      throw ImportException(switch (e.code) {
        PdfExtractError.encrypted => ImportErrorCode.pdfEncrypted,
        PdfExtractError.noText => ImportErrorCode.pdfNoText,
        _ => ImportErrorCode.pdfInvalid,
      });
    }
    if (text.trim().isEmpty) {
      throw const ImportException(ImportErrorCode.pdfNoText);
    }
    final draft = await fromText(text, source: fileName);
    return _withWarning(draft, ImportWarningCode.partialExtraction);
  }

  /// Lädt die Webseite (nur auf ausdrückliche Anforderung) und liest das Rezept.
  /// Wirft [WebFetchException], wenn kein Netz besteht oder die Seite nicht
  /// geladen werden kann.
  Future<RecipeDraft> fromUrl(String url) async {
    final html = await _web.fetchHtml(url);
    final uri = HttpWebFetcher.parseUrl(url);
    return _runner<_TextParseRequest, RecipeDraft>(
      _parseHtmlTask,
      _TextParseRequest(html, uri?.toString() ?? url),
    );
  }

  /// Foto eines Rezepts: lokale Texterkennung, danach wie Text.
  Future<RecipeDraft> fromPhoto(Uint8List imageBytes) async {
    if (!await _ocr.isAvailable()) {
      throw const ImportException(ImportErrorCode.ocrUnavailable);
    }
    final ProcessedImage prepared;
    try {
      prepared = await _runner<Uint8List, ProcessedImage>(
        _ocrPrepTask,
        imageBytes,
      );
    } on StorageException {
      throw const ImportException(ImportErrorCode.ocrFailed);
    }
    final String text;
    try {
      text = await _ocr.recognize(prepared.bytes);
    } on OcrException catch (e) {
      throw ImportException(
        e.code == OcrErrorCode.unavailable
            ? ImportErrorCode.ocrUnavailable
            : ImportErrorCode.ocrFailed,
      );
    }
    if (text.trim().isEmpty) {
      throw const ImportException(ImportErrorCode.ocrNoText);
    }
    final draft = await fromText(text);
    return _withWarning(draft, ImportWarningCode.partialExtraction);
  }

  RecipeDraft _withWarning(RecipeDraft draft, ImportWarningCode code) {
    if (draft.warnings.any((w) => w.code == code)) return draft;
    return draft.copyWith(
      warnings: <ImportWarning>[...draft.warnings, ImportWarning(code)],
    );
  }
}
