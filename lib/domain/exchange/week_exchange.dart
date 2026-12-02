import 'dart:convert';
import 'dart:typed_data';

import '../../core/json_utils.dart';
import '../../core/week.dart';
import '../backup/backup_data.dart';
import '../models/meal_plan.dart';
import '../models/recipe.dart';
import 'recipe_exchange.dart';

/// Eine Mahlzeit einer geteilten Woche.
class SharedMeal {
  const SharedMeal({
    required this.day,
    required this.slotId,
    required this.recipeKey,
    required this.quantity,
    this.persons = const <String>[],
  });

  /// Tag der Woche, 0 = Montag.
  final int day;
  final String slotId;

  /// ID des Rezepts in der Datei.
  final String recipeKey;
  final double quantity;

  /// Namen der Personen, die mitessen.
  final List<String> persons;
}

/// Eine gelesene Wochendatei.
class SharedWeek {
  const SharedWeek({
    required this.weekStart,
    required this.recipes,
    required this.meals,
    this.images = const <BackupImage>[],
  });

  final DateTime weekStart;

  /// Rezepte (mit frischen IDs) unter ihrer ID in der Datei.
  final Map<String, ImportedRecipe> recipes;
  final List<SharedMeal> meals;
  final List<BackupImage> images;
}

/// Wochenpläne samt Rezepten als Datei zum Weitergeben an den Haushalt.
class WeekExchange {
  const WeekExchange({this.recipeExchange = const RecipeExchange()});

  static const String formatName = 'nexartcook-week';
  static const int currentVersion = 1;

  final RecipeExchange recipeExchange;

  /// z. B. `nexartcook-woche-2026-KW49.json`.
  static String fileName(DateTime weekStart) =>
      'nexartcook-woche-${isoWeekYear(weekStart)}-KW'
      '${isoWeekNumber(weekStart).toString().padLeft(2, '0')}.json';

  /// [entries] sind die Mahlzeiten der Woche ab [weekStart]; Rezepte, die in
  /// [recipes] fehlen, und deren Mahlzeiten bleiben weg.
  Uint8List export({
    required DateTime weekStart,
    required Iterable<PlannedMealEntry> entries,
    required Map<String, Recipe> recipes,
    Map<String, String> personNames = const <String, String>{},
    List<BackupImage> images = const <BackupImage>[],
    DateTime? createdAt,
  }) {
    final start = startOfWeek(weekStart);
    final meals = <PlannedMealEntry>[
      for (final e in entries)
        if (recipes.containsKey(e.recipeId) &&
            _dayOf(start, e.date) >= 0 &&
            _dayOf(start, e.date) < 7)
          e,
    ];
    final used = <String>{for (final e in meals) e.recipeId};
    final usedImages = <String>{
      for (final id in used)
        if (recipes[id]!.imageId != null) recipes[id]!.imageId!,
    };
    final document = <String, Object?>{
      'format': formatName,
      'version': currentVersion,
      'createdAt': (createdAt ?? DateTime.now()).toUtc().toIso8601String(),
      'weekStart': dateKey(start),
      'meals': <Object?>[
        for (final e in meals)
          <String, Object?>{
            'day': _dayOf(start, e.date),
            'slot': e.slotId,
            'recipe': e.recipeId,
            'quantity': e.quantity,
            'persons': <String>[
              for (final p in e.personIds)
                if (personNames[p] != null) personNames[p]!,
            ],
          },
      ],
      'recipes': <Object?>[for (final id in used) recipes[id]!.toJson()],
      if (usedImages.isNotEmpty)
        'images': BackupData.imagesToJson(<BackupImage>[
          for (final i in images)
            if (usedImages.contains(i.id)) i,
        ]),
    };
    return Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(document)),
    );
  }

  /// Liest eine Wochendatei. Wirft [ExchangeException].
  SharedWeek parse(
    List<int> bytes, {
    Set<String> knownCategoryIds = const <String>{},
    DateTime? now,
  }) {
    final document = RecipeExchange.decodeDocument(bytes);
    RecipeExchange.checkVersion(document, formatName, currentVersion);
    final weekStart = tryParseDateKey(document['weekStart']?.toString());
    final rawMeals = document['meals'];
    if (weekStart == null || rawMeals is! List) {
      throw const ExchangeException(ExchangeErrorCode.unreadable);
    }
    final read = recipeExchange.readRecipes(
      document,
      knownCategoryIds: knownCategoryIds,
      now: now,
    );
    final meals = <SharedMeal>[];
    for (var i = 0; i < rawMeals.length; i++) {
      try {
        final map = asMap(rawMeals[i], 'meals[$i]');
        final day = readInt(map, 'day', 'meals[$i]');
        final quantity = readDouble(map, 'quantity', 'meals[$i]');
        if (day < 0 || day > 6 || !quantity.isFinite || quantity <= 0) {
          continue;
        }
        meals.add(
          SharedMeal(
            day: day,
            slotId: readString(map, 'slot', 'meals[$i]'),
            recipeKey: readString(map, 'recipe', 'meals[$i]'),
            quantity: quantity,
            persons: readStringList(map, 'persons', 'meals[$i]'),
          ),
        );
      } on DataFormatException {
        // Eine kaputte Mahlzeit macht die übrige Woche nicht unbrauchbar.
      }
    }
    return SharedWeek(
      weekStart: startOfWeek(weekStart),
      recipes: read.byFileId,
      meals: meals,
      images: read.images,
    );
  }

  static int _dayOf(DateTime weekStart, DateTime date) =>
      DateTime.utc(date.year, date.month, date.day)
          .difference(
            DateTime.utc(weekStart.year, weekStart.month, weekStart.day),
          )
          .inDays;
}
