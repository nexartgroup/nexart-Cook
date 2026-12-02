import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../core/ids.dart';
import '../data/images/image_store.dart';
import '../data/repositories/repositories.dart';
import '../domain/backup/backup_data.dart';
import '../domain/exchange/recipe_exchange.dart';
import '../domain/models/household.dart';
import '../domain/models/recipe.dart';
import '../domain/recipes/recipe_search.dart';
import '../domain/recipes/recipe_validation.dart';
import '../domain/units/quantity.dart';
import '../domain/units/unit_def.dart';

/// Das Rezept enthält Fehler und darf nicht gespeichert werden (z. B. ein
/// Schritt verbraucht mehr einer Zutat als vorhanden ist).
class RecipeInvalidException implements Exception {
  const RecipeInvalidException(this.issues);

  final List<RecipeIssue> issues;

  @override
  String toString() => 'RecipeInvalidException(${issues.length} Fehler)';
}

/// Eine zum Teilen fertige Austauschdatei.
class ExchangeFile {
  const ExchangeFile({
    required this.fileName,
    required this.bytes,
    required this.recipeCount,
  });

  final String fileName;
  final Uint8List bytes;
  final int recipeCount;
}

/// Rezeptbestand, Suche/Filter und alle Änderungen an Rezepten.
class RecipeController extends ChangeNotifier {
  RecipeController({
    required RecipeRepository repository,
    required ImageStore images,
    Clock clock = const SystemClock(),
    RecipeValidator validator = const RecipeValidator(),
    RecipeExchange exchange = const RecipeExchange(),
    this.onRecipeRemoved,
  }) : _repository = repository,
       _images = images,
       _clock = clock,
       _validator = validator,
       _exchange = exchange;

  final RecipeRepository _repository;
  final ImageStore _images;
  final Clock _clock;
  final RecipeValidator _validator;
  final RecipeExchange _exchange;

  /// Wird nach dem Löschen eines Rezepts aufgerufen (Plan/Kochfortschritt).
  final Future<void> Function(String recipeId)? onRecipeRemoved;

  List<Recipe> _recipes = const <Recipe>[];
  Map<String, Recipe> _byId = const <String, Recipe>{};
  RecipeSearchIndex _index = RecipeSearchIndex(const <Recipe>[]);
  bool _loaded = false;

  String _query = '';
  RecipeFilter _filter = RecipeFilter.none;
  RecipeSort _sort = RecipeSort.name;
  List<Recipe>? _visibleCache;

  bool get loaded => _loaded;
  List<Recipe> get recipes => _recipes;
  int get count => _recipes.length;

  Recipe? byId(String id) => _byId[id];

  Map<String, Recipe> get recipeMap => _byId;

  String get query => _query;
  RecipeFilter get filter => _filter;
  RecipeSort get sort => _sort;

  /// Alle vorkommenden Tags (klein geschrieben) mit Häufigkeit.
  Map<String, int> get tagCounts => _index.tagCounts;

  Future<void> load() async {
    _recipes = await _repository.loadAll();
    _rebuild();
    _loaded = true;
    notifyListeners();
  }

  void _rebuild() {
    _byId = <String, Recipe>{for (final r in _recipes) r.id: r};
    _index = RecipeSearchIndex(_recipes);
    _visibleCache = null;
  }

  // --- Suche und Filter ------------------------------------------------

  void setQuery(String query) {
    if (query == _query) return;
    _query = query;
    _visibleCache = null;
    notifyListeners();
  }

  void setFilter(RecipeFilter filter) {
    _filter = filter;
    _visibleCache = null;
    notifyListeners();
  }

  /// Setzt die Personenprofile als Filter (Rezept muss für alle passen).
  void setProfileFilter(List<Person> persons) =>
      setFilter(_filter.copyWith(profiles: persons));

  void setSort(RecipeSort sort) {
    _sort = sort;
    _visibleCache = null;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _filter = RecipeFilter.none;
    _visibleCache = null;
    notifyListeners();
  }

  bool get hasActiveFilters => _query.trim().isNotEmpty || !_filter.isEmpty;

  /// Rezepte gemäß Suche und Filtern in Ergebnisreihenfolge.
  List<Recipe> get visibleRecipes => _visibleCache ??= <Recipe>[
    for (final id in _index.search(_query, filter: _filter, sort: _sort))
      if (_byId[id] != null) _byId[id]!,
  ];

  // --- Änderungen ----------------------------------------------------

  /// Prüft ein Rezept (für den Editor: Live-Bericht zum Zutatenverbrauch).
  RecipeValidationResult validate(Recipe recipe) => _validator.validate(recipe);

