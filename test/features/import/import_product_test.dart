import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/ocr_engine.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/data/services/product_lookup.dart';
import 'package:nexart_cook/domain/importing/recipe_draft.dart';
import 'package:nexart_cook/domain/products/product_info.dart';
import 'package:nexart_cook/domain/units/unit_def.dart';
import 'package:nexart_cook/features/import/import_hub_screen.dart';
import 'package:nexart_cook/features/import/import_product_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';

import '../../support/barcode_images.dart';
import '../../support/test_app.dart';
import 'import_test_support.dart';

const String _code = '4006381333931';

const Key _barcodeCamera = ValueKey<String>('importProductBarcodeCamera');
const Key _barcodeGallery = ValueKey<String>('importProductBarcodeGallery');
const Key _number = ValueKey<String>('importProductNumber');
const Key _lookup = ValueKey<String>('importProductLookup');
const Key _name = ValueKey<String>('importProductName');
const Key _create = ValueKey<String>('importProductCreate');
const Key _pantry = ValueKey<String>('importProductPantry');
const Key _found = ValueKey<String>('importProductFound');
const Key _notFound = ValueKey<String>('importProductNotFound');
const Key _retry = ValueKey<String>('importProductRetry');
const Key _frontCamera = ValueKey<String>('importProductFrontCamera');
const Key _frontGallery = ValueKey<String>('importProductFrontGallery');
const Key _frontRemove = ValueKey<String>('importProductFrontRemove');
const Key _backCamera = ValueKey<String>('importProductBackCamera');
const Key _backGallery = ValueKey<String>('importProductBackGallery');
const Key _consentConfirm = ValueKey<String>('productConsentConfirm');
const Key _consentRemember = ValueKey<String>('productConsentRemember');

const ProductInfo _maggi = ProductInfo(
  barcode: _code,
  name: 'Fix für Tomaten-Bolognese',
  brand: 'Maggi',
  quantity: '42 g',
  ingredientsText: 'Stärke, Salz, Zucker',
);

/// Rückseite einer Würzmischung, so wie die Texterkennung sie liefert.
const String _maggiBack = '''
Das brauchen Sie:
250 g Spaghetti
200 g gemischtes Hackfleisch
300 ml Wasser
So wird's gemacht:
1. Spaghetti kochen. Hackfleisch in heißem Öl anbraten.
2. 300 ml Wasser zugießen, Beutelinhalt einrühren und ca. 5 Min. bei mittlerer Hitze kochen. Gelegentlich umrühren.
Zutaten: Stärke, Salz, Zucker, Tomatenpulver
Durchschnittliche Nährwerte pro 100 g
''';

const String _maggiFront =
    'NEU!\nMAGGI\nfix für\nTomaten-Bolognese\nWürzmischung\n';

PickedFile _photo([String name = 'foto.png']) =>
    PickedFile(name: name, bytes: testPhotoBytes());

/// Foto, auf dem ein Strichcode zu lesen ist.
PickedFile _barcodePhoto([String code = _code]) =>
    PickedFile(name: 'strichcode.jpg', bytes: barcodePhoto(code));

/// Scrollt, bis das Element gebaut und sichtbar ist (die Liste baut nur, was
/// auf dem Bildschirm oder kurz davor liegt).
Future<void> _reveal(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
}

Future<void> _enterNumber(WidgetTester tester, String text) async {
  await _reveal(tester, _number);
  await tester.enterText(find.byKey(_number), text);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await _reveal(tester, key);
  await tester.tap(find.byKey(key));
  await tester.pump();
}

