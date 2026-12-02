import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/features/import/import_hub_screen.dart';
import 'package:nexart_cook/features/import/import_pdf_screen.dart';
import 'package:nexart_cook/features/import/import_photo_screen.dart';
import 'package:nexart_cook/features/import/import_text_screen.dart';
import 'package:nexart_cook/features/import/import_url_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';

import '../../support/test_app.dart';
import 'import_test_support.dart';

/// Öffnet den Hub wie die übrigen Bereiche (per Navigator) und merkt sich das
/// zurückgelieferte Rezept.
class _Host extends StatefulWidget {
  const _Host({this.untyped = false});

  /// Öffnet den Hub wie manche Aufrufer mit `MaterialPageRoute<void>`.
  final bool untyped;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool returned = false;
  Recipe? result;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: <Widget>[
        TextButton(
          key: const ValueKey<String>('open'),
          onPressed: () async {
            final Recipe? r;
            if (widget.untyped) {
              await Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const ImportHubScreen(),
                ),
              );
              r = null;
            } else {
              r = await Navigator.of(context).push<Recipe>(
                MaterialPageRoute<Recipe>(
                  builder: (_) => const ImportHubScreen(),
                ),
              );
            }
            setState(() {
              returned = true;
              result = r;
            });
          },
          child: const Text('Rezept importieren'),
        ),
        Text(returned ? 'zurück: ${result?.name}' : 'offen'),
      ],
    ),
  );
}

