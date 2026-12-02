import 'dart:convert';

/// Hilfsfunktionen für die Abbildung von Modellen auf Tabellenzeilen.
List<String> decodeStringList(Object? raw) {
  if (raw is! String || raw.isEmpty) return const <String>[];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded.whereType<String>().toList(growable: false);
    }
  } on FormatException {
    // Beschädigte Zeile: leere Liste statt Absturz.
  }
  return const <String>[];
}

String encodeStringList(List<String> values) => jsonEncode(values);

Map<String, Object?> decodeJsonMap(Object? raw) {
  if (raw is! String || raw.isEmpty) return const <String, Object?>{};
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map) return decoded.map((k, v) => MapEntry(k.toString(), v));
  } on FormatException {
    // siehe oben
  }
  return const <String, Object?>{};
}

String encodeJsonMap(Map<String, Object?> values) => jsonEncode(values);

int? msOrNull(DateTime? value) => value?.toUtc().millisecondsSinceEpoch;

DateTime fromMs(Object? value) => DateTime.fromMillisecondsSinceEpoch(
  (value as num?)?.toInt() ?? 0,
  isUtc: true,
).toLocal();

DateTime? fromMsOrNull(Object? value) => value == null ? null : fromMs(value);

int boolToInt(bool value) => value ? 1 : 0;

bool intToBool(Object? value) => value == 1 || value == true;
