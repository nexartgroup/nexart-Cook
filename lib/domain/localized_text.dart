/// Systemseitig mehrsprachiger Text, gespeichert als `Map<Sprachcode, Text>`.
///
/// Eine zusätzliche Sprache erfordert nur einen weiteren Eintrag in der Map,
/// niemals eine Schemaänderung. Vom Benutzer erstellte Inhalte (Rezeptnamen,
/// Personen, ...) werden bewusst NICHT als [LocalizedText] gespeichert.
class LocalizedText {
  const LocalizedText(this.values);

  const LocalizedText.empty() : values = const <String, String>{};

  factory LocalizedText.of({required String de, required String en}) =>
      LocalizedText(<String, String>{'de': de, 'en': en});

  final Map<String, String> values;

  static const List<String> fallbackOrder = <String>['en', 'de'];

  bool get isEmpty => values.isEmpty;

  /// Liefert den Text für [languageCode]; fällt auf Englisch, Deutsch und
  /// schließlich den ersten vorhandenen Eintrag zurück.
  String resolve(String languageCode) {
    final exact = values[languageCode];
    if (exact != null && exact.isNotEmpty) return exact;
    for (final fallback in fallbackOrder) {
      final value = values[fallback];
      if (value != null && value.isNotEmpty) return value;
    }
    for (final value in values.values) {
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  LocalizedText withValue(String languageCode, String text) =>
      LocalizedText(<String, String>{...values, languageCode: text});

  Map<String, String> toJson() => Map<String, String>.of(values);

  /// Liest eine Map aus JSON. Ungültige Einträge werden verworfen.
  factory LocalizedText.fromJson(Object? json) {
    if (json is! Map) return const LocalizedText.empty();
    final result = <String, String>{};
    json.forEach((key, value) {
      if (key is String && value is String) result[key] = value;
    });
    return LocalizedText(result);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalizedText &&
      other.values.length == values.length &&
      values.entries.every((e) => other.values[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
    values.entries.map((e) => Object.hash(e.key, e.value)),
  );

  @override
  String toString() => 'LocalizedText($values)';
}
