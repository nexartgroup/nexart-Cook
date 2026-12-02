import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/data/sync/secure_link.dart';
import 'package:nexart_cook/data/sync/sync_network.dart';
import 'package:nexart_cook/data/sync/sync_session.dart';
import 'package:nexart_cook/data/sync/sync_store.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/sync/sync_screen.dart';

import '../../support/test_app.dart';
import '../plan/plan_test_support.dart';

Key _key(String value) => ValueKey<String>(value);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

Future<(TestEnv, AppState)> _pump(
  WidgetTester tester, {
  Size size = const Size(420, 1800),
}) async {
  final env = await sampleEnv();
  final state = await pumpScreen(tester, env, const SyncScreen(), size: size);
  await tester.pump();
  return (env, state);
}

/// Das zweite Handy ohne Oberfläche.
Future<TestEnv> _other() async {
  final env = await TestEnv.create();
  await env.store.shopping.savePantryItem(
    const PantryItem(id: 'eggs', name: 'Eier', quantity: Quantity(6, 'piece')),
  );
  return env;
}

SyncSession _session(TestEnv env, SecureSyncLink link, {required bool host}) =>
    SyncSession(
      link: link,
      isHost: host,
      store: env.services.repositories.data,
      images: env.services.images,
      backup: env.services.backup,
      syncStore: env.syncStore,
    );

void main() {
  testWidgets('verbinden: suchen, Zahl vergleichen, abgleichen', (
    tester,
  ) async {
    final (env, state) = await _pump(tester);
    final other = await _other();
    env.syncNetwork.peer = other.syncNetwork;
    await other.syncStore.rename('Bens Handy');
    // Das andere Handy wartet.
    final server = await other.syncNetwork.serve('Bens Handy');
    SyncSession? theirs;
    SyncResult? theirResult;
    server.connections.listen((link) async {
      final secure = await SecureSyncLink.accept(link);
      theirs = _session(other, secure, host: true);
      await theirs!.confirm();
      theirResult = await theirs!.run();
    });

    await _tap(tester, find.byKey(_key('sync-join')));
    await _tap(tester, find.text('Bens Handy'));
    final code = tester.widget<Text>(find.byKey(_key('sync-code'))).data!;
    expect(code.replaceAll(' ', ''), theirs!.code);
    await _tap(tester, find.byKey(_key('sync-confirm')));
    await _settle(tester);
    expect(find.text('Abgeglichen mit Bens Handy.'), findsOneWidget);
    expect(find.text('Vorrat: 1 neu'), findsOneWidget);
    expect(theirResult, isNotNull);
    expect(state.shopping.pantry.map((p) => p.name), contains('Eier'));
    expect(
      (await other.store.recipes.loadAll()).map((r) => r.name),
      contains('Pasta mit Tomatensoße'),
    );
  });

  testWidgets('warten: Adresse zeigen, andere Seite lehnt ab', (tester) async {
    final (env, _) = await _pump(tester);
    final other = await _other();
    await _tap(tester, find.byKey(_key('sync-wait')));
    expect(find.text('192.168.1.20'), findsOneWidget);

    other.syncNetwork.peer = env.syncNetwork;
    final link = await other.syncNetwork.connect(
      const SyncAddress(host: '192.168.1.20', port: 47632),
    );
    final secure = SecureSyncLink.connect(link);
    await _settle(tester);
    final theirs = _session(other, await secure, host: false);
    expect(find.byKey(_key('sync-code')), findsOneWidget);
    unawaited(theirs.cancel());
    await _tap(tester, find.byKey(_key('sync-confirm')));
    expect(find.text('Das andere Handy hat abgebrochen.'), findsOneWidget);
    await _tap(tester, find.byKey(_key('sync-retry')));
    expect(find.byKey(_key('sync-wait')), findsOneWidget);
    expect(env.syncNetwork.servers.every((s) => s.closed), isTrue);
  });

  testWidgets('Adresse tippen: falsche Eingabe und nicht erreichbar', (
    tester,
  ) async {
    await _pump(tester);
    await _tap(tester, find.byKey(_key('sync-join')));
    await tester.enterText(find.byKey(_key('sync-manual')), 'abc');
    await _tap(tester, find.byKey(_key('sync-manual-connect')));
    expect(find.textContaining('z. B. 192.168.1.23'), findsOneWidget);
    await tester.enterText(find.byKey(_key('sync-manual')), '192.168.1.99');
    await _tap(tester, find.byKey(_key('sync-manual-connect')));
    expect(find.textContaining('nicht erreichbar'), findsOneWidget);
  });

  testWidgets('Name des Handys wird gespeichert', (tester) async {
    final (env, _) = await _pump(tester);
    await tester.enterText(find.byKey(_key('sync-name')), 'Annas Handy');
    await _tap(tester, find.byKey(_key('sync-wait')));
    expect((await env.syncStore.identity()).name, 'Annas Handy');
    expect(env.syncNetwork.servers.single.name, 'Annas Handy');
    await _tap(tester, find.byKey(_key('sync-cancel')));
    expect(env.syncNetwork.servers.single.closed, isTrue);
  });

  testWidgets('keine Überläufe bei 360×640 und Textskalierung 1,3', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    await _tap(tester, find.byKey(_key('sync-wait')));
    expect(tester.takeException(), isNull);
    await _tap(tester, find.byKey(_key('sync-cancel')));
    await _tap(tester, find.byKey(_key('sync-join')));
    expect(tester.takeException(), isNull);
  });

  test('nur taugliche IDs werden zu Dateinamen', () async {
    final store = MemorySyncStore();
    final first = await store.identity();
    await store.rename('Neu');
    expect((await store.identity()).id, first.id);
    expect(validPartnerId(first.id), isTrue);
    expect(validPartnerId('../x'), isFalse);
  });
}
