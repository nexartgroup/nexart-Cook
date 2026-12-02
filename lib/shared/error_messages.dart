import 'dart:io';

import 'package:flutter/widgets.dart';

import '../core/json_utils.dart';
import '../data/services/bring_api.dart';
import '../data/services/commons_search.dart';
import '../data/services/image_fetcher.dart';
import '../data/services/ocr_engine.dart';
import '../data/services/platform_services.dart';
import '../data/services/product_lookup.dart';
import '../data/services/recipe_import_service.dart';
import '../data/services/web_fetcher.dart';
import '../data/storage_exception.dart';
import '../domain/backup/backup_exception.dart';
import '../domain/exchange/recipe_exchange.dart';
import '../domain/importing/pdf_text_extractor.dart';
import '../state/recipe_controller.dart';
import 'formatting.dart';

/// Übersetzt einen Fehler in eine verständliche, lokalisierte Meldung.
/// Technische Details (SQL, Pfade, Stacktraces) erreichen den Benutzer nie.
String errorMessage(BuildContext context, Object error) {
  final l10n = context.l10n;
  return switch (error) {
    BackupException(:final code) => switch (code) {
      BackupErrorCode.unreadable => l10n.errorBackupUnreadable,
      BackupErrorCode.notABackup => l10n.errorBackupNotABackup,
      BackupErrorCode.unsupportedVersion => l10n.errorBackupUnsupportedVersion,
      BackupErrorCode.passwordRequired => l10n.errorBackupPasswordRequired,
      BackupErrorCode.wrongPassword => l10n.errorBackupWrongPassword,
      BackupErrorCode.invalidData => l10n.errorBackupInvalidData,
    },
    StorageException(:final code) => switch (code) {
      StorageErrorCode.diskFull => l10n.errorStorageFull,
      StorageErrorCode.databaseTooNew => l10n.errorDatabaseTooNew,
      StorageErrorCode.openFailed => l10n.errorDatabaseOpen,
      StorageErrorCode.imageFailed => l10n.errorImage,
      StorageErrorCode.operationFailed => l10n.errorStorage,
    },
    ExchangeException(:final code) => switch (code) {
      ExchangeErrorCode.unreadable => l10n.errorExchangeUnreadable,
      ExchangeErrorCode.notARecipeFile => l10n.errorExchangeNotARecipeFile,
      ExchangeErrorCode.unsupportedVersion =>
        l10n.errorExchangeUnsupportedVersion,
      ExchangeErrorCode.encrypted => l10n.errorExchangeEncrypted,
    },
    WebFetchException(:final error, :final statusCode) => switch (error) {
      WebFetchError.offline => l10n.errorWebOffline,
      WebFetchError.timeout => l10n.errorWebTimeout,
      WebFetchError.invalidUrl => l10n.errorWebInvalidUrl,
      WebFetchError.httpError => l10n.errorWebHttp(statusCode ?? 0),
      WebFetchError.tooLarge => l10n.errorWebTooLarge,
      WebFetchError.notHtml => l10n.errorWebNotHtml,
      WebFetchError.secureConnectionFailed => l10n.errorWebSecure,
    },
    BringException(:final error, :final statusCode) => switch (error) {
      BringError.invalidCredentials => l10n.bringErrorInvalidCredentials,
      BringError.invalidEmail => l10n.bringErrorInvalidEmail,
      BringError.authExpired => l10n.bringErrorAuthExpired,
      BringError.offline => l10n.bringErrorOffline,
      BringError.timeout => l10n.bringErrorTimeout,
      BringError.secureConnectionFailed => l10n.bringErrorSecure,
      BringError.rateLimited => l10n.bringErrorRateLimited,
      BringError.serverError => l10n.bringErrorServer,
      BringError.unexpectedResponse =>
        statusCode == null
            ? l10n.bringErrorUnexpected
            : l10n.bringErrorUnexpectedCode(statusCode),
    },
    ProductLookupException(:final error) => switch (error) {
      ProductLookupError.invalidBarcode => l10n.productErrorInvalidBarcode,
      ProductLookupError.offline => l10n.productErrorOffline,
      ProductLookupError.timeout => l10n.productErrorTimeout,
      ProductLookupError.secureConnectionFailed => l10n.productErrorSecure,
      ProductLookupError.rateLimited => l10n.productErrorRateLimited,
      ProductLookupError.serverError => l10n.productErrorServer,
      ProductLookupError.unexpectedResponse => l10n.productErrorUnexpected,
    },
    PhotoSearchException(:final error) => switch (error) {
      PhotoSearchError.offline => l10n.onlineErrorCommonsOffline,
      PhotoSearchError.timeout => l10n.onlineErrorCommonsTimeout,
      PhotoSearchError.secureConnectionFailed => l10n.onlineErrorCommonsSecure,
      PhotoSearchError.rateLimited => l10n.onlineErrorCommonsBusy,
      PhotoSearchError.serverError ||
      PhotoSearchError.unexpectedResponse => l10n.onlineErrorCommons,
    },
    ImageFetchException(:final offline) =>
      offline ? l10n.onlineErrorPhotoOffline : l10n.onlineErrorPhoto,
    ImportException(:final code) => switch (code) {
      ImportErrorCode.empty => l10n.errorImportEmpty,
      ImportErrorCode.pdfEncrypted => l10n.errorPdfEncrypted,
      ImportErrorCode.pdfNoText => l10n.errorPdfNoText,
      ImportErrorCode.pdfInvalid => l10n.errorPdfInvalid,
      ImportErrorCode.ocrUnavailable => l10n.errorOcrUnavailable,
      ImportErrorCode.ocrFailed => l10n.errorOcrFailed,
      ImportErrorCode.ocrNoText => l10n.errorOcrNoText,
      ImportErrorCode.noBarcode => l10n.productErrorNoBarcode,
    },
    OcrException(:final code) =>
      code == OcrErrorCode.unavailable
          ? l10n.errorOcrUnavailable
          : l10n.errorOcrFailed,
    PdfExtractException(:final code) => switch (code) {
      PdfExtractError.encrypted => l10n.errorPdfEncrypted,
      PdfExtractError.noText => l10n.errorPdfNoText,
      _ => l10n.errorPdfInvalid,
    },
    RecipeInvalidException() => l10n.errorRecipeInvalid,
    DataFormatException() => l10n.errorFileRead,
    FileSystemException(:final message) =>
      message == PlatformFileService.fileTooLargeMessage
          ? l10n.errorFileTooLarge
          : l10n.errorFileRead,
    _ => l10n.errorGeneric,
  };
}
