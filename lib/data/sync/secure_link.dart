import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'sync_link.dart';

/// Verschlüsselte Verbindung zweier Handys. Beide zeigen [code]; stimmt er
/// überein, hört niemand mit und niemand sitzt dazwischen.
class SecureSyncLink {
  SecureSyncLink._(this._link, this._sendKey, this._receiveKey, this.code);

  final SyncLink _link;
  final SecretKey _sendKey;
  final SecretKey _receiveKey;

  /// Sechs Ziffern zum Vergleichen.
  final String code;

  int _sent = 0;
  int _received = 0;

  static final AesGcm _cipher = AesGcm.with256bits();

  static Uint8List _nonce(int counter) {
    final nonce = Uint8List(12);
    ByteData.sublistView(nonce).setUint64(4, counter);
    return nonce;
  }

  Future<void> send(Map<String, Object?> message) async {
    final plain = gzip.encode(utf8.encode(jsonEncode(message)));
    final box = await _cipher.encrypt(
      plain,
      secretKey: _sendKey,
      nonce: _nonce(_sent++),
    );
    await _link.send(
      Uint8List.fromList(<int>[...box.cipherText, ...box.mac.bytes]),
    );
  }

  Future<Map<String, Object?>> receive({required Duration timeout}) async {
    final bytes = await _link.receive(timeout: timeout);
    if (bytes.length < 16) throw const SyncException(SyncError.protocol);
    try {
      final plain = await _cipher.decrypt(
        SecretBox(
          Uint8List.sublistView(bytes, 0, bytes.length - 16),
          nonce: _nonce(_received++),
          mac: Mac(Uint8List.sublistView(bytes, bytes.length - 16)),
        ),
        secretKey: _receiveKey,
      );
      final decoded = jsonDecode(utf8.decode(gzip.decode(plain)));
      return (decoded as Map<String, Object?>);
    } on SecretBoxAuthenticationError {
      throw const SyncException(SyncError.protocol, 'Prüfsumme falsch');
    } on FormatException catch (e) {
      throw SyncException(SyncError.protocol, e.message);
    } on TypeError {
      throw const SyncException(SyncError.protocol);
    }
  }

  Future<void> close() => _link.close();

  // --- Schlüsselaustausch ---------------------------------------------

  static const int _version = 1;
  static const Duration _step = Duration(seconds: 20);

  /// Für das Handy, das sich verbindet. Es legt sich zuerst per Prüfsumme auf
  /// seinen Schlüssel fest, damit niemand dazwischen passende Zahlen suchen
  /// kann.
  static Future<SecureSyncLink> connect(SyncLink link) async {
    final keys = await X25519().newKeyPair();
    final own = Uint8List.fromList((await keys.extractPublicKey()).bytes);
    final nonce = _random(16);
    await _plain(link, <String, Object?>{
      'nxc': 'sync',
      'v': _version,
      'commit': base64Encode(await _hash(<int>[...own, ...nonce])),
    });
    final reply = await _readPlain(link);
    _checkVersion(reply);
    final other = _bytes(reply, 'pk', 32);
    final otherNonce = _bytes(reply, 'nonce', 16);
    await _plain(link, <String, Object?>{
      'pk': base64Encode(own),
      'nonce': base64Encode(nonce),
    });
    return _derive(
      link,
      keys,
      other,
      transcript: <int>[...own, ...other, ...nonce, ...otherNonce],
      connecting: true,
    );
  }

  /// Für das wartende Handy.
  static Future<SecureSyncLink> accept(SyncLink link) async {
    final hello = await _readPlain(link);
    if (hello['nxc'] != 'sync') throw const SyncException(SyncError.protocol);
    _checkVersion(hello);
    final commit = _bytes(hello, 'commit', 32);
    final keys = await X25519().newKeyPair();
    final own = Uint8List.fromList((await keys.extractPublicKey()).bytes);
    final nonce = _random(16);
    await _plain(link, <String, Object?>{
      'v': _version,
      'pk': base64Encode(own),
      'nonce': base64Encode(nonce),
    });
    final reveal = await _readPlain(link);
    final other = _bytes(reveal, 'pk', 32);
    final otherNonce = _bytes(reveal, 'nonce', 16);
    final expected = await _hash(<int>[...other, ...otherNonce]);
    if (!_equal(expected, commit)) {
      throw const SyncException(SyncError.protocol, 'Schlüssel passt nicht');
    }
    return _derive(
      link,
      keys,
      other,
      transcript: <int>[...other, ...own, ...otherNonce, ...nonce],
      connecting: false,
    );
  }

  static Future<SecureSyncLink> _derive(
    SyncLink link,
    SimpleKeyPair keys,
    Uint8List other, {
    required List<int> transcript,
    required bool connecting,
  }) async {
    final shared = await X25519().sharedSecretKey(
      keyPair: keys,
      remotePublicKey: SimplePublicKey(other, type: KeyPairType.x25519),
    );
    final salt = await _hash(transcript);
    Future<SecretKey> key(String purpose, [int length = 32]) => Hkdf(
      hmac: Hmac.sha256(),
      outputLength: length,
    ).deriveKey(secretKey: shared, nonce: salt, info: utf8.encode(purpose));
    final toHost = await key('nxc sync to host');
    final toGuest = await key('nxc sync to guest');
    final digits = await (await key('nxc sync code', 4)).extractBytes();
    final number =
        ByteData.sublistView(Uint8List.fromList(digits)).getUint32(0) % 1000000;
    return SecureSyncLink._(
      link,
      connecting ? toHost : toGuest,
      connecting ? toGuest : toHost,
      number.toString().padLeft(6, '0'),
    );
  }

  static Future<void> _plain(SyncLink link, Map<String, Object?> message) =>
      link.send(Uint8List.fromList(utf8.encode(jsonEncode(message))));

  static Future<Map<String, Object?>> _readPlain(SyncLink link) async {
    final bytes = await link.receive(timeout: _step);
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;
    } on Object {
      throw const SyncException(SyncError.protocol);
    }
  }

  static void _checkVersion(Map<String, Object?> message) {
    if (message['v'] != _version) {
      throw const SyncException(
        SyncError.protocol,
        'Andere Version von neXart cook',
      );
    }
  }

  static Uint8List _bytes(Map<String, Object?> m, String key, int length) {
    final value = m[key];
    if (value is String) {
      try {
        final bytes = base64Decode(value);
        if (bytes.length == length) return bytes;
      } on FormatException {
        // siehe unten
      }
    }
    throw SyncException(SyncError.protocol, 'Feld $key fehlt');
  }

  static Future<Uint8List> _hash(List<int> bytes) async =>
      Uint8List.fromList((await Sha256().hash(bytes)).bytes);

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }

  static Uint8List _random(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }
}
