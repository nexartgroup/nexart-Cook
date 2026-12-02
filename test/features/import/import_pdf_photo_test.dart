import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/ocr_engine.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/features/import/import_pdf_screen.dart';
import 'package:nexart_cook/features/import/import_photo_screen.dart';
import 'package:nexart_cook/features/import/import_text_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';

import '../../support/test_app.dart';
import 'import_test_support.dart';

const Key _pickPdf = ValueKey<String>('importPickPdf');
const Key _camera = ValueKey<String>('importPhotoCamera');
const Key _gallery = ValueKey<String>('importPhotoGallery');

Uint8List _fixture(String name) =>
    File('test/fixtures/pdf/$name').readAsBytesSync();

void main() {
  group('Import: PDF', () {
    testWidgets('liest ein PDF mit Text und öffnet den Editor mit dem Rezept', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.files.files.add(
        PickedFile(
          name: 'rezept_de_einspaltig.pdf',
          bytes: _fixture('rezept_de_einspaltig.pdf'),
        ),
      );
      await pumpScreen(tester, env, const ImportPdfScreen(), size: tallSize);

      await tester.tap(find.byKey(_pickPdf));
      await settle(tester);

      expect(find.byType(RecipeEditorScreen), findsOneWidget);
      final editor = openedEditor(tester);
      final recipe = editor.recipe!;
      expect(recipe.name, isNotEmpty);
      expect(recipe.ingredients, isNotEmpty);
      expect(recipe.steps, isNotEmpty);
      expect(recipe.source, 'rezept_de_einspaltig.pdf');
      // Aus PDFs entstehen immer Hinweise zur unsicheren Erkennung.
      expect(editor.importWarnings, isNotEmpty);
      expectUnsaved(env, recipe);
    });

    testWidgets(
      'PDF ohne Text: verständliche Meldung und Weg zum Foto-Import',
      (tester) async {
        final env = await TestEnv.create();
        env.files.files.add(
          PickedFile(name: 'scan.pdf', bytes: pdfWithoutText()),
        );
        await pumpScreen(tester, env, const ImportPdfScreen(), size: tallSize);
        await tester.pump();

        await tester.tap(find.byKey(_pickPdf));
        await settle(tester);

        expect(find.byType(RecipeEditorScreen), findsNothing);
        expect(
          find.textContaining('In diesem PDF wurde kein Text gefunden'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Fotografiere das Rezept stattdessen ab'),
          findsOneWidget,
        );

        await tester.tap(find.text('Stattdessen Foto-Import'));
        await settle(tester);
        expect(find.byType(ImportPhotoScreen), findsOneWidget);
      },
    );

    testWidgets(
      'PDF ohne Text ohne Texterkennung: Text-Weg statt Foto-Import',
      (tester) async {
        final env = await TestEnv.create();
        env.ocr.available = false;
        env.files.files.add(
          PickedFile(name: 'scan.pdf', bytes: pdfWithoutText()),
        );
        await pumpScreen(tester, env, const ImportPdfScreen(), size: tallSize);
        await tester.pump();
        await tester.pump();

        await tester.tap(find.byKey(_pickPdf));
        await settle(tester);

        expect(find.text('Stattdessen Foto-Import'), findsNothing);
        await tester.tap(find.byKey(const ValueKey<String>('importPdfAsText')));
        await settle(tester);
        expect(find.byType(ImportTextScreen), findsOneWidget);
      },
    );

    testWidgets('kein PDF (Datenmüll) ergibt eine verständliche Meldung', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.files.files.add(
        PickedFile(
          name: 'kaputt.pdf',
          bytes: Uint8List.fromList(List<int>.generate(300, (i) => i % 251)),
        ),
      );
      await pumpScreen(tester, env, const ImportPdfScreen(), size: tallSize);

      await tester.tap(find.byKey(_pickPdf));
      await settle(tester);

      expect(find.text('Diese Datei ist kein lesbares PDF.'), findsOneWidget);
      expect(find.byType(RecipeEditorScreen), findsNothing);
      // Kein Foto-Import-Angebot, das hier nichts nützt.
      expect(find.text('Stattdessen Foto-Import'), findsNothing);
    });

    testWidgets('passwortgeschütztes PDF wird verständlich gemeldet', (
      tester,
    ) async {
      final env = await TestEnv.create();
      final encrypted = Uint8List.fromList(
        ('%PDF-1.4\n1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
                '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n'
                '3 0 obj\n<< /Type /Page /Parent 2 0 R >>\nendobj\n'
                '4 0 obj\n<< /Filter /Standard /V 4 /R 4 /O (x) /U (y) /P -4 >>\nendobj\n'
                'trailer\n<< /Root 1 0 R /Size 5 /Encrypt 4 0 R >>\n%%EOF\n')
            .codeUnits,
      );
      env.files.files.add(PickedFile(name: 'geschuetzt.pdf', bytes: encrypted));
      await pumpScreen(tester, env, const ImportPdfScreen(), size: tallSize);

      await tester.tap(find.byKey(_pickPdf));
      await settle(tester);

      expect(
        find.text(
          'Dieses PDF ist passwortgeschützt und kann nicht gelesen werden.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Abbruch der Dateiauswahl lässt alles unverändert', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportPdfScreen(), size: tallSize);

      await tester.tap(find.byKey(_pickPdf));
      await settle(tester);

      expect(find.byType(RecipeEditorScreen), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });

    testWidgets(
      'Fehler der Dateiauswahl werden ohne technische Details gezeigt',
      (tester) async {
        final env = await TestEnv.create();
        env.files.throwOnPick = const FileSystemException(
          'file too large',
          '/x/y.pdf',
        );
        await pumpScreen(tester, env, const ImportPdfScreen(), size: tallSize);

        await tester.tap(find.byKey(_pickPdf));
        await settle(tester);

        expect(find.text('Die Datei ist zu groß.'), findsOneWidget);
        expect(find.textContaining('FileSystemException'), findsNothing);
        expect(find.textContaining('/x/y.pdf'), findsNothing);
      },
    );

    testWidgets(
      'sonstige Dateifehler melden nur, dass die Datei nicht gelesen werden konnte',
      (tester) async {
        final env = await TestEnv.create();
        env.files.throwOnPick = const FileSystemException(
          'permission denied',
          '/x/y.pdf',
        );
        await pumpScreen(tester, env, const ImportPdfScreen(), size: tallSize);

        await tester.tap(find.byKey(_pickPdf));
        await settle(tester);

        expect(
          find.text('Die Datei konnte nicht gelesen werden.'),
          findsOneWidget,
        );
        expect(find.textContaining('/x/y.pdf'), findsNothing);
      },
    );

    for (final locale in const <Locale>[Locale('de'), Locale('en')]) {
      testWidgets(
        'hat bei 360x640 und Textskalierung 1,3 keine Überläufe, auch bei Fehler (${locale.languageCode})',
        (tester) async {
          useTextScale(tester, 1.3);
          final env = await TestEnv.create();
          env.files.files.add(
            PickedFile(name: 'scan.pdf', bytes: pdfWithoutText()),
          );
          await pumpScreen(
            tester,
            env,
            const ImportPdfScreen(),
            size: phoneSize,
            locale: locale,
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(_pickPdf));
          await settle(tester);
          expect(
            find.byKey(const ValueKey<String>('importPdfToPhoto')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(ListView), const Offset(0, -900));
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Import: Foto', () {
    testWidgets(
      'Texterkennung nicht verfügbar: Schaltflächen deaktiviert, Erklärung sichtbar',
      (tester) async {
        final env = await TestEnv.create();
        env.ocr.available = false;
        await pumpScreen(
          tester,
          env,
          const ImportPhotoScreen(),
          size: tallSize,
        );
        await tester.pump();
        await tester.pump();

        expect(find.textContaining('keine Texterkennung'), findsOneWidget);
        expect(find.byIcon(Icons.block), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byKey(_camera)).onPressed,
          isNull,
        );
        expect(
          tester.widget<OutlinedButton>(find.byKey(_gallery)).onPressed,
          isNull,
        );

        // Als Ausweg bleibt der Text-Weg.
        await tester.tap(
          find.byKey(const ValueKey<String>('importPhotoAsText')),
        );
        await settle(tester);
        expect(find.byType(ImportTextScreen), findsOneWidget);
      },
    );

    testWidgets(
      'erklärt, dass die Texterkennung auf dem Gerät läuft, und gibt Aufnahmetipps',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(
          tester,
          env,
          const ImportPhotoScreen(),
          size: tallSize,
        );
        await tester.pump();

        expect(
          find.textContaining('vollständig auf deinem Gerät'),
          findsOneWidget,
        );
        expect(
          find.textContaining('nicht als Rezeptbild gespeichert'),
          findsOneWidget,
        );
        expect(find.text('Tipps für ein gutes Ergebnis'), findsOneWidget);
        expect(find.textContaining('Gute Beleuchtung'), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byKey(_camera)).onPressed,
          isNotNull,
        );
      },
    );

    testWidgets('erkannter Text aus der Kamera wird zum Entwurf im Editor', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.text = carbonaraText;
      env.files.images.add(
        PickedFile(name: 'foto.png', bytes: testPhotoBytes()),
      );
      await pumpScreen(tester, env, const ImportPhotoScreen(), size: tallSize);
      await tester.pump();

      await tester.tap(find.byKey(_camera));
      await settle(tester);

      expect(env.ocr.calls, 1);
      expect(find.byType(RecipeEditorScreen), findsOneWidget);
      final editor = openedEditor(tester);
      final recipe = editor.recipe!;
      expect(recipe.name, 'Spaghetti Carbonara');
      expect(recipe.ingredients, hasLength(3));
      expect(recipe.steps, hasLength(3));
      // Das Foto wird nicht automatisch als Rezeptbild übernommen.
      expect(recipe.imageId, isNull);
      expect(editor.initialImage, isNull);
      expect(editor.importWarnings, isNotEmpty);
      expectUnsaved(env, recipe);
    });

    testWidgets('Galerie funktioniert genauso', (tester) async {
      final env = await TestEnv.create();
      env.ocr.text = carbonaraText;
      env.files.images.add(
        PickedFile(name: 'foto.png', bytes: testPhotoBytes()),
      );
      await pumpScreen(tester, env, const ImportPhotoScreen(), size: tallSize);
      await tester.pump();

      await tester.tap(find.byKey(_gallery));
      await settle(tester);

      expect(openedEditor(tester).recipe!.name, 'Spaghetti Carbonara');
    });

    testWidgets('kein Text im Foto: Meldung mit Tipp, kein erfundenes Rezept', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.text = '   ';
      env.files.images.add(
        PickedFile(name: 'foto.png', bytes: testPhotoBytes()),
      );
      await pumpScreen(tester, env, const ImportPhotoScreen(), size: tallSize);
      await tester.pump();

      await tester.tap(find.byKey(_camera));
      await settle(tester);

      expect(find.byType(RecipeEditorScreen), findsNothing);
      expect(find.text('Im Foto wurde kein Text erkannt.'), findsOneWidget);
      expect(
        find.textContaining('schärferes Foto bei guter Beleuchtung'),
        findsOneWidget,
      );
      // Nach einem Fehler kann man es sofort noch einmal versuchen.
      expect(
        tester.widget<FilledButton>(find.byKey(_camera)).onPressed,
        isNotNull,
      );
    });

    testWidgets('fehlgeschlagene Erkennung: verständliche Meldung mit Tipp', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.error = const OcrException(
        OcrErrorCode.failed,
        details: 'native crash 0xdead',
      );
      env.files.images.add(
        PickedFile(name: 'foto.png', bytes: testPhotoBytes()),
      );
      await pumpScreen(tester, env, const ImportPhotoScreen(), size: tallSize);
      await tester.pump();

      await tester.tap(find.byKey(_camera));
      await settle(tester);

      expect(
        find.text(
          'Die Texterkennung ist fehlgeschlagen. Bitte versuche es mit einem schärferen Foto.',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('schärferes Foto bei guter Beleuchtung'),
        findsOneWidget,
      );
      expect(find.textContaining('0xdead'), findsNothing);
    });

    testWidgets('unlesbares Bild wird als fehlgeschlagene Erkennung gemeldet', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.files.images.add(
        PickedFile(
          name: 'foto.jpg',
          bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
        ),
      );
      await pumpScreen(tester, env, const ImportPhotoScreen(), size: tallSize);
      await tester.pump();

      await tester.tap(find.byKey(_gallery));
      await settle(tester);

      expect(
        find.textContaining('Die Texterkennung ist fehlgeschlagen'),
        findsOneWidget,
      );
      expect(env.ocr.calls, 0);
    });

    testWidgets(
      'Texterkennung fällt während des Imports aus: Hinweis und Text-Weg',
      (tester) async {
        final env = await TestEnv.create();
        env.files.images.add(
          PickedFile(name: 'foto.png', bytes: testPhotoBytes()),
        );
        await pumpScreen(
          tester,
          env,
          const ImportPhotoScreen(),
          size: tallSize,
        );
        await tester.pump();
        // Die Prüfung beim Öffnen war erfolgreich, danach ist sie weg.
        env.ocr.error = const OcrException(OcrErrorCode.unavailable);

        await tester.tap(find.byKey(_camera));
        await settle(tester);

        expect(
          find.text('Die Texterkennung ist auf diesem Gerät nicht verfügbar.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('importPhotoErrorAsText')),
          findsOneWidget,
        );
      },
    );

    testWidgets('abgebrochene Aufnahme ändert nichts', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const ImportPhotoScreen(), size: tallSize);
      await tester.pump();

      await tester.tap(find.byKey(_camera));
      await settle(tester);

      expect(find.byType(RecipeEditorScreen), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsNothing);
      expect(env.ocr.calls, 0);
    });

    testWidgets(
      'verweigerte Kamera: verständliche Meldung ohne technische Details',
      (tester) async {
        final env = await TestEnv.create();
        env.files.throwOnPick = StateError('camera_access_denied');
        await pumpScreen(
          tester,
          env,
          const ImportPhotoScreen(),
          size: tallSize,
        );
        await tester.pump();

        await tester.tap(find.byKey(_camera));
        await settle(tester);

        expect(
          find.text('Etwas ist schiefgelaufen. Bitte versuche es noch einmal.'),
          findsOneWidget,
        );
        expect(find.textContaining('camera_access_denied'), findsNothing);
      },
    );

    testWidgets('Touch-Ziele, Beschriftungen und Fortschrittsanzeige', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.ocr.text = carbonaraText;
      await pumpScreen(tester, env, const ImportPhotoScreen(), size: tallSize);
      await tester.pump();
      final handle = tester.ensureSemantics();

      expect(
        tester.getSize(find.byKey(_camera)).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(_gallery)).height,
        greaterThanOrEqualTo(48),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(find.bySemanticsLabel('Foto aufnehmen'), findsOneWidget);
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
            env.ocr.text = '';
            env.files.images.add(
              PickedFile(name: 'foto.png', bytes: testPhotoBytes()),
            );
            await pumpScreen(
              tester,
              env,
              const ImportPhotoScreen(),
              size: phoneSize,
              locale: locale,
            );
            await tester.pump();
            await tester.pump();
            expect(tester.takeException(), isNull);

            if (ocr) {
              await tester.scrollUntilVisible(find.byKey(_camera), 100);
              await tester.tap(find.byKey(_camera));
              await settle(tester);
              expect(
                find.textContaining(
                  locale.languageCode == 'de'
                      ? 'schärferes Foto'
                      : 'sharper photo',
                ),
                findsOneWidget,
              );
              expect(tester.takeException(), isNull);
            }
            await tester.drag(find.byType(ListView), const Offset(0, -900));
            await tester.pump();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
