import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/data/services/commons_search.dart';
import 'package:nexart_cook/data/services/product_lookup.dart';
import 'package:nexart_cook/domain/products/online_photo.dart';
import 'package:nexart_cook/domain/products/product_info.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/domain/units/unit_def.dart';
import 'package:nexart_cook/features/import/import_hub_screen.dart';
import 'package:nexart_cook/features/online/photo_search_screen.dart';
import 'package:nexart_cook/features/online/product_search_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';
import 'package:nexart_cook/features/settings/settings_screen.dart';
import 'package:nexart_cook/features/shopping/pantry_screen.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';

const String _code = '4001724051473';
const String _photoUrl =
    'https://images.openfoodfacts.org/images/products/400/172/405/1473/front_de.13.400.jpg';

/// Wie die Namenssuche ihn liefert.
const ProductInfo _hit = ProductInfo(
  barcode: _code,
  name: 'La Famila 4 Käse',
  brand: 'Dr Oetker',
  quantity: '480 g',
  imageUrl: _photoUrl,
  thumbnailUrl: _photoUrl,
  categories: <String>['en:frozen-foods', 'en:pizzas'],
);

/// Wie das Nachschlagen der Nummer ihn liefert.
const ProductInfo _full = ProductInfo(
  barcode: _code,
  name: 'La Famila 4 Käse',
  brand: 'Dr. Oetker',
  quantity: '480 g',
  ingredientsText: 'Weizenmehl, Käse',
);

const Key _query = ValueKey<String>('productSearchQuery');
const Key _run = ValueKey<String>('productSearchRun');
const Key _consent = ValueKey<String>('onlineConsentConfirm');
const Key _remember = ValueKey<String>('onlineConsentRemember');
const Key _row = ValueKey<String>('productHit-$_code');

