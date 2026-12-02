import '../units/unit_def.dart';

/// Was die Mengenangabe auf einer Packung hergibt, z. B. "2 x 340 g",
/// "680 g (2 x 340 g)", "6 Stück" oder "480 g".
class PackInfo {
  const PackInfo({this.count, this.itemAmount, this.unitId});

  static const PackInfo unknown = PackInfo();

  /// Anzahl der Stücke bzw. Einzelpackungen; `null`, wenn nicht angegeben.
  final int? count;

  /// Gewicht oder Volumen je Stück (ohne [count]: der ganzen Packung).
  final double? itemAmount;

  /// Einheit zu [itemAmount].
  final String? unitId;

  /// Ob die Packung mehr als ein Stück enthält.
  bool get hasSeveralItems => (count ?? 0) > 1;

  /// Gewicht oder Volumen der ganzen Packung in [unitId].
  double? get totalAmount {
    final amount = itemAmount;
    return amount == null ? null : amount * (count ?? 1);
  }

  /// Gewicht der ganzen Packung in Gramm, wenn die Angabe ein Gewicht ist.
  double? get totalGrams {
    final total = totalAmount;
    if (total == null) return null;
    return switch (unitId) {
      UnitIds.g => total,
      UnitIds.kg => total * 1000,
      UnitIds.mg => total / 1000,
      _ => null,
    };
  }

  static const String _number = r'(\d+(?:[.,]\d+)?)';
  static const String _measure = r'(mg|kg|gramm|gr|g|ml|cl|dl|liter|ltr|l)';

  /// "2 x 340 g", "6x0,33l".
  static final RegExp _multi = RegExp(
    '(?<![\\d.,])(\\d{1,3})\\s*[x×*]\\s*$_number\\s*$_measure(?![a-zäöü])',
    caseSensitive: false,
  );

  /// "340 g x 2".
  static final RegExp _multiReversed = RegExp(
    '$_number\\s*$_measure\\s*[x×*]\\s*(\\d{1,3})(?![\\d.,]|\\s*$_measure)',
    caseSensitive: false,
  );

  static final RegExp _pieces = RegExp(
    r'(?<![\d.,])(\d{1,3})\s*(?:stück|stueck|stk\.?|st\.|pcs\.?|pieces?|'
    r'pizzen|pizzas?|beutel|riegel|dosen|flaschen|becher|portionsbeutel)'
    r'(?![a-zäöü])',
    caseSensitive: false,
  );

  static final RegExp _single = RegExp(
    '(?<![\\d.,])$_number\\s*$_measure(?![a-zäöü])',
    caseSensitive: false,
  );

  static PackInfo parse(String? quantity) {
    final text = quantity?.trim() ?? '';
    if (text.isEmpty) return unknown;

    final multi = _multi.firstMatch(text);
    if (multi != null) {
      return _of(
        count: int.parse(multi.group(1)!),
        amount: _value(multi.group(2)!),
        measure: multi.group(3)!,
      );
    }
    final reversed = _multiReversed.firstMatch(text);
    if (reversed != null) {
      return _of(
        count: int.parse(reversed.group(3)!),
        amount: _value(reversed.group(1)!),
        measure: reversed.group(2)!,
      );
    }
    final pieces = _pieces.firstMatch(text);
    final count = pieces == null ? null : int.parse(pieces.group(1)!);
    final single = _single.firstMatch(text);
    if (single == null) return _of(count: count);
    final amount = _value(single.group(1)!);
    // "2 Stück, 680 g": die Menge gilt für die ganze Packung.
    return _of(
      count: count,
      amount: amount != null && count != null && count > 1
          ? amount / count
          : amount,
      measure: single.group(2)!,
    );
  }

  static PackInfo _of({int? count, double? amount, String? measure}) {
    final validCount = count != null && count >= 1 && count <= 200
        ? count
        : null;
    final unit = measure == null ? null : _unit(measure);
    final validAmount = amount != null && amount > 0 && amount.isFinite;
    if (unit == null || !validAmount) return PackInfo(count: validCount);
    return PackInfo(count: validCount, itemAmount: amount, unitId: unit);
  }

  static double? _value(String text) =>
      double.tryParse(text.replaceAll(',', '.'));

  static String? _unit(String measure) => switch (measure.toLowerCase()) {
    'mg' => UnitIds.mg,
    'g' || 'gr' || 'gramm' => UnitIds.g,
    'kg' => UnitIds.kg,
    'ml' => UnitIds.ml,
    'cl' => UnitIds.cl,
    'dl' => UnitIds.dl,
    'l' || 'ltr' || 'liter' => UnitIds.l,
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is PackInfo &&
      other.count == count &&
      other.itemAmount == itemAmount &&
      other.unitId == unitId;

  @override
  int get hashCode => Object.hash(count, itemAmount, unitId);

  @override
  String toString() => 'PackInfo($count × $itemAmount $unitId)';
}
