import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../data/services/bring_account_store.dart';
import '../data/services/bring_api.dart';

/// Verbindung zum Bring!-Konto: anmelden, Liste wählen, Artikel senden.
/// Die Verbindung bleibt bestehen: Schlüssel werden vor Ablauf erneuert, und
/// wenn Bring! den Erneuerungsschlüssel nicht mehr annimmt, meldet sich die App
/// mit dem (verschlüsselt gespeicherten) Passwort still neu an, sofern der
/// Benutzer "Verbunden bleiben" nicht abgewählt hat. Alles läuft nur auf
/// Benutzeraktion.
class BringController extends ChangeNotifier {
  BringController({
    required BringApi api,
    required BringAccountStore store,
    required Clock clock,
  }) : _api = api,
       _store = store,
       _clock = clock;

  final BringApi _api;
  final BringAccountStore _store;
  final Clock _clock;

  BringAccount? _account;
  String? _lastEmail;

  /// Liste des Kontos, dessen Anmeldung abgelaufen ist: wird nach erneuter
  /// Anmeldung desselben Kontos wieder eingesetzt.
  ({String uuid, String name, String email})? _expiredList;
  bool _busy = false;
  bool _disposed = false;

  bool get isConnected => _account != null;
  bool get hasList => _account?.hasList ?? false;
  String? get email => _account?.session.email;
  String? get listName => _account?.listName;
  String? get listUuid => _account?.listUuid;

  /// Das Passwort ist verschlüsselt auf dem Gerät gespeichert (stille
  /// Neuanmeldung möglich).
  bool get hasStoredPassword => _account?.hasPassword ?? false;

  /// E-Mail des zuletzt verbundenen Kontos, zum Vorausfüllen nach Ablauf der
  /// Anmeldung.
  String? get lastEmail => _account?.session.email ?? _lastEmail;

  /// Eine Anfrage an Bring! läuft gerade.
  bool get busy => _busy;

  Future<void> load() async {
    final account = await _store.read();
    if (_disposed) return;
    _account = account;
    notifyListeners();
  }

  /// Sichert das Konto. Gelingt das nicht (Schlüsselspeicher gesperrt), läuft
  /// die Sitzung trotzdem weiter; nach einem Neustart wäre dann neu anzumelden.
  Future<void> _persist(BringAccount account) async {
    try {
      await _store.write(account);
    } on Object {
      // bewusst ignoriert, siehe oben
    }
  }

  /// Meldet an und speichert die Sitzung. Mit [remember] bleibt auch das
  /// Passwort (verschlüsselt) gespeichert, damit die Verbindung nie wegen
  /// eines abgelaufenen Schlüssels abreißt. Die Liste wird danach mit
  /// [fetchLists] und [selectList] gewählt.
  Future<void> connect(
    String email,
    String password, {
    bool remember = true,
  }) async {
    final session = await _guard(() => _api.login(email, password));
    final expired = _expiredList;
    final restore =
        expired != null &&
        expired.email.toLowerCase() == session.email.toLowerCase();
    _account = BringAccount(
      session: session,
      listUuid: restore ? expired.uuid : null,
      listName: restore ? expired.name : null,
      password: remember ? password : null,
    );
    _expiredList = null;
    _lastEmail = session.email;
    await _persist(_account!);
    notifyListeners();
  }

  Future<List<BringList>> fetchLists() =>
      _guard(() => _withSession((session) => _api.loadLists(session)));

  /// Liest die gewählte Liste in der Sprache [locale].
  Future<BringListContent> fetchItems(String locale) async {
    final account = _account;
    if (account == null || !account.hasList) {
      throw const BringException(BringError.authExpired);
    }
    final listUuid = account.listUuid!;
    return await _guard(
      () => _withSession(
        (session) => _api.loadItems(session, listUuid, locale: locale),
      ),
    );
  }

  Future<void> selectList(BringList list) async {
    final account = _account;
    if (account == null) {
      throw const BringException(BringError.authExpired);
    }
    _account = account.copyWith(listUuid: list.uuid, listName: list.name);
    await _persist(_account!);
    notifyListeners();
  }

  /// Schickt [items] in die gewählte Liste.
  Future<BringAddResult> send(List<BringEntry> items) async {
    final account = _account;
    if (account == null || !account.hasList) {
      throw const BringException(BringError.authExpired);
    }
    final listUuid = account.listUuid!;
    return await _guard(
      () => _withSession((session) => _api.addItems(session, listUuid, items)),
    );
  }

  /// Löscht das gespeicherte Passwort, die Verbindung bleibt bestehen. Läuft
  /// Bring!s Erneuerungsschlüssel später ab, ist dann neu anzumelden.
  Future<void> forgetPassword() async {
    final account = _account;
    if (account == null || !account.hasPassword) return;
    _account = account.withoutPassword();
    await _persist(_account!);
    notifyListeners();
  }

  /// Entfernt das Konto von diesem Gerät.
  Future<void> disconnect() async {
    _lastEmail = _account?.session.email ?? _lastEmail;
    _account = null;
    _expiredList = null;
    await _store.clear();
    notifyListeners();
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    _busy = true;
    notifyListeners();
    try {
      return await action();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Führt [action] mit gültiger Sitzung aus: erneuert den Schlüssel vorab,
  /// wenn er (fast) abgelaufen ist, und einmal nach einer Ablehnung.
  Future<T> _withSession<T>(Future<T> Function(BringSession) action) async {
    var account = _account;
    if (account == null) throw const BringException(BringError.authExpired);
    var session = account.session;
    final limit = _clock.now().add(HttpBringApi.expirySafety);
    if (!session.expiresAt.isAfter(limit)) {
      session = await _renew(account);
      account = _account!;
    }
    try {
      return await action(session);
    } on BringException catch (e) {
      if (e.error != BringError.authExpired) rethrow;
      session = await _renew(account);
      return action(session);
    }
  }

  Future<BringSession> _renew(BringAccount account) async {
    try {
      final session = await _api.refresh(account.session);
      _account = account.copyWith(session: session);
      await _persist(_account!);
      notifyListeners();
      return session;
    } on BringException catch (e) {
      if (e.error != BringError.authExpired &&
          e.error != BringError.invalidCredentials) {
        rethrow; // Netz, Zeitüberschreitung, Serverfehler: Konto behalten
      }
      // Erneuerungsschlüssel abgelehnt: still mit dem gespeicherten Passwort
      // neu anmelden, damit die Verbindung bestehen bleibt.
      final password = account.password;
      if (password != null) {
        try {
          final session = await _api.login(account.session.email, password);
          _account = account.copyWith(session: session);
          await _persist(_account!);
          notifyListeners();
          return session;
        } on BringException catch (login) {
          if (login.error != BringError.invalidCredentials &&
              login.error != BringError.invalidEmail) {
            rethrow; // z. B. kein Netz: Konto und Passwort behalten
          }
          // Das Passwort wurde bei Bring! geändert: neu anmelden.
        }
      }
      // Konto vergessen, neu anmelden (die gewählte Liste bleibt für die
      // erneute Anmeldung desselben Kontos erhalten).
      final list = account.listUuid;
      final email = account.session.email;
      await disconnect();
      if (list != null) {
        _expiredList = (uuid: list, name: account.listName ?? '', email: email);
      }
      throw const BringException(BringError.authExpired);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
