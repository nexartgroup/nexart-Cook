import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexart_cook/app/app_services.dart';
import 'package:nexart_cook/core/background.dart';
import 'package:nexart_cook/data/services/recipe_import_service.dart';
import 'package:nexart_cook/data/services/web_fetcher.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';

import '../../support/test_app.dart';

/// Kleines, gültiges PNG als "Foto".
Uint8List testPhotoBytes() {
  final image = img.Image(width: 24, height: 24);
  return Uint8List.fromList(img.encodePng(image));
}

const String carbonaraText =
    'Spaghetti Carbonara\n'
    'Portionen: 2\n'
    '\n'
    'Zutaten\n'
    '200 g Spaghetti\n'
    '100 g Speck\n'
    '2 Eier\n'
    '\n'
    'Zubereitung\n'
    '1. Spaghetti 10 Minuten kochen.\n'
    '2. Speck anbraten.\n'
    '3. Alles mit den Eiern vermengen.';

/// Rezeptseite mit schema.org-Daten (wie bei echten Rezeptseiten).
String recipePage(String name) =>
    '<!DOCTYPE html><html lang="de"><head><meta charset="utf-8">'
    '<title>$name</title>'
    '<script type="application/ld+json">'
    '{"@context":"https://schema.org","@type":"Recipe","name":"$name",'
    '"recipeYield":"4 Portionen",'
    '"recipeIngredient":["200 g Linsen","1 Zwiebel","1 l Gemüsebrühe"],'
    '"recipeInstructions":[{"@type":"HowToStep","text":"Zwiebel würfeln und anbraten."},'
    '{"@type":"HowToStep","text":"Linsen mit der Brühe 20 Minuten kochen."}]}'
    '</script></head><body><p>Inhalt</p></body></html>';

/// Ein kleines gültiges PDF ohne jeden Text (wie ein Scan ohne Textebene).
Uint8List pdfWithoutText() => Uint8List.fromList(
  ('%PDF-1.4\n'
          '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
          '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n'
          '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 200] >>\nendobj\n'
          'trailer\n<< /Root 1 0 R /Size 4 >>\n%%EOF\n')
      .codeUnits,
);

/// Der Editor, zu dem navigiert wurde. Funktioniert mit dem Platzhalter wie
/// mit dem echten Editor, solange er `recipe` und `importWarnings` übernimmt.
RecipeEditorScreen openedEditor(WidgetTester tester) =>
    tester.widget<RecipeEditorScreen>(find.byType(RecipeEditorScreen));

/// Schließt den geöffneten Editor wie nach "Speichern" und liefert [result].
void popEditor(WidgetTester tester, Object? result) {
  Navigator.of(tester.element(find.byType(RecipeEditorScreen))).pop(result);
}

/// Lässt Navigation und Übergänge ablaufen, ohne auf Endlosanimationen zu warten.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pumpAndSettle(const Duration(milliseconds: 100));
}

/// Zwischenablage der Testumgebung.
void mockClipboard(WidgetTester tester, String? text) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.getData') {
        return text == null ? null : <String, dynamic>{'text': text};
      }
      return null;
    },
  );
  addTearDown(() {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });
}

void useTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

const Size phoneSize = Size(360, 640);

/// Hohes Fenster, damit auch lange Seiten ohne Scrollen vollständig gebaut sind.
const Size tallSize = Size(480, 1600);

/// Webabruf, der erst auf Anforderung antwortet (für Fortschritt/Abbrechen).
class GatedWebFetcher implements WebFetcher {
  final Completer<String> completer = Completer<String>();
  final List<String> requested = <String>[];

  @override
  Future<String> fetchHtml(String url) {
    requested.add(url);
    return completer.future;
  }
}

/// Dienste wie in [env], aber mit einem Import, der auf [web] wartet. Wird mit
/// einem `Provider<AppServices>` um den Bildschirm gelegt.
AppServices servicesWithWeb(TestEnv env, WebFetcher web) =>
    env.services.copyWith(
      web: web,
      importer: RecipeImportService(
        web: web,
        ocr: env.ocr,
        runner: inlineRunner,
      ),
    );

/// Das Rezept, das der Editor erhalten hat, ist neu und noch nicht gespeichert.
void expectUnsaved(TestEnv env, Recipe recipe) {
  expect(
    env.state!.recipes.byId(recipe.id),
    isNull,
    reason: 'Import speichert nie automatisch',
  );
  expect(env.state!.recipes.recipes, isEmpty);
}
