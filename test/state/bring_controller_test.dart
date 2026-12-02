import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/clock.dart';
import 'package:nexart_cook/data/services/bring_account_store.dart';
import 'package:nexart_cook/data/services/bring_api.dart';
import 'package:nexart_cook/state/bring_controller.dart';

import '../support/fakes.dart';

class _Setup {
  _Setup()
    : clock = FakeClock(DateTime(2026, 10, 6, 12)),
      store = MemoryBringAccountStore() {
    api = FakeBringApi(clock.now);
    controller = BringController(api: api, store: store, clock: clock);
  }

  final FakeClock clock;
  final MemoryBringAccountStore store;
  late final FakeBringApi api;
  late final BringController controller;

  /// Angemeldet mit gewählter Liste "Zuhause"; [remember] steuert, ob das
  /// Passwort für die stille Neuanmeldung gespeichert wird.
  Future<void> connected({bool remember = false}) async {
    await controller.connect(
      FakeBringApi.knownEmail,
      FakeBringApi.knownPassword,
      remember: remember,
    );
    await controller.selectList(api.lists.first);
  }
}

Matcher _bringError(BringError error) =>
    isA<BringException>().having((e) => e.error, 'error', error);

const List<BringEntry> _items = <BringEntry>[
  BringEntry(name: 'Knoblauch', spec: '2 Zehen'),
  BringEntry(name: 'Nudeln', spec: '250 g'),
];

