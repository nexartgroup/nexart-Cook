import 'package:flutter/foundation.dart';

import '../core/ids.dart';
import '../data/repositories/repositories.dart';
import '../domain/localized_text.dart';
import '../domain/models/catalog.dart';
import '../domain/models/meal_plan.dart';

/// Warengruppen (System + eigene) und Mahlzeitenslots.
class CatalogController extends ChangeNotifier {
  CatalogController(this._repository);

  final SettingsRepository _repository;

  List<FoodCategory> _custom = const <FoodCategory>[];

  /// Mahlzeitenslots (Frühstück, Mittag, Abendbrot).
  List<MealSlot> get slots => MealSlot.defaults;

  List<FoodCategory> get customCategories => _custom;

  /// Systemgruppen gefolgt von eigenen Gruppen, nach Sortierung.
  List<FoodCategory> get categories =>
      <FoodCategory>[...FoodCategory.defaults, ..._custom]
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  Map<String, int> get categoryOrder => <String, int>{
    for (final c in categories) c.id: c.sortOrder,
  };

  Map<String, int> get slotOrder => <String, int>{
    for (final s in slots) s.id: s.sortOrder,
  };

  FoodCategory categoryById(String id) => categories.firstWhere(
    (c) => c.id == id,
    orElse: () => FoodCategory.defaults.last,
  );

  String categoryName(String id, String languageCode) =>
      categoryById(id).names.resolve(languageCode);

  MealSlot slotById(String id) =>
      slots.firstWhere((s) => s.id == id, orElse: () => slots.last);

  Future<void> load() async {
    _custom = await _repository.loadCustomCategories();
    notifyListeners();
  }

  Future<FoodCategory> addCustomCategory(
    String name,
    String languageCode,
  ) async {
    final nextOrder =
        categories.map((c) => c.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
    final category = FoodCategory(
      id: 'custom-${generateId()}',
      names: LocalizedText(<String, String>{languageCode: name.trim()}),
      sortOrder: nextOrder,
      isSystem: false,
    );
    await _repository.saveCustomCategory(category);
    _custom = await _repository.loadCustomCategories();
    notifyListeners();
    return category;
  }

  Future<void> deleteCustomCategory(String id) async {
    await _repository.deleteCustomCategory(id);
    _custom = await _repository.loadCustomCategories();
    notifyListeners();
  }
}
