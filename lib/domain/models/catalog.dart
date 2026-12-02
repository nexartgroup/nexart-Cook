import '../localized_text.dart';

/// Warengruppe (Einkaufsgruppe). Systemgruppen sind lokalisiert; eigene
/// Gruppen tragen nur einen Eintrag in ihrer [names]-Map.
class FoodCategory {
  const FoodCategory({
    required this.id,
    required this.names,
    required this.sortOrder,
    this.isSystem = true,
  });

  final String id;
  final LocalizedText names;
  final int sortOrder;
  final bool isSystem;

  static const String produce = 'produce';
  static const String bakery = 'bakery';
  static const String dairy = 'dairy';
  static const String meatFish = 'meat_fish';
  static const String frozen = 'frozen';
  static const String pantry = 'pantry';
  static const String canned = 'canned';
  static const String spices = 'spices';
  static const String beverages = 'beverages';
  static const String sweets = 'sweets';
  static const String household = 'household';
  static const String other = 'other';

  static const List<FoodCategory> defaults = <FoodCategory>[
    FoodCategory(
      id: produce,
      names: LocalizedText({'de': 'Obst & Gemüse', 'en': 'Fruit & Vegetables'}),
      sortOrder: 0,
    ),
    FoodCategory(
      id: bakery,
      names: LocalizedText({'de': 'Brot & Backwaren', 'en': 'Bread & Bakery'}),
      sortOrder: 1,
    ),
    FoodCategory(
      id: dairy,
      names: LocalizedText({
        'de': 'Milchprodukte & Eier',
        'en': 'Dairy & Eggs',
      }),
      sortOrder: 2,
    ),
    FoodCategory(
      id: meatFish,
      names: LocalizedText({'de': 'Fleisch & Fisch', 'en': 'Meat & Fish'}),
      sortOrder: 3,
    ),
    FoodCategory(
      id: frozen,
      names: LocalizedText({'de': 'Tiefkühl', 'en': 'Frozen'}),
      sortOrder: 4,
    ),
    FoodCategory(
      id: pantry,
      names: LocalizedText({'de': 'Trockenwaren', 'en': 'Dry Goods'}),
      sortOrder: 5,
    ),
    FoodCategory(
      id: canned,
      names: LocalizedText({
        'de': 'Konserven & Gläser',
        'en': 'Canned & Jarred',
      }),
      sortOrder: 6,
    ),
    FoodCategory(
      id: spices,
      names: LocalizedText({
        'de': 'Gewürze, Öle & Soßen',
        'en': 'Spices, Oils & Sauces',
      }),
      sortOrder: 7,
    ),
    FoodCategory(
      id: beverages,
      names: LocalizedText({'de': 'Getränke', 'en': 'Beverages'}),
      sortOrder: 8,
    ),
    FoodCategory(
      id: sweets,
      names: LocalizedText({'de': 'Süßes & Snacks', 'en': 'Sweets & Snacks'}),
      sortOrder: 9,
    ),
    FoodCategory(
      id: household,
      names: LocalizedText({'de': 'Haushalt', 'en': 'Household'}),
      sortOrder: 10,
    ),
    FoodCategory(
      id: other,
      names: LocalizedText({'de': 'Sonstiges', 'en': 'Other'}),
      sortOrder: 11,
    ),
  ];
}

/// Ernährungsform (systemseitig lokalisiert, ohne eigene DB-Tabelle).
class Diet {
  const Diet(this.id, this.names);

  final String id;
  final LocalizedText names;
}

abstract final class DietCatalog {
  static const String vegetarian = 'vegetarian';
  static const String vegan = 'vegan';
  static const String pescetarian = 'pescetarian';
  static const String glutenFree = 'gluten_free';
  static const String lactoseFree = 'lactose_free';
  static const String nutFree = 'nut_free';
  static const String lowCarb = 'low_carb';
  static const String halal = 'halal';
  static const String kosher = 'kosher';

  static const List<Diet> all = <Diet>[
    Diet(vegetarian, LocalizedText({'de': 'Vegetarisch', 'en': 'Vegetarian'})),
    Diet(vegan, LocalizedText({'de': 'Vegan', 'en': 'Vegan'})),
    Diet(
      pescetarian,
      LocalizedText({'de': 'Pescetarisch', 'en': 'Pescetarian'}),
    ),
    Diet(glutenFree, LocalizedText({'de': 'Glutenfrei', 'en': 'Gluten-free'})),
    Diet(
      lactoseFree,
      LocalizedText({'de': 'Laktosefrei', 'en': 'Lactose-free'}),
    ),
    Diet(nutFree, LocalizedText({'de': 'Nussfrei', 'en': 'Nut-free'})),
    Diet(lowCarb, LocalizedText({'de': 'Low Carb', 'en': 'Low carb'})),
    Diet(halal, LocalizedText({'de': 'Halal', 'en': 'Halal'})),
    Diet(kosher, LocalizedText({'de': 'Koscher', 'en': 'Kosher'})),
  ];

  static final Map<String, Diet> _byId = <String, Diet>{
    for (final d in all) d.id: d,
  };

  /// Welche Ernährungsformen eine Form automatisch miterfüllt.
  static const Map<String, Set<String>> _implies = <String, Set<String>>{
    vegan: <String>{vegetarian, pescetarian, lactoseFree},
    vegetarian: <String>{pescetarian},
  };

  static Diet? find(String id) => _byId[id];

  static bool isValid(String id) => _byId.containsKey(id);

  /// `true`, wenn ein Rezept mit [recipeDiets] die geforderte Form erfüllt.
  static bool satisfies(Iterable<String> recipeDiets, String required) {
    for (final d in recipeDiets) {
      if (d == required) return true;
      if (_implies[d]?.contains(required) ?? false) return true;
    }
    return false;
  }

  static String name(String id, String languageCode) =>
      _byId[id]?.names.resolve(languageCode) ?? id;
}
