/// Fehler beim Lesen strukturierter Daten (Backup, Rezept-Import, Datenbank).
class DataFormatException implements Exception {
  const DataFormatException(this.message, {this.path});

  final String message;

  /// Pfad zum fehlerhaften Feld, z. B. `recipes[3].ingredients[0].amount`.
  final String? path;

  @override
  String toString() => path == null ? message : '$message ($path)';
}

typedef JsonMap = Map<String, Object?>;

JsonMap asMap(Object? value, String path) {
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  throw DataFormatException('Objekt erwartet', path: path);
}

List<Object?> asList(Object? value, String path) {
  if (value is List) return value;
  throw DataFormatException('Liste erwartet', path: path);
}

String readString(JsonMap map, String key, String path, {String? fallback}) {
  final value = map[key];
  if (value is String) return value;
  if (value == null && fallback != null) return fallback;
  throw DataFormatException('Text erwartet', path: '$path.$key');
}

String? readOptionalString(JsonMap map, String key, String path) {
  final value = map[key];
  if (value == null) return null;
  if (value is String) return value.isEmpty ? null : value;
  throw DataFormatException('Text erwartet', path: '$path.$key');
}

double readDouble(JsonMap map, String key, String path, {double? fallback}) {
  final value = map[key];
  if (value is num && value.isFinite) return value.toDouble();
  if (value == null && fallback != null) return fallback;
  throw DataFormatException('Zahl erwartet', path: '$path.$key');
}

double? readOptionalDouble(JsonMap map, String key, String path) {
  final value = map[key];
  if (value == null) return null;
  if (value is num && value.isFinite) return value.toDouble();
  throw DataFormatException('Zahl erwartet', path: '$path.$key');
}

int readInt(JsonMap map, String key, String path, {int? fallback}) {
  final value = map[key];
  if (value is num && value.isFinite) return value.toInt();
  if (value == null && fallback != null) return fallback;
  throw DataFormatException('Ganzzahl erwartet', path: '$path.$key');
}

int? readOptionalInt(JsonMap map, String key, String path) {
  final value = map[key];
  if (value == null) return null;
  if (value is num && value.isFinite) return value.toInt();
  throw DataFormatException('Ganzzahl erwartet', path: '$path.$key');
}

bool readBool(JsonMap map, String key, String path, {bool? fallback}) {
  final value = map[key];
  if (value is bool) return value;
  if (value == null && fallback != null) return fallback;
  throw DataFormatException('Wahrheitswert erwartet', path: '$path.$key');
}

List<String> readStringList(JsonMap map, String key, String path) {
  final value = map[key];
  if (value == null) return const <String>[];
  if (value is! List) {
    throw DataFormatException('Liste erwartet', path: '$path.$key');
  }
  final result = <String>[];
  for (var i = 0; i < value.length; i++) {
    final item = value[i];
    if (item is! String) {
      throw DataFormatException('Text erwartet', path: '$path.$key[$i]');
    }
    result.add(item);
  }
  return result;
}

DateTime? readOptionalDate(JsonMap map, String key, String path) {
  final value = map[key];
  if (value == null) return null;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw DataFormatException('Datum erwartet', path: '$path.$key');
}

DateTime readDate(JsonMap map, String key, String path, {DateTime? fallback}) {
  final value = readOptionalDate(map, key, path);
  if (value != null) return value;
  if (fallback != null) return fallback;
  throw DataFormatException('Datum erwartet', path: '$path.$key');
}
