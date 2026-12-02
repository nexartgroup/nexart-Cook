import 'package:flutter/foundation.dart';

import '../../core/week.dart';
import '../../domain/models/meal_plan.dart';
import '../../state/catalog_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import 'plan_widgets.dart';

/// Anzeigedaten eines Eintrags. Mit Gleichheit, damit `Selector` nur dann neu
/// baut, wenn sich für diesen Tag wirklich etwas geändert hat.
@immutable
class EntryView {
  const EntryView({
    required this.entry,
    required this.recipeName,
    required this.unitId,
    required this.hint,
  });

  final PlannedMealEntry entry;

  /// `null`, wenn das Rezept nicht (mehr) existiert.
  final String? recipeName;
  final String unitId;
  final StockHint? hint;

  @override
  bool operator ==(Object other) =>
      other is EntryView &&
      other.entry.id == entry.id &&
      other.entry.recipeId == entry.recipeId &&
      other.entry.quantity == entry.quantity &&
      other.entry.position == entry.position &&
      other.entry.slotId == entry.slotId &&
      isSameDay(other.entry.date, entry.date) &&
      listEquals(other.entry.personIds, entry.personIds) &&
      other.recipeName == recipeName &&
      other.unitId == unitId &&
      other.hint == hint;

  @override
  int get hashCode => Object.hash(
    entry.id,
    entry.recipeId,
    entry.quantity,
    entry.position,
    Object.hashAll(entry.personIds),
    recipeName,
    unitId,
    hint,
  );
}

@immutable
class SlotView {
  const SlotView({required this.slotId, required this.entries});

  final String slotId;
  final List<EntryView> entries;

  @override
  bool operator ==(Object other) =>
      other is SlotView &&
      other.slotId == slotId &&
      listEquals(other.entries, entries);

  @override
  int get hashCode => Object.hash(slotId, Object.hashAll(entries));
}

/// Alles, was eine Tageskarte anzeigt.
@immutable
class DayView {
  const DayView({
    required this.date,
    required this.isToday,
    required this.slots,
  });

  factory DayView.build({
    required PlanController plan,
    required RecipeController recipes,
    required CatalogController catalog,
    required DateTime day,
  }) {
    final onDay = plan.entriesOnDay(day);
    return DayView(
      date: day,
      isToday: isSameDay(day, plan.today),
      slots: <SlotView>[
        for (final slot in catalog.slots)
          SlotView(
            slotId: slot.id,
            entries: <EntryView>[
              for (final entry
                  in (onDay.where((e) => e.slotId == slot.id).toList()
                    ..sort((a, b) => a.position.compareTo(b.position))))
                EntryView(
                  entry: entry,
                  recipeName: recipes.byId(entry.recipeId)?.name,
                  unitId:
                      recipes.byId(entry.recipeId)?.yieldQuantity.unitId ??
                      'none',
                  hint: stockHintFor(plan.consumptionFor(entry.id)),
                ),
            ],
          ),
      ],
    );
  }

  final DateTime date;
  final bool isToday;
  final List<SlotView> slots;

  @override
  bool operator ==(Object other) =>
      other is DayView &&
      isSameDay(other.date, date) &&
      other.isToday == isToday &&
      listEquals(other.slots, slots);

  @override
  int get hashCode => Object.hash(
    date.year,
    date.month,
    date.day,
    isToday,
    Object.hashAll(slots),
  );
}
