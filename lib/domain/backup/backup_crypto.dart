import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'backup_exception.dart';

/// Verschlüsselung von Backups mit AES-256-GCM.
///
/// Dateiformat (alle Zahlen Big-Endian):
///
/// ```text
/// offset  länge  inhalt
///   0      3     Magic "ENC" (0x45 0x4E 0x43)
///   3      1     Formatversion (0x01)
///   4      4     PBKDF2-Iterationen
///   8     16     Salt
///  24     12     Nonce
///  36      n     Ciphertext
/// 36+n    16     GCM-Authentifizierungstag
/// ```
///
/// Der Schlüssel entsteht per PBKDF2-HMAC-SHA256 aus dem Passwort. Header
/// (Offset 0–23) und Nonce gehen als zusätzliche authentifizierte Daten
/// (AAD) in GCM ein, sodass auch der Header gegen Manipulation geschützt ist.
/// Das Passwort wird niemals gespeichert.
class BackupCrypto {
  const BackupCrypto();

  static const List<int> magic = <int>[0x45, 0x4E, 0x43];
  static const int formatVersion = 1;
  static const int defaultIterations = 200000;
  static const int saltLength = 16;
  static const int nonceLength = 12;
  static const int tagLength = 16;
  static const int _headerLength = 3 + 1 + 4 + saltLength + nonceLength;

  /// Erkennt verschlüsselte Backups anhand der Magic Bytes.
  static bool isEncrypted(List<int> bytes) =>
      bytes.length >= magic.length &&
      bytes[0] == magic[0] &&
      bytes[1] == magic[1] &&
      bytes[2] == magic[2];

  Future<Uint8List> encrypt(
    List<int> plain,
    String password, {
    int iterations = defaultIterations,
    Random? random,
  }) async {
    if (password.isEmpty) {
      throw ArgumentError('Passwort darf nicht leer sein');
    }
    final rng = random ?? Random.secure();
    final salt = Uint8List.fromList(
      List<int>.generate(saltLength, (_) => rng.nextInt(256)),
    );
    final nonce = Uint8List.fromList(
      List<int>.generate(nonceLength, (_) => rng.nextInt(256)),
    );

    final header = BytesBuilder()
      ..add(magic)
      ..addByte(formatVersion)
      ..add(_uint32(iterations))
      ..add(salt)
      ..add(nonce);
    final headerBytes = header.toBytes();

    final key = await _deriveKey(password, salt, iterations);
    final box = await AesGcm.with256bits().encrypt(
      plain,
      secretKey: key,
      nonce: nonce,
      aad: headerBytes,
    );

    return (BytesBuilder()
          ..add(headerBytes)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .toBytes();
  }

  Future<Uint8List> decrypt(List<int> data, String password) async {
    if (!isEncrypted(data)) {
      throw const BackupException(BackupErrorCode.notABackup);
    }
    if (data.length < _headerLength + tagLength) {
      throw const BackupException(
        BackupErrorCode.unreadable,
        details: <String>['Verschlüsselte Datei ist zu kurz'],
      );
    }
    final version = data[3];
    if (version != formatVersion) {
      throw BackupException(
        BackupErrorCode.unsupportedVersion,
        details: <String>['Verschlüsselungsformat $version'],
      );
    }
    final view = ByteData.sublistView(
      Uint8List.fromList(data.sublist(0, _headerLength)),
    );
    final iterations = view.getUint32(4, Endian.big);
    if (iterations < 1 || iterations > 20000000) {
      throw const BackupException(
        BackupErrorCode.unreadable,
        details: <String>['Ungültige Iterationszahl'],
      );
    }
    final salt = data.sublist(8, 8 + saltLength);
    final nonce = data.sublist(8 + saltLength, _headerLength);
    final headerBytes = data.sublist(0, _headerLength);
    final cipherText = data.sublist(_headerLength, data.length - tagLength);
    final tag = data.sublist(data.length - tagLength);

    final key = await _deriveKey(password, salt, iterations);
    try {
      final clear = await AesGcm.with256bits().decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(tag)),
        secretKey: key,
        aad: headerBytes,
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw const BackupException(BackupErrorCode.wrongPassword);
    }
  }

  Future<SecretKey> _deriveKey(
    String password,
    List<int> salt,
    int iterations,
  ) {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    return pbkdf2.deriveKeyFromPassword(password: password, nonce: salt);
  }

  Uint8List _uint32(int value) {
    final data = ByteData(4)..setUint32(0, value, Endian.big);
    return data.buffer.asUint8List();
  }
}
