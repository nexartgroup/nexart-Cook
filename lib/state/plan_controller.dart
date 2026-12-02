import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../core/ids.dart';
import '../core/week.dart';
import '../data/repositories/repositories.dart';
import '../domain/models/meal_plan.dart';
import '../domain/models/recipe.dart';
import '../domain/planning/stock_planner.dart';
import '../domain/units/unit_def.dart';
import 'catalog_controller.dart';
import 'recipe_controller.dart';

/// Wochenplanung: angezeigte Woche (Montag bis Sonntag), Mahlzeiten mit
/// mehreren Rezepten, Mengen und Personen.
class PlanController extends ChangeNotifier {
  PlanController({
    required PlanRepository repository,
    required RecipeController recipes,
    required CatalogController catalog,
    Clock clock = const SystemClock(),
  }) : _repository = repository,
       _recipes = recipes,
       _catalog = catalog,
       _clock = clock,
       _weekStart = startOfWeek(clock.now()) {
    _recipes.addListener(_invalidate);
  }

  final PlanRepository _repository;
  final RecipeController _recipes;
  final CatalogController _catalog;
  final Clock _clock;

  List<PlannedMealEntry> _entries = const <PlannedMealEntry>[];
  DateTime _weekStart;
  bool _loaded = false;
  StockSimulation? _simulationCache;

  bool get loaded => _loaded;

  /// Alle Einträge (alle Wochen), chronologisch.
  List<PlannedMealEntry> get entries => _entries;

  /// Montag der angezeigten Woche.
  DateTime get weekStart => _weekStart;
  DateTime get weekEnd => endOfWeek(_weekStart);

  /// Die sieben Tage der angezeigten Woche (Montag bis Sonntag).
  List<DateTime> get daysOfWeek => weekDays(_weekStart);

  DateTime get today => dateOnly(_clock.now());
  DateTime get currentWeekStart => startOfWeek(_clock.now());
  bool get isCurrentWeek => isSameDay(_weekStart, currentWeekStart);

  /// Wochenabstand zur aktuellen Woche (negativ = Vergangenheit).
  int get weekOffset => weeksBetween(currentWeekStart, _weekStart);

  int get isoWeek => isoWeekNumber(_weekStart);
  int get isoYear => isoWeekYear(_weekStart);

  Future<void> load() async {
    _entries = await _repository.loadAll();
    _simulationCache = null;
    _loaded = true;
    notifyListeners();
  }

  void _invalidate() {
    _simulationCache = null;
    notifyListeners();
  }

  // --- Navigation ------------------------------------------------------

  void goToWeekOf(DateTime anyDay) {
    _weekStart = startOfWeek(anyDay);
    notifyListeners();
  }

  void nextWeek() => goToWeekOf(addWeeks(_weekStart, 1));

  void previousWeek() => goToWeekOf(addWeeks(_weekStart, -1));

  void goToToday() => goToWeekOf(_clock.now());

  // --- Abfragen --------------------------------------------------------

  List<PlannedMealEntry> entriesFor(DateTime day, String slotId) =>
      <PlannedMealEntry>[
        for (final e in _entries)
          if (isSameDay(e.date, day) && e.slotId == slotId) e,
      ]..sort((a, b) => a.position.compareTo(b.position));

  List<PlannedMealEntry> entriesOnDay(DateTime day) => <PlannedMealEntry>[
    for (final e in _entries)
      if (isSameDay(e.date, day)) e,
  ];

  List<PlannedMealEntry> get weekEntries => <PlannedMealEntry>[
    for (final e in _entries)
      if (!e.date.isBefore(_weekStart) && !e.date.isAfter(weekEnd)) e,
  ];

  /// Anzahl geplanter Mahlzeiten (Tag+Slot) der Woche, z. B. für "3 von 21".
  int get plannedSlotCount => <String>{
    for (final e in weekEntries) '${dateKey(e.date)}|${e.slotId}',
  }.length;

