import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';

/// Ergebnis eines per [launchRoute] geöffneten Bildschirms.
class LaunchResult {
  Object? value;
  bool popped = false;
}

class _Launcher extends StatelessWidget {
  const _Launcher({required this.builder, required this.result});

  final WidgetBuilder builder;
  final LaunchResult result;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ElevatedButton(
        key: const ValueKey<String>('launch'),
        onPressed: () async {
          final value = await Navigator.of(
            context,
          ).push<Object?>(MaterialPageRoute<Object?>(builder: builder));
          result
            ..value = value
            ..popped = true;
        },
        child: const Text('Öffnen'),
      ),
    ),
  );
}

/// Zeigt einen Startbildschirm und öffnet [builder] als eigene Route, damit
/// `Navigator.pop`/Zurück wie in der App funktionieren.
Future<LaunchResult> launchRoute(
  WidgetTester tester,
  TestEnv env,
  WidgetBuilder builder, {
  Size? size,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  final result = LaunchResult();
  await pumpScreen(
    tester,
    env,
    _Launcher(builder: builder, result: result),
    size: size,
    themeMode: themeMode,
  );
  await tester.tap(find.byKey(const ValueKey<String>('launch')));
  await tester.pumpAndSettle();
  return result;
}

/// Alle Widgets, deren String-Schlüssel mit [prefix] beginnt.
Finder byKeyPrefix(String prefix) => find.byWidgetPredicate((w) {
  final key = w.key;
  return key is ValueKey<String> && key.value.startsWith(prefix);
});

void setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Kleines gültiges PNG (1×1 Pixel) für Bildtests.
Uint8List tinyPng() => Uint8List.fromList(const <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0xF8,
  0xCF,
  0xC0,
  0xF0,
  0x1F,
  0x00,
  0x05,
  0x00,
  0x01,
  0xFF,
  0x89,
  0x99,
  0x3D,
  0x1D,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

/// Pfannkuchen: Mehl wird nur zu 400 von 500 g verbraucht (Hinweis).
Recipe pancakeRecipe() => recipe(
  id: 'r-pancake',
  name: 'Pfannkuchen',
  yieldQuantity: const Quantity(4, 'portion'),
  tags: <String>['Frühstück', 'süß'],
  ingredients: <Ingredient>[
    ing('p1', 'Mehl', 500, 'g', category: 'pantry'),
    ing('p2', 'Milch', 300, 'ml', category: 'dairy'),
  ],
  steps: <RecipeStep>[
    step(
      'ps1',
      'Teig rühren',
      uses: <StepIngredientUse>[use('p1', 400, 'g'), use('p2', 300, 'ml')],
      timer: 300,
    ),
  ],
);

/// Beispielbestand: Pasta (vegan, Favorit), TK-Pizza, Pfannkuchen.
Future<TestEnv> recipesEnv({
  List<Recipe>? recipes,
  List<BackupImage> images = const <BackupImage>[],
}) async {
  final base = sampleBackupData(withImages: false);
  final data = BackupData(
    household: base.household,
    persons: base.persons,
    recipes: recipes ?? <Recipe>[...base.recipes, pancakeRecipe()],
    mealPlan: base.mealPlan,
    customCategories: base.customCategories,
    images: images,
  );
  return TestEnv.create(seed: data);
}