Future<TestEnv> _env() async {
  final env = await TestEnv.create();
  env.productSearch.fallback = <ProductInfo>[_hit];
  env.productLookup.products[_code] = _full;
  return env;
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Sucht im geöffneten Suchbildschirm und bestätigt die Frage.
Future<void> _search(WidgetTester tester, String words) async {
  await tester.enterText(find.byKey(_query), words);
  await tester.pump();
  await _tap(tester, _run);
  if (find.byKey(_consent).evaluate().isNotEmpty) await _tap(tester, _consent);
}

Future<AppState> _pump(
  WidgetTester tester,
  TestEnv env,
  Widget screen, {
  Size size = const Size(800, 3200),
}) => pumpScreen(tester, env, screen, size: size);

void main() {
  group('Produktsuche', () {
    testWidgets('erst nach Zustimmung, nur auf Knopfdruck', (tester) async {
      final env = await _env();
      await _pump(tester, env, const ProductSearchScreen());

      await tester.enterText(find.byKey(_query), 'La Mia Familia Vier Käse');
      await tester.pump();
      // Tippen allein sucht nicht.
      expect(env.productSearch.requested, isEmpty);
      await _tap(tester, _run);
      expect(find.text('Online suchen?'), findsOneWidget);
      expect(env.productSearch.requested, isEmpty);

      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(env.productSearch.requested, isEmpty);

      await _tap(tester, _run);
      await _tap(tester, _consent);
      expect(env.productSearch.requested, <String>['La Mia Familia Vier Käse']);
      expect(find.byKey(_row), findsOneWidget);
      expect(find.text('Dr Oetker La Famila 4 Käse'), findsOneWidget);
      expect(find.textContaining('480 g'), findsOneWidget);
      expect(find.textContaining('Produktfotos: CC BY-SA'), findsOneWidget);
    });

    testWidgets('"Nicht mehr fragen" gilt dauerhaft', (tester) async {
      final env = await _env();
      final state = await _pump(tester, env, const ProductSearchScreen());
      await tester.enterText(find.byKey(_query), 'pizza');
      await tester.pump();
      await _tap(tester, _run);
      await _tap(tester, _remember);
      await _tap(tester, _consent);
      expect(state.settings.onlineSearchConsent, isTrue);
    });

    testWidgets('nichts gefunden und Fehler mit erneutem Versuch', (
      tester,
    ) async {
      final env = await _env();
      env.productSearch.error = const ProductLookupException(
        ProductLookupError.offline,
      );
      await _pump(tester, env, const ProductSearchScreen());
      await _search(tester, 'pizza');
      expect(
        find.textContaining('Keine Verbindung zu Open Food Facts'),
        findsOneWidget,
      );

      env.productSearch.error = null;
      env.productSearch.fallback = <ProductInfo>[];
      await _tap(tester, const ValueKey<String>('productSearchRetry'));
      expect(
        find.byKey(const ValueKey<String>('productSearchNothing')),
        findsOneWidget,
      );
    });

    testWidgets('eine Strichcode-Nummer wird direkt nachgeschlagen', (
      tester,
    ) async {
      final env = await _env();
      await _pump(tester, env, const ProductSearchScreen());
      await _search(tester, _code);
      expect(env.productSearch.requested, isEmpty);
      expect(env.productLookup.requested, <String>[_code]);
      expect(find.byKey(_row), findsOneWidget);
    });
  });

  group('Rezept aus einem online gefundenen Produkt', () {
    testWidgets('mit Packungsinhalt, Produktfoto und Namensnennung', (
      tester,
    ) async {
      final env = await _env();
      final state = await _pump(tester, env, const ImportHubScreen());

      await _tap(tester, const ValueKey<String>('importCardSearch'));
      await _search(tester, 'La Mia Familia Vier Käse');
      await _tap(tester, _row);

      // Der Produkt-Import zeigt das Produkt; die Details kommen aus dem
      // Nachschlagen, das Foto aus dem Suchtreffer.
      expect(env.productLookup.requested, <String>[_code]);
      expect(
        find.byKey(const ValueKey<String>('importProductFound')),
        findsOneWidget,
      );
      await _tap(tester, const ValueKey<String>('importProductCreate'));

      expect(env.photos.requested, contains(_photoUrl));
      final editor = tester.widget<RecipeEditorScreen>(
        find.byType(RecipeEditorScreen),
      );
      expect(editor.initialImage, isNotNull);
      expect(editor.initialImageCredit, contains('Open Food Facts, CC BY-SA'));
      // Die Datenbank nennt keine Stückzahl: 1 Packung, nichts geraten.
      expect(editor.recipe!.yieldQuantity, const Quantity(1, UnitIds.pack));

      await _tap(tester, const ValueKey<String>('editor-save'));
      final saved = state.recipes.recipes.single;
      expect(saved.name, 'Dr. Oetker La Famila 4 Käse');
      expect(saved.imageId, isNotNull);
      expect(saved.imageCredit, endsWith('/product/$_code'));
      expect(saved.ingredients.single.unitId, UnitIds.pack);
    });

    testWidgets('ohne Foto, wenn es nicht lädt', (tester) async {
      final env = await _env();
      env.photos.missing.add(_photoUrl);
      await _pump(tester, env, const ImportHubScreen());
      await _tap(tester, const ValueKey<String>('importCardSearch'));
      await _search(tester, 'pizza');
      await _tap(tester, _row);
      await _tap(tester, const ValueKey<String>('importProductCreate'));
      final editor = tester.widget<RecipeEditorScreen>(
        find.byType(RecipeEditorScreen),
      );
      expect(editor.initialImage, isNull);
      expect(editor.initialImageCredit, isNull);
    });
  });

  group('Editor', () {
    testWidgets('fügt eine Zutat aus der Online-Suche hinzu', (tester) async {
      final env = await _env();
      await _pump(tester, env, const RecipeEditorScreen());
      await _tap(tester, const ValueKey<String>('add-ingredient-online'));
      await _search(tester, 'pizza');
      await _tap(tester, _row);

      expect(find.byType(RecipeEditorScreen), findsOneWidget);
      // Im Namensfeld der neuen Zutat, 1 Packung.
      expect(
        find.widgetWithText(TextField, 'Dr. Oetker La Famila 4 Käse'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextField, '1'), findsOneWidget);
      expect(
        find.textContaining('wurde als Zutat hinzugefügt'),
        findsOneWidget,
      );
    });

    testWidgets('übernimmt ein Foto aus Wikimedia Commons samt Urheber', (
      tester,
    ) async {
      final env = await _env();
      env.commons.photos = <OnlinePhoto>[
        const OnlinePhoto(
          title: 'Vier Käse',
          thumbnailUrl: 'https://thumb.wikimedia.org/a/330px-a.jpg',
          imageUrl: 'https://thumb.wikimedia.org/a/960px-a.jpg',
          credit: 'Nick, CC BY-SA 4.0, Wikimedia Commons',
        ),
      ];
      final state = await _pump(
        tester,
        env,
        RecipeEditorScreen(
          recipe: pizzaRecipe().copyWith(name: 'Vier Käse Pizza'),
        ),
      );

      await _tap(tester, const ValueKey<String>('image-online'));
      // Der Rezeptname ist vorbelegt.
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('photoSearchQuery')),
            )
            .controller!
            .text,
        'Vier Käse Pizza',
      );
      await _tap(tester, const ValueKey<String>('photoSearchRun'));
      await _tap(tester, _consent);
      expect(env.commons.requested, <String>['Vier Käse Pizza']);
      // Produktfoto und freies Foto.
      expect(
        find.byKey(const ValueKey<String>('photoProduct-0')),
        findsOneWidget,
      );
      await _tap(tester, const ValueKey<String>('photoCommons-0'));
      expect(find.textContaining('Nick, CC BY-SA 4.0'), findsOneWidget);
      await _tap(tester, const ValueKey<String>('photoUse'));

      expect(find.byType(PhotoSearchScreen), findsNothing);
      expect(
        env.photos.requested,
        contains(env.commons.photos.single.imageUrl),
      );
      expect(
        find.byKey(const ValueKey<String>('image-credit')),
        findsOneWidget,
      );
      await _tap(tester, const ValueKey<String>('editor-save'));
      expect(
        state.recipes.recipes.single.imageCredit,
        'Nick, CC BY-SA 4.0, Wikimedia Commons',
      );
    });

    testWidgets('eine Quelle mit Fehler verdeckt die andere nicht', (
      tester,
    ) async {
      final env = await _env();
      env.commons.error = const PhotoSearchException(PhotoSearchError.timeout);
      await _pump(tester, env, const PhotoSearchScreen(initialQuery: 'pizza'));
      await _tap(tester, const ValueKey<String>('photoSearchRun'));
      await _tap(tester, _consent);
      expect(
        find.byKey(const ValueKey<String>('photoProduct-0')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Wikimedia Commons hat nicht rechtzeitig'),
        findsOneWidget,
      );
    });
  });

  testWidgets('Vorrat: Produkt online suchen füllt Name, Packung und Gruppe', (
    tester,
  ) async {
    final env = await _env();
    final state = await _pump(
      tester,
      env,
      const PantryScreen(),
      size: const Size(420, 1400),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await _tap(tester, const ValueKey<String>('item-search-online'));
    await _search(tester, 'pizza');
    await _tap(tester, _row);
    await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
    await tester.pumpAndSettle();

    final item = state.shopping.pantry.single;
    expect(item.name, 'Dr. Oetker La Famila 4 Käse');
    expect(item.quantity, const Quantity(1, UnitIds.pack));
  });

  testWidgets('Einstellungen: Online-Suche ohne Rückfrage', (tester) async {
    final env = await _env();
    final state = await _pump(tester, env, const SettingsScreen());
    const key = ValueKey<String>('settings-online-consent');
    await tester.scrollUntilVisible(
      find.byKey(key),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, key);
    expect(state.settings.onlineSearchConsent, isTrue);
  });
}
