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

  static const String keyCategoryOrder = 'categoryOrder';

  List<FoodCategory> _custom = const <FoodCategory>[];

  /// Reihenfolge der Abteilungen im Laden (leer: Standard).
  List<String> _order = const <String>[];

  /// Mahlzeitenslots (Frühstück, Mittag, Abendbrot).
  List<MealSlot> get slots => MealSlot.defaults;

  List<FoodCategory> get customCategories => _custom;

  /// Systemgruppen und eigene Gruppen in der Reihenfolge des Ladens, sonst
  /// nach Standardsortierung (neue Gruppen stehen hinten).
  List<FoodCategory> get categories {
    final all = <FoodCategory>[...FoodCategory.defaults, ..._custom]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    if (_order.isEmpty) return all;
    final position = <String, int>{
      for (var i = 0; i < _order.length; i++) _order[i]: i,
    };
    int rank(FoodCategory c) => position[c.id] ?? _order.length + c.sortOrder;
    return all..sort((a, b) => rank(a).compareTo(rank(b)));
  }

  Map<String, int> get categoryOrder {
    final list = categories;
    return <String, int>{for (var i = 0; i < list.length; i++) list[i].id: i};
  }

  bool get hasCustomOrder => _order.isNotEmpty;

  /// Legt die Reihenfolge der Abteilungen fest; leer stellt den Standard her.
  Future<void> setCategoryOrder(List<String> ids) async {
    _order = List<String>.unmodifiable(ids);
    notifyListeners();
    await _repository.set(keyCategoryOrder, ids.isEmpty ? null : ids);
  }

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
    final stored = (await _repository.loadAll())[keyCategoryOrder];
    _order = stored is List
        ? stored.whereType<String>().toList(growable: false)
        : const <String>[];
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
