import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/sync/secure_link.dart';
import 'package:nexart_cook/data/sync/sync_link.dart';
import 'package:nexart_cook/data/sync/sync_network.dart';
import 'package:nexart_cook/data/sync/sync_session.dart';
import 'package:nexart_cook/data/sync/sync_store.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/sync/sync_data.dart';
import 'package:nexart_cook/domain/sync/sync_merge.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/test_app.dart';

/// Ein Handy mit eigenem Bestand und eigenem Abgleich-Speicher.
class _Phone {
  _Phone(this.env, String name)
    : sync = MemorySyncStore(SyncIdentity(id: 'phone-$name-0001', name: name));

  final TestEnv env;
  final MemorySyncStore sync;

  Future<SyncData> data() async =>
      SyncData.fromBackup(await env.services.repositories.data.exportAll());

  SyncSession session(SecureSyncLink link, {required bool host}) => SyncSession(
    link: link,
    isHost: host,
    store: env.services.repositories.data,
    images: env.services.images,
    backup: env.services.backup,
    syncStore: sync,
  );
}

/// Verbindet beide über TCP auf diesem Rechner.
Future<(SyncSession, SyncSession)> _connect(_Phone host, _Phone guest) async {
  const network = IoSyncNetwork();
  final server = await network.serve((await host.sync.identity()).name);
  addTearDown(server.close);
  final incoming = server.connections.first;
  final out = await network.connect(
    SyncAddress(host: '127.0.0.1', port: server.port),
  );
  final links = await Future.wait(<Future<SecureSyncLink>>[
    incoming.then(SecureSyncLink.accept),
    SecureSyncLink.connect(out),
  ]);
  expect(links[0].code, links[1].code);
  expect(links[0].code, matches(RegExp(r'^\d{6}$')));
  final a = host.session(links[0], host: true);
  final b = guest.session(links[1], host: false);
  addTearDown(a.close);
  addTearDown(b.close);
  return (a, b);
}

Future<(SyncResult, SyncResult)> _sync(_Phone host, _Phone guest) async {
  final (a, b) = await _connect(host, guest);
  final partners = await Future.wait(<Future<SyncPartner>>[
    a.confirm(),
    b.confirm(),
  ]);
  expect(partners[0].id, (await guest.sync.identity()).id);
  expect(partners[1].id, (await host.sync.identity()).id);
  final results = await Future.wait(<Future<SyncResult>>[a.run(), b.run()]);
  await a.close();
  await b.close();
  return (results[0], results[1]);
}

Future<void> _expectSame(_Phone a, _Phone b) async {
  final x = await a.data();
  final y = await b.data();
  for (final kind in SyncKind.values) {
    expect(x.of(kind).keys.toSet(), y.of(kind).keys.toSet(), reason: kind.name);
    for (final id in x.of(kind).keys) {
      expect(
        SyncMerger.same(x.of(kind)[id], y.of(kind)[id]),
        isTrue,
        reason: '${kind.name} $id',
      );
    }
  }
}

