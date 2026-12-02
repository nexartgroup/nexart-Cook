import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../core/ids.dart';
import '../core/week.dart';
import '../data/repositories/repositories.dart';
import '../domain/models/catalog.dart';
import '../domain/models/recipe.dart';
import '../domain/models/shopping.dart';
import '../domain/planning/pantry_consumer.dart';
import '../domain/planning/shopping_calculator.dart';
import '../domain/recipes/name_suggestions.dart';
import '../domain/units/quantity.dart';
import '../domain/units/unit_def.dart';
import 'catalog_controller.dart';
import 'plan_controller.dart';
import 'recipe_controller.dart';

/// Einkaufsliste: automatisch aus dem Wochenplan berechnet (Bedarf minus
/// Bestand/Vorrat) plus manuell ergänzte Artikel. Haken bleiben pro Woche
/// erhalten.
///
/// Der Vorrat folgt dem Einkauf: Was abgehakt wird, landet im Vorrat
/// ([PantryItem.isPurchase]) und bleibt dort, bis es gekocht ist. Beim Kochen
/// zieht [consumeRecipe] die Zutaten wieder ab. Solange eine Zeile abgehakt in
/// der Liste steht, zählt ihr Vorratseintrag nicht gegen den Bedarf, sonst
/// würde die Zeile beim Abhaken sofort verschwinden; nach "Abgehakte entfernen"
/// ist es gewöhnlicher Vorrat und deckt den Bedarf.
class ShoppingController extends ChangeNotifier {
  ShoppingController({
    required ShoppingRepository repository,
    required PlanController plan,
    required RecipeController recipes,
    required CatalogController catalog,
    Clock clock = const SystemClock(),
  }) : _repository = repository,
       _plan = plan,
       _recipes = recipes,
       _catalog = catalog,
       _clock = clock,
       _targetWeek = startOfWeek(clock.now()) {
    _plan.addListener(_invalidate);
    _recipes.addListener(_invalidate);
    _catalog.addListener(_invalidate);
  }

  final ShoppingRepository _repository;
  final PlanController _plan;
  final RecipeController _recipes;
  final CatalogController _catalog;
  final Clock _clock;

  static const ShoppingCalculator _calculator = ShoppingCalculator();

  List<ManualShoppingItem> _manual = const <ManualShoppingItem>[];
  Set<ShoppingCheck> _checks = const <ShoppingCheck>{};
  List<PantryItem> _pantry = const <PantryItem>[];
  DateTime _targetWeek;
  ShoppingListResult? _cache;
  List<NameSuggestion>? _suggestionCache;
  PantryUsage? _lastUsage;
  bool _loaded = false;

  bool get loaded => _loaded;

  /// Montag der Woche, für die eingekauft wird.
  DateTime get targetWeek => _targetWeek;
  String get weekKey => dateKey(_targetWeek);
  bool get isCurrentWeek => isSameDay(_targetWeek, startOfWeek(_clock.now()));
  List<PantryItem> get pantry => _pantry;
  List<ManualShoppingItem> get manualItems => _manual;

  /// Was beim zuletzt gekochten Gericht aus dem Vorrat abgezogen wurde.
  PantryUsage? get lastUsage => _lastUsage;

  /// Vergisst, was zuletzt abgezogen wurde (vor einem neuen Abschluss).
  void clearLastUsage() => _lastUsage = null;

  /// Namensvorschläge für Vorrat und Einkaufsartikel: Zutaten der Rezepte,
  /// frühere Einträge und Rezeptnamen.
  List<NameSuggestion> get suggestions =>
      _suggestionCache ??= NameSuggestions.build(
        recipes: _recipes.recipes,
        pantry: _pantry,
        manualItems: _manual,
      );

  /// Warengruppen, bei denen sich ein Haltbarkeitsdatum lohnt.
  static const Set<String> _perishable = <String>{
    FoodCategory.produce,
    FoodCategory.bakery,
    FoodCategory.dairy,
    FoodCategory.meatFish,
  };

  /// Vorratseinträge zu den abgehakten Zeilen mit verderblicher Ware.
  List<PantryItem> freshPurchases() => <PantryItem>[
    for (final line in result.lines)
      if (line.checked && _perishable.contains(line.categoryId))
        ?_pantryById(_purchaseId(line)),
  ];

