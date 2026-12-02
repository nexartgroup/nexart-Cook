import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../core/ids.dart';
import '../../domain/sync/sync_data.dart';

/// Wie sich dieses Handy beim Abgleich vorstellt.
class SyncIdentity {
  const SyncIdentity({required this.id, required this.name});

  final String id;
  final String name;
}

/// Der gemeinsame Stand nach dem letzten Abgleich mit einem Handy.
class SyncBase {
  const SyncBase({required this.id, required this.data});

  /// Gleich auf beiden Seiten, wenn beide denselben Stand gespeichert haben.
  final String id;
  final SyncData data;
}

/// Merkt sich Namen und letzte Stände, getrennt von der Datenbank: das gehört
/// zum Gerät, nicht in Backups.
abstract interface class SyncStore {
  Future<SyncIdentity> identity();

  Future<void> rename(String name);

  Future<SyncBase?> base(String partner);

  Future<void> saveBase(String partner, SyncBase base);
}

SyncIdentity _newIdentity() => SyncIdentity(
  id: generateId(),
  name: 'neXart cook ${1000 + Random.secure().nextInt(9000)}',
);

/// Nur IDs, die als Dateiname taugen.
bool validPartnerId(String id) => RegExp(r'^[A-Za-z0-9-]{8,64}$').hasMatch(id);

class FileSyncStore implements SyncStore {
  FileSyncStore(this.directory);

  final Directory directory;

  File get _identity => File('${directory.path}/identity.json');

  File _base(String partner) => File('${directory.path}/base_$partner.json.gz');

  Future<void> _write(File file, List<int> bytes) async {
    await directory.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<SyncIdentity> identity() async {
    try {
      if (await _identity.exists()) {
        final json = jsonDecode(await _identity.readAsString()) as Map;
        final id = json['id'], name = json['name'];
        if (id is String && validPartnerId(id) && name is String) {
          return SyncIdentity(id: id, name: name);
        }
      }
    } on Object {
      // Neu anlegen.
    }
    final fresh = _newIdentity();
    await _save(fresh);
    return fresh;
  }

  Future<void> _save(SyncIdentity identity) => _write(
    _identity,
    utf8.encode(
      jsonEncode(<String, Object?>{'id': identity.id, 'name': identity.name}),
    ),
  );

  @override
  Future<void> rename(String name) async {
    final current = await identity();
    await _save(SyncIdentity(id: current.id, name: name));
  }

  @override
  Future<SyncBase?> base(String partner) async {
    if (!validPartnerId(partner)) return null;
    try {
      final file = _base(partner);
      if (!await file.exists()) return null;
      final json =
          jsonDecode(utf8.decode(gzip.decode(await file.readAsBytes()))) as Map;
      return SyncBase(
        id: json['id'] as String,
        data: SyncData.fromJson(json['data'], 'base'),
      );
    } on Object {
      // Ein unlesbarer Stand heißt: wie beim ersten Mal, ohne zu löschen.
      return null;
    }
  }

  @override
  Future<void> saveBase(String partner, SyncBase base) async {
    if (!validPartnerId(partner)) return;
    await _write(
      _base(partner),
      gzip.encode(
        utf8.encode(
          jsonEncode(<String, Object?>{
            'id': base.id,
            'data': base.data.toJson(),
          }),
        ),
      ),
    );
  }
}

class MemorySyncStore implements SyncStore {
  MemorySyncStore([SyncIdentity? identity])
    : _current = identity ?? _newIdentity();

  SyncIdentity _current;
  final Map<String, SyncBase> bases = <String, SyncBase>{};

  @override
  Future<SyncIdentity> identity() async => _current;

  @override
  Future<void> rename(String name) async =>
      _current = SyncIdentity(id: _current.id, name: name);

  @override
  Future<SyncBase?> base(String partner) async => bases[partner];

  @override
  Future<void> saveBase(String partner, SyncBase base) async =>
      bases[partner] = base;
}
