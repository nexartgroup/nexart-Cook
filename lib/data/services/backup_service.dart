import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../../core/app_info.dart';
import '../../core/background.dart';
import '../../domain/backup/backup_codec.dart';
import '../../domain/backup/backup_data.dart';
import '../images/image_store.dart';
import '../repositories/repositories.dart';

/// Eine fertige Backup-Datei (Name, Inhalt, Typ).
class BackupFile {
  const BackupFile({
    required this.fileName,
    required this.bytes,
    required this.mimeType,
    required this.container,
    required this.summary,
  });

  final String fileName;
  final Uint8List bytes;
  final String mimeType;
  final BackupContainer container;

  /// Anzahl der gesicherten Objekte (Personen, Rezepte, Bilder …).
  final Map<String, int> summary;
}

class _EncodeRequest {
  const _EncodeRequest({
    required this.data,
    required this.includeImages,
    required this.compress,
    required this.password,
    required this.createdAt,
  });

  final BackupData data;
  final bool includeImages;
  final bool compress;
  final String? password;
  final DateTime createdAt;
}

class _EncodeResult {
  const _EncodeResult(this.bytes, this.container);

  final Uint8List bytes;
  final BackupContainer container;
}

Future<_EncodeResult> _encodeTask(_EncodeRequest request) async {
  const codec = BackupCodec();
  final json = codec.encodeJson(
    request.data,
    includeImages: request.includeImages,
    appVersion: AppInfo.version,
    createdAt: request.createdAt,
  );
  final password = request.password;
  if (password != null && password.isNotEmpty) {
    return _EncodeResult(
      await codec.encodeEncrypted(json, password),
      BackupContainer.encrypted,
    );
  }
  if (request.compress) {
    return _EncodeResult(codec.gzipBytes(json), BackupContainer.gzip);
  }
  return _EncodeResult(json, BackupContainer.json);
}

class _DecodeRequest {
  const _DecodeRequest(this.bytes, this.password);

  final Uint8List bytes;
  final String? password;
}

Future<BackupData> _decodeTask(_DecodeRequest request) =>
    const BackupCodec().decode(request.bytes, password: request.password);

/// Erstellt und liest Backups und stellt Daten wieder her.
class BackupService {
  BackupService({
    required DataStore store,
    required ImageStore images,
    BackgroundRunner runner = isolateRunner,
    DateTime Function()? now,
  }) : _store = store,
       _images = images,
       _runner = runner,
       _now = now ?? DateTime.now;

  final DataStore _store;
  final ImageStore _images;
  final BackgroundRunner _runner;
  final DateTime Function() _now;

  static const BackupCodec _codec = BackupCodec();

  /// Sammelt alle Daten (und optional Bilder) und erzeugt die Backup-Datei.
  /// Mit [password] wird AES-256-GCM-verschlüsselt, sonst je nach [compress]
  /// als `.json.gz` oder lesbares `.json`.
  Future<BackupFile> createBackup({
    String? password,
    bool includeImages = true,
    bool compress = true,
  }) async {
    final base = await _store.exportAll();
    var images = const <BackupImage>[];
    if (includeImages) {
      final ids = <String>{
        for (final r in base.recipes)
          if (r.imageId != null) r.imageId!,
        for (final p in base.persons)
          if (p.imageId != null) p.imageId!,
      };
      final collected = <BackupImage>[];
      for (final id in ids) {
        final bytes = await _images.readBytes(id);
        if (bytes != null) {
          collected.add(
            BackupImage(id: id, mimeType: 'image/jpeg', bytes: bytes),
          );
        }
      }
      images = collected;
    }
    final data = BackupData(
      household: base.household,
      persons: base.persons,
      recipes: base.recipes,
      mealPlan: base.mealPlan,
      manualShoppingItems: base.manualShoppingItems,
      shoppingChecks: base.shoppingChecks,
      pantry: base.pantry,
      customCategories: base.customCategories,
      settings: base.settings,
      cookingSession: base.cookingSession,
      images: images,
    );
    final result = await _runner<_EncodeRequest, _EncodeResult>(
      _encodeTask,
      _EncodeRequest(
        data: data,
        includeImages: includeImages,
        compress: compress,
        password: password,
        createdAt: _now(),
      ),
    );
    final name = switch (result.container) {
      BackupContainer.encrypted => BackupCodec.encryptedFileName,
      BackupContainer.gzip => BackupCodec.gzipFileName,
      _ => BackupCodec.jsonFileName,
    };
    return BackupFile(
      fileName: name,
      bytes: result.bytes,
      mimeType: result.container == BackupContainer.json
          ? 'application/json'
          : 'application/octet-stream',
      container: result.container,
      summary: includeImages ? data.summary : data.withoutImages().summary,
    );
  }

  /// Kennzeichen des Bestands: gleich, solange sich nichts geändert hat.
  /// Bilder zählen über ihre ID (ein neues Bild bekommt eine neue).
  Future<String> fingerprint() async {
    final data = await _store.exportAll();
    final hash = await Sha256().hash(
      utf8.encode(jsonEncode(data.toDataJson(includeImages: true))),
    );
    return base64Encode(hash.bytes);
  }

  /// Erkennt den Behälter (JSON, GZip, verschlüsselt) anhand des Inhalts.
  BackupContainer detect(List<int> bytes) => _codec.detect(bytes);

  /// Liest und validiert ein Backup, ohne etwas zu verändern. Wirft
  /// `BackupException` mit einem Fehlercode (falsches Passwort, ungültige
  /// Datei, unbekannte Version …).
  Future<BackupData> readBackup(Uint8List bytes, {String? password}) =>
      _runner<_DecodeRequest, BackupData>(
        _decodeTask,
        _DecodeRequest(bytes, password),
      );

  /// Ersetzt den gesamten Bestand durch [data]. Bilder werden zuerst
  /// geschrieben, danach atomar die Datenbank ersetzt; erst bei Erfolg werden
  /// nicht mehr referenzierte Bilder entfernt.
  Future<void> restore(BackupData data) async {
    for (final image in data.images) {
      await _images.writeRaw(image.id, image.bytes);
    }
    await _store.replaceAll(data);
    final referenced = <String>{
      for (final r in data.recipes)
        if (r.imageId != null) r.imageId!,
      for (final p in data.persons)
        if (p.imageId != null) p.imageId!,
    };
    await _images.deleteUnreferenced(referenced);
  }
}
