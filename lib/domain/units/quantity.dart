/// Menge mit Einheit als unveränderliches Value Object.
class Quantity {
  const Quantity(this.amount, this.unitId);

  final double amount;
  final String unitId;

  Quantity scaled(double factor) => Quantity(amount * factor, unitId);

  Quantity copyWith({double? amount, String? unitId}) =>
      Quantity(amount ?? this.amount, unitId ?? this.unitId);

  Map<String, Object?> toJson() => <String, Object?>{
    'amount': amount,
    'unit': unitId,
  };

  @override
  bool operator ==(Object other) =>
      other is Quantity && other.amount == amount && other.unitId == unitId;

  @override
  int get hashCode => Object.hash(amount, unitId);

  @override
  String toString() => 'Quantity($amount $unitId)';
}

/// Rundet auf drei Nachkommastellen und entfernt Gleitkomma-Rauschen.
double roundAmount(double value) => (value * 1000).round() / 1000;

/// Toleranz für Mengenvergleiche (0,1 % bzw. mindestens 0,0005).
bool amountsEqual(double a, double b) {
  final tolerance =
      [a.abs(), b.abs(), 0.5].reduce((x, y) => x > y ? x : y) * 0.001;
  return (a - b).abs() <= tolerance;
}