  /// Neues leeres Rezept mit frischer ID.
  Recipe newRecipe({String name = ''}) {
    final now = _clock.now();
    return Recipe(
      id: generateId(),
      name: name,
      yieldQuantity: const Quantity(2, UnitIds.portion),
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Speichert ein Rezept. Strukturfehler (u. a. Überverbrauch einer Zutat,
  /// Schritt mit fremder Zutat) verhindern das Speichern. Ein neues Bild wird
  /// aufbereitet und als Datei abgelegt, das alte entfernt.
  Future<Recipe> save(
    Recipe recipe, {
    Uint8List? newImage,
    bool removeImage = false,
  }) async {
    final cleaned = _clean(recipe);
    final result = _validator.validate(cleaned);
    if (result.hasErrors) throw RecipeInvalidException(result.errors);

    final previous = _byId[recipe.id];
    var toSave = cleaned.copyWith(updatedAt: _clock.now());
    String? obsoleteImage;
    if (newImage != null) {
      final id = await _images.saveImage(newImage);
      toSave = toSave.copyWith(imageId: id);
      obsoleteImage = previous?.imageId;
    } else if (removeImage) {
      toSave = toSave.copyWith(clearImage: true);
      obsoleteImage = previous?.imageId;
    }
    try {
      await _repository.save(toSave);
    } on Object {
      if (newImage != null && toSave.imageId != null) {
        await _images.delete(toSave.imageId!);
      }
      rethrow;
    }
    if (obsoleteImage != null && obsoleteImage != toSave.imageId) {
      await _images.delete(obsoleteImage);
    }
    _recipes = await _repository.loadAll();
    _rebuild();
    notifyListeners();
    return _byId[toSave.id] ?? toSave;
  }

  /// Entfernt leere Hüllen (Name-Leerzeichen, Tags ohne Text).
  Recipe _clean(Recipe r) => r.copyWith(
    name: r.name.trim(),
    tags: <String>{
      for (final t in r.tags)
        if (t.trim().isNotEmpty) t.trim(),
    }.toList(),
  );

  Future<void> delete(String id) async {
    final recipe = _byId[id];
    await _repository.delete(id);
    if (recipe?.imageId != null) await _images.delete(recipe!.imageId!);
    _recipes = await _repository.loadAll();
    _rebuild();
    notifyListeners();
    await onRecipeRemoved?.call(id);
  }

  Future<void> toggleFavorite(String id) async {
    final recipe = _byId[id];
    if (recipe == null) return;
    await _repository.save(recipe.copyWith(favorite: !recipe.favorite));
    _recipes = await _repository.loadAll();
    _rebuild();
    notifyListeners();
  }

  /// Merkt sich, dass das Rezept gekocht wurde.
  Future<void> markCooked(String id) async {
    final recipe = _byId[id];
    if (recipe == null) return;
    await _repository.save(recipe.copyWith(lastCookedAt: _clock.now()));
    _recipes = await _repository.loadAll();
    _rebuild();
    notifyListeners();
  }

  /// Kopiert ein Rezept (inkl. Bild als eigene Datei) mit neuen IDs.
  Future<Recipe> duplicate(String id, {required String copyName}) async {
    final original = _byId[id];
    if (original == null) throw StateError('Rezept nicht gefunden');
    final now = _clock.now();
    final ingredientIds = <String, String>{
      for (final i in original.ingredients) i.id: generateId(),
    };
    String? imageId;
    if (original.imageId != null) {
      final bytes = await _images.readBytes(original.imageId!);
      if (bytes != null) {
        imageId = generateId();
        await _images.writeRaw(imageId, bytes);
      }
    }
    final copy = Recipe(
      id: generateId(),
      name: copyName,
      description: original.description,
      source: original.source,
      imageId: imageId,
      imageCredit: imageId == null ? null : original.imageCredit,
      yieldQuantity: original.yieldQuantity,
      scalingMode: original.scalingMode,
      durationMinutes: original.durationMinutes,
      tags: original.tags,
      dietIds: original.dietIds,
      notes: original.notes,
      createdAt: now,
      updatedAt: now,
      ingredients: <Ingredient>[
        for (final i in original.ingredients)
          i.copyWith(id: ingredientIds[i.id]),
      ],
      steps: <RecipeStep>[
        for (final s in original.steps)
          RecipeStep(
            id: generateId(),
            text: s.text,
            timerSeconds: s.timerSeconds,
            uses: <StepIngredientUse>[
              for (final u in s.uses)
                StepIngredientUse(
                  ingredientId: ingredientIds[u.ingredientId]!,
                  amount: u.amount,
                  unitId: u.unitId,
                ),
            ],
          ),
      ],
    );
    await _repository.save(copy);
    _recipes = await _repository.loadAll();
    _rebuild();
    notifyListeners();
    return copy;
  }

  // --- Austausch -----------------------------------------------------

  /// Erzeugt eine Austauschdatei für [ids] (minimal oder vollständig mit Bildern).
  Future<ExchangeFile> exportRecipes(
    List<String> ids, {
    required ExchangeVariant variant,
  }) async {
    final selected = <Recipe>[
      for (final id in ids)
        if (_byId[id] != null) _byId[id]!,
    ];
    final images = variant == ExchangeVariant.complete
        ? await imagesOf(selected)
        : const <BackupImage>[];
    final bytes = _exchange.export(
      selected,
      variant: variant,
      images: images,
      createdAt: _clock.now(),
    );
    return ExchangeFile(
      fileName: RecipeExchange.fileName,
      bytes: bytes,
      recipeCount: selected.length,
    );
  }

  /// Die Bilder der [recipes] zum Mitgeben in Austauschdateien.
  Future<List<BackupImage>> imagesOf(Iterable<Recipe> recipes) async {
    final images = <BackupImage>[];
    for (final r in recipes) {
      final imageId = r.imageId;
      if (imageId == null) continue;
      final bytes = await _images.readBytes(imageId);
      if (bytes != null) {
        images.add(
          BackupImage(id: imageId, mimeType: 'image/jpeg', bytes: bytes),
        );
      }
    }
    return images;
  }

  /// Liest eine Austauschdatei, ohne etwas zu speichern (Vorschau).
  ExchangeParseResult parseExchange(Uint8List bytes) => _exchange.parse(
    bytes,
    knownCategoryIds: const <String>{},
    now: _clock.now(),
  );

  /// Übernimmt alle importierbaren Rezepte (mit frischen IDs) samt Bildern.
  Future<int> importExchange(ExchangeParseResult result) async {
    final importable = result.importable;
    for (final image in result.images) {
      await _images.writeRaw(image.id, image.bytes);
    }
    await _repository.saveAll(<Recipe>[for (final i in importable) i.recipe]);
    _recipes = await _repository.loadAll();
    _rebuild();
    notifyListeners();
    return importable.length;
  }
}
