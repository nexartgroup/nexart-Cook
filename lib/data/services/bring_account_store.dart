import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'bring_api.dart';

/// Verbundenes Bring!-Konto auf diesem Gerät: Sitzung, gewählte Liste und
/// optional das Passwort, mit dem die App sich still neu anmelden kann, wenn
/// Bring! den Erneuerungsschlüssel nicht mehr annimmt ("verbunden bleiben").
class BringAccount {
  const BringAccount({
    required this.session,
    this.listUuid,
    this.listName,
    this.password,
  });

  final BringSession session;
  final String? listUuid;
  final String? listName;

  /// Nur gesetzt, wenn der Benutzer "Verbunden bleiben" gewählt hat.
  final String? password;

  bool get hasList => listUuid != null && listUuid!.isNotEmpty;
  bool get hasPassword => password != null && password!.isNotEmpty;

  BringAccount copyWith({
    BringSession? session,
    String? listUuid,
    String? listName,
  }) => BringAccount(
    session: session ?? this.session,
    listUuid: listUuid ?? this.listUuid,
    listName: listName ?? this.listName,
    password: password,
  );

  /// Dasselbe Konto ohne gespeichertes Passwort.
  BringAccount withoutPassword() =>
      BringAccount(session: session, listUuid: listUuid, listName: listName);

  Map<String, Object?> toJson() => <String, Object?>{
    'session': session.toJson(),
    if (listUuid != null) 'listUuid': listUuid,
    if (listName != null) 'listName': listName,
    if (hasPassword) 'password': password,
  };

  static BringAccount? fromJson(Object? json) {
    if (json is! Map) return null;
    final session = BringSession.fromJson(json['session']);
    if (session == null) return null;
    final listUuid = json['listUuid'];
    final listName = json['listName'];
    final password = json['password'];
    return BringAccount(
      session: session,
      listUuid: listUuid is String ? listUuid : null,
      listName: listName is String ? listName : null,
      password: password is String && password.isNotEmpty ? password : null,
    );
  }
}

/// Dauerhafter, verschlüsselter Speicher für das Bring!-Konto.
abstract interface class BringAccountStore {
  Future<BringAccount?> read();
  Future<void> write(BringAccount account);
  Future<void> clear();
}

/// Speichert im Android-Schlüsselspeicher (Keystore). Das Konto ist nicht Teil
/// der Datenbank und damit auch nicht in Backups enthalten.
class SecureBringAccountStore implements BringAccountStore {
  SecureBringAccountStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _key = 'bring_account_v1';

  @override
  Future<BringAccount?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null || raw.isEmpty) return null;
      return BringAccount.fromJson(jsonDecode(raw));
    } on Object {
      // Unlesbar (z. B. Schlüssel nach einer Systemwiederherstellung ungültig):
      // so tun, als gäbe es kein Konto; der Benutzer meldet sich neu an.
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(BringAccount account) =>
      _storage.write(key: _key, value: jsonEncode(account.toJson()));

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Object {
      // Nichts zu löschen oder Speicher nicht verfügbar.
    }
  }
}