void main() {
  test('startet ohne Konto und lädt ein gespeichertes Konto', () async {
    final s = _Setup();
    await s.controller.load();
    expect(s.controller.isConnected, isFalse);

    await s.connected();
    final restarted = BringController(
      api: s.api,
      store: s.store,
      clock: s.clock,
    );
    await restarted.load();
    expect(restarted.isConnected, isTrue);
    expect(restarted.email, FakeBringApi.knownEmail);
    expect(restarted.listName, 'Zuhause');
    expect(restarted.hasList, isTrue);
  });

  test('Anmelden speichert das Passwort nur mit "Verbunden bleiben"', () async {
    final without = _Setup();
    await without.controller.connect(
      FakeBringApi.knownEmail,
      FakeBringApi.knownPassword,
      remember: false,
    );
    expect(without.controller.isConnected, isTrue);
    expect(without.controller.hasList, isFalse);
    expect(without.controller.hasStoredPassword, isFalse);
    final stored = without.store.account!.toJson().toString();
    expect(stored, isNot(contains(FakeBringApi.knownPassword)));
    expect(stored, contains('access-1'));

    final withPassword = _Setup();
    await withPassword.controller.connect(
      FakeBringApi.knownEmail,
      FakeBringApi.knownPassword,
    );
    expect(withPassword.controller.hasStoredPassword, isTrue);
    expect(withPassword.store.account!.password, FakeBringApi.knownPassword);
  });

  test('falsche Zugangsdaten speichern nichts und melden den Fehler', () async {
    final s = _Setup();
    await expectLater(
      s.controller.connect(FakeBringApi.knownEmail, 'falsch'),
      throwsA(_bringError(BringError.invalidCredentials)),
    );
    await expectLater(
      s.controller.connect('keine-adresse', 'x'),
      throwsA(_bringError(BringError.invalidEmail)),
    );
    expect(s.controller.isConnected, isFalse);
    expect(s.store.account, isNull);
  });

  test('Liste wählen wird gespeichert; Listen kommen von Bring!', () async {
    final s = _Setup();
    await s.controller.connect(
      FakeBringApi.knownEmail,
      FakeBringApi.knownPassword,
    );
    final lists = await s.controller.fetchLists();
    expect(lists.map((l) => l.name), <String>['Zuhause', 'Party']);
    await s.controller.selectList(lists.last);
    expect(s.controller.listName, 'Party');
    expect(s.store.account!.listUuid, 'l-party');
  });

  test('Senden legt die Artikel in der gewählten Liste ab', () async {
    final s = _Setup();
    await s.connected();
    final result = await s.controller.send(_items);
    expect(result.added, 2);
    expect(s.api.added.single.listUuid, 'l-home');
    expect(s.api.added.single.items.map((i) => i.name), <String>[
      'Knoblauch',
      'Nudeln',
    ]);
  });

  test('Senden ohne Konto oder ohne Liste verlangt Anmeldung', () async {
    final s = _Setup();
    await expectLater(
      s.controller.send(_items),
      throwsA(_bringError(BringError.authExpired)),
    );
    await s.controller.connect(
      FakeBringApi.knownEmail,
      FakeBringApi.knownPassword,
    );
    await expectLater(
      s.controller.send(_items),
      throwsA(_bringError(BringError.authExpired)),
    );
    expect(s.api.added, isEmpty);
  });

  test('fast abgelaufener Schlüssel wird vor dem Senden erneuert', () async {
    final s = _Setup();
    await s.connected();
    s.clock.advance(const Duration(days: 7)); // Ablauf in weniger als 1 Minute
    await s.controller.send(_items);
    expect(s.api.refreshes, 1);
    expect(s.api.added, hasLength(1));
    expect(s.store.account!.session.accessToken, 'access-2');
    // Der erneuerte Schlüssel gilt wieder: kein weiteres Erneuern.
    await s.controller.send(_items);
    expect(s.api.refreshes, 1);
  });

  test(
    'vom Server abgelehnter Schlüssel: einmal erneuern und wiederholen',
    () async {
      final s = _Setup();
      await s.connected();
      s.api.invalidateAccessToken();
      await s.controller.send(_items);
      expect(s.api.refreshes, 1);
      expect(s.api.added, hasLength(1));
    },
  );

  test(
    'Erneuerung abgelehnt: Konto wird vergessen, Liste bleibt für dieselbe E-Mail',
    () async {
      final s = _Setup();
      await s.connected();
      s.api.invalidateAccessToken();
      s.api.refreshRejected = true;
      await expectLater(
        s.controller.send(_items),
        throwsA(_bringError(BringError.authExpired)),
      );
      expect(s.controller.isConnected, isFalse);
      expect(s.store.account, isNull);
      expect(s.controller.lastEmail, FakeBringApi.knownEmail);

      s.api.refreshRejected = false;
      await s.controller.connect(
        FakeBringApi.knownEmail,
        FakeBringApi.knownPassword,
      );
      expect(s.controller.listName, 'Zuhause');
      expect(s.controller.hasList, isTrue);
      await s.controller.send(_items);
      expect(s.api.added, hasLength(1));
    },
  );

  test('anderes Konto nach Ablauf übernimmt die alte Liste nicht', () async {
    final s = _Setup();
    await s.connected();
    s.api.invalidateAccessToken();
    s.api.refreshRejected = true;
    await expectLater(
      s.controller.send(_items),
      throwsA(_bringError(BringError.authExpired)),
    );
    // Dieselbe Attrappe kennt nur ein Konto; Abmelden löscht die Erinnerung.
    await s.controller.disconnect();
    await s.controller.connect(
      FakeBringApi.knownEmail,
      FakeBringApi.knownPassword,
    );
    expect(s.controller.hasList, isFalse);
  });

  test('Netzfehler bleiben Netzfehler und melden nicht ab', () async {
    final s = _Setup();
    await s.connected();
    s.api.failNext = const BringException(BringError.offline);
    await expectLater(
      s.controller.send(_items),
      throwsA(_bringError(BringError.offline)),
    );
    expect(s.controller.isConnected, isTrue);
    expect(s.store.account, isNotNull);
  });

  test('Abmelden löscht das gespeicherte Konto', () async {
    final s = _Setup();
    await s.connected();
    await s.controller.disconnect();
    expect(s.controller.isConnected, isFalse);
    expect(s.store.account, isNull);
    expect(s.controller.lastEmail, FakeBringApi.knownEmail);
  });

  test(
    'busy ist während einer Anfrage gesetzt und danach wieder frei',
    () async {
      final s = _Setup();
      final states = <bool>[];
      s.controller.addListener(() => states.add(s.controller.busy));
      await s.controller.connect(
        FakeBringApi.knownEmail,
        FakeBringApi.knownPassword,
      );
      expect(states, contains(true));
      expect(s.controller.busy, isFalse);
    },
  );

  test('Speicherfehler (Schlüsselspeicher) stoppen den Ablauf nicht', () async {
    final clock = FakeClock(DateTime(2026, 10, 6, 12));
    final api = FakeBringApi(clock.now);
    final controller = BringController(
      api: api,
      store: _FailingStore(),
      clock: clock,
    );
    await controller.connect(
      FakeBringApi.knownEmail,
      FakeBringApi.knownPassword,
    );
    await controller.selectList(api.lists.first);
    expect(controller.hasList, isTrue);
    final result = await controller.send(_items);
    expect(result.added, 2);
  });

  test('spätes Laden nach dem Entsorgen wirft nicht', () async {
    final s = _Setup();
    await s.connected();
    final late = BringController(api: s.api, store: s.store, clock: s.clock);
    final loading = late.load();
    late.dispose();
    await loading;
  });

  group('Verbunden bleiben (gespeichertes Passwort)', () {
    test(
      'abgelehnter Erneuerungsschlüssel: still neu anmelden, nichts geht verloren',
      () async {
        final s = _Setup();
        await s.connected(remember: true);
        s.api.invalidateAccessToken();
        s.api.refreshRejected = true;
        final result = await s.controller.send(_items);
        expect(result.added, 2);
        expect(s.api.logins, 2, reason: 'Anmeldung + stille Neuanmeldung');
        expect(s.controller.isConnected, isTrue);
        expect(s.controller.listName, 'Zuhause');
        expect(s.controller.hasStoredPassword, isTrue);
        expect(s.store.account!.session.accessToken, 'access-2');
        expect(s.api.added.single.listUuid, 'l-home');
      },
    );

    test(
      'Passwort bei Bring! geändert: Konto und Passwort werden vergessen',
      () async {
        final s = _Setup();
        await s.connected(remember: true);
        s.api.invalidateAccessToken();
        s.api.refreshRejected = true;
        s.api.password = 'neues-passwort-456';
        await expectLater(
          s.controller.send(_items),
          throwsA(_bringError(BringError.authExpired)),
        );
        expect(s.controller.isConnected, isFalse);
        expect(s.store.account, isNull);
        expect(s.controller.lastEmail, FakeBringApi.knownEmail);
      },
    );

    test(
      'kein Netz bei der stillen Neuanmeldung: Konto und Passwort bleiben',
      () async {
        final s = _Setup();
        await s.connected(remember: true);
        s.api.invalidateAccessToken();
        s.api.refreshRejected = true;
        // Die erste Anfrage (Senden) scheitert, die Erneuerung ebenfalls; die
        // stille Neuanmeldung trifft dann auf "kein Netz".
        var calls = 0;
        s.api.onBeforeLogin = () {
          calls++;
          if (calls == 1) throw const BringException(BringError.offline);
        };
        await expectLater(
          s.controller.send(_items),
          throwsA(_bringError(BringError.offline)),
        );
        expect(s.controller.isConnected, isTrue);
        expect(s.controller.hasStoredPassword, isTrue);
        // Später mit Netz klappt es ohne Zutun des Benutzers.
        final result = await s.controller.send(_items);
        expect(result.added, 2);
      },
    );

    test('Passwort entfernen lässt die Verbindung bestehen', () async {
      final s = _Setup();
      await s.connected(remember: true);
      await s.controller.forgetPassword();
      expect(s.controller.isConnected, isTrue);
      expect(s.controller.hasStoredPassword, isFalse);
      expect(s.store.account!.password, isNull);
      expect(s.store.account!.listName, 'Zuhause');
      // Ohne Passwort greift die stille Neuanmeldung nicht mehr.
      s.api.invalidateAccessToken();
      s.api.refreshRejected = true;
      await expectLater(
        s.controller.send(_items),
        throwsA(_bringError(BringError.authExpired)),
      );
    });

    test(
      'Konto mit Passwort überlebt den Neustart (Speicher-Roundtrip)',
      () async {
        final s = _Setup();
        await s.connected(remember: true);
        final restarted = BringController(
          api: s.api,
          store: s.store,
          clock: s.clock,
        );
        await restarted.load();
        expect(restarted.hasStoredPassword, isTrue);
        expect(restarted.hasList, isTrue);
      },
    );
  });
}

/// Speicher, der bei jedem Schreiben und Lesen scheitert.
class _FailingStore implements BringAccountStore {
  @override
  Future<BringAccount?> read() async => throw StateError('gesperrt');

  @override
  Future<void> write(BringAccount account) async =>
      throw StateError('gesperrt');

  @override
  Future<void> clear() async {}
}
