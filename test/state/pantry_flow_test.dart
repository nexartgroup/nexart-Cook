import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/domain/models/catalog.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/recipes/recipe_scaler.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';
import '../support/test_app.dart';

/// Der Vorrat folgt dem Einkauf: Abhaken legt Einträge an, "Abgehakte
/// entfernen" macht sie zu gewöhnlichem Vorrat, Kochen zieht ab.
void main() {
  // Mittwoch, 7.10.2026: Pasta für 2 Portionen heute und nächste Woche.
  final wednesday = DateTime(2026, 10, 7);
  final nextWednesday = DateTime(2026, 10, 14);

  BackupData seed({
    List<PantryItem> pantry = const <PantryItem>[],
    List<DateTime>? pastaDays,
  }) {
    final base = sampleBackupData(withImages: false);
    return BackupData(
      household: base.household,
      persons: base.persons,
      recipes: base.recipes,
      mealPlan: <PlannedMealEntry>[
        for (final (i, day) in (pastaDays ?? <DateTime>[wednesday]).indexed)
          entry('e$i', day, 'dinner', 'r-pasta', 2),
      ],
      pantry: pantry,
      customCategories: base.customCategories,
      settings: base.settings,
    );
  }

  Future<AppState> build({
    List<PantryItem> pantry = const <PantryItem>[],
    List<DateTime>? pastaDays,
  }) async {
    final env = await TestEnv.create(
      seed: seed(pantry: pantry, pastaDays: pastaDays),
    );
    final state = AppState(env.services);
    await state.bootstrap();
    addTearDown(() async => state.dispose());
    return state;
  }

  ShoppingLine line(AppState state, String name) =>
      state.shopping.result.lines.firstWhere((l) => l.name == name);

  bool hasLine(AppState state, String name) =>
      state.shopping.result.lines.any((l) => l.name == name);

  group('Abhaken legt Vorrat an', () {
    test('Abgehakte Zeile steht im Vorrat und bleibt in der Liste', () async {
      final state = await build();
      expect(state.shopping.pantry, isEmpty);
      await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);

      final bought = state.shopping.pantry.single;
      expect(bought.isPurchase, isTrue);
      expect(bought.name, 'Nudeln');
      expect(bought.quantity, const Quantity(250, 'g'));
      // Die Zeile bleibt (abgehakt) stehen und rutscht nicht in den Vorrat weg.
      final after = line(state, 'Nudeln');
      expect(after.checked, isTrue);
      expect(after.quantity, const Quantity(250, 'g'));
    });

    test('Haken zurücknehmen: der Eintrag verschwindet wieder', () async {
      final state = await build();
      await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);
      await state.shopping.setChecked(line(state, 'Nudeln'), checked: false);
      expect(state.shopping.pantry, isEmpty);
      expect(line(state, 'Nudeln').checked, isFalse);
    });

    test('doppeltes Abhaken legt nichts doppelt an', () async {
      final state = await build();
      final nudeln = line(state, 'Nudeln');
      await state.shopping.setChecked(nudeln, checked: true);
      await state.shopping.setChecked(nudeln, checked: true);
      expect(state.shopping.pantry, hasLength(1));
    });

    test('Abgehakte entfernen: Vorrat bleibt und deckt den Bedarf', () async {
      final state = await build();
      await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);
      await state.shopping.setChecked(line(state, 'Tomaten'), checked: true);
      await state.shopping.clearChecked();

      expect(state.shopping.pantry.map((p) => p.name), <String>[
        'Nudeln',
        'Tomaten',
      ]);
      // Gekaufte Zeilen verschwinden, weil der Vorrat sie deckt; offene bleiben.
      expect(hasLine(state, 'Nudeln'), isFalse);
      expect(hasLine(state, 'Tomaten'), isFalse);
      expect(hasLine(state, 'Knoblauch'), isTrue);
    });

    test(
      'ein zweiter Einkauf derselben Zutat ersetzt den ersten nicht',
      () async {
        final state = await build();
        await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);
        await state.shopping.clearChecked();
        await state.plan.addEntry(
          date: DateTime(2026, 10, 8),
          slotId: 'dinner',
          recipeId: 'r-pasta',
          quantity: 4,
        );
        // 500 g gebraucht, 250 g schon da.
        expect(line(state, 'Nudeln').quantity, const Quantity(500, 'g'));
        await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);
        double stock() => state.shopping.pantry
            .where((p) => p.name == 'Nudeln')
            .fold(0, (sum, p) => sum + p.quantity.amount);
        expect(stock(), 750);
        // Den neuen Haken zurücknehmen lässt den ersten Einkauf stehen.
        await state.shopping.setChecked(line(state, 'Nudeln'), checked: false);
        expect(stock(), 250);
      },
    );

    test(
      'Alle Haken zurücksetzen nimmt nur die gekauften Einträge zurück',
      () async {
        final state = await build(
          pantry: const <PantryItem>[
            PantryItem(id: 'hand', name: 'Mehl', quantity: Quantity(1000, 'g')),
          ],
        );
        await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);
        expect(state.shopping.pantry, hasLength(2));
        await state.shopping.uncheckAll();
        expect(state.shopping.pantry.map((p) => p.id), <String>['hand']);
        expect(line(state, 'Nudeln').checked, isFalse);
      },
    );

    test('Vorrat der Vorwoche zählt in der Folgewoche mit', () async {
      final state = await build(
        pastaDays: <DateTime>[wednesday, nextWednesday],
      );
      await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);
      expect(hasLine(state, 'Nudeln'), isTrue);
      // Die Nudeln der Vorwoche (nicht gekocht) decken die der nächsten Woche.
      state.shopping.nextWeek();
      expect(hasLine(state, 'Nudeln'), isFalse);
      expect(hasLine(state, 'Tomaten'), isTrue);
    });

    test(
      'manuelle Artikel: Lebensmittel ja, Haushaltswaren nein, ohne Menge ein Stück',
      () async {
        final state = await build();
        final milk = await state.shopping.addManual(
          name: 'Milch',
          categoryId: FoodCategory.dairy,
        );
        final paste = await state.shopping.addManual(
          name: 'Zahnpasta',
          categoryId: FoodCategory.household,
          quantity: const Quantity(1, 'pack'),
        );
        ShoppingLine manual(String id) =>
            state.shopping.result.lines.firstWhere((l) => l.manualId == id);
        await state.shopping.setChecked(manual(milk.id), checked: true);
        await state.shopping.setChecked(manual(paste.id), checked: true);

        final bought = state.shopping.pantry.single;
        expect(bought.name, 'Milch');
        expect(bought.quantity, const Quantity(1, 'none'));
        expect(bought.purchaseKey, 'manual:${milk.id}');

        await state.shopping.setChecked(manual(milk.id), checked: false);
        expect(state.shopping.pantry, isEmpty);
      },
    );

    test('Zeilen ohne Mengenangabe oder mit Menge 0 legen nichts an', () async {
      final state = await build();
      const empty = ShoppingLine(
        key: 'x|none',
        name: 'Etwas',
        quantity: null,
        categoryId: 'other',
        source: ShoppingSource.auto,
        checked: false,
      );
      await state.shopping.setChecked(empty, checked: true);
      expect(state.shopping.pantry, isEmpty);
    });
  });

  group('Kochen zieht vom Vorrat ab', () {
    Recipe pasta(AppState state, {double? servings}) {
      final base = state.recipes.byId('r-pasta')!;
      return RecipeScaler.scale(base, servings ?? base.yieldAmount);
    }

    test(
      'gekaufte Zutaten sind nach dem Kochen verbraucht; Rückgängig stellt sie her',
      () async {
        final state = await build(
          pantry: const <PantryItem>[
            PantryItem(id: 'hand', name: 'Mehl', quantity: Quantity(1000, 'g')),
          ],
        );
        await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);
        await state.shopping.setChecked(line(state, 'Tomaten'), checked: true);
        expect(state.shopping.pantry, hasLength(3));

        final usage = await state.shopping.consumeRecipe(pasta(state));
        expect(usage.count, 2);
        expect(state.shopping.pantry.map((p) => p.name), <String>['Mehl']);
        expect(state.shopping.lastUsage, same(usage));

        await state.shopping.undoUsage(usage);
        expect(state.shopping.pantry, hasLength(3));
        expect(
          state.shopping.pantry.firstWhere((p) => p.name == 'Nudeln').quantity,
          const Quantity(250, 'g'),
        );
        expect(state.shopping.lastUsage, isNull);
      },
    );

    test('Vorrat reicht nur teilweise oder gar nicht: nie negativ', () async {
      final state = await build(
        pantry: const <PantryItem>[
          PantryItem(id: 't', name: 'Tomaten', quantity: Quantity(300, 'g')),
          PantryItem(id: 'n', name: 'Nudeln', quantity: Quantity(1000, 'g')),
        ],
      );
      await state.shopping.consumeRecipe(pasta(state));
      final byName = {for (final p in state.shopping.pantry) p.name: p};
      expect(byName.containsKey('Tomaten'), isFalse);
      expect(byName['Nudeln']!.quantity, const Quantity(750, 'g'));
    });

    test('mehr Portionen verbrauchen entsprechend mehr', () async {
      final state = await build(
        pantry: const <PantryItem>[
          PantryItem(id: 'n', name: 'Nudeln', quantity: Quantity(1000, 'g')),
        ],
      );
      await state.shopping.consumeRecipe(pasta(state, servings: 4));
      expect(state.shopping.pantry.single.quantity, const Quantity(500, 'g'));
    });

    test('ohne passenden Vorrat passiert nichts', () async {
      final state = await build(
        pantry: const <PantryItem>[
          PantryItem(id: 'm', name: 'Mehl', quantity: Quantity(1000, 'g')),
        ],
      );
      final usage = await state.shopping.consumeRecipe(pasta(state));
      expect(usage.isEmpty, isTrue);
      expect(state.shopping.lastUsage, isNull);
      expect(state.shopping.pantry, hasLength(1));
    });

    test(
      'Der Abschluss im Kochmodus zieht ab und vermerkt das Rezept',
      () async {
        final state = await build(
          pantry: const <PantryItem>[
            PantryItem(id: 'n', name: 'Nudeln', quantity: Quantity(1000, 'g')),
          ],
        );
        await state.cooking.start(state.recipes.byId('r-pasta')!, servings: 4);
        await state.cooking.finish();
        expect(state.recipes.byId('r-pasta')!.lastCookedAt, isNotNull);
        expect(state.shopping.pantry.single.quantity, const Quantity(500, 'g'));
        expect(state.shopping.lastUsage!.count, 1);
      },
    );

    test(
      'der Vorrat ändert den Einkauf der Folgewoche nach dem Kochen',
      () async {
        final state = await build(
          pastaDays: <DateTime>[wednesday, nextWednesday],
        );
        await state.shopping.setChecked(line(state, 'Nudeln'), checked: true);
        await state.shopping.clearChecked();
        await state.cooking.start(state.recipes.byId('r-pasta')!);
        await state.cooking.finish();
        // Die gekauften Nudeln sind gekocht: nächste Woche muss neu gekauft werden.
        state.shopping.nextWeek();
        expect(hasLine(state, 'Nudeln'), isTrue);
      },
    );
  });

  group('Vorschläge', () {
    test(
      'Zutaten der Rezepte, Vorrat und Rezeptnamen stehen zur Wahl',
      () async {
        final state = await build(
          pantry: const <PantryItem>[
            PantryItem(id: 'm', name: 'Mehl', quantity: Quantity(1000, 'g')),
          ],
        );
        final names = state.shopping.suggestions.map((s) => s.name).toList();
        expect(
          names,
          containsAll(<String>['Nudeln', 'Mehl', 'Pasta mit Tomatensoße']),
        );
      },
    );

    test('ändert sich der Vorrat, ändern sich die Vorschläge', () async {
      final state = await build();
      expect(state.shopping.suggestions.any((s) => s.name == 'Sahne'), isFalse);
      await state.shopping.savePantryItem(
        name: 'Sahne',
        quantity: const Quantity(200, 'ml'),
      );
      expect(state.shopping.suggestions.any((s) => s.name == 'Sahne'), isTrue);
    });
  });
}
