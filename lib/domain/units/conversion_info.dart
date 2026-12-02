/// Optionale, zutatenspezifische Umrechnungsinformationen.
///
/// [gramsPerUnit] gibt an, wie viel Gramm genau EINE Einheit der jeweiligen
/// Art wiegt, z. B. `{ 'clove': 5 }` (1 Knoblauchzehe = 5 g) oder
/// `{ 'ml': 1.03 }` (Dichte von Milch). Damit lassen sich auch sonst
/// inkompatible Einheiten (Zehe ↔ Gramm, Tasse ↔ Gramm) umrechnen.
class ConversionInfo {
  const ConversionInfo(this.gramsPerUnit);

  static const ConversionInfo empty = ConversionInfo(<String, double>{});

  final Map<String, double> gramsPerUnit;

  bool get isEmpty => gramsPerUnit.isEmpty;

  ConversionInfo merge(ConversionInfo? other) {
    if (other == null || other.isEmpty) return this;
    return ConversionInfo(<String, double>{
      ...other.gramsPerUnit,
      ...gramsPerUnit,
    });
  }

  Map<String, Object?> toJson() => <String, Object?>{...gramsPerUnit};

  static ConversionInfo? fromJson(Object? json) {
    if (json is! Map) return null;
    final result = <String, double>{};
    json.forEach((key, value) {
      if (key is String && value is num && value > 0 && value.isFinite) {
        result[key] = value.toDouble();
      }
    });
    return result.isEmpty ? null : ConversionInfo(result);
  }

  @override
  bool operator ==(Object other) =>
      other is ConversionInfo &&
      other.gramsPerUnit.length == gramsPerUnit.length &&
      gramsPerUnit.entries.every((e) => other.gramsPerUnit[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
    gramsPerUnit.entries.map((e) => Object.hash(e.key, e.value)),
  );
}
