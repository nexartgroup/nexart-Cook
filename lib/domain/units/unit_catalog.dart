import '../localized_text.dart';
import 'unit_def.dart';

/// Katalog aller unterstützten Einheiten.
class UnitCatalog {
  const UnitCatalog._();

  static const UnitCatalog instance = UnitCatalog._();

  static const List<UnitDef> all = <UnitDef>[
    UnitDef(
      id: UnitIds.g,
      dimension: UnitDimensions.mass,
      factor: 1,
      shortName: LocalizedText({'de': 'g', 'en': 'g'}),
      singular: LocalizedText({'de': 'Gramm', 'en': 'gram'}),
      plural: LocalizedText({'de': 'Gramm', 'en': 'grams'}),
    ),
    UnitDef(
      id: UnitIds.kg,
      dimension: UnitDimensions.mass,
      factor: 1000,
      shortName: LocalizedText({'de': 'kg', 'en': 'kg'}),
      singular: LocalizedText({'de': 'Kilogramm', 'en': 'kilogram'}),
      plural: LocalizedText({'de': 'Kilogramm', 'en': 'kilograms'}),
    ),
    UnitDef(
      id: UnitIds.mg,
      dimension: UnitDimensions.mass,
      factor: 0.001,
      shortName: LocalizedText({'de': 'mg', 'en': 'mg'}),
      singular: LocalizedText({'de': 'Milligramm', 'en': 'milligram'}),
      plural: LocalizedText({'de': 'Milligramm', 'en': 'milligrams'}),
    ),
    UnitDef(
      id: UnitIds.ml,
      dimension: UnitDimensions.volume,
      factor: 1,
      shortName: LocalizedText({'de': 'ml', 'en': 'ml'}),
      singular: LocalizedText({'de': 'Milliliter', 'en': 'milliliter'}),
      plural: LocalizedText({'de': 'Milliliter', 'en': 'milliliters'}),
    ),
    UnitDef(
      id: UnitIds.cl,
      dimension: UnitDimensions.volume,
      factor: 10,
      shortName: LocalizedText({'de': 'cl', 'en': 'cl'}),
      singular: LocalizedText({'de': 'Zentiliter', 'en': 'centiliter'}),
      plural: LocalizedText({'de': 'Zentiliter', 'en': 'centiliters'}),
    ),
    UnitDef(
      id: UnitIds.dl,
      dimension: UnitDimensions.volume,
      factor: 100,
      shortName: LocalizedText({'de': 'dl', 'en': 'dl'}),
      singular: LocalizedText({'de': 'Deziliter', 'en': 'deciliter'}),
      plural: LocalizedText({'de': 'Deziliter', 'en': 'deciliters'}),
    ),
    UnitDef(
      id: UnitIds.l,
      dimension: UnitDimensions.volume,
      factor: 1000,
      shortName: LocalizedText({'de': 'l', 'en': 'l'}),
      singular: LocalizedText({'de': 'Liter', 'en': 'liter'}),
      plural: LocalizedText({'de': 'Liter', 'en': 'liters'}),
    ),
    UnitDef(
      id: UnitIds.tsp,
      dimension: UnitDimensions.volume,
      factor: 5,
      shortName: LocalizedText({'de': 'TL', 'en': 'tsp'}),
      singular: LocalizedText({'de': 'Teelöffel', 'en': 'teaspoon'}),
      plural: LocalizedText({'de': 'Teelöffel', 'en': 'teaspoons'}),
    ),
    UnitDef(
      id: UnitIds.tbsp,
      dimension: UnitDimensions.volume,
      factor: 15,
      shortName: LocalizedText({'de': 'EL', 'en': 'tbsp'}),
      singular: LocalizedText({'de': 'Esslöffel', 'en': 'tablespoon'}),
      plural: LocalizedText({'de': 'Esslöffel', 'en': 'tablespoons'}),
    ),
    UnitDef(
      id: UnitIds.cup,
      dimension: UnitDimensions.volume,
      factor: 240,
      shortName: LocalizedText({'de': 'Tasse', 'en': 'cup'}),
      singular: LocalizedText({'de': 'Tasse', 'en': 'cup'}),
      plural: LocalizedText({'de': 'Tassen', 'en': 'cups'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.piece,
      dimension: UnitDimensions.count,
      factor: 1,
      shortName: LocalizedText({'de': 'Stk.', 'en': 'pcs'}),
      singular: LocalizedText({'de': 'Stück', 'en': 'piece'}),
      plural: LocalizedText({'de': 'Stück', 'en': 'pieces'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.none,
      dimension: UnitDimensions.count,
      factor: 1,
      shortName: LocalizedText({'de': '', 'en': ''}),
      singular: LocalizedText({'de': 'ohne Einheit', 'en': 'no unit'}),
      plural: LocalizedText({'de': 'ohne Einheit', 'en': 'no unit'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.portion,
      dimension: UnitIds.portion,
      factor: 1,
      shortName: LocalizedText({'de': 'Portion', 'en': 'portion'}),
      singular: LocalizedText({'de': 'Portion', 'en': 'portion'}),
      plural: LocalizedText({'de': 'Portionen', 'en': 'portions'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.pack,
      dimension: UnitIds.pack,
      factor: 1,
      shortName: LocalizedText({'de': 'Pck.', 'en': 'pack'}),
      singular: LocalizedText({'de': 'Packung', 'en': 'pack'}),
      plural: LocalizedText({'de': 'Packungen', 'en': 'packs'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.clove,
      dimension: UnitIds.clove,
      factor: 1,
      shortName: LocalizedText({'de': 'Zehe', 'en': 'clove'}),
      singular: LocalizedText({'de': 'Zehe', 'en': 'clove'}),
      plural: LocalizedText({'de': 'Zehen', 'en': 'cloves'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.bunch,
      dimension: UnitIds.bunch,
      factor: 1,
      shortName: LocalizedText({'de': 'Bund', 'en': 'bunch'}),
      singular: LocalizedText({'de': 'Bund', 'en': 'bunch'}),
      plural: LocalizedText({'de': 'Bund', 'en': 'bunches'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.can,
      dimension: UnitIds.can,
      factor: 1,
      shortName: LocalizedText({'de': 'Dose', 'en': 'can'}),
      singular: LocalizedText({'de': 'Dose', 'en': 'can'}),
      plural: LocalizedText({'de': 'Dosen', 'en': 'cans'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.slice,
      dimension: UnitIds.slice,
      factor: 1,
      shortName: LocalizedText({'de': 'Scheibe', 'en': 'slice'}),
      singular: LocalizedText({'de': 'Scheibe', 'en': 'slice'}),
      plural: LocalizedText({'de': 'Scheiben', 'en': 'slices'}),
      useWords: true,
    ),
    UnitDef(
      id: UnitIds.pinch,
      dimension: UnitIds.pinch,
      factor: 1,
      shortName: LocalizedText({'de': 'Prise', 'en': 'pinch'}),
      singular: LocalizedText({'de': 'Prise', 'en': 'pinch'}),
      plural: LocalizedText({'de': 'Prisen', 'en': 'pinches'}),
      useWords: true,
    ),
  ];

  static final Map<String, UnitDef> _byId = <String, UnitDef>{
    for (final u in all) u.id: u,
  };

  static UnitDef? find(String id) => _byId[id];

  static bool isValid(String id) => _byId.containsKey(id);

  /// Einheiten in der Reihenfolge, in der sie in Auswahllisten erscheinen.
  static List<UnitDef> get pickerOrder => all;

  /// Einheiten, die für die Ausgabe der Rezeptmenge ("Menge: 2 Stück")
  /// gewählt werden können.
  static List<UnitDef> get yieldUnits => <UnitDef>[
    _byId[UnitIds.portion]!,
    _byId[UnitIds.piece]!,
    _byId[UnitIds.pack]!,
    _byId[UnitIds.slice]!,
    _byId[UnitIds.cup]!,
    _byId[UnitIds.l]!,
    _byId[UnitIds.kg]!,
  ];
}
