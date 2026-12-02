import '../../core/json_utils.dart';
import 'backup_exception.dart';

/// Eine Migration überführt das Backup-Dokument von Version N nach N+1.
typedef BackupMigration = JsonMap Function(JsonMap document);

/// Führt ältere Backup-Versionen schrittweise auf die aktuelle Version.
///
/// Backups werden nie "in place" verändert: jede Migration erhält das
/// vollständige Dokument und liefert ein neues. Fehlt ein Zwischenschritt
/// oder ist die Version neuer als die App, wird das Backup als nicht
/// unterstützt abgelehnt.
class BackupMigrator {
  const BackupMigrator({
    this.currentVersion = 1,
    this.migrations = const <int, BackupMigration>{},
  });

  /// Version, die diese App schreibt und intern verarbeitet.
  final int currentVersion;

  /// Schlüssel = Ausgangsversion, z. B. `1` migriert von v1 nach v2.
  final Map<int, BackupMigration> migrations;

  bool supports(int version) {
    if (version == currentVersion) return true;
    if (version > currentVersion || version < 1) return false;
    for (var v = version; v < currentVersion; v++) {
      if (!migrations.containsKey(v)) return false;
    }
    return true;
  }

  JsonMap migrate(JsonMap document, int fromVersion) {
    if (!supports(fromVersion)) {
      throw BackupException(
        BackupErrorCode.unsupportedVersion,
        details: <String>[
          'Backup-Version $fromVersion, App unterstützt bis $currentVersion',
        ],
      );
    }
    var current = document;
    for (var v = fromVersion; v < currentVersion; v++) {
      current = migrations[v]!(current);
      current['version'] = v + 1;
    }
    return current;
  }
}
