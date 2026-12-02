import 'conversion_info.dart';
import 'quantity.dart';
import 'unit_catalog.dart';
import 'unit_def.dart';

/// Zentrale Umrechnungsschicht.
///
/// * Einheiten derselben Dimension (g/kg/mg, ml/l/EL/TL/Tasse, Stück) werden
///   direkt umgerechnet.
/// * Einheiten verschiedener Dimensionen (Gramm ↔ Zehe) werden ausschließlich
///   umgerechnet, wenn die Zutat passende [ConversionInfo] mitbringt.
/// * Alles andere liefert `null` – es wird nie blind aggregiert.
class UnitConverter {
  const UnitConverter();

  /// Rechnet [amount] von [fromId] nach [toId] um oder liefert `null`.
  double? convert(
    double amount,
    String fromId,
    String toId, {
    ConversionInfo? info,
  }) {
    final from = UnitCatalog.find(fromId);
    final to = UnitCatalog.find(toId);
    if (from == null || to == null) return null;
    if (from.dimension == to.dimension) {
      return amount * from.factor / to.factor;
    }
    if (info == null || info.isEmpty) return null;
    final grams = _toGrams(amount, from, info);
    if (grams == null) return null;
    return _fromGrams(grams, to, info);
  }

  Quantity? convertQuantity(Quantity q, String toId, {ConversionInfo? info}) {
    final value = convert(q.amount, q.unitId, toId, info: info);
    return value == null ? null : Quantity(value, toId);
  }

  bool areCompatible(String fromId, String toId, {ConversionInfo? info}) =>
      convert(1, fromId, toId, info: info) != null;

  /// Basiseinheit (g, ml, Stück oder die Einheit selbst) einer Einheit.
  String baseUnitOf(String unitId) {
    final unit = UnitCatalog.find(unitId);
    if (unit == null) return unitId;
    switch (unit.dimension) {
      case UnitDimensions.mass:
        return UnitIds.g;
      case UnitDimensions.volume:
        return UnitIds.ml;
      case UnitDimensions.count:
        return UnitIds.piece;
      default:
        return unit.id;
    }
  }

  /// Wählt eine gut lesbare Einheit: 1500 g → 1,5 kg, 0,25 l → 250 ml.
  Quantity humanize(Quantity q) {
    final unit = UnitCatalog.find(q.unitId);
    if (unit == null) return q;
    if (unit.dimension == UnitDimensions.mass) {
      final grams = q.amount * unit.factor;
      if (grams >= 1000) return Quantity(roundAmount(grams / 1000), UnitIds.kg);
      if (grams < 1 && grams > 0) {
        return Quantity(roundAmount(grams * 1000), UnitIds.mg);
      }
      return Quantity(roundAmount(grams), UnitIds.g);
    }
    if (unit.dimension == UnitDimensions.volume && !_isSpoonOrCup(unit)) {
      final ml = q.amount * unit.factor;
      if (ml >= 1000) return Quantity(roundAmount(ml / 1000), UnitIds.l);
      return Quantity(roundAmount(ml), UnitIds.ml);
    }
    return Quantity(roundAmount(q.amount), q.unitId);
  }

  bool _isSpoonOrCup(UnitDef unit) =>
      unit.id == UnitIds.tsp ||
      unit.id == UnitIds.tbsp ||
      unit.id == UnitIds.cup;

  double? _toGrams(double amount, UnitDef from, ConversionInfo info) {
    if (from.dimension == UnitDimensions.mass) return amount * from.factor;
    if (from.dimension == UnitDimensions.volume) {
      final density = info.gramsPerUnit[UnitIds.ml];
      return density == null ? null : amount * from.factor * density;
    }
    final perUnit = info.gramsPerUnit[_infoKey(from)];
    return perUnit == null ? null : amount * from.factor * perUnit;
  }

  double? _fromGrams(double grams, UnitDef to, ConversionInfo info) {
    if (to.dimension == UnitDimensions.mass) return grams / to.factor;
    if (to.dimension == UnitDimensions.volume) {
      final density = info.gramsPerUnit[UnitIds.ml];
      return density == null ? null : grams / density / to.factor;
    }
    final perUnit = info.gramsPerUnit[_infoKey(to)];
    return perUnit == null ? null : grams / perUnit / to.factor;
  }

  /// `none` und `piece` teilen sich dieselbe Umrechnungsangabe.
  String _infoKey(UnitDef unit) =>
      unit.dimension == UnitDimensions.count ? UnitIds.piece : unit.id;
}