void main() {
  test(
    'zwei Handys: erster Abgleich, dann Änderungen und Löschungen',
    () async {
      final host = _Phone(await TestEnv.withSampleData(), 'anna');
      final guest = _Phone(await TestEnv.create(), 'ben');
      await guest.env.store.household.saveHousehold(
        const Household(id: 'ben-home', name: 'Bens Haushalt'),
      );
      await guest.env.store.shopping.savePantryItem(
        const PantryItem(
          id: 'eggs',
          name: 'Eier',
          quantity: Quantity(6, 'piece'),
        ),
      );

      final (_, first) = await _sync(host, guest);
      await _expectSame(host, guest);
      expect(first.changes.added[SyncKind.recipes], 2);
      expect((await guest.data()).of(SyncKind.pantry).keys, contains('eggs'));
      // Fotos sind mitgekommen, der eigene Haushalt bleibt.
      expect(
        await guest.env.services.images.readBytes('img-r1'),
        await host.env.services.images.readBytes('img-r1'),
      );
      expect(
        (await guest.env.services.repositories.data.exportAll()).household.name,
        'Bens Haushalt',
      );

      // Ben löscht die Pizza und kocht Eier, Anna hakt ab.
      await guest.env.store.recipes.delete('pizza');
      await guest.env.store.shopping.savePantryItem(
        const PantryItem(
          id: 'eggs',
          name: 'Eier',
          quantity: Quantity(2, 'piece'),
        ),
      );
      final manual = (await host.env.store.shopping.loadManualItems()).single;
      await host.env.store.shopping.saveManualItem(
        manual.copyWith(checked: true),
      );

      // Diesmal wartet Ben.
      final (_, second) = await _sync(guest, host);
      await _expectSame(host, guest);
      final merged = await host.data();
      expect(merged.of(SyncKind.recipes).keys, <String>['r-pasta']);
      expect(merged.of(SyncKind.meals).values.single['recipe'], 'r-pasta');
      expect(merged.of(SyncKind.pantry)['eggs']!['amount'], 2.0);
      expect(merged.of(SyncKind.manualItems)['m1']!['checked'], isTrue);
      expect(second.changes.removed[SyncKind.recipes], 1);
      // Beide kennen denselben letzten Stand.
      expect(
        host.sync.bases['phone-ben-0001']!.id,
        guest.sync.bases['phone-anna-0001']!.id,
      );
    },
  );

  test(
    'abgebrochen: die andere Seite erfährt es, nichts ändert sich',
    () async {
      final host = _Phone(await TestEnv.withSampleData(), 'anna');
      final guest = _Phone(await TestEnv.create(), 'ben');
      final (a, b) = await _connect(host, guest);
      final waiting = b.confirm();
      await a.cancel();
      await expectLater(
        waiting,
        throwsA(
          isA<SyncException>().having(
            (e) => e.error,
            'error',
            SyncError.cancelled,
          ),
        ),
      );
      expect((await guest.data()).of(SyncKind.recipes), isEmpty);
    },
  );

  test('veränderte Nachrichten werden abgewiesen', () async {
    final (x, y) = _pipe();
    final links = await Future.wait(<Future<SecureSyncLink>>[
      SecureSyncLink.accept(x),
      SecureSyncLink.connect(y.corruptAfter(2)),
    ]);
    await links[1].send(<String, Object?>{'t': 'confirm'});
    await expectLater(
      links[0].receive(timeout: const Duration(seconds: 5)),
      throwsA(
        isA<SyncException>().having(
          (e) => e.error,
          'error',
          SyncError.protocol,
        ),
      ),
    );
  });

  test('Adressen zum Abtippen', () {
    expect(SyncAddress.tryParse(' 192.168.1.20 ')!.port, 47632);
    expect(SyncAddress.tryParse('10.0.2.2:5000')!.label, '10.0.2.2:5000');
    expect(SyncAddress.tryParse('192.168.1.300'), isNull);
    expect(SyncAddress.tryParse('beispiel.de'), isNull);
  });
}

/// Zwei miteinander verbundene Enden im Speicher.
(_Corruptible, _Corruptible) _pipe() {
  final a = _Corruptible();
  final b = _Corruptible();
  a.other = b;
  b.other = a;
  return (a, b);
}

class _Corruptible implements SyncLink {
  late _Corruptible other;
  final List<Uint8List> _inbox = <Uint8List>[];
  int _sent = 0;
  int? _corruptFrom;

  /// Verfälscht alles nach den ersten [count] Nachrichten.
  _Corruptible corruptAfter(int count) {
    _corruptFrom = count;
    return this;
  }

  @override
  Future<void> send(Uint8List message) async {
    final bytes = Uint8List.fromList(message);
    if (_corruptFrom != null && _sent++ >= _corruptFrom!) bytes[0] ^= 1;
    other._inbox.add(bytes);
  }

  @override
  Future<Uint8List> receive({required Duration timeout}) async {
    while (_inbox.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    return _inbox.removeAt(0);
  }

  @override
  Future<void> close() async {}
}