void main() {
  group('Importhub', () {
    testWidgets(
      'zeigt alle Importwege und den Hinweis zur manuellen Erfassung',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const ImportHubScreen(), size: tallSize);
        await tester.pump();

        expect(find.text('Rezept hinzufügen'), findsOneWidget);
        expect(find.text('Text einfügen'), findsOneWidget);
        expect(find.text('PDF-Datei'), findsOneWidget);
        expect(find.text('Weblink'), findsOneWidget);
        expect(find.text('Foto'), findsOneWidget);
        expect(find.text('Produkt'), findsOneWidget);
        expect(
          find.text('Du kannst jedes Rezept auch manuell erfassen.'),
          findsOneWidget,
        );
        expect(find.text('Rezept manuell erfassen'), findsOneWidget);
        // Der Weblink-Weg sagt ehrlich, dass er Internet braucht.
        expect(
          find.textContaining('Dieser Weg braucht eine Verbindung'),
          findsOneWidget,
        );
      },
    );

    testWidgets('ist auch auf Englisch vollständig übersetzt', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(
        tester,
        env,
        const ImportHubScreen(),
        locale: const Locale('en'),
        size: tallSize,
      );
      await tester.pump();

      expect(find.text('Add recipe'), findsOneWidget);
      expect(find.text('Paste text'), findsOneWidget);
      expect(find.text('PDF file'), findsOneWidget);
      expect(find.text('Web link'), findsOneWidget);
      expect(find.text('Photo'), findsOneWidget);
      expect(
        find.text('You can also enter any recipe manually.'),
        findsOneWidget,
      );
    });

    testWidgets('jede Karte öffnet ihren Weg', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportHubScreen(), size: tallSize);
      await tester.pump();

      final cards = <String, Type>{
        'importCardText': ImportTextScreen,
        'importCardPdf': ImportPdfScreen,
        'importCardWeb': ImportUrlScreen,
        'importCardPhoto': ImportPhotoScreen,
      };
      for (final entry in cards.entries) {
        await tester.tap(find.byKey(ValueKey<String>(entry.key)));
        await settle(tester);
        expect(find.byType(entry.value), findsOneWidget, reason: entry.key);
        await tester.tap(find.byType(BackButton));
        await settle(tester);
        expect(find.byType(ImportHubScreen), findsOneWidget);
      }
    });

    testWidgets('manuelle Erfassung öffnet den leeren Editor', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportHubScreen(), size: tallSize);
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('importManual')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('importManual')));
      await settle(tester);

      expect(find.byType(RecipeEditorScreen), findsOneWidget);
      expect(openedEditor(tester).recipe, isNull);
    });

    testWidgets(
      'Foto-Karte ist ohne Texterkennung deaktiviert, erklärt aber warum',
      (tester) async {
        final env = await TestEnv.create();
        env.ocr.available = false;
        await pumpScreen(tester, env, const ImportHubScreen(), size: tallSize);
        await tester.pump();
        await tester.pump();

        // Die Karte bleibt sichtbar und nennt den Grund (Text und Symbol, nicht nur Farbe).
        expect(find.text('Foto'), findsOneWidget);
        expect(find.textContaining('keine Texterkennung'), findsOneWidget);
        expect(find.byIcon(Icons.block), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('importCardPhoto')));
        await settle(tester);
        expect(find.byType(ImportPhotoScreen), findsNothing);

        final handle = tester.ensureSemantics();
        final node = tester.getSemantics(
          find.byKey(const ValueKey<String>('importCardPhoto')),
        );
        final data = node.getSemanticsData();
        expect(data.flagsCollection.isEnabled, ui.Tristate.isFalse);
        expect(data.label, contains('Foto'));
        expect(data.label, contains('keine Texterkennung'));
        handle.dispose();
      },
    );

    testWidgets('Foto-Karte ist mit Texterkennung aktiv', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportHubScreen(), size: tallSize);
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('abfotografieren'), findsOneWidget);
      expect(find.byIcon(Icons.block), findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('importCardPhoto')));
      await settle(tester);
      expect(find.byType(ImportPhotoScreen), findsOneWidget);
    });

    testWidgets('Karten haben Semantik-Labels und große Touch-Ziele', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportHubScreen(), size: tallSize);
      await tester.pump();
      final handle = tester.ensureSemantics();

      expect(find.bySemanticsLabel(RegExp(r'^Weblink\. ')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^PDF-Datei\. ')), findsOneWidget);
      for (final key in <String>[
        'importCardText',
        'importCardPdf',
        'importCardWeb',
        'importCardPhoto',
      ]) {
        expect(
          tester.getSize(find.byKey(ValueKey<String>(key))).height,
          greaterThanOrEqualTo(48),
        );
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    for (final locale in const <Locale>[Locale('de'), Locale('en')]) {
      for (final ocr in <bool>[true, false]) {
        testWidgets(
          'hat bei 360x640 und Textskalierung 1,3 keine Überläufe (${locale.languageCode}, Texterkennung $ocr)',
          (tester) async {
            useTextScale(tester, 1.3);
            final env = await TestEnv.create();
            env.ocr.available = ocr;
            await pumpScreen(
              tester,
              env,
              const ImportHubScreen(),
              size: phoneSize,
              locale: locale,
            );
            await tester.pump();
            await tester.pump();
            expect(tester.takeException(), isNull);
            await tester.drag(find.byType(ListView), const Offset(0, -600));
            await tester.pump();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'liefert ein im Editor gespeichertes Rezept an den Aufrufer zurück',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const _Host(), size: tallSize);

        await tester.tap(find.byKey(const ValueKey<String>('open')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey<String>('importCardText')));
        await settle(tester);
        await tester.enterText(
          find.byKey(const ValueKey<String>('importTextField')),
          carbonaraText,
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey<String>('importAnalyze')));
        await settle(tester);

        expect(find.byType(RecipeEditorScreen), findsOneWidget);
        final recipe = openedEditor(tester).recipe!;

        // Der Editor meldet "gespeichert" über Navigator.pop(recipe).
        popEditor(tester, recipe);
        await settle(tester);

        expect(find.byType(RecipeEditorScreen), findsNothing);
        expect(find.byType(ImportTextScreen), findsNothing);
        expect(find.byType(ImportHubScreen), findsNothing);
        expect(find.text('zurück: Spaghetti Carbonara'), findsOneWidget);
      },
    );

    testWidgets(
      'schließt sich auch bei einem als MaterialPageRoute<void> geöffneten Hub sauber',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(
          tester,
          env,
          const _Host(untyped: true),
          size: tallSize,
        );

        await tester.tap(find.byKey(const ValueKey<String>('open')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey<String>('importCardText')));
        await settle(tester);
        await tester.enterText(
          find.byKey(const ValueKey<String>('importTextField')),
          carbonaraText,
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey<String>('importAnalyze')));
        await settle(tester);
        popEditor(tester, openedEditor(tester).recipe);
        await settle(tester);

        expect(tester.takeException(), isNull);
        expect(find.byType(ImportHubScreen), findsNothing);
        expect(find.text('zurück: null'), findsOneWidget);
      },
    );

    testWidgets(
      'bleibt auf dem Weg, wenn der Editor ohne Speichern verlassen wird',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const _Host(), size: tallSize);

        await tester.tap(find.byKey(const ValueKey<String>('open')));
        await settle(tester);
        await tester.tap(find.byKey(const ValueKey<String>('importCardText')));
        await settle(tester);
        await tester.enterText(
          find.byKey(const ValueKey<String>('importTextField')),
          carbonaraText,
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey<String>('importAnalyze')));
        await settle(tester);

        popEditor(tester, null);
        await settle(tester);

        // Die Eingabe bleibt erhalten, damit der Text angepasst werden kann.
        expect(find.byType(ImportTextScreen), findsOneWidget);
        expect(find.text('zurück: Spaghetti Carbonara'), findsNothing);
        final field = tester.widget<TextField>(
          find.byKey(const ValueKey<String>('importTextField')),
        );
        expect(field.controller!.text, carbonaraText);
      },
    );
  });
}
