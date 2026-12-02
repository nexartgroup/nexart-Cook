import 'package:flutter/services.dart';

import '../../domain/backup/auto_backup.dart';

/// Der Ordner ließ sich nicht lesen oder beschreiben.
class FolderException implements Exception {
  const FolderException({this.unavailable = false, this.detail});

  /// Der Ordner ist weg oder der Zugriff wurde entzogen.
  final bool unavailable;
  final String? detail;

  @override
  String toString() =>
      'FolderException(unavailable: $unavailable${detail == null ? '' : ', $detail'})';
}

/// Zugriff auf einen vom Benutzer gewählten Ordner (Android Storage Access
/// Framework, ohne zusätzliche Berechtigung).
abstract interface class FolderService {
  /// Zeigt die Ordnerauswahl; `null`, wenn abgebrochen.
  Future<BackupFolder?> pick();

  Future<List<FolderFile>> list(String folder);

  Future<void> write(String folder, String name, Uint8List bytes);

  Future<Uint8List> read(String folder, String id);

  Future<void> delete(String folder, String id);

  /// Gibt den dauerhaften Zugriff wieder zurück.
  Future<void> release(String folder);
}

/// Ordnerzugriff über `FolderChannel.kt`.
class MethodChannelFolderService implements FolderService {
  const MethodChannelFolderService();

  static const MethodChannel _channel = MethodChannel(
    'de.nexart.nexart_cook/folder',
  );

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      throw FolderException(
        unavailable: e.code == 'unavailable',
        detail: e.message,
      );
    } on MissingPluginException {
      throw const FolderException(unavailable: true);
    }
  }

  @override
  Future<BackupFolder?> pick() async {
    final result = await _call<Map<Object?, Object?>>('pick');
    final uri = result?['uri'];
    if (uri is! String) return null;
    final name = result?['name'];
    return BackupFolder(uri: uri, name: name is String ? name : uri);
  }

  @override
  Future<List<FolderFile>> list(String folder) async {
    final result = await _call<List<Object?>>('list', <String, Object?>{
      'folder': folder,
    });
    return <FolderFile>[
      for (final entry in result ?? const <Object?>[])
        if (entry is Map && entry['id'] is String && entry['name'] is String)
          FolderFile(
            id: entry['id'] as String,
            name: entry['name'] as String,
            size: entry['size'] is int ? entry['size'] as int : 0,
          ),
    ];
  }

  @override
  Future<void> write(String folder, String name, Uint8List bytes) =>
      _call<void>('write', <String, Object?>{
        'folder': folder,
        'name': name,
        'bytes': bytes,
      });

  @override
  Future<Uint8List> read(String folder, String id) async {
    final bytes = await _call<Uint8List>('read', <String, Object?>{
      'folder': folder,
      'id': id,
    });
    if (bytes == null) throw const FolderException();
    return bytes;
  }

  @override
  Future<void> delete(String folder, String id) =>
      _call<void>('delete', <String, Object?>{'folder': folder, 'id': id});

  @override
  Future<void> release(String folder) =>
      _call<void>('release', <String, Object?>{'folder': folder});
}
