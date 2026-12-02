// Wochenlogik. Eine Woche beginnt immer am Montag (ISO-8601).

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Montag der Woche, in der [d] liegt (00:00 lokale Zeit).
DateTime startOfWeek(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

DateTime endOfWeek(DateTime weekStart) =>
    DateTime(weekStart.year, weekStart.month, weekStart.day + 6);

List<DateTime> weekDays(DateTime weekStart) {
  final start = startOfWeek(weekStart);
  return List<DateTime>.generate(
    7,
    (i) => DateTime(start.year, start.month, start.day + i),
    growable: false,
  );
}

DateTime addWeeks(DateTime weekStart, int weeks) => startOfWeek(
  DateTime(weekStart.year, weekStart.month, weekStart.day + 7 * weeks),
);

DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Anzahl voller Wochen zwischen den Wochenstarts von [a] und [b].
int weeksBetween(DateTime a, DateTime b) {
  final sa = startOfWeek(a);
  final sb = startOfWeek(b);
  // UTC, damit Sommerzeitwechsel die Tagesdifferenz nicht verfälschen.
  final days = DateTime.utc(
    sb.year,
    sb.month,
    sb.day,
  ).difference(DateTime.utc(sa.year, sa.month, sa.day)).inDays;
  return days ~/ 7;
}

/// ISO-8601-Kalenderwoche.
int isoWeekNumber(DateTime date) {
  final d = dateOnly(date);
  // Der Donnerstag der Woche bestimmt das ISO-Jahr.
  final thursday = DateTime(d.year, d.month, d.day + (4 - d.weekday));
  final dayOfYear = DateTime.utc(
    thursday.year,
    thursday.month,
    thursday.day,
  ).difference(DateTime.utc(thursday.year, 1, 1)).inDays;
  return dayOfYear ~/ 7 + 1;
}

/// Jahr der ISO-Kalenderwoche (kann vom Kalenderjahr abweichen).
int isoWeekYear(DateTime date) {
  final d = dateOnly(date);
  return DateTime(d.year, d.month, d.day + (4 - d.weekday)).year;
}

/// Stabiler Schlüssel `yyyy-MM-dd` für Speicherung und Vergleiche.
String dateKey(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

DateTime? tryParseDateKey(String? key) {
  if (key == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(key);
  if (match == null) return null;
  final y = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  final d = int.parse(match.group(3)!);
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final parsed = DateTime(y, m, d);
  if (parsed.year != y || parsed.month != m || parsed.day != d) return null;
  return parsed;
}

DateTime parseDateKey(String key) {
  final parsed = tryParseDateKey(key);
  if (parsed == null) {
    throw FormatException('Ungültiger Datumsschlüssel: $key');
  }
  return parsed;
}
