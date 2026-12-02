import 'dart:convert';

import '../../core/ids.dart';
import '../../core/json_utils.dart';
import '../../domain/backup/backup_data.dart';
import '../../domain/backup/backup_validator.dart';
import '../../domain/sync/sync_data.dart';
import '../../domain/sync/sync_merge.dart';
import '../images/image_store.dart';
import '../repositories/repositories.dart';
import '../services/backup_service.dart';
import 'secure_link.dart';
import 'sync_link.dart';
import 'sync_store.dart';

/// Die Gegenstelle, nachdem beide den Zahlenvergleich bestätigt haben.
class SyncPartner {
  const SyncPartner({required this.id, required this.name});

  final String id;
  final String name;
}

/// Was der Abgleich auf diesem Handy verändert hat.
class SyncResult {
  const SyncResult({required this.partner, required this.changes});

  final SyncPartner partner;
  final SyncChanges changes;
}

/// Ein Abgleich über eine verschlüsselte Verbindung. Das wartende Handy führt
/// zusammen, beide übernehmen denselben Stand:
///
/// 1. Beide bestätigen die Zahl ([confirm]).
/// 2. Das verbindende Handy schickt seinen Bestand, das wartende führt
///    zusammen, holt fehlende Fotos, speichert und schickt das Ergebnis.
/// 3. Das verbindende Handy speichert und meldet sich fertig.
class SyncSession {
  SyncSession({
    required SecureSyncLink link,
    required this.isHost,
    required DataStore store,
    required ImageStore images,
    required BackupService backup,
    required SyncStore syncStore,
  }) : _link = link,
       _store = store,
       _images = images,
       _backup = backup,
       _syncStore = syncStore;

  final SecureSyncLink _link;
  final bool isHost;
  final DataStore _store;
  final ImageStore _images;
  final BackupService _backup;
  final SyncStore _syncStore;
  SyncPartner? _partner;

  String get code => _link.code;

  /// So lange darf die andere Person zum Vergleichen brauchen.
  static const Duration _humanTime = Duration(minutes: 3);
  static const Duration _machineTime = Duration(minutes: 2);

  /// Bilder in Paketen dieser Größe.
  static const int _chunk = 4 * 1024 * 1024;

  /// Bestätigt die Zahl und wartet auf die Bestätigung der anderen Seite.
  Future<SyncPartner> confirm() async {
    final identity = await _syncStore.identity();
    await _link.send(<String, Object?>{
      't': 'confirm',
      'device': identity.id,
      'name': identity.name,
    });
    final reply = await _expect('confirm', _humanTime);
    final id = reply['device'], name = reply['name'];
    if (id is! String || !validPartnerId(id) || id == identity.id) {
      throw const SyncException(SyncError.protocol);
    }
    return _partner = SyncPartner(
      id: id,
      name: name is String && name.length <= 60 ? name : id.substring(0, 8),
    );
  }

  /// Gleicht nach [confirm] ab. Wirft [SyncException].
  Future<SyncResult> run() async {
    final partner = _partner;
    if (partner == null) throw const SyncException(SyncError.protocol);
    try {
      return isHost ? await _runHost(partner) : await _runGuest(partner);
    } on DataFormatException catch (e) {
      throw SyncException(SyncError.invalidData, e.toString());
    }
  }

  /// Sagt der anderen Seite ab und trennt.
  Future<void> cancel() async {
    try {
      await _link.send(<String, Object?>{'t': 'cancel'});
    } on SyncException {
      // Schon getrennt.
    }
    await _link.close();
  }

  Future<void> close() => _link.close();

