import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/week.dart';
import 'package:nexart_cook/data/repositories/repositories.dart';
import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/domain/cooking/cooking_session.dart';
import 'package:nexart_cook/domain/localized_text.dart';
import 'package:nexart_cook/domain/models/catalog.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

/// Gemeinsame Vertragstests: SQLite- und In-Memory-Speicher müssen sich
/// identisch verhalten (Round-Trips, Kaskaden, atomare Wiederherstellung).
void repositoryContract(String name, Future<Repositories> Function() create) {
  group('Repository-Vertrag: $name', () {
    late Repositories repos;

    setUp(() async {
      repos = await create();
      await repos.household.saveHousehold(
        const Household(id: 'h1', name: 'Familie Muster'),
      );
      await repos.household.savePerson(
        const Person(id: 'p1', householdId: 'h1', name: 'Anna'),
      );
      await repos.household.savePerson(
        const Person(id: 'p2', householdId: 'h1', name: 'Ben', sortOrder: 1),
      );
    });

    Recipe pasta() => sampleBackupData().recipes.first;

    test(
      'Rezept: Round-Trip mit Zutaten, Schritten, Verbräuchen und Umrechnung',
      () async {
        final original = pasta();
        await repos.recipes.save(original);
        final loaded = (await repos.recipes.loadAll()).single;
        expect(loaded.toJson(), original.toJson());
        expect(loaded.ingredients.map((i) => i.id), <String>['i1', 'i2', 'i3']);
        expect(loaded.ingredients[2].conversion!.gramsPerUnit['clove'], 5);
        expect(loaded.steps[1].timerSeconds, 600);
        expect(loaded.steps[1].uses.single.ingredientId, 'i1');
        expect(loaded.createdAt, original.createdAt);
      },
    );

    test(
      'Rezept erneut speichern ersetzt Zutaten/Schritte vollständig',
      () async {
        await repos.recipes.save(pasta());
        final edited = pasta().copyWith(
          name: 'Pasta neu',
          ingredients: <Ingredient>[ing('x1', 'Reis', 200, 'g')],
          steps: <RecipeStep>[
            step(
              'y1',
              'Reis kochen',
              uses: <StepIngredientUse>[use('x1', 200, 'g')],
            ),
          ],
        );
        await repos.recipes.save(edited);
        final all = await repos.recipes.loadAll();
        expect(all, hasLength(1));
        expect(all.single.name, 'Pasta neu');
        expect(all.single.ingredients.single.id, 'x1');
        expect(all.single.steps.single.uses.single.ingredientId, 'x1');
      },
    );

    test('Rezept bearbeiten behält die Wochenplan-Einträge', () async {
      await repos.recipes.save(pasta());
      await repos.plan.save(
        entry(
          'e1',
          DateTime(2026, 10, 5),
          'dinner',
          'r-pasta',
          2,
          persons: <String>['p1'],
        ),
      );
      await repos.recipes.save(pasta().copyWith(name: 'Pasta v2'));
      expect(await repos.plan.loadAll(), hasLength(1));
    });

    test('Rezept löschen entfernt Wochenplan-Einträge', () async {
      await repos.recipes.save(pasta());
      await repos.recipes.save(pizzaRecipe());
      await repos.plan.save(
        entry('e1', DateTime(2026, 10, 5), 'dinner', 'r-pasta', 2),
      );
      await repos.plan.save(
        entry('e2', DateTime(2026, 10, 6), 'dinner', 'pizza', 1),
      );
      await repos.recipes.delete('r-pasta');
      final remaining = await repos.plan.loadAll();
      expect(remaining.map((e) => e.id), <String>['e2']);
      expect(await repos.recipes.loadAll(), hasLength(1));
    });

    test('Wochenplan: Personen, Reihenfolge, Datum bleiben erhalten', () async {
      await repos.recipes.save(pasta());
      final e = entry(
        'e1',
        DateTime(2026, 10, 7),
        'lunch',
        'r-pasta',
        1.5,
        persons: <String>['p2', 'p1'],
        position: 3,
      );
      await repos.plan.save(e);
      final loaded = (await repos.plan.loadAll()).single;
      expect(dateKey(loaded.date), '2026-10-07');
      expect(loaded.quantity, 1.5);
      expect(loaded.personIds, <String>['p2', 'p1']);
      expect(loaded.position, 3);
      await repos.plan.save(e.copyWith(personIds: <String>['p1']));
      expect((await repos.plan.loadAll()).single.personIds, <String>['p1']);
    });

    test('Person löschen entfernt sie aus geplanten Mahlzeiten', () async {
      await repos.recipes.save(pasta());
      await repos.plan.save(
        entry(
          'e1',
          DateTime(2026, 10, 5),
          'dinner',
          'r-pasta',
          2,
          persons: <String>['p1', 'p2'],
        ),
      );
      await repos.household.deletePerson('p1');
      expect((await repos.household.loadPersons()).map((p) => p.id), <String>[
        'p2',
      ]);
      expect((await repos.plan.loadAll()).single.personIds, <String>['p2']);
    });

    test(
      'Personen sind nach Reihenfolge sortiert und behalten alle Felder',
      () async {
        await repos.household.savePerson(
          const Person(
            id: 'p3',
            householdId: 'h1',
            name: 'Cora',
            imageId: 'img',
            tags: <String>['Kind'],
            dietIds: <String>['vegan'],
            restrictions: <String>['Erdnüsse'],
            active: false,
            sortOrder: 2,
          ),
        );
        final persons = await repos.household.loadPersons();
        expect(persons.map((p) => p.id), <String>['p1', 'p2', 'p3']);
        final cora = persons.last;
        expect(cora.active, isFalse);
        expect(cora.restrictions, <String>['Erdnüsse']);
        expect(cora.dietIds, <String>['vegan']);
        expect(cora.tags, <String>['Kind']);
        expect(cora.imageId, 'img');
      },
    );

    test('Einkauf: manuelle Artikel, Haken, Vorrat', () async {
      final item = ManualShoppingItem(
        id: 'm1',
        name: 'Zahnpasta',
        categoryId: 'household',
        quantity: const Quantity(2, 'pack'),
        createdAt: testNow,
      );
      await repos.shopping.saveManualItem(item);
      await repos.shopping.saveManualItem(item.copyWith(checked: true));
      final items = await repos.shopping.loadManualItems();
      expect(items, hasLength(1));
      expect(items.single.checked, isTrue);
      expect(items.single.quantity, const Quantity(2, 'pack'));
      await repos.shopping.saveManualItem(
        item.copyWith(clearQuantity: true, name: 'Seife'),
      );
      expect((await repos.shopping.loadManualItems()).single.quantity, isNull);
      await repos.shopping.deleteManualItem('m1');
      expect(await repos.shopping.loadManualItems(), isEmpty);

      const check = ShoppingCheck(weekKey: '2026-10-05', itemKey: 'mehl|g');
      await repos.shopping.setCheck(check, checked: true);
      await repos.shopping.setCheck(check, checked: true);
      await repos.shopping.setCheck(
        const ShoppingCheck(weekKey: '2026-10-12', itemKey: 'mehl|g'),
        checked: true,
      );
      expect(await repos.shopping.loadChecks(), hasLength(2));
      await repos.shopping.setCheck(check, checked: false);
      expect(await repos.shopping.loadChecks(), hasLength(1));
      await repos.shopping.clearChecks(weekKey: '2026-10-12');
      expect(await repos.shopping.loadChecks(), isEmpty);

      await repos.shopping.savePantryItem(
        const PantryItem(id: 'pa1', name: 'Mehl', quantity: Quantity(1, 'kg')),
      );
      await repos.shopping.savePantryItem(
        const PantryItem(id: 'pa1', name: 'Mehl', quantity: Quantity(2, 'kg')),
      );
      final pantry = await repos.shopping.loadPantry();
      expect(pantry.single.quantity, const Quantity(2, 'kg'));
      await repos.shopping.deletePantryItem('pa1');
      expect(await repos.shopping.loadPantry(), isEmpty);

      await repos.shopping.savePantryItem(
        PantryItem(
          id: 'pa2',
          name: 'Sahne',
          quantity: const Quantity(1, 'pack'),
          expiresOn: DateTime(2026, 10, 9),
        ),
      );
      final dated = (await repos.shopping.loadPantry()).single;
      expect(dated.expiresOn, DateTime(2026, 10, 9));
      await repos.shopping.savePantryItem(dated.copyWith(clearExpiry: true));
      expect((await repos.shopping.loadPantry()).single.expiresOn, isNull);
      await repos.shopping.deletePantryItem('pa2');
    });

    test('Einstellungen und eigene Warengruppen', () async {
      await repos.settings.set('themeMode', 'dark');
      await repos.settings.set('visualAlertEnabled', true);
      await repos.settings.set('count', 3);
      expect(await repos.settings.loadAll(), <String, Object?>{
        'themeMode': 'dark',
        'visualAlertEnabled': true,
        'count': 3,
      });
      await repos.settings.set('themeMode', null);
      expect(
        (await repos.settings.loadAll()).containsKey('themeMode'),
        isFalse,
      );

      const category = FoodCategory(
        id: 'c1',
        names: LocalizedText({'de': 'Bäcker'}),
        sortOrder: 20,
        isSystem: false,
      );
      await repos.settings.saveCustomCategory(category);
      final loaded = (await repos.settings.loadCustomCategories()).single;
      expect(loaded.names.resolve('de'), 'Bäcker');
      expect(loaded.isSystem, isFalse);
      await repos.settings.deleteCustomCategory('c1');
      expect(await repos.settings.loadCustomCategories(), isEmpty);
    });

    test('Kochfortschritt speichern, ersetzen, löschen', () async {
      expect(await repos.cooking.load(), isNull);
      final session = sampleBackupData().cookingSession!;
      await repos.cooking.save(session);
      final loaded = (await repos.cooking.load())!;
      expect(loaded.recipeId, 'r-pasta');
      expect(loaded.timers[1]!.endsAtMs, 900000);
      await repos.cooking.save(session.copyWith(stepIndex: 2));
      expect((await repos.cooking.load())!.stepIndex, 2);
      await repos.cooking.clear();
      expect(await repos.cooking.load(), isNull);
    });

    test('Gesamtexport und Wiederherstellung sind verlustfrei', () async {
      final data = sampleBackupData(withImages: false);
      await repos.data.replaceAll(data);
      final exported = await repos.data.exportAll();
      expect(exported.household.toJson(), data.household.toJson());
      expect(
        exported.persons.map((p) => p.toJson()),
        data.persons.map((p) => p.toJson()),
      );
      expect(
        exported.recipes.map((r) => r.toJson()).toList(),
        unorderedEquals(data.recipes.map((r) => r.toJson())),
      );
      expect(
        exported.mealPlan.map((e) => e.toJson()),
        data.mealPlan.map((e) => e.toJson()),
      );
      expect(
        exported.manualShoppingItems.map((e) => e.toJson()),
        data.manualShoppingItems.map((e) => e.toJson()),
      );
      expect(exported.shoppingChecks, data.shoppingChecks);
      expect(
        exported.pantry.map((e) => e.toJson()),
        data.pantry.map((e) => e.toJson()),
      );
      expect(exported.customCategories.single.id, 'cat-custom');
      expect(exported.settings, data.settings);
      expect(exported.cookingSession!.toJson(), data.cookingSession!.toJson());
    });

    test(
      'Wiederherstellung ersetzt den bisherigen Bestand vollständig',
      () async {
        await repos.recipes.save(pizzaRecipe());
        await repos.shopping.savePantryItem(
          const PantryItem(id: 'old', name: 'Alt', quantity: Quantity(1, 'kg')),
        );
        await repos.data.replaceAll(sampleBackupData(withImages: false));
        expect((await repos.shopping.loadPantry()).map((p) => p.id), <String>[
          'pa1',
        ]);
        expect((await repos.household.loadHousehold())!.id, 'h1');
        expect((await repos.household.loadPersons()), hasLength(2));
      },
    );

    test(
      'Eine leere Datenbank exportiert einen gültigen (leeren) Bestand',
      () async {
        final fresh = await create();
        final exported = await fresh.data.exportAll();
        expect(exported.recipes, isEmpty);
        expect(exported.persons, isEmpty);
        expect(exported.cookingSession, isNull);
        expect(exported.household.id, isNotEmpty);
      },
    );

    test(
      'BackupData ohne Plan-Einträge und ohne Haken lässt sich ersetzen',
      () async {
        const data = BackupData(
          household: Household(id: 'h9', name: 'Neu'),
        );
        await repos.data.replaceAll(data);
        expect((await repos.household.loadHousehold())!.id, 'h9');
        expect(await repos.household.loadPersons(), isEmpty);
        expect(await repos.recipes.loadAll(), isEmpty);
      },
    );

    test('Kochfortschritt-Typ bleibt erhalten', () async {
      final CookingSession session = sampleBackupData().cookingSession!;
      await repos.cooking.save(session);
      expect((await repos.cooking.load()).runtimeType, CookingSession);
    });
  });
}
