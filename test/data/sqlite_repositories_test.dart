import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/database/app_database.dart';
import 'package:nexart_cook/data/database/migrations.dart';
import 'package:nexart_cook/data/memory/in_memory_store.dart';
import 'package:nexart_cook/data/repositories/repositories.dart';
import 'package:nexart_cook/data/sqlite/sqlite_repositories.dart';
import 'package:nexart_cook/data/storage_exception.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/builders.dart';
import 'repository_contract.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  Future<AppDatabase> openMemory({List<DbMigration>? migrations}) =>
      AppDatabase.open(
        inMemoryDatabasePath,
        factory: factory,
        migrations: migrations,
        singleInstance: false,
      );

  repositoryContract('SQLite', () async {
    final database = await openMemory();
    addTearDown(database.close);
    return createSqliteRepositories(database);
  });

  repositoryContract('In-Memory', () async => InMemoryStore().asRepositories());

  group('SQLite: Integrität', () {
    late AppDatabase database;
    late Repositories repos;

    setUp(() async {
      database = await openMemory();
      repos = createSqliteRepositories(database);
      await repos.household.saveHousehold(
        const Household(id: 'h1', name: 'Haushalt'),
      );
    });

    tearDown(() => database.close());

    test('Fremdschlüssel sind aktiv', () async {
      final result = await database.db.rawQuery('PRAGMA foreign_keys');
      expect(result.single.values.single, 1);
    });

    test(
      'Ein Schritt kann nur Zutaten desselben Rezepts verbrauchen (Datenbankregel)',
      () async {
        final broken = recipe(
          id: 'bad',
          name: 'Kaputt',
          ingredients: <Ingredient>[ing('a', 'Mehl', 100, 'g')],
          steps: <RecipeStep>[
            step(
              's1',
              'Fremdes verwenden',
              uses: <StepIngredientUse>[use('fremd', 1, 'g')],
            ),
          ],
        );
        await expectLater(
          repos.recipes.save(broken),
          throwsA(
            isA<StorageException>().having(
              (e) => e.code,
              'code',
              StorageErrorCode.operationFailed,
            ),
          ),
        );
        // Die Transaktion wurde zurückgerollt: auch das Rezept selbst fehlt.
        expect(await repos.recipes.loadAll(), isEmpty);
      },
    );

    test(
      'Fehler beim Wiederherstellen lässt den bisherigen Bestand unverändert',
      () async {
        await repos.recipes.save(pizzaRecipe());
        final data = sampleBackupData(withImages: false);
        final corrupt = data.recipes.first.copyWith(
          steps: <RecipeStep>[
            step('s1', 'x', uses: <StepIngredientUse>[use('missing', 1, 'g')]),
          ],
        );
        final broken = sampleBackupDataWith(
          recipes: <Recipe>[corrupt, data.recipes[1]],
        );
        await expectLater(
          repos.data.replaceAll(broken),
          throwsA(isA<StorageException>()),
        );
        final all = await repos.recipes.loadAll();
        expect(all.map((r) => r.id), <String>['pizza']);
        expect((await repos.household.loadHousehold())!.id, 'h1');
      },
    );

    test(
      'Doppelte Rezept-IDs werden beim Speichern überschrieben, nicht verdoppelt',
      () async {
        await repos.recipes.save(pizzaRecipe());
        await repos.recipes.save(pizzaRecipe().copyWith(name: 'Pizza 2'));
        final all = await repos.recipes.loadAll();
        expect(all, hasLength(1));
        expect(all.single.name, 'Pizza 2');
      },
    );

    test('Großer Bestand: 300 Rezepte laden schnell', () async {
      final recipes = <Recipe>[
        for (var i = 0; i < 300; i++)
          recipe(
            id: 'r$i',
            name: 'Rezept $i',
            ingredients: <Ingredient>[
              ing('a$i', 'Mehl', 100.0 + i, 'g'),
              ing('b$i', 'Salz', 1, 'pinch'),
            ],
            steps: <RecipeStep>[
              step(
                's$i',
                'Mischen',
                uses: <StepIngredientUse>[use('a$i', 100.0 + i, 'g')],
              ),
            ],
          ),
      ];
      await repos.recipes.saveAll(recipes);
      final stopwatch = Stopwatch()..start();
      final loaded = await repos.recipes.loadAll();
      stopwatch.stop();
      expect(loaded, hasLength(300));
      expect(stopwatch.elapsedMilliseconds, lessThan(2000));
      expect(loaded.first.ingredients, hasLength(2));
    });

    test(
      'Rezept ohne Zutaten und Schritte lässt sich speichern und laden',
      () async {
        await repos.recipes.save(recipe(id: 'leer', name: 'Leer'));
        final loaded = (await repos.recipes.loadAll()).single;
        expect(loaded.ingredients, isEmpty);
        expect(loaded.steps, isEmpty);
        expect(loaded.yieldQuantity, const Quantity(4, 'portion'));
      },
    );
  });

  group('SQLite: Migrationen', () {
    test('Neue Datenbank erhält die aktuelle Version', () async {
      final database = await openMemory();
      addTearDown(database.close);
      expect(await database.db.getVersion(), AppMigrations.latestVersion);
    });

    test(
      'Bestehende Datenbank wird aktualisiert, Daten bleiben erhalten',
      () async {
        final dir = await databaseFactoryFfi.getDatabasesPath();
        final path =
            '$dir/migration_test_${DateTime.now().microsecondsSinceEpoch}.db';
        addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

        // Aktuelles Produktivschema anlegen und befüllen.
        final v1 = await AppDatabase.open(path, factory: factory);
        final repos1 = createSqliteRepositories(v1);
        await repos1.household.saveHousehold(
          const Household(id: 'h1', name: 'Haushalt'),
        );
        await repos1.recipes.save(pizzaRecipe());
        await v1.close();

        // Spätere App-Version: zusätzlicher Migrationsschritt.
        final migrations = <DbMigration>[
          ...AppMigrations.all,
          (db) => db.execute('ALTER TABLE recipes ADD COLUMN rating INTEGER'),
          (db) => db.execute('UPDATE recipes SET rating = 3'),
        ];
        final v3 = await AppDatabase.open(
          path,
          factory: factory,
          migrations: migrations,
        );
        addTearDown(v3.close);
        expect(await v3.db.getVersion(), AppMigrations.latestVersion + 2);
        final rows = await v3.db.query('recipes');
        expect(rows.single['rating'], 3);
        // Bestandsdaten sind weiterhin über die Repositories lesbar.
        final repos3 = createSqliteRepositories(v3);
        expect((await repos3.recipes.loadAll()).single.name, 'TK-Pizza');
      },
    );

    test(
      'Scheiternde Migration lässt Datenbank in der alten Version',
      () async {
        final dir = await databaseFactoryFfi.getDatabasesPath();
        final path =
            '$dir/migration_fail_${DateTime.now().microsecondsSinceEpoch}.db';
        addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

        final v1 = await AppDatabase.open(path, factory: factory);
        final repos1 = createSqliteRepositories(v1);
        await repos1.household.saveHousehold(
          const Household(id: 'h1', name: 'Haushalt'),
        );
        await repos1.recipes.save(pizzaRecipe());
        await v1.close();

        final broken = <DbMigration>[
          ...AppMigrations.all,
          (db) async {
            await db.execute('ALTER TABLE recipes ADD COLUMN neu TEXT');
            await db.execute('THIS IS NOT SQL');
          },
        ];
        await expectLater(
          AppDatabase.open(path, factory: factory, migrations: broken),
          throwsA(
            isA<StorageException>().having(
              (e) => e.code,
              'code',
              StorageErrorCode.openFailed,
            ),
          ),
        );

        final again = await AppDatabase.open(path, factory: factory);
        addTearDown(again.close);
        expect(await again.db.getVersion(), AppMigrations.latestVersion);
        final columns = await again.db.rawQuery('PRAGMA table_info(recipes)');
        expect(columns.map((c) => c['name']), isNot(contains('neu')));
        expect(
          (await createSqliteRepositories(again).recipes.loadAll()),
          hasLength(1),
        );
      },
    );

    test('Version 1 erhält die Spalte für die Namensnennung', () async {
      final dir = await databaseFactoryFfi.getDatabasesPath();
      final path =
          '$dir/migration_v2_${DateTime.now().microsecondsSinceEpoch}.db';
      addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

      // Schema der Versionen bis 1.2.0 mit einem Rezept.
      final v1 = await AppDatabase.open(
        path,
        factory: factory,
        migrations: <DbMigration>[AppMigrations.all.first],
      );
      await v1.db.insert('recipes', <String, Object?>{
        'id': 'alt',
        'name': 'Altes Rezept',
        'image_id': 'bild-1',
        'yield_amount': 2.0,
        'yield_unit': 'portion',
        'scaling_mode': 'batch',
        'favorite': 0,
        'created_at': 0,
        'updated_at': 0,
      });
      await v1.close();

      final upgraded = await AppDatabase.open(path, factory: factory);
      addTearDown(upgraded.close);
      expect(await upgraded.db.getVersion(), AppMigrations.latestVersion);
      final repos = createSqliteRepositories(upgraded);
      final old = (await repos.recipes.loadAll()).single;
      expect(old.name, 'Altes Rezept');
      expect(old.imageId, 'bild-1');
      expect(old.imageCredit, isNull);

      await repos.recipes.save(old.copyWith(imageCredit: 'Anna, CC0'));
      expect((await repos.recipes.loadAll()).single.imageCredit, 'Anna, CC0');
    });

    test('Version 2 erhält die Spalte für die Haltbarkeit', () async {
      final dir = await databaseFactoryFfi.getDatabasesPath();
      final path =
          '$dir/migration_v3_${DateTime.now().microsecondsSinceEpoch}.db';
      addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

      // Schema bis 1.4.0 mit einem Vorratseintrag.
      final v2 = await AppDatabase.open(
        path,
        factory: factory,
        migrations: AppMigrations.all.sublist(0, 2),
      );
      await v2.db.insert('pantry_items', <String, Object?>{
        'id': 'alt',
        'name': 'Mehl',
        'amount': 1.0,
        'unit': 'kg',
      });
      await v2.close();

      final upgraded = await AppDatabase.open(path, factory: factory);
      addTearDown(upgraded.close);
      final repos = createSqliteRepositories(upgraded);
      final old = (await repos.shopping.loadPantry()).single;
      expect(old.name, 'Mehl');
      expect(old.expiresOn, isNull);
      await repos.shopping.savePantryItem(
        old.copyWith(expiresOn: DateTime(2026, 12, 24)),
      );
      expect(
        (await repos.shopping.loadPantry()).single.expiresOn,
        DateTime(2026, 12, 24),
      );
    });

    test('Datenbank einer neueren App-Version wird nicht geöffnet', () async {
      final dir = await databaseFactoryFfi.getDatabasesPath();
      final path =
          '$dir/migration_new_${DateTime.now().microsecondsSinceEpoch}.db';
      addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

      final newer = await AppDatabase.open(
        path,
        factory: factory,
        migrations: <DbMigration>[
          ...AppMigrations.all,
          (db) => db.execute('ALTER TABLE recipes ADD COLUMN future INTEGER'),
        ],
      );
      await newer.close();

      await expectLater(
        AppDatabase.open(path, factory: factory),
        throwsA(isA<StorageException>()),
      );
    });
  });
}
