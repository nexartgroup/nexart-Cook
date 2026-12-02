/// Fehlerarten beim Erstellen/Lesen von Backups. Die Oberfläche übersetzt
/// diese Codes in verständliche, lokalisierte Meldungen – technische
/// Fehlertexte erreichen den Benutzer nie.
enum BackupErrorCode {
  /// Datei leer, abgeschnitten oder kein gültiges JSON/GZip.
  unreadable,

  /// Die Datei ist kein neXart-cook-Backup.
  notABackup,

  /// Backup stammt aus einer nicht unterstützten (neueren/unbekannten) Version.
  unsupportedVersion,

  /// Das Backup ist verschlüsselt, es wurde aber kein Passwort angegeben.
  passwordRequired,

  /// Falsches Passwort (oder verändertes Backup).
  wrongPassword,

  /// Inhalt ist lesbar, aber inkonsistent (fehlende Referenzen, ungültige Werte).
  invalidData,
}

class BackupException implements Exception {
  const BackupException(this.code, {this.details = const <String>[]});

  final BackupErrorCode code;

  /// Technische Details für Support/Debugging (nicht für Endbenutzer gedacht).
  final List<String> details;

  @override
  String toString() =>
      'BackupException($code${details.isEmpty ? '' : ', ${details.first}'})';
}
