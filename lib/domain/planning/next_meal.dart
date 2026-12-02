import '../../core/week.dart';
import '../models/meal_plan.dart';

/// Findet die nächste noch anstehende geplante Mahlzeit.
///
/// Eine Mahlzeit gilt als anstehend, solange ihr Zeitfenster nicht vorbei ist
/// (Frühstück bis 10 Uhr, Mittag bis 15 Uhr, Abendbrot bis 22 Uhr; unbekannte
/// Slots den ganzen Tag).
abstract final class NextMealFinder {
  static const Map<String, int> slotEndHour = <String, int>{
    MealSlot.breakfast: 10,
    MealSlot.lunch: 15,
    MealSlot.dinner: 22,
  };

  static PlannedMealEntry? find({
    required Iterable<PlannedMealEntry> entries,
    required DateTime now,
    required Map<String, int> slotOrder,
  }) {
    final today = dateOnly(now);
    final upcoming = <PlannedMealEntry>[
      for (final e in entries)
        if (e.date.isAfter(today) ||
            (isSameDay(e.date, today) && !_isOver(e.slotId, now)))
          e,
    ];
    if (upcoming.isEmpty) return null;
    upcoming.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      final bySlot = (slotOrder[a.slotId] ?? 99).compareTo(
        slotOrder[b.slotId] ?? 99,
      );
      if (bySlot != 0) return bySlot;
      return a.position.compareTo(b.position);
    });
    return upcoming.first;
  }

  static bool _isOver(String slotId, DateTime now) {
    final end = slotEndHour[slotId];
    if (end == null) return false;
    return now.hour >= end;
  }
}