void main() {
  group('Produkt-Import: Strichcode', () {
    testWidgets(
      'Foto vom Strichcode: Nummer, Zustimmung, Produkt wird angezeigt',
      (tester) async {
        final env = await TestEnv.create();
        env.files.images.add(_barcodePhoto());
        env.productLookup.products[_code] = _maggi;
        await pumpScreen(
          tester,
          env,
          const ImportProductScreen(),
          size: tallSize,
        );

        await _tap(tester, _barcodeCamera);
        await tester.pump();
        await tester.pump();

        // Erst die Frage, dann (nach Bestätigung) die Abfrage mit nur der Nummer.
        expect(
          find.text('Produkt bei Open Food Facts nachschlagen?'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining(_code),
          ),
          findsOneWidget,
        );
        expect(env.productLookup.requested, isEmpty);
        await tester.tap(find.byKey(_consentConfirm));
        await settle(tester);

        expect(env.productLookup.requested, <String>[_code]);
        expect(find.byKey(_found), findsOneWidget);
        expect(find.text('Maggi Fix für Tomaten-Bolognese'), findsWidgets);
        expect(find.textContaining('42 g'), findsOneWidget);
        expect(
          find.textContaining('Open Food Facts (offene Datenbank'),
          findsOneWidget,
        );
        // Nummer und Rezeptname sind vorbelegt.
        expect(
          tester.widget<TextField>(find.byKey(_number)).controller!.text,
          _code,
        );
        expect(
          tester.widget<TextField>(find.byKey(_name)).controller!.text,
          'Maggi Fix für Tomaten-Bolognese',
        );
        expect(env.state!.settings.productLookupConsent, isFalse);
      },
    );

    testWidgets('Foto aus der Galerie funktioniert ebenso', (tester) async {
      final env = await TestEnv.create();
      env.files.images.add(_barcodePhoto());
      env.productLookup.products[_code] = _maggi;
      final state = await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );
      await state.settings.setProductLookupConsent(true);

      await _tap(tester, _barcodeGallery);
      await settle(tester);
      expect(env.productLookup.requested, <String>[_code]);
      expect(find.byKey(_found), findsOneWidget);
    });

    testWidgets('Ablehnen im Dialog: nichts wird gesendet', (tester) async {
      final env = await TestEnv.create();
      env.files.images.add(_barcodePhoto());
      env.productLookup.products[_code] = _maggi;
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _tap(tester, _barcodeCamera);
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text('Abbrechen'));
      await settle(tester);

      expect(env.productLookup.requested, isEmpty);
      expect(find.byKey(_found), findsNothing);
      // Die gelesene Nummer bleibt für einen späteren Versuch stehen.
      expect(
        tester.widget<TextField>(find.byKey(_number)).controller!.text,
        _code,
      );
    });

    testWidgets('"Nicht mehr fragen" gilt dauerhaft', (tester) async {
      final env = await TestEnv.create();
      env.productLookup.products[_code] = _maggi;
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _enterNumber(tester, '4 006381 333931');
      await _tap(tester, _lookup);
      await tester.pump();
      await tester.tap(find.byKey(_consentRemember));
      await tester.pump();
      await tester.tap(find.byKey(_consentConfirm));
      await settle(tester);
      expect(env.state!.settings.productLookupConsent, isTrue);
      expect(
        await env.store.settings.loadAll().then(
          (m) => m['productLookupConsent'],
        ),
        isTrue,
      );
      expect(env.productLookup.requested, <String>[_code]);

      // Zweite Suche: ohne Dialog.
      await _enterNumber(tester, '96385074');
      await _tap(tester, _lookup);
      await settle(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(env.productLookup.requested, <String>[_code, '96385074']);
    });

    testWidgets('Kamera abgebrochen: es passiert nichts', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _tap(tester, _barcodeCamera);
      await settle(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(env.productLookup.requested, isEmpty);
      expect(env.ocr.calls, 0);
    });

    testWidgets('Foto ohne lesbaren Strichcode: verständliche Meldung', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.text = 'Bio\nNettogewicht 250 g';
      env.files.images.add(_photo());
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _tap(tester, _barcodeCamera);
      await settle(tester);

      expect(
        find.textContaining('Im Foto wurde kein Strichcode erkannt'),
        findsOneWidget,
      );
      expect(find.textContaining('ImportException'), findsNothing);
      expect(env.productLookup.requested, isEmpty);
    });

    testWidgets(
      'Ziffern unter dem Strichcode genügen, wenn die Streifen unscharf sind',
      (tester) async {
        final env = await TestEnv.create();
        env.ocr.text = '4 006381 333931';
        env.files.images.add(_photo());
        env.productLookup.products[_code] = _maggi;
        final state = await pumpScreen(
          tester,
          env,
          const ImportProductScreen(),
          size: tallSize,
        );
        await state.settings.setProductLookupConsent(true);

        await _tap(tester, _barcodeCamera);
        await settle(tester);
        expect(env.productLookup.requested, <String>[_code]);
      },
    );

    testWidgets('keine Bilddatei oder keine Kamera: allgemeine Meldungen', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      env.files.images.add(
        PickedFile(
          name: 'kaputt.jpg',
          bytes: Uint8List.fromList(<int>[1, 2, 3]),
        ),
      );
      await _tap(tester, _barcodeCamera);
      await settle(tester);
      expect(
        find.text(
          'Das Bild konnte nicht verarbeitet werden. Bitte wähle ein anderes Bild.',
        ),
        findsOneWidget,
      );

      env.files.throwOnPick = StateError('Kamera kaputt');
      await _tap(tester, _barcodeCamera);
      await settle(tester);
      expect(find.textContaining('Kamera kaputt'), findsNothing);
      expect(
        find.text('Etwas ist schiefgelaufen. Bitte versuche es noch einmal.'),
        findsOneWidget,
      );
    });

    testWidgets('Nummer eintippen: ungültige Nummer wird erklärt', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      expect(
        tester.widget<FilledButton>(find.byKey(_lookup)).onPressed,
        isNull,
        reason: 'unter 8 Ziffern keine Suche',
      );
      await _enterNumber(tester, '4006381333932');
      await _tap(tester, _lookup);
      await settle(tester);

      expect(
        find.textContaining('Die Nummer ist nicht gültig'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(env.productLookup.requested, isEmpty);
      // Wer die Nummer ändert, bekommt eine frische Maske ohne alte Meldung.
      await _enterNumber(tester, _code);
      expect(find.textContaining('Die Nummer ist nicht gültig'), findsNothing);
    });

    testWidgets(
      'Buchstaben und Striche im Nummernfeld werden nicht angenommen',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(
          tester,
          env,
          const ImportProductScreen(),
          size: tallSize,
        );

        await _enterNumber(tester, '40a06-38');
        expect(
          tester.widget<TextField>(find.byKey(_number)).controller!.text,
          '400638',
        );
      },
    );

    testWidgets('unbekanntes Produkt: Hinweis, Name von Hand möglich', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.productLookup.products.clear();
      final state = await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );
      await state.settings.setProductLookupConsent(true);

      await _enterNumber(tester, _code);
      await _tap(tester, _lookup);
      await settle(tester);

      expect(find.byKey(_notFound), findsOneWidget);
      expect(find.textContaining('kein Produkt'), findsOneWidget);
      expect(find.byKey(_found), findsNothing);

      await tester.enterText(find.byKey(_name), 'Tomaten-Bolognese Fix');
      await tester.pump();
      await _tap(tester, _create);
      await settle(tester);
      final recipe = openedEditor(tester).recipe!;
      expect(recipe.name, 'Tomaten-Bolognese Fix');
      expect(recipe.ingredients.single.name, 'Tomaten-Bolognese Fix');
      expect(recipe.source, isNull);
    });

    testWidgets('Netzfehler: Meldung und "Erneut versuchen"', (tester) async {
      final env = await TestEnv.create();
      env.productLookup.products[_code] = _maggi;
      env.productLookup.error = const ProductLookupException(
        ProductLookupError.offline,
      );
      final state = await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );
      await state.settings.setProductLookupConsent(true);

      await _enterNumber(tester, _code);
      await _tap(tester, _lookup);
      await settle(tester);
      expect(
        find.textContaining('Keine Verbindung zu Open Food Facts'),
        findsOneWidget,
      );
      expect(find.byKey(_retry), findsOneWidget);

      env.productLookup.error = null;
      await _tap(tester, _retry);
      await settle(tester);
      expect(find.byKey(_found), findsOneWidget);
      expect(find.textContaining('Keine Verbindung'), findsNothing);
    });

    for (final entry in <ProductLookupError, String>{
      ProductLookupError.timeout: 'nicht rechtzeitig geantwortet',
      ProductLookupError.secureConnectionFailed: 'sichere Verbindung',
      ProductLookupError.rateLimited: 'gerade überlastet',
      ProductLookupError.serverError: 'meldet einen Fehler',
      ProductLookupError.unexpectedResponse: 'unerwartet geantwortet',
    }.entries) {
      testWidgets('Fehler ${entry.key.name} hat einen eigenen Text', (
        tester,
      ) async {
        final env = await TestEnv.create();
        env.productLookup.error = ProductLookupException(entry.key);
        final state = await pumpScreen(
          tester,
          env,
          const ImportProductScreen(),
          size: tallSize,
        );
        await state.settings.setProductLookupConsent(true);
        await _enterNumber(tester, _code);
        await _tap(tester, _lookup);
        await settle(tester);
        expect(find.textContaining(entry.value), findsOneWidget);
      });
    }

    testWidgets(
      'Fortschritt lässt sich abbrechen, das Ergebnis wird verworfen',
      (tester) async {
        final env = await TestEnv.create();
        env.productLookup.products[_code] = _maggi;
        final gate = Completer<void>();
        env.productLookup.gate = gate;
        final state = await pumpScreen(
          tester,
          env,
          const ImportProductScreen(),
          size: tallSize,
        );
        await state.settings.setProductLookupConsent(true);

        await _enterNumber(tester, _code);
        await _tap(tester, _lookup);
        await tester.pump();
        expect(find.text('Produkt wird nachgeschlagen …'), findsOneWidget);
        // Währenddessen ist nichts doppelt auslösbar.
        expect(
          tester.widget<FilledButton>(find.byKey(_barcodeCamera)).onPressed,
          isNull,
        );

        await tester.tap(find.text('Abbrechen'));
        await tester.pump();
        expect(find.text('Produkt wird nachgeschlagen …'), findsNothing);
        gate.complete();
        await settle(tester);
        expect(find.byKey(_found), findsNothing);
      },
    );
  });

  group('Produkt-Import: Rezept', () {
    testWidgets('Produkt und Foto der Rückseite ergeben das Rezept', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.productLookup.products[_code] = _maggi;
      env.ocr.text = _maggiBack;
      env.files.images.add(_photo());
      final state = await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );
      await state.settings.setProductLookupConsent(true);

      await _enterNumber(tester, _code);
      await _tap(tester, _lookup);
      await settle(tester);
      await _tap(tester, _backCamera);
      await settle(tester);

      expect(find.textContaining('Text erkannt (9 Zeilen)'), findsOneWidget);
      expect(find.text('Zubereitung: 2 Schritte erkannt'), findsOneWidget);
      expect(
        find.text('Zutaten, die du dazu brauchst: 2 erkannt'),
        findsOneWidget,
      );

      await _tap(tester, _create);
      await settle(tester);

      expect(find.byType(RecipeEditorScreen), findsOneWidget);
      final editor = openedEditor(tester);
      final recipe = editor.recipe!;
      expect(recipe.name, 'Maggi Fix für Tomaten-Bolognese');
      expect(recipe.yieldQuantity.amount, 1);
      expect(recipe.yieldQuantity.unitId, UnitIds.pack);
      expect(recipe.ingredients.map((i) => i.name), <String>[
        'Maggi Fix für Tomaten-Bolognese',
        'Spaghetti',
        'Gemischtes Hackfleisch',
      ]);
      expect(recipe.ingredients[1].amount, 250);
      expect(recipe.ingredients[1].unitId, UnitIds.g);
      expect(recipe.ingredients[2].amount, 200);
      expect(recipe.steps, hasLength(2));
      expect(recipe.steps[0].timerSeconds, isNull);
      expect(recipe.steps[1].timerSeconds, 300);
      expect(recipe.source, 'Open Food Facts, Strichcode $_code');
      expect(recipe.notes, 'Zutaten des Produkts: Stärke, Salz, Zucker');
      expect(
        editor.importWarnings.map((w) => w.code),
        contains(ImportWarningCode.partialExtraction),
      );
      expectUnsaved(env, recipe);
    });

    testWidgets('Produkt ohne Foto: Hinweis, dass die Zubereitung fehlt', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.productLookup.products[_code] = _maggi;
      final state = await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );
      await state.settings.setProductLookupConsent(true);
      expect(
        find.byKey(const ValueKey<String>('importProductSteps')),
        findsNothing,
      );

      await _enterNumber(tester, _code);
      await _tap(tester, _lookup);
      await settle(tester);

      expect(find.textContaining('Keine Zubereitung erkannt'), findsOneWidget);
      // Zutaten kann man erst aus einem Foto der Rückseite lesen.
      expect(
        find.byKey(const ValueKey<String>('importProductNeeds')),
        findsNothing,
      );
    });

    testWidgets('nur Produkt, keine Zubereitung: Platzhalter-Schritt', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.productLookup.products[_code] = _maggi;
      final state = await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );
      await state.settings.setProductLookupConsent(true);

      await _enterNumber(tester, _code);
      await _tap(tester, _lookup);
      await settle(tester);
      await _tap(tester, _create);
      await settle(tester);

      final editor = openedEditor(tester);
      final recipe = editor.recipe!;
      expect(recipe.ingredients, hasLength(1));
      expect(
        recipe.steps.single.text,
        'Zubereitung laut Packung. Schritte hier ergänzen.',
      );
      expect(
        editor.importWarnings.map((w) => w.code),
        contains(ImportWarningCode.noStepsFound),
      );
      expectUnsaved(env, recipe);
    });

    testWidgets('nur Fotos: Name aus der Vorderseite, Zubereitung von hinten', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      env.ocr.text = _maggiFront;
      env.files.images.add(_photo('vorn.png'));
      await _tap(tester, _frontGallery);
      await settle(tester);
      expect(
        tester.widget<TextField>(find.byKey(_name)).controller!.text,
        'MAGGI fix für Tomaten-Bolognese',
      );

      env.ocr.text = _maggiBack;
      env.files.images.add(_photo('hinten.png'));
      await _tap(tester, _backGallery);
      await settle(tester);

      await _tap(tester, _create);
      await settle(tester);
      final recipe = openedEditor(tester).recipe!;
      expect(recipe.name, 'MAGGI fix für Tomaten-Bolognese');
      expect(recipe.ingredients, hasLength(3));
      expect(recipe.steps, hasLength(2));
      expect(recipe.source, 'Produktverpackung (Fotos)');
      expect(
        env.productLookup.requested,
        isEmpty,
        reason: 'Fotos allein gehen nie ins Netz',
      );
    });

    testWidgets('eigener Name wird von Vorschlägen nicht überschrieben', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await tester.enterText(find.byKey(_name), 'Meine Bolognese');
      await tester.pump();
      env.ocr.text = _maggiFront;
      env.files.images.add(_photo());
      await _tap(tester, _frontCamera);
      await settle(tester);

      expect(
        tester.widget<TextField>(find.byKey(_name)).controller!.text,
        'Meine Bolognese',
      );
    });

    testWidgets('Foto entfernen nimmt den erkannten Text zurück', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.text = _maggiBack;
      env.files.images.add(_photo());
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _tap(tester, _backCamera);
      await settle(tester);
      expect(find.text('Zubereitung: 2 Schritte erkannt'), findsOneWidget);

      env.ocr.text = _maggiFront;
      env.files.images.add(_photo());
      await _tap(tester, _frontCamera);
      await settle(tester);
      expect(find.byKey(_frontRemove), findsOneWidget);
      await _tap(tester, _frontRemove);
      await settle(tester);
      expect(find.byKey(_frontRemove), findsNothing);
      expect(find.textContaining('Noch kein Foto'), findsOneWidget);
    });

    testWidgets(
      'Strichcode im Foto: Nummer wird übernommen, gesendet wird nichts',
      (tester) async {
        final env = await TestEnv.create();
        env.productLookup.products[_code] = _maggi;
        env.ocr.text = 'Hergestellt von Nestlé\nEAN 4 006381 333931\n';
        env.files.images.add(_photo());
        await pumpScreen(
          tester,
          env,
          const ImportProductScreen(),
          size: tallSize,
        );

        await _tap(tester, _backCamera);
        await settle(tester);

        expect(find.text('Strichcode im Foto erkannt: $_code'), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byKey(_number)).controller!.text,
          _code,
        );
        expect(env.productLookup.requested, isEmpty);
        expect(find.byType(AlertDialog), findsNothing);
      },
    );

    testWidgets(
      'Strichcode im Foto und dauerhafte Zustimmung: gleich nachschlagen',
      (tester) async {
        final env = await TestEnv.create();
        env.productLookup.products[_code] = _maggi;
        env.ocr.text = 'EAN 4 006381 333931\n';
        env.files.images.add(_photo());
        final state = await pumpScreen(
          tester,
          env,
          const ImportProductScreen(),
          size: tallSize,
        );
        await state.settings.setProductLookupConsent(true);

        await _tap(tester, _backCamera);
        await settle(tester);

        expect(env.productLookup.requested, <String>[_code]);
        expect(find.byKey(_found), findsOneWidget);
      },
    );

    testWidgets('eine schon eingegebene Nummer wird vom Foto nicht ersetzt', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.text = 'EAN 4 006381 333931\n';
      env.files.images.add(_photo());
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _enterNumber(tester, '96385074');
      await _tap(tester, _backCamera);
      await settle(tester);
      expect(
        tester.widget<TextField>(find.byKey(_number)).controller!.text,
        '96385074',
      );
    });

    testWidgets('Foto ohne Text und ohne Strichcode: verständliche Meldung', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.text = '';
      env.files.images.add(_photo());
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _tap(tester, _backCamera);
      await settle(tester);

      expect(find.text('Im Foto wurde kein Text erkannt.'), findsOneWidget);
      expect(find.textContaining('ImportException'), findsNothing);
      expect(
        find.text('Noch kein Foto · für Zubereitung und Zutaten'),
        findsOneWidget,
      );
    });

    testWidgets('ohne Texterkennung: Meldung statt Absturz', (tester) async {
      final env = await TestEnv.create();
      env.ocr.available = false;
      env.files.images.add(_photo());
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _tap(tester, _backCamera);
      await settle(tester);
      expect(
        find.text('Die Texterkennung ist auf diesem Gerät nicht verfügbar.'),
        findsOneWidget,
      );
    });

    testWidgets('Foto-Auswahl abgebrochen oder fehlgeschlagen', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _tap(tester, _backCamera);
      await settle(tester);
      expect(env.ocr.calls, 0);
      expect(
        find.text('Noch kein Foto · für Zubereitung und Zutaten'),
        findsOneWidget,
      );

      env.files.throwOnPick = StateError('Kamera kaputt');
      await _tap(tester, _backCamera);
      await settle(tester);
      expect(find.textContaining('Kamera kaputt'), findsNothing);
      expect(
        find.text('Etwas ist schiefgelaufen. Bitte versuche es noch einmal.'),
        findsOneWidget,
      );
    });

    testWidgets('OCR-Fehler beim Lesen des Fotos', (tester) async {
      final env = await TestEnv.create();
      env.ocr.error = const OcrException(OcrErrorCode.failed);
      env.files.images.add(_photo());
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      await _tap(tester, _backCamera);
      await settle(tester);
      expect(find.textContaining('OcrException'), findsNothing);
      expect(
        find.text(
          'Die Texterkennung ist fehlgeschlagen. Bitte versuche es mit einem schärferen Foto.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('ohne alles ist "Rezept anlegen" nicht möglich', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );

      expect(
        tester.widget<FilledButton>(find.byKey(_create)).onPressed,
        isNull,
      );
      expect(
        tester.widget<OutlinedButton>(find.byKey(_pantry)).onPressed,
        isNull,
      );
      expect(find.textContaining('Scanne einen Strichcode'), findsWidgets);

      await tester.enterText(find.byKey(_name), 'Terrine');
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byKey(_create)).onPressed,
        isNotNull,
      );
    });
  });

  group('Produkt-Import: Vorrat', () {
    testWidgets(
      'legt eine Packung in den Vorrat und zählt bei Wiederholung hoch',
      (tester) async {
        final env = await TestEnv.create();
        env.productLookup.products[_code] = _maggi;
        final state = await pumpScreen(
          tester,
          env,
          const ImportProductScreen(),
          size: tallSize,
        );
        await state.settings.setProductLookupConsent(true);
        await _enterNumber(tester, _code);
        await _tap(tester, _lookup);
        await settle(tester);

        await _tap(tester, _pantry);
        await settle(tester);
        expect(
          find.text('Maggi Fix für Tomaten-Bolognese liegt jetzt im Vorrat.'),
          findsOneWidget,
        );
        var items = state.shopping.pantry;
        expect(items, hasLength(1));
        expect(items.single.name, 'Maggi Fix für Tomaten-Bolognese');
        expect(items.single.quantity.amount, 1);
        expect(items.single.quantity.unitId, UnitIds.pack);
        expect(items.single.isPurchase, isFalse);

        // Die Meldung liegt über dem unteren Rand: erst warten, bis sie weg ist.
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 500));
        await _tap(tester, _pantry);
        await settle(tester);
        items = state.shopping.pantry;
        expect(items, hasLength(1));
        expect(items.single.quantity.amount, 2);
      },
    );

    testWidgets('ohne Datenbankeintrag gilt der eingegebene Name', (
      tester,
    ) async {
      final env = await TestEnv.create();
      final state = await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );
      await tester.enterText(find.byKey(_name), 'Terrine Nudeln');
      await tester.pump();
      await _tap(tester, _pantry);
      await settle(tester);
      expect(state.shopping.pantry.single.name, 'Terrine Nudeln');
    });
  });

  group('Produkt-Import: Hub und Layout', () {
    testWidgets('der Hub zeigt den Weg "Produkt" und öffnet ihn', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportHubScreen(), size: tallSize);
      await tester.pump();

      final card = find.byKey(const ValueKey<String>('importCardProduct'));
      expect(card, findsOneWidget);
      expect(find.text('Produkt'), findsOneWidget);
      await tester.tap(card);
      await settle(tester);
      expect(find.byType(ImportProductScreen), findsOneWidget);
      expect(find.text('Produkt importieren'), findsOneWidget);
    });

    for (final locale in const <Locale>[Locale('de'), Locale('en')]) {
      testWidgets(
        'hat bei 360x640 und Textskalierung 1,3 keine Überläufe (${locale.languageCode})',
        (tester) async {
          useTextScale(tester, 1.3);
          final env = await TestEnv.create();
          env.productLookup.products[_code] = _maggi;
          env.ocr.text = _maggiBack;
          env.files.images.add(_photo());
          final state = await pumpScreen(
            tester,
            env,
            const ImportProductScreen(),
            size: phoneSize,
            locale: locale,
          );
          await state.settings.setProductLookupConsent(true);
          expect(tester.takeException(), isNull);

          await _enterNumber(tester, _code);
          await _tap(tester, _lookup);
          await settle(tester);
          await _tap(tester, _backCamera);
          await settle(tester);
          expect(tester.takeException(), isNull);
          // Alles durchblättern: auch die untersten Karten sind überlauffrei.
          await tester.drag(find.byType(ListView), const Offset(0, -2000));
          await tester.pump();
          expect(tester.takeException(), isNull);

          // Fehlerzustand: lange Meldung mit "Erneut versuchen".
          env.productLookup.error = const ProductLookupException(
            ProductLookupError.secureConnectionFailed,
          );
          await tester.drag(find.byType(ListView), const Offset(0, 2000));
          await tester.pump();
          await _tap(tester, _lookup);
          await settle(tester);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('Knöpfe haben Beschriftung und 48-dp-Touch-Ziele', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.text = _maggiBack;
      env.files.images.add(_photo());
      await pumpScreen(
        tester,
        env,
        const ImportProductScreen(),
        size: tallSize,
      );
      final handle = tester.ensureSemantics();

      for (final tooltip in <String>[
        'Vorderseite fotografieren',
        'Vorderseite aus der Galerie wählen',
        'Rückseite fotografieren',
        'Rückseite aus der Galerie wählen',
        'Foto des Strichcodes aus der Galerie wählen',
      ]) {
        expect(find.byTooltip(tooltip), findsOneWidget, reason: tooltip);
      }
      for (final key in <Key>[
        _frontCamera,
        _frontGallery,
        _backCamera,
        _backGallery,
        _barcodeCamera,
        _barcodeGallery,
        _lookup,
        _create,
        _pantry,
      ]) {
        final size = tester.getSize(find.byKey(key));
        expect(size.height, greaterThanOrEqualTo(48), reason: '$key');
        expect(size.width, greaterThanOrEqualTo(48), reason: '$key');
      }
      handle.dispose();
    });
  });
}
