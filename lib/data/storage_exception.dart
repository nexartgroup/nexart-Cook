/// Fehlerarten der lokalen Datenhaltung. Die Oberfläche übersetzt sie in
/// verständliche, lokalisierte Meldungen; technische Texte (SQL, Pfade)
/// erreichen den Benutzer nie.
enum StorageErrorCode {
  /// Lesen oder Schreiben in der Datenbank ist fehlgeschlagen.
  operationFailed,

  /// Die Datenbank stammt von einer neueren App-Version.
  databaseTooNew,

  /// Die Datenbank konnte nicht geöffnet oder aktualisiert werden.
  openFailed,

  /// Eine Bilddatei konnte nicht gelesen, dekodiert oder gespeichert werden.
  imageFailed,

  /// Das Speichermedium ist voll.
  diskFull,
}

class StorageException implements Exception {
  const StorageException(this.code, {this.details});

  final StorageErrorCode code;

  /// Technische Details für Support/Debugging (nicht für Endbenutzer).
  final String? details;

  @override
  String toString() =>
      'StorageException($code${details == null ? '' : ', $details'})';
}
