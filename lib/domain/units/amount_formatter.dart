import 'package:intl/intl.dart';

import 'quantity.dart';
import 'unit_catalog.dart';
import 'unit_def.dart';

/// Formatiert Mengen für die Anzeige (lokalisierte Dezimaltrennzeichen,
/// Brüche wie ½ bei Löffeln/Stück, gebeugte Einheiten).
class AmountFormatter {
  AmountFormatter(this.languageCode)
    : _decimal = NumberFormat('0.##', languageCode);

  final String languageCode;
  final NumberFormat _decimal;

  static const Map<int, String> _fractionGlyphs = <int, String>{
    125: '⅛',
    250: '¼',
    333: '⅓',
    500: '½',
    667: '⅔',
    750: '¾',
  };

  /// Zahl ohne Einheit: `1,5`, `½`, `2 ¼`, `500`.
  String amount(double value, {bool allowFractions = false}) {
    if (!value.isFinite) return '';
    final rounded = roundAmount(value);
    if (allowFractions) {
      final whole = rounded.truncate();
      final frac = ((rounded - whole) * 1000).round();
      for (final entry in _fractionGlyphs.entries) {
        if ((frac - entry.key).abs() <= 8) {
          return whole == 0 ? entry.value : '$whole ${entry.value}';
        }
      }
    }
    return _decimal.format(rounded);
  }

  /// `500 g`, `2 EL`, `2 Zehen`, `1 Packung`; ohne Einheit nur die Zahl.
  String quantity(Quantity q) => quantityOf(q.amount, q.unitId);

  String quantityOf(double value, String unitId) {
    final unit = UnitCatalog.find(unitId);
    if (unit == null) return amount(value);
    final text = amount(value, allowFractions: unit.allowsFractions);
    final label = unit.label(languageCode, isPlural: _isPlural(value, unit));
    return label.isEmpty ? text : '$text $label';
  }

  bool _isPlural(double value, UnitDef unit) => roundAmount(value) > 1;
}
