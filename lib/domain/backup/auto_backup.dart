import '../../core/week.dart';

/// Wie oft automatisch gesichert wird.
enum AutoBackupInterval { daily, weekly }

/// Warum die letzte Sicherung nicht klappte.
enum AutoBackupProblem { folderUnavailable, failed }

/// Ein vom Benutzer freigegebener Ordner auf dem Gerät.
class BackupFolder {
  const BackupFolder({required this.uri, required this.name});

  /// Adresse, unter der Android den Zugriff gewährt.
  final String uri;
  final String name;
}

/// Eine Datei in diesem Ordner.
class FolderFile {
  const FolderFile({required this.id, required this.name, this.size = 0});

  final String id;
  final String name;
  final int size;
}

/// Einstellungen und Stand der automatischen Sicherung. Sie gelten nur für
/// dieses Gerät und stehen deshalb nicht in den Sicherungen.
class AutoBackupState {
  const AutoBackupState({
    this.enabled = false,
    this.interval = AutoBackupInterval.daily,
    this.folder,
    this.checkedAt,
    this.savedAt,
    this.fingerprint,
    this.problem,
  });

  final bool enabled;
  final AutoBackupInterval interval;
  final BackupFolder? folder;

  /// Letzter erfolgreiche Lauf (auch wenn nichts zu schreiben war).
  final DateTime? checkedAt;

  /// Zeitpunkt der letzten geschriebenen Datei.
  final DateTime? savedAt;

  /// Kennzeichen des zuletzt gesicherten Bestands.
  final String? fingerprint;
  final AutoBackupProblem? problem;

  /// Ob wieder gesichert werden soll: täglich einmal je Kalendertag,
  /// wöchentlich frühestens sieben Tage später.
  bool isDue(DateTime now) {
    if (!enabled || folder == null) return false;
    final last = checkedAt;
    if (last == null) return true;
    final days = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(last.year, last.month, last.day)).inDays;
    // Eine zurückgestellte Uhr soll das Sichern nicht aufhalten.
    return days < 0 || days >= (interval == AutoBackupInterval.daily ? 1 : 7);
  }

  AutoBackupState copyWith({
    bool? enabled,
    AutoBackupInterval? interval,
    BackupFolder? folder,
    DateTime? checkedAt,
    DateTime? savedAt,
    String? fingerprint,
    AutoBackupProblem? problem,
    bool clearHistory = false,
    bool clearProblem = false,
  }) => AutoBackupState(
    enabled: enabled ?? this.enabled,
    interval: interval ?? this.interval,
    folder: folder ?? this.folder,
    checkedAt: clearHistory ? null : (checkedAt ?? this.checkedAt),
    savedAt: clearHistory ? null : (savedAt ?? this.savedAt),
    fingerprint: clearHistory ? null : (fingerprint ?? this.fingerprint),
    problem: clearProblem ? null : (problem ?? this.problem),
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'enabled': enabled,
    'interval': interval.name,
    if (folder != null) 'folderUri': folder!.uri,
    if (folder != null) 'folderName': folder!.name,
    if (checkedAt != null) 'checkedAt': checkedAt!.toIso8601String(),
    if (savedAt != null) 'savedAt': savedAt!.toIso8601String(),
    if (fingerprint != null) 'fingerprint': fingerprint,
    if (problem != null) 'problem': problem!.name,
  };

  /// Unlesbare Angaben werden übergangen; schlimmstenfalls ist die Sicherung
  /// wieder aus.
  factory AutoBackupState.fromJson(Map<String, Object?> json) {
    String? text(String key) {
      final value = json[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    DateTime? time(String key) => DateTime.tryParse(text(key) ?? '');
    final uri = text('folderUri');
    return AutoBackupState(
      enabled: json['enabled'] == true,
      interval:
          AutoBackupInterval.values.asNameMap()[text('interval')] ??
          AutoBackupInterval.daily,
      folder: uri == null
          ? null
          : BackupFolder(uri: uri, name: text('folderName') ?? uri),
      checkedAt: time('checkedAt'),
      savedAt: time('savedAt'),
      fingerprint: text('fingerprint'),
      problem: AutoBackupProblem.values.asNameMap()[text('problem')],
    );
  }
}

/// Namen der automatischen Sicherungen und welche bleiben.
class AutoBackupFiles {
  const AutoBackupFiles._();

  /// So viele Sicherungen bleiben im Ordner.
  static const int keep = 7;

  static const String prefix = 'nexartcook-auto-';

  static final RegExp _pattern = RegExp(
    r'^nexartcook-auto-(\d{4}-\d{2}-\d{2})_(\d{2})-(\d{2})-(\d{2})\.json\.gz$',
  );

  static String name(DateTime time) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '$prefix${dateKey(time)}_${two(time.hour)}-${two(time.minute)}-'
        '${two(time.second)}.json.gz';
  }

  /// Zeitpunkt aus dem Namen; `null`, wenn die Datei keine unserer
  /// Sicherungen ist.
  static DateTime? timeOf(String name) {
    final match = _pattern.firstMatch(name);
    if (match == null) return null;
    final day = tryParseDateKey(match.group(1));
    if (day == null) return null;
    return DateTime(
      day.year,
      day.month,
      day.day,
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
    );
  }

  /// Nur unsere Sicherungen, die neueste zuerst.
  static List<FolderFile> own(Iterable<FolderFile> files) {
    final list = <FolderFile>[
      for (final f in files)
        if (timeOf(f.name) != null) f,
    ];
    list.sort((a, b) => timeOf(b.name)!.compareTo(timeOf(a.name)!));
    return list;
  }
}
