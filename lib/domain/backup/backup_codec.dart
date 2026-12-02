import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../core/json_utils.dart';
import 'backup_crypto.dart';
import 'backup_data.dart';
import 'backup_exception.dart';
import 'backup_migrations.dart';
import 'backup_validator.dart';

/// Äußerer Behälter einer Backup-Datei.
enum BackupContainer { json, gzip, encrypted, unknown }

/// Serialisierung, Kompression, Verschlüsselung und Erkennung von Backups.
///
/// Erkennung erfolgt ausschließlich am INHALT (Magic Bytes), nicht an der
/// Dateiendung.
class BackupCodec {
  const BackupCodec({
    this.crypto = const BackupCrypto(),
    this.migrator = const BackupMigrator(),
    this.validator = const BackupValidator(),
  });

  static const String formatName = 'nexartcook-backup';
  static const String appName = 'neXart cook';
  static const String jsonFileName = 'nexartcook-backup.json';
  static const String gzipFileName = 'nexartcook-backup.json.gz';
  static const String encryptedFileName = 'nexartcook-backup.json.gz.enc';

  final BackupCrypto crypto;
  final BackupMigrator migrator;
  final BackupValidator validator;

  // ------------------------------------------------------------------
  // Schreiben
  // ------------------------------------------------------------------

  /// Menschenlesbares, versioniertes JSON (UTF-8, 2 Leerzeichen Einrückung).
  Uint8List encodeJson(
    BackupData data, {
    bool includeImages = true,
    String appVersion = '1.0.0',
    DateTime? createdAt,
  }) {
    final effective = includeImages ? data : data.withoutImages();
    final document = <String, Object?>{
      'format': formatName,
      'version': migrator.currentVersion,
      'createdAt': (createdAt ?? DateTime.now()).toUtc().toIso8601String(),
      'app': <String, Object?>{'name': appName, 'version': appVersion},
      'includesImages': includeImages && effective.images.isNotEmpty,
      'summary': effective.summary,
      'data': effective.toDataJson(includeImages: includeImages),
      if (includeImages && effective.images.isNotEmpty)
        'images': BackupData.imagesToJson(effective.images),
    };
    const encoder = JsonEncoder.withIndent('  ');
    return Uint8List.fromList(utf8.encode(encoder.convert(document)));
  }

  Uint8List gzipBytes(List<int> bytes) =>
      Uint8List.fromList(GZipCodec(level: 6).encode(bytes));

  /// Verschlüsselt GZip-komprimiertes JSON mit AES-256-GCM.
  Future<Uint8List> encodeEncrypted(
    Uint8List jsonBytes,
    String password, {
    int iterations = BackupCrypto.defaultIterations,
  }) => crypto.encrypt(gzipBytes(jsonBytes), password, iterations: iterations);

  // ------------------------------------------------------------------
  // Erkennen und Lesen
  // ------------------------------------------------------------------

  BackupContainer detect(List<int> bytes) {
    if (BackupCrypto.isEncrypted(bytes)) return BackupContainer.encrypted;
    if (bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b) {
      return BackupContainer.gzip;
    }
    var i = 0;
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      i = 3;
    }
    while (i < bytes.length &&
        (bytes[i] == 0x20 ||
            bytes[i] == 0x0A ||
            bytes[i] == 0x0D ||
            bytes[i] == 0x09)) {
      i++;
    }
    if (i < bytes.length && bytes[i] == 0x7B) return BackupContainer.json;
    return BackupContainer.unknown;
  }

  /// Liest ein Backup beliebigen Containers. Für verschlüsselte Backups ist
  /// [password] erforderlich.
  Future<BackupData> decode(List<int> bytes, {String? password}) async {
    if (bytes.isEmpty) {
      throw const BackupException(
        BackupErrorCode.unreadable,
        details: <String>['Datei ist leer'],
      );
    }
    var current = bytes;
    for (var depth = 0; depth < 3; depth++) {
      switch (detect(current)) {
        case BackupContainer.encrypted:
          if (password == null || password.isEmpty) {
            throw const BackupException(BackupErrorCode.passwordRequired);
          }
          current = await crypto.decrypt(current, password);
        case BackupContainer.gzip:
          current = _gunzip(current);
        case BackupContainer.json:
          return parseJson(current);
        case BackupContainer.unknown:
          throw const BackupException(
            BackupErrorCode.notABackup,
            details: <String>['Weder JSON, GZip noch verschlüsseltes Backup'],
          );
      }
    }
    throw const BackupException(
      BackupErrorCode.unreadable,
      details: <String>['Zu tief verschachtelter Container'],
    );
  }

  List<int> _gunzip(List<int> bytes) {
    final List<int> decoded;
    try {
      decoded = gzip.decode(bytes);
    } on Object catch (e) {
      throw BackupException(
        BackupErrorCode.unreadable,
        details: <String>['GZip-Fehler: $e'],
      );
    }
    // Ein abgeschnittener Datenstrom kann ohne Fehler "nichts" ergeben; das ist
    // eine beschädigte Datei, kein fremdes Dateiformat.
    if (decoded.isEmpty) {
      throw const BackupException(
        BackupErrorCode.unreadable,
        details: <String>['GZip-Inhalt ist leer oder abgeschnitten'],
      );
    }
    return decoded;
  }

  /// Parst, migriert und validiert das JSON-Dokument.
  BackupData parseJson(List<int> jsonBytes) {
    final Object? decoded;
    try {
      var bytes = jsonBytes;
      if (bytes.length >= 3 &&
          bytes[0] == 0xEF &&
          bytes[1] == 0xBB &&
          bytes[2] == 0xBF) {
        bytes = bytes.sublist(3);
      }
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException catch (e) {
      throw BackupException(
        BackupErrorCode.unreadable,
        details: <String>[e.message],
      );
    }
    if (decoded is! Map) {
      throw const BackupException(BackupErrorCode.notABackup);
    }
    final root = decoded.map((k, v) => MapEntry(k.toString(), v));
    if (root['format'] != formatName) {
      throw const BackupException(
        BackupErrorCode.notABackup,
        details: <String>['Feld "format" fehlt oder ist unbekannt'],
      );
    }
    final version = root['version'];
    if (version is! int) {
      throw const BackupException(
        BackupErrorCode.unsupportedVersion,
        details: <String>['Feld "version" fehlt oder ist ungültig'],
      );
    }
    final migrated = migrator.migrate(root, version);

    final BackupData data;
    try {
      final images = BackupData.imagesFromJson(migrated['images'], 'images');
      data = BackupData.fromDataJson(
        asMap(migrated['data'], 'data'),
        images: images,
      );
    } on DataFormatException catch (e) {
      throw BackupException(
        BackupErrorCode.invalidData,
        details: <String>[e.toString()],
      );
    }
    final issues = validator.validate(data);
    if (issues.isNotEmpty) {
      throw BackupException(BackupErrorCode.invalidData, details: issues);
    }
    return validator.normalize(data);
  }
}
