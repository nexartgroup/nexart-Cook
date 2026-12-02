import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path/path.dart' as p;

import '../../core/ids.dart';
import '../storage_exception.dart';
import 'image_processing.dart';

/// Speichert Bilder als DATEIEN (nie als Blob in der Datenbank). Rezepte und
/// Personen verweisen nur über die Bild-ID.
abstract interface class ImageStore {
  /// Bereitet das Bild auf (Ausrichtung, Verkleinerung, JPEG) und speichert es.
  /// Liefert die neue Bild-ID.
  Future<String> saveImage(
    Uint8List bytes, {
    int maxSide = 1600,
    int quality = 82,
  });

  /// Bytes zu einer ID oder `null`, wenn die Datei fehlt.
  Future<Uint8List?> readBytes(String id);

  /// Bildquelle für die Oberfläche oder `null`, wenn das Bild fehlt.
  ImageProvider? provider(String id, {int? cacheWidth});

  Future<void> delete(String id);

  Future<List<String>> listIds();

  /// Schreibt bereits aufbereitete Bytes unverändert (Wiederherstellung).
  Future<void> writeRaw(String id, Uint8List bytes);

  /// Entfernt alle Bilder, die nicht in [referenced] vorkommen.
  Future<int> deleteUnreferenced(Set<String> referenced);

  /// Entfernt ALLE Bilder (vor einer Wiederherstellung).
  Future<void> clear();
}

/// Dateibasierter Bildspeicher im App-Verzeichnis.
class FileImageStore implements ImageStore {
  FileImageStore(
    this._directory, {
    Future<ProcessedImage> Function(ImageProcessingRequest)? processor,
  }) : _processor =
           processor ?? ((request) => compute(processImageSync, request));

  final Directory _directory;
  final Future<ProcessedImage> Function(ImageProcessingRequest) _processor;

  static final RegExp _safeId = RegExp(r'^[A-Za-z0-9_\-]{1,64}$');

  File _file(String id) => File(p.join(_directory.path, '$id.jpg'));

  static bool isValidId(String id) => _safeId.hasMatch(id);

  @override
  Future<String> saveImage(
    Uint8List bytes, {
    int maxSide = 1600,
    int quality = 82,
  }) async {
    final processed = await _processor(
      ImageProcessingRequest(bytes, maxSide: maxSide, quality: quality),
    );
    final id = generateId();
    await _writeAtomically(id, processed.bytes);
    return id;
  }

  Future<void> _writeAtomically(String id, Uint8List bytes) async {
    try {
      await _directory.create(recursive: true);
      final target = _file(id);
      final temp = File('${target.path}.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(target.path);
    } on FileSystemException catch (e) {
      final full = e.osError?.errorCode == 28;
      throw StorageException(
        full ? StorageErrorCode.diskFull : StorageErrorCode.imageFailed,
        details: e.message,
      );
    }
  }

  @override
  Future<Uint8List?> readBytes(String id) async {
    if (!isValidId(id)) return null;
    final file = _file(id);
    try {
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  @override
  ImageProvider? provider(String id, {int? cacheWidth}) {
    if (!isValidId(id)) return null;
    final file = _file(id);
    if (!file.existsSync()) return null;
    final base = FileImage(file);
    return cacheWidth == null ? base : ResizeImage(base, width: cacheWidth);
  }

  @override
  Future<void> delete(String id) async {
    if (!isValidId(id)) return;
    try {
      final file = _file(id);
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // Ein nicht löschbares Bild ist kein Datenverlust.
    }
  }

  @override
  Future<List<String>> listIds() async {
    if (!await _directory.exists()) return const <String>[];
    final ids = <String>[];
    await for (final entity in _directory.list()) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (name.endsWith('.jpg')) ids.add(name.substring(0, name.length - 4));
    }
    return ids;
  }

  @override
  Future<void> writeRaw(String id, Uint8List bytes) async {
    if (!isValidId(id)) {
      throw const StorageException(
        StorageErrorCode.imageFailed,
        details: 'ungültige Bild-ID',
      );
    }
    await _writeAtomically(id, bytes);
  }

  @override
  Future<int> deleteUnreferenced(Set<String> referenced) async {
    var removed = 0;
    for (final id in await listIds()) {
      if (!referenced.contains(id)) {
        await delete(id);
        removed++;
      }
    }
    // Übrig gebliebene temporäre Dateien aus abgebrochenen Schreibvorgängen.
    if (await _directory.exists()) {
      await for (final entity in _directory.list()) {
        if (entity is File && entity.path.endsWith('.tmp')) {
          try {
            await entity.delete();
          } on FileSystemException {
            // ignorieren
          }
        }
      }
    }
    return removed;
  }

  @override
  Future<void> clear() async {
    if (!await _directory.exists()) return;
    await for (final entity in _directory.list()) {
      try {
        await entity.delete(recursive: true);
      } on FileSystemException {
        // ignorieren
      }
    }
  }
}

/// Bildspeicher im Arbeitsspeicher für Tests. Speichert Bytes unverändert.
class MemoryImageStore implements ImageStore {
  final Map<String, Uint8List> files = <String, Uint8List>{};
  final Random _random = Random(7);

  @override
  Future<String> saveImage(
    Uint8List bytes, {
    int maxSide = 1600,
    int quality = 82,
  }) async {
    final id = 'img-${_random.nextInt(1 << 30)}-${files.length}';
    files[id] = bytes;
    return id;
  }

  @override
  Future<Uint8List?> readBytes(String id) async => files[id];

  @override
  ImageProvider? provider(String id, {int? cacheWidth}) {
    final bytes = files[id];
    return bytes == null ? null : MemoryImage(bytes);
  }

  @override
  Future<void> delete(String id) async => files.remove(id);

  @override
  Future<List<String>> listIds() async => files.keys.toList();

  @override
  Future<void> writeRaw(String id, Uint8List bytes) async => files[id] = bytes;

  @override
  Future<int> deleteUnreferenced(Set<String> referenced) async {
    final stale = files.keys.where((id) => !referenced.contains(id)).toList();
    stale.forEach(files.remove);
    return stale.length;
  }

  @override
  Future<void> clear() async => files.clear();
}
