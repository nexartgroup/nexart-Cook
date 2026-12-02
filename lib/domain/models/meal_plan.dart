import '../../core/json_utils.dart';
import '../../core/week.dart';
import '../localized_text.dart';

/// Mahlzeitenslot (Frühstück, Mittag, Abendbrot). Systemseitig lokalisiert.
class MealSlot {
  const MealSlot({
    required this.id,
    required this.names,
    required this.sortOrder,
    this.isSystem = true,
  });

  static const String breakfast = 'breakfast';
  static const String lunch = 'lunch';
  static const String dinner = 'dinner';

  final String id;
  final LocalizedText names;
  final int sortOrder;
  final bool isSystem;

  static const List<MealSlot> defaults = <MealSlot>[
    MealSlot(
      id: breakfast,
      names: LocalizedText({'de': 'Frühstück', 'en': 'Breakfast'}),
      sortOrder: 0,
    ),
    MealSlot(
      id: lunch,
      names: LocalizedText({'de': 'Mittag', 'en': 'Lunch'}),
      sortOrder: 1,
    ),
    MealSlot(
      id: dinner,
      names: LocalizedText({'de': 'Abendbrot', 'en': 'Dinner'}),
      sortOrder: 2,
    ),
  ];
}

/// Ein Rezept innerhalb einer Mahlzeit. Eine Mahlzeit besteht aus allen
/// Einträgen desselben Tages und Slots.
class PlannedMealEntry {
  const PlannedMealEntry({
    required this.id,
    required this.date,
    required this.slotId,
    required this.recipeId,
    required this.quantity,
    this.personIds = const <String>[],
    this.position = 0,
  });

  final String id;

  /// Datum ohne Uhrzeit.
  final DateTime date;
  final String slotId;
  final String recipeId;

  /// Verbrauchte Menge in Einheiten der Rezeptmenge (z. B. 2 Pizzen).
  final double quantity;
  final List<String> personIds;
  final int position;

  PlannedMealEntry copyWith({
    DateTime? date,
    String? slotId,
    String? recipeId,
    double? quantity,
    List<String>? personIds,
    int? position,
  }) => PlannedMealEntry(
    id: id,
    date: date ?? this.date,
    slotId: slotId ?? this.slotId,
    recipeId: recipeId ?? this.recipeId,
    quantity: quantity ?? this.quantity,
    personIds: personIds ?? this.personIds,
    position: position ?? this.position,
  );

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'date': dateKey(date),
    'slot': slotId,
    'recipe': recipeId,
    'quantity': quantity,
    'persons': personIds,
    'position': position,
  };

  factory PlannedMealEntry.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    final date = tryParseDateKey(readString(map, 'date', path));
    if (date == null) {
      throw DataFormatException('Ungültiges Datum', path: '$path.date');
    }
    return PlannedMealEntry(
      id: readString(map, 'id', path),
      date: date,
      slotId: readString(map, 'slot', path),
      recipeId: readString(map, 'recipe', path),
      quantity: readDouble(map, 'quantity', path),
      personIds: readStringList(map, 'persons', path),
      position: readInt(map, 'position', path, fallback: 0),
    );
  }
}