  PlannedMealEntry? entryById(String id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Bestandsfortschreibung über den gesamten Plan (für Hinweise wie
  /// "aus Vorrat" oder "neu zubereiten" je Eintrag).
  StockSimulation get simulation =>
      _simulationCache ??= const StockPlanner().simulate(
        entries: _entries,
        recipes: _recipes.recipeMap,
        slotOrder: _catalog.slotOrder,
      );

  EntryConsumption? consumptionFor(String entryId) =>
      simulation.forEntry(entryId);

  /// Vorgeschlagene Menge für ein neues Rezept in einer Mahlzeit, passend zur
  /// Einheit der Rezeptmenge: Portionen und Stück je ausgewählter Person
  /// (mindestens 1), alles andere (Packung, Liter ...) ein ganzer Ansatz.
  double suggestQuantity(Recipe recipe, int personCount) {
    if (countsPerPerson(recipe)) {
      return (personCount < 1 ? 1 : personCount).toDouble();
    }
    return recipe.yieldAmount > 0 ? recipe.yieldAmount : 1;
  }

  /// Ob die Einheit der Rezeptmenge etwas ist, das jede Person bekommt.
  static bool countsPerPerson(Recipe recipe) {
    final unit = recipe.yieldQuantity.unitId;
    return unit == UnitIds.portion || unit == UnitIds.piece;
  }

  // --- Änderungen ------------------------------------------------------

  Future<PlannedMealEntry> addEntry({
    required DateTime date,
    required String slotId,
    required String recipeId,
    required double quantity,
    List<String> personIds = const <String>[],
  }) async {
    final day = dateOnly(date);
    final existing = entriesFor(day, slotId);
    final entry = PlannedMealEntry(
      id: generateId(),
      date: day,
      slotId: slotId,
      recipeId: recipeId,
      quantity: quantity,
      personIds: personIds,
      position: existing.isEmpty ? 0 : existing.last.position + 1,
    );
    await _repository.save(entry);
    _entries = await _repository.loadAll();
    _invalidate();
    return entry;
  }

  /// Übernimmt eine geteilte Woche: [remove] weicht, [add] kommt dazu.
  Future<void> applyShared({
    required List<PlannedMealEntry> add,
    List<String> remove = const <String>[],
  }) async {
    for (final id in remove) {
      await _repository.delete(id);
    }
    await _repository.saveAll(add);
    _entries = await _repository.loadAll();
    _invalidate();
  }

  Future<void> updateEntry(PlannedMealEntry entry) async {
    await _repository.save(entry);
    _entries = await _repository.loadAll();
    _invalidate();
  }

  Future<void> removeEntry(String id) async {
    await _repository.delete(id);
    _entries = await _repository.loadAll();
    _invalidate();
  }

  /// Verschiebt einen Eintrag auf einen anderen Tag/Slot (Drag & Drop).
  Future<void> moveEntry(
    String id, {
    required DateTime date,
    required String slotId,
  }) async {
    final entry = entryById(id);
    if (entry == null) return;
    final day = dateOnly(date);
    if (isSameDay(entry.date, day) && entry.slotId == slotId) return;
    final target = entriesFor(day, slotId);
    await _repository.save(
      entry.copyWith(
        date: day,
        slotId: slotId,
        position: target.isEmpty ? 0 : target.last.position + 1,
      ),
    );
    _entries = await _repository.loadAll();
    _invalidate();
  }

  /// Leert eine Mahlzeit (alle Rezepte eines Tag/Slot).
  Future<void> clearSlot(DateTime date, String slotId) async {
    final ids = entriesFor(date, slotId).map((e) => e.id).toList();
    if (ids.isEmpty) return;
    await _repository.deleteMany(ids);
    _entries = await _repository.loadAll();
    _invalidate();
  }

  /// Kopiert alle Mahlzeiten der angezeigten Woche in die Folgewoche.
  Future<int> copyWeekToNext() async {
    final source = weekEntries;
    if (source.isEmpty) return 0;
    final copies = <PlannedMealEntry>[
      for (final e in source)
        PlannedMealEntry(
          id: generateId(),
          date: addDays(e.date, 7),
          slotId: e.slotId,
          recipeId: e.recipeId,
          quantity: e.quantity,
          personIds: e.personIds,
          position: e.position,
        ),
    ];
    await _repository.saveAll(copies);
    _entries = await _repository.loadAll();
    _invalidate();
    return copies.length;
  }

  /// Entfernt Einträge eines gelöschten Rezepts aus dem Speicher (die
  /// Datenbank hat sie per Kaskade schon entfernt).
  Future<void> reload() => load();

  @override
  void dispose() {
    _recipes.removeListener(_invalidate);
    super.dispose();
  }
}
