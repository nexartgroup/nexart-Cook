import '../localized_text.dart';

/// Eine Mengeneinheit des Systems (lokalisiert über [LocalizedText]).
///
/// Einheiten derselben [dimension] lassen sich über [factor] ineinander
/// umrechnen. Zählbare Einheiten wie Zehe, Packung oder Bund besitzen eine
/// eigene Dimension und werden NIE blind in andere Einheiten umgerechnet.
class UnitDef {
  const UnitDef({
    required this.id,
    required this.dimension,
    required this.factor,
    required this.shortName,
    required this.singular,
    required this.plural,
    this.useWords = false,
  });

  final String id;

  /// `mass`, `volume`, `count` oder eine eigene Dimension (z. B. `clove`).
  final String dimension;

  /// Faktor zur Basiseinheit der Dimension (g, ml, Stück).
  final double factor;

  final LocalizedText shortName;
  final LocalizedText singular;
  final LocalizedText plural;

  /// Zählbare Einheiten werden als Wort ausgeschrieben und gebeugt
  /// ("2 Zehen"), Maßeinheiten als Kürzel ("500 g").
  final bool useWords;

  bool get isMass => dimension == UnitDimensions.mass;
  bool get isVolume => dimension == UnitDimensions.volume;

  /// Brüche (½, ¼) sind nur bei nicht-metrischen Einheiten sinnvoll.
  bool get allowsFractions =>
      !isMass &&
      (!isVolume ||
          id == UnitIds.tsp ||
          id == UnitIds.tbsp ||
          id == UnitIds.cup);

  /// Text für die Anzeige hinter einer Menge.
  String label(String languageCode, {required bool isPlural}) {
    if (id == UnitIds.none) return '';
    if (useWords) {
      return (isPlural ? plural : singular).resolve(languageCode);
    }
    return shortName.resolve(languageCode);
  }

  /// Text für Auswahllisten, z. B. "EL · Esslöffel".
  String pickerLabel(String languageCode) {
    final short = shortName.resolve(languageCode);
    if (id == UnitIds.none) return singular.resolve(languageCode);
    if (useWords) return singular.resolve(languageCode);
    final long = singular.resolve(languageCode);
    return short == long ? short : '$short · $long';
  }
}

abstract final class UnitDimensions {
  static const String mass = 'mass';
  static const String volume = 'volume';
  static const String count = 'count';
}

abstract final class UnitIds {
  static const String mg = 'mg';
  static const String g = 'g';
  static const String kg = 'kg';
  static const String ml = 'ml';
  static const String cl = 'cl';
  static const String dl = 'dl';
  static const String l = 'l';
  static const String tsp = 'tsp';
  static const String tbsp = 'tbsp';
  static const String cup = 'cup';
  static const String pinch = 'pinch';
  static const String piece = 'piece';
  static const String none = 'none';
  static const String portion = 'portion';
  static const String pack = 'pack';
  static const String clove = 'clove';
  static const String bunch = 'bunch';
  static const String can = 'can';
  static const String slice = 'slice';
}
