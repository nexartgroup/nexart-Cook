import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/importing/recipe_draft.dart';
import 'package:nexart_cook/features/import/import_text_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';

import '../../support/test_app.dart';
import 'import_test_support.dart';

const Key _field = ValueKey<String>('importTextField');
const Key _analyze = ValueKey<String>('importAnalyze');

void main() {
  group('Import: Text', () {
    testWidgets(
      'Rezepttext eingeben öffnet den Editor mit dem erkannten Rezept',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const ImportTextScreen(), size: tallSize);

        await tester.enterText(find.byKey(_field), carbonaraText);
        await tester.pump();
        await tester.tap(find.byKey(_analyze));
        await settle(tester);

        expect(find.byType(RecipeEditorScreen), findsOneWidget);
        final editor = openedEditor(tester);
        final recipe = editor.recipe!;
        expect(recipe.name, 'Spaghetti Carbonara');
        expect(recipe.ingredients.map((i) => i.name), <String>[
          'Spaghetti',
          'Speck',
          'Eier',
        ]);
        expect(recipe.ingredients.first.amount, 200);
        expect(recipe.ingredients.first.unitId, 'g');
        expect(recipe.steps, hasLength(3));
        expect(
          recipe.steps.first.text,
          contains('Spaghetti 10 Minuten kochen'),
        );
        expect(recipe.yieldQuantity.amount, 2);
        // Zeitstempel kommen aus der Uhr der App, das Rezept ist neu und nicht gespeichert.
        expect(recipe.createdAt, env.clock.now());
        expectUnsaved(env, recipe);
      },
    );

    testWidgets('Hinweise des Imports gehen an den Editor', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportTextScreen(), size: tallSize);

      // Zutat ohne Menge und kein Zubereitungsabschnitt.
      await tester.enterText(
        find.byKey(_field),
        'Tomatensuppe\nZutaten\nSalz\n2 Tomaten',
      );
      await tester.pump();
      await tester.tap(find.byKey(_analyze));
      await settle(tester);

      final editor = openedEditor(tester);
      expect(editor.recipe!.name, 'Tomatensuppe');
      expect(editor.importWarnings, isNotEmpty);
      expect(
        editor.importWarnings.map((w) => w.code),
        contains(ImportWarningCode.noStepsFound),
      );
    });

    testWidgets('erkennt kopierten HTML-Text automatisch', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportTextScreen(), size: tallSize);

      await tester.enterText(find.byKey(_field), recipePage('Linsensuppe'));
      await tester.pump();
      await tester.tap(find.byKey(_analyze));
      await settle(tester);

      final recipe = openedEditor(tester).recipe!;
      expect(recipe.name, 'Linsensuppe');
      expect(recipe.ingredients, hasLength(3));
      expect(recipe.steps, hasLength(2));
    });

    testWidgets(
      'Erkennen ist bei leerem oder nur aus Leerzeichen bestehendem Text gesperrt',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const ImportTextScreen(), size: tallSize);

        expect(
          tester.widget<FilledButton>(find.byKey(_analyze)).onPressed,
          isNull,
        );
        await tester.enterText(find.byKey(_field), '   \n  ');
        await tester.pump();
        expect(
          tester.widget<FilledButton>(find.byKey(_analyze)).onPressed,
          isNull,
        );
        await tester.enterText(find.byKey(_field), 'Brot');
        await tester.pump();
        expect(
          tester.widget<FilledButton>(find.byKey(_analyze)).onPressed,
          isNotNull,
        );
      },
    );

    testWidgets('fügt Text aus der Zwischenablage ein', (tester) async {
      final env = await TestEnv.create();
      mockClipboard(tester, carbonaraText);
      await pumpScreen(tester, env, const ImportTextScreen(), size: tallSize);

      await tester.tap(find.byKey(const ValueKey<String>('importPaste')));
      await tester.pump();
      await tester.pump();

      final field = tester.widget<TextField>(find.byKey(_field));
      expect(field.controller!.text, carbonaraText);
      expect(
        tester.widget<FilledButton>(find.byKey(_analyze)).onPressed,
        isNotNull,
      );
    });

    testWidgets('leere Zwischenablage ergibt einen verständlichen Hinweis', (
      tester,
    ) async {
      final env = await TestEnv.create();
      mockClipboard(tester, null);
      await pumpScreen(tester, env, const ImportTextScreen(), size: tallSize);

      await tester.tap(find.byKey(const ValueKey<String>('importPaste')));
      await tester.pump();
      await tester.pump();

      expect(
        find.text('Die Zwischenablage enthält keinen Text.'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(find.byKey(_field));
      expect(field.controller!.text, isEmpty);
    });

    testWidgets(
      'zeigt Formathinweis mit Beispiel, das auf Wunsch eingesetzt wird',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const ImportTextScreen(), size: tallSize);

        expect(find.text('So erkennt die App dein Rezept'), findsOneWidget);
        expect(find.textContaining('Zutaten\n200 g Spaghetti'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('importUseExample')),
        );
        await tester.pump();
        final field = tester.widget<TextField>(find.byKey(_field));
        expect(field.controller!.text, startsWith('Spaghetti Carbonara'));

        // Das Beispiel ist ein vollständig erkennbares Rezept.
        await tester.tap(find.byKey(_analyze));
        await settle(tester);
        final recipe = openedEditor(tester).recipe!;
        expect(recipe.name, 'Spaghetti Carbonara');
        expect(recipe.ingredients, hasLength(3));
        expect(recipe.steps, hasLength(3));
      },
    );

    testWidgets('übernimmt eine mitgegebene Quelle ins Rezept', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportTextScreen(source: 'https://www.beispiel.de/rezept'),
        size: tallSize,
      );

      expect(
        find.text('Quelle: https://www.beispiel.de/rezept'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(_field), carbonaraText);
      await tester.pump();
      await tester.tap(find.byKey(_analyze));
      await settle(tester);

      expect(
        openedEditor(tester).recipe!.source,
        'https://www.beispiel.de/rezept',
      );
    });

    testWidgets(
      'Text ohne Rezept: es wird nichts erfunden, manuelle Erfassung wird angeboten',
      (tester) async {
        final env = await TestEnv.create();
        // Eine Seite ohne jeden Rezeptinhalt (nur Skript/Menü) ergibt einen leeren Entwurf.
        await pumpScreen(tester, env, const ImportTextScreen(), size: tallSize);
        await tester.enterText(
          find.byKey(_field),
          '<html><head><title></title></head><body><script>var a = 1;</script></body></html>',
        );
        await tester.pump();
        await tester.tap(find.byKey(_analyze));
        await settle(tester);

        expect(find.byType(RecipeEditorScreen), findsNothing);
        expect(
          find.text(
            'Es wurde kein Rezept erkannt. Prüfe die Quelle oder erfasse das Rezept manuell.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Rezept manuell erfassen'));
        await settle(tester);
        expect(openedEditor(tester).recipe, isNull);
      },
    );

    for (final locale in const <Locale>[Locale('de'), Locale('en')]) {
      testWidgets(
        'hat bei 360x640 und Textskalierung 1,3 keine Überläufe (${locale.languageCode})',
        (tester) async {
          useTextScale(tester, 1.3);
          final env = await TestEnv.create();
          await pumpScreen(
            tester,
            env,
            const ImportTextScreen(
              source: 'https://www.beispiel.de/ein/sehr/langer/pfad/zum/rezept',
            ),
            size: phoneSize,
            locale: locale,
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -900));
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