  Future<SyncResult> _runHost(SyncPartner partner) async {
    final offer = await _expect('offer', _machineTime);
    final local = await _store.exportAll();
    final mine = SyncData.fromBackup(local);
    final theirs = SyncData.fromJson(offer['data'], 'offer');
    final theirImages = _strings(offer['images']);
    final stored = await _syncStore.base(partner.id);
    final base = stored != null && stored.id == offer['base']
        ? stored.data
        : null;
    final merged = const SyncMerger().merge(
      local: mine,
      remote: theirs,
      base: base,
    );
    final here = await _present(mine.imageIds);
    await _link.send(<String, Object?>{
      't': 'need',
      'images': merged.imageIds
          .where((id) => !here.contains(id) && theirImages.contains(id))
          .toList(),
    });
    await _apply(merged, local, await _receiveImages());
    final after = SyncData.fromBackup(await _store.exportAll());
    final baseId = generateId();
    await _sendImages(after.imageIds.difference(theirImages));
    await _link.send(<String, Object?>{
      't': 'result',
      'base': baseId,
      'data': after.toJson(),
    });
    await _expect('done', _machineTime);
    await _syncStore.saveBase(partner.id, SyncBase(id: baseId, data: after));
    return SyncResult(
      partner: partner,
      changes: SyncMerger.changes(mine, after),
    );
  }

  Future<SyncResult> _runGuest(SyncPartner partner) async {
    final local = await _store.exportAll();
    final mine = SyncData.fromBackup(local);
    final stored = await _syncStore.base(partner.id);
    await _link.send(<String, Object?>{
      't': 'offer',
      'base': stored?.id,
      'data': mine.toJson(),
      'images': (await _present(mine.imageIds)).toList(),
    });
    final need = await _expect('need', _machineTime);
    await _sendImages(_strings(need['images']).intersection(mine.imageIds));
    final received = await _receiveImages();
    final result = await _expect('result', _machineTime);
    final baseId = result['base'];
    if (baseId is! String) throw const SyncException(SyncError.protocol);
    await _apply(SyncData.fromJson(result['data'], 'result'), local, received);
    final after = SyncData.fromBackup(await _store.exportAll());
    await _syncStore.saveBase(partner.id, SyncBase(id: baseId, data: after));
    await _link.send(<String, Object?>{'t': 'done'});
    return SyncResult(
      partner: partner,
      changes: SyncMerger.changes(mine, after),
    );
  }

  /// Prüft den neuen Stand vollständig, bevor er den alten ersetzt.
  Future<void> _apply(
    SyncData data,
    BackupData local,
    List<BackupImage> images,
  ) async {
    final next = data.toBackup(local, images: images);
    final issues = const BackupValidator().validate(next);
    if (issues.isNotEmpty) {
      throw SyncException(SyncError.invalidData, issues.take(3).join('; '));
    }
    await _backup.restore(next);
  }

  Future<Map<String, Object?>> _expect(String type, Duration timeout) async {
    final message = await _link.receive(timeout: timeout);
    if (message['t'] == 'cancel') {
      throw const SyncException(SyncError.cancelled);
    }
    if (message['t'] != type) {
      throw SyncException(SyncError.protocol, 'erwartet: $type');
    }
    return message;
  }

  static Set<String> _strings(Object? value) => <String>{
    if (value is List)
      for (final v in value)
        if (v is String) v,
  };

  Future<Set<String>> _present(Set<String> ids) async => <String>{
    for (final id in ids)
      if (await _images.readBytes(id) != null) id,
  };

  Future<void> _sendImages(Set<String> ids) async {
    var batch = <String, Object?>{};
    var size = 0;
    for (final id in ids) {
      final bytes = await _images.readBytes(id);
      if (bytes == null) continue;
      final data = base64Encode(bytes);
      if (size + data.length > _chunk && batch.isNotEmpty) {
        await _link.send(<String, Object?>{
          't': 'images',
          'items': batch,
          'more': true,
        });
        batch = <String, Object?>{};
        size = 0;
      }
      batch[id] = <String, Object?>{'mime': 'image/jpeg', 'data': data};
      size += data.length;
    }
    await _link.send(<String, Object?>{
      't': 'images',
      'items': batch,
      'more': false,
    });
  }

  Future<List<BackupImage>> _receiveImages() async {
    final images = <BackupImage>[];
    while (true) {
      final message = await _expect('images', _machineTime);
      final received = BackupData.imagesFromJson(message['items'], 'images');
      for (final image in received) {
        // Die ID wird zum Dateinamen.
        if (!RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(image.id)) {
          throw const SyncException(SyncError.invalidData, 'Bild-ID');
        }
      }
      images.addAll(received);
      if (message['more'] != true) return images;
    }
  }
}
