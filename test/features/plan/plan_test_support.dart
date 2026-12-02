import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/plan/plan_screen.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';

/// Gültiges 1x1-PNG: Der Beispielbestand enthält absichtlich Bilddaten, die
/// keine Bilder sind (Backup-Tests); Oberflächentests brauchen echte Bilder.
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Ersetzt die Fantasiebilder des Beispielbestands durch ein gültiges PNG.
void useValidSampleImages(TestEnv env) {
  for (final id in env.images.files.keys.toList()) {
    env.images.files[id] = tinyPng;
  }
}

/// Beispielbestand mit gültigen Bildern (Anna, Ben (inaktiv), Pasta, TK-Pizza,
/// Montag und Dienstag Abendbrot geplant).
Future<TestEnv> sampleEnv() async {
  final env = await TestEnv.withSampleData();
  useValidSampleImages(env);
  return env;
}

/// Montag der Testwoche (die FakeClock steht auf Mittwoch, 7.10.2026).
final DateTime monday = DateTime(2026, 10, 5);
final DateTime tuesday = DateTime(2026, 10, 6);
final DateTime wednesday = DateTime(2026, 10, 7);
final DateTime thursday = DateTime(2026, 10, 8);

/// Standardgröße für Tests, in denen die ganze Woche sichtbar sein soll.
const Size tallScreen = Size(800, 3000);

/// Handy-Größe für die Overflow-Prüfung.
const Size smallPhone = Size(360, 640);

Recipe pastaRecipe() => recipe(
  id: 'r-pasta',
  name: 'Pasta mit Tomatensoße',
  yieldQuantity: const Quantity(2, 'portion'),
  ingredients: <Ingredient>[ing('i1', 'Nudeln', 250, 'g', category: 'pantry')],
  steps: <RecipeStep>[
    step('s1', 'Nudeln kochen', uses: <StepIngredientUse>[use('i1', 250, 'g')]),
  ],
);

Recipe fries() => recipe(
  id: 'r-fries',
  name: 'Pommes',
  yieldQuantity: const Quantity(1, 'portion'),
  ingredients: <Ingredient>[
    ing('i1', 'Kartoffeln', 300, 'g', category: 'produce'),
  ],
  steps: <RecipeStep>[
    step('s1', 'Frittieren', uses: <StepIngredientUse>[use('i1', 300, 'g')]),
  ],
);

/// Haushalt mit Anna (aktiv), Ben (aktiv) und Cora (inaktiv), dazu Pasta,
/// Pommes und TK-Pizza. Der Plan ist leer, solange [entries] nicht gesetzt ist.
Future<TestEnv> envWithHousehold({
  List<PlannedMealEntry> entries = const <PlannedMealEntry>[],
}) async {
  final env = await TestEnv.create();
  await env.store.household.saveHousehold(
    const Household(id: 'h1', name: 'Familie Muster'),
  );
  const persons = <Person>[
    Person(id: 'p1', householdId: 'h1', name: 'Anna', sortOrder: 0),
    Person(id: 'p2', householdId: 'h1', name: 'Ben', sortOrder: 1),
    Person(
      id: 'p3',
      householdId: 'h1',
      name: 'Cora',
      active: false,
      sortOrder: 2,
    ),
  ];
  for (final person in persons) {
    await env.store.household.savePerson(person);
  }
  for (final r in <Recipe>[pastaRecipe(), fries(), pizzaRecipe()]) {
    await env.store.recipes.save(r);
  }
  for (final e in entries) {
    await env.store.plan.save(e);
  }
  return env;
}

/// Bestätigt die Mengenfrage nach der Rezeptauswahl.
Future<void> confirmQuantity(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey<String>('meal-quantity-confirm')));
  await tester.pumpAndSettle();
}

/// Rezeptauswahl-Attrappe: liefert nacheinander die vorbereiteten Rezepte.
class FakePicker {
  FakePicker([List<Recipe?> answers = const <Recipe?>[]])
    : _answers = List<Recipe?>.of(answers);

  final List<Recipe?> _answers;
  int calls = 0;
  List<Person>? lastPersons;
  String? lastTitle;

  Future<Recipe?> call(
    BuildContext context, {
    List<Person> forPersons = const <Person>[],
    String? title,
  }) async {
    calls++;
    lastPersons = forPersons;
    lastTitle = title;
    return _answers.isEmpty ? null : _answers.removeAt(0);
  }
}

Future<void> pumpPlan(
  WidgetTester tester,
  TestEnv env, {
  FakePicker? picker,
  Size size = tallScreen,
  Locale locale = const Locale('de'),
  double? textScale,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  if (textScale != null) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await pumpScreen(
    tester,
    env,
    PlanScreen(recipePicker: (picker ?? FakePicker()).call),
    size: size,
    locale: locale,
    themeMode: themeMode,
  );
  await tester.pump();
}

/// Tippt ein Element an, scrollt es vorher in den sichtbaren Bereich.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Öffnet den Slot-Editor über den Eintrag mit der ID [entryId] (scrollt ihn
/// vorher in den sichtbaren Bereich, auch bei kleinem Display).
Future<void> tapEntry(WidgetTester tester, String entryId) async {
  final finder = find.byKey(
    ValueKey<String>('entry-$entryId'),
    skipOffstage: false,
  );
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}
