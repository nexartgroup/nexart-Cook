import 'package:intl/intl.dart';

/// Dateigröße für die Anzeige: `812 B`, `1,4 KB`, `2,3 MB` (lokales Dezimalzeichen).
String formatFileSize(int bytes, String languageCode) {
  final format = NumberFormat('0.#', languageCode);
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${format.format(kb)} KB';
  final mb = kb / 1024;
  if (mb < 1024) return '${format.format(mb)} MB';
  return '${format.format(mb / 1024)} GB';
}