  PantryItem? _pantryById(String id) {
    for (final item in _pantry) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> load() async {
    _manual = await _repository.loadManualItems();
    _checks = await _repository.loadChecks();
    _pantry = await _repository.loadPantry();
    _cache = null;
    _loaded = true;
    notifyListeners();
  }

  void _invalidate() {
    _cache = null;
    _suggestionCache = null;
    notifyListeners();
  }

  /// Aktuelle Liste (wird bei Änderungen am Plan/Rezepten neu berechnet).
  ShoppingListResult get result => _cache ??= _calculator.compute(
    targetWeekStart: _targetWeek,
    today: _clock.now(),
    entries: _plan.entries,
    recipes: _recipes.recipeMap,
    slotOrder: _catalog.slotOrder,
    pantry: <PantryItem>[
      for (final item in _pantry)
        if (!_isActivePurchase(item)) item,
    ],
    manualItems: _manual,
    checks: _checks,
    categoryOrder: _catalog.categoryOrder,
  );

  void setTargetWeek(DateTime anyDay) {
    _targetWeek = startOfWeek(anyDay);
    _invalidate();
  }

  void nextWeek() => setTargetWeek(addWeeks(_targetWeek, 1));

  void previousWeek() => setTargetWeek(addWeeks(_targetWeek, -1));

  /// Folgt der im Wochenplan gewählten Woche.
  void followPlanWeek() => setTargetWeek(_plan.weekStart);

  // --- Abhaken -----------------------------------------------------------

  Future<void> toggle(ShoppingLine line) =>
      setChecked(line, checked: !line.checked);

  Future<void> setChecked(ShoppingLine line, {required bool checked}) async {
    if (line.source == ShoppingSource.manual) {
      final item = _manual.where((m) => m.id == line.manualId).firstOrNull;
      if (item == null) return;
      final updated = item.copyWith(checked: checked);
      await _repository.saveManualItem(updated);
      _manual = await _repository.loadManualItems();
      await _syncManualPurchase(updated);
    } else {
      final check = ShoppingCheck(weekKey: weekKey, itemKey: line.key);
      await _repository.setCheck(check, checked: checked);
      _checks = await _repository.loadChecks();
      await _syncAutoPurchase(line, checked: checked);
    }
    _invalidate();
  }

  /// Abgehaktes (oder wieder freigegebenes) Plan-Element im Vorrat nachführen.
  Future<void> _syncAutoPurchase(
    ShoppingLine line, {
    required bool checked,
  }) async {
    final id = PantryItem.purchaseIdForAuto(weekKey, line.key);
    if (checked) {
      final quantity = line.quantity;
      if (quantity == null || quantity.amount <= 0) return;
      await _repository.savePantryItem(
        PantryItem(
          id: id,
          name: line.name,
          quantity: quantity,
          expiresOn: _pantryById(id)?.expiresOn,
        ),
      );
    } else {
      await _repository.deletePantryItem(id);
    }
    _pantry = await _repository.loadPantry();
  }

  /// Dasselbe für manuelle Artikel. Haushaltswaren (Zahnpasta, Küchenrolle)
  /// gehören nicht in den Vorrat; ohne Mengenangabe zählt ein Stück.
  Future<void> _syncManualPurchase(ManualShoppingItem item) async {
    final id = PantryItem.purchaseIdForManual(item.id);
    if (item.checked && item.categoryId != FoodCategory.household) {
      await _repository.savePantryItem(
        PantryItem(
          id: id,
          name: item.name,
          quantity: item.quantity ?? const Quantity(1, UnitIds.none),
          expiresOn: _pantryById(id)?.expiresOn,
        ),
      );
    } else if (!item.checked) {
      await _repository.deletePantryItem(id);
    }
    _pantry = await _repository.loadPantry();
  }

  /// Haken aus früheren App-Versionen haben keinen Vorratseintrag. Er wird hier
  /// nachgezogen, damit gekaufte Zeilen beim Entfernen nicht erneut als offen
  /// erscheinen. Vorhandene Einträge (auch von Hand geänderte) bleiben.
  Future<void> _materializePurchases() async {
    for (final line in result.lines) {
      if (!line.checked || _pantryById(_purchaseId(line)) != null) continue;
      if (line.source == ShoppingSource.auto) {
        await _syncAutoPurchase(line, checked: true);
      } else {
        final item = _manual.where((m) => m.id == line.manualId).firstOrNull;
        if (item != null) await _syncManualPurchase(item);
      }
    }
  }

  String _purchaseId(ShoppingLine line) => line.source == ShoppingSource.manual
      ? PantryItem.purchaseIdForManual(line.manualId!)
      : PantryItem.purchaseIdForAuto(weekKey, line.key);

  /// Nach dem Entfernen der Haken ist das Gekaufte gewöhnlicher Vorrat. Es
  /// bekommt eine neue ID, sonst würde das nächste Abhaken derselben Zeile es
  /// überschreiben. Liefert alte → neue ID.
  Future<Map<String, String>> _keepPurchases() async {
    final prefix = PantryItem.purchaseIdForAuto(weekKey, '');
    final renamed = <String, String>{};
    for (final item in _pantry) {
      if (!item.id.startsWith(prefix) || item.id.contains('#')) continue;
      final id = '${item.id}#${generateId()}';
      await _repository.savePantryItem(item.copyWith(id: id));
      await _repository.deletePantryItem(item.id);
      renamed[item.id] = id;
    }
    _pantry = await _repository.loadPantry();
    return renamed;
  }

  /// Gehört der Eintrag zu einer Zeile, die gerade abgehakt in der Liste steht?
  /// Solche Einträge zählen nicht gegen den Bedarf (siehe Klassenkommentar).
  bool _isActivePurchase(PantryItem item) {
    final key = item.purchaseKey;
    if (key == null) return false;
    const manualPrefix = 'manual:';
    if (key.startsWith(manualPrefix)) {
      final id = key.substring(manualPrefix.length);
      return _manual.any((m) => m.id == id && m.checked);
    }
    final separator = key.indexOf('|');
    if (separator < 0) return false;
    final week = key.substring(0, separator);
    if (week != weekKey) return false;
    return _checks.contains(
      ShoppingCheck(weekKey: week, itemKey: key.substring(separator + 1)),
    );
  }

  /// Nimmt die abgehakten Zeilen aus der Liste: manuelle Artikel werden
  /// gelöscht, die Haken der Woche entfallen. Das Gekaufte bleibt als Vorrat und
  /// deckt den Bedarf, die Zeilen kommen also nicht wieder. Liefert die dabei
  /// eingelagerte verderbliche Ware, die noch kein Datum hat.
  Future<List<PantryItem>> clearChecked() async {
    await _materializePurchases();
    final fresh = <String>[for (final item in freshPurchases()) item.id];
    for (final item in _manual.where((m) => m.checked)) {
      await _repository.deleteManualItem(item.id);
    }
    final renamed = await _keepPurchases();
    await _repository.clearChecks(weekKey: weekKey);
    _manual = await _repository.loadManualItems();
    _checks = await _repository.loadChecks();
    _invalidate();
    return <PantryItem>[
      for (final id in fresh) ?_pantryById(renamed[id] ?? id),
    ].where((item) => item.expiresOn == null).toList();
  }

  /// Entfernt alle Haken (manuelle bleiben als offene Artikel stehen). Die
  /// dafür angelegten Vorratseinträge verschwinden wieder: nichts gekauft.
  Future<void> uncheckAll() async {
    final purchaseIds = <String>[
      for (final item in _pantry)
        if (_isActivePurchase(item)) item.id,
    ];
    for (final item in _manual.where((m) => m.checked)) {
      await _repository.saveManualItem(item.copyWith(checked: false));
    }
    await _repository.clearChecks(weekKey: weekKey);
    for (final id in purchaseIds) {
      await _repository.deletePantryItem(id);
    }
    _manual = await _repository.loadManualItems();
    _checks = await _repository.loadChecks();
    _pantry = await _repository.loadPantry();
    _invalidate();
  }

  // --- Manuelle Artikel ---------------------------------------------------

  Future<ManualShoppingItem> addManual({
    required String name,
    required String categoryId,
    Quantity? quantity,
  }) async {
    final item = ManualShoppingItem(
      id: generateId(),
      name: name.trim(),
      categoryId: categoryId,
      quantity: quantity,
      createdAt: _clock.now(),
    );
    await _repository.saveManualItem(item);
    _manual = await _repository.loadManualItems();
    _invalidate();
    return item;
  }

  Future<void> updateManual(ManualShoppingItem item) async {
    await _repository.saveManualItem(item);
    _manual = await _repository.loadManualItems();
    if (item.checked) await _syncManualPurchase(item);
    _invalidate();
  }

  Future<void> deleteManual(String id) async {
    await _repository.deleteManualItem(id);
    _manual = await _repository.loadManualItems();
    _invalidate();
  }

  // --- Vorrat ------------------------------------------------------------

  /// Legt einen Eintrag an oder ändert ihn. Haltbarkeit und Umrechnung eines
  /// vorhandenen Eintrags bleiben, solange nichts anderes angegeben ist.
  Future<PantryItem> savePantryItem({
    String? id,
    required String name,
    required Quantity quantity,
    DateTime? expiresOn,
    bool clearExpiry = false,
  }) async {
    final existing = id == null ? null : _pantryById(id);
    final date = clearExpiry ? null : (expiresOn ?? existing?.expiresOn);
    final item = PantryItem(
      id: id ?? generateId(),
      name: name.trim(),
      quantity: quantity,
      conversion: existing?.conversion,
      expiresOn: date == null ? null : dateOnly(date),
    );
    await restorePantryItem(item);
    return item;
  }

  /// Speichert [item] genau so (etwa beim Rückgängigmachen).
  Future<void> restorePantryItem(PantryItem item) async {
    await _repository.savePantryItem(item);
    _pantry = await _repository.loadPantry();
    _invalidate();
  }

  Future<void> deletePantryItem(String id) async {
    await _repository.deletePantryItem(id);
    _pantry = await _repository.loadPantry();
    _invalidate();
  }

  /// Zieht die Zutaten eines gekochten Gerichts vom Vorrat ab. [cooked] ist das
  /// Rezept mit den Mengen der gekochten Portionen. Gibt zurück, was verbraucht
  /// wurde (auch über [lastUsage] abrufbar), damit die Oberfläche es melden und
  /// mit [undoUsage] zurücknehmen kann.
  Future<PantryUsage> consumeRecipe(Recipe cooked) async {
    final usage = const PantryConsumer().consume(
      pantry: _pantry,
      ingredients: cooked.ingredients,
    );
    _lastUsage = usage.isEmpty ? null : usage;
    if (usage.isEmpty) return usage;
    for (final change in usage.changes) {
      final after = change.after;
      if (after == null) {
        await _repository.deletePantryItem(change.before.id);
      } else {
        await _repository.savePantryItem(after);
      }
    }
    _pantry = await _repository.loadPantry();
    _invalidate();
    return usage;
  }

  /// Stellt den Vorrat vor dem Abziehen wieder her.
  Future<void> undoUsage(PantryUsage usage) async {
    for (final change in usage.changes) {
      await _repository.savePantryItem(change.before);
    }
    _pantry = await _repository.loadPantry();
    if (identical(_lastUsage, usage)) _lastUsage = null;
    _invalidate();
  }
  // --- Teilen --------------------------------------------------------------

  /// Textliste zum Teilen (z. B. Notizen oder Messenger), nach Warengruppen.
  String buildShareText({
    required String Function(String categoryId) categoryName,
    required String Function(ShoppingLine line) formatLine,
    String? header,
    bool onlyOpen = true,
  }) {
    final buffer = StringBuffer();
    if (header != null && header.isNotEmpty) buffer.writeln(header);
    final grouped = result.byCategory;
    final order = _catalog.categoryOrder;
    final categoryIds = grouped.keys.toList()
      ..sort((a, b) => (order[a] ?? 999).compareTo(order[b] ?? 999));
    for (final id in categoryIds) {
      final lines = grouped[id]!.where((l) => !onlyOpen || !l.checked).toList();
      if (lines.isEmpty) continue;
      buffer.writeln();
      buffer.writeln(categoryName(id));
      for (final line in lines) {
        buffer.writeln('- ${formatLine(line)}');
      }
    }
    return buffer.toString().trim();
  }

  @override
  void dispose() {
    _plan.removeListener(_invalidate);
    _recipes.removeListener(_invalidate);
    _catalog.removeListener(_invalidate);
    super.dispose();
  }
}
