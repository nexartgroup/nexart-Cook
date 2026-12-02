import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_services.dart';
import 'package:nexart_cook/data/services/web_fetcher.dart';
import 'package:nexart_cook/features/import/import_text_screen.dart';
import 'package:nexart_cook/features/import/import_url_screen.dart';
import 'package:nexart_cook/features/recipes/recipe_editor_screen.dart';
import 'package:provider/provider.dart';

import '../../support/test_app.dart';
import 'import_test_support.dart';

const Key _field = ValueKey<String>('importUrlField');
const Key _load = ValueKey<String>('importLoadUrl');
const Key _consentRemember = ValueKey<String>('importConsentRemember');
const Key _consentConfirm = ValueKey<String>('importConsentConfirm');
const String _url = 'https://www.beispiel.de/linsensuppe';

Future<void> _enterUrlAndLoad(WidgetTester tester, [String url = _url]) async {
  await tester.enterText(find.byKey(_field), url);
  await tester.pump();
  await tester.tap(find.byKey(_load));
  await tester.pump();
}

void main() {
  group('Import: Weblink', () {
    testWidgets(
      'fragt vor dem ersten Laden um Einwilligung und lädt erst nach Bestätigung',
      (tester) async {
        final env = await TestEnv.create();
        env.web.pages[_url] = recipePage('Linsensuppe');
        await pumpScreen(tester, env, const ImportUrlScreen(), size: tallSize);

        await _enterUrlAndLoad(tester);
        await tester.pump();

        expect(find.text('Webseite aus dem Internet laden?'), findsOneWidget);
        final dialog = find.byType(AlertDialog);
        expect(
          find.descendant(
            of: dialog,
            matching: find.textContaining('wird aus dem Internet geladen'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dialog,
            matching: find.textContaining(
              'nur die Anfrage an die Webseite gesendet',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dialog,
            matching: find.textContaining('www.beispiel.de'),
          ),
          findsOneWidget,
        );
        expect(find.text('Nicht mehr fragen'), findsOneWidget);
        // Bis zur Bestätigung geht nichts ins Netz.
        expect(env.web.requested, isEmpty);

        await tester.tap(find.byKey(_consentConfirm));
        await settle(tester);

        expect(env.web.requested, <String>[_url]);
        expect(find.byType(RecipeEditorScreen), findsOneWidget);
        final recipe = openedEditor(tester).recipe!;
        expect(recipe.name, 'Linsensuppe');
        expect(recipe.ingredients, hasLength(3));
        expect(recipe.source, _url);
        expectUnsaved(env, recipe);
        // Ohne "Nicht mehr fragen" wird die Einwilligung nicht dauerhaft gespeichert.
        expect(env.state!.settings.webImportConsent, isFalse);
      },
    );

    testWidgets('Abbrechen im Einwilligungsdialog lädt nichts', (tester) async {
      final env = await TestEnv.create();
      env.web.pages[_url] = recipePage('Linsensuppe');
      await pumpScreen(tester, env, const ImportUrlScreen(), size: tallSize);

      await _enterUrlAndLoad(tester);
      await tester.pump();
      await tester.tap(find.text('Abbrechen'));
      await settle(tester);

      expect(env.web.requested, isEmpty);
      expect(find.byType(RecipeEditorScreen), findsNothing);
      expect(find.text('Webseite aus dem Internet laden?'), findsNothing);
      expect(env.state!.settings.webImportConsent, isFalse);
    });

    testWidgets(
      '"Nicht mehr fragen" speichert die Einwilligung, danach gibt es keinen Dialog mehr',
      (tester) async {
        final env = await TestEnv.create();
        env.web.pages[_url] = recipePage('Linsensuppe');
        await pumpScreen(tester, env, const ImportUrlScreen(), size: tallSize);

        await _enterUrlAndLoad(tester);
        await tester.pump();
        await tester.tap(find.byKey(_consentRemember));
        await tester.pump();
        await tester.tap(find.byKey(_consentConfirm));
        await settle(tester);

        expect(env.state!.settings.webImportConsent, isTrue);
        expect(env.web.requested, hasLength(1));

        // Zurück zur Eingabe und ein zweiter Import: direkt laden, ohne Dialog.
        popEditor(tester, null);
        await settle(tester);
        await tester.tap(find.byKey(_load));
        await settle(tester);

        expect(find.text('Webseite aus dem Internet laden?'), findsNothing);
        expect(env.web.requested, hasLength(2));
        expect(find.byType(RecipeEditorScreen), findsOneWidget);
      },
    );

    testWidgets(
      'ohne "Nicht mehr fragen" erscheint der Dialog bei einem neuen Import wieder',
      (tester) async {
        final env = await TestEnv.create();
        env.web.pages[_url] = recipePage('Linsensuppe');
        await pumpScreen(tester, env, const ImportUrlScreen(), size: tallSize);

        await _enterUrlAndLoad(tester);
        await tester.pump();
        await tester.tap(find.byKey(_consentConfirm));
        await settle(tester);
        popEditor(tester, null);
        await settle(tester);

        // Neue Adresse: es wird erneut gefragt.
        env.web.pages['https://www.beispiel.de/anderes'] = recipePage(
          'Anderes',
        );
        await _enterUrlAndLoad(tester, 'https://www.beispiel.de/anderes');
        await tester.pump();
        expect(find.text('Webseite aus dem Internet laden?'), findsOneWidget);
        await tester.tap(find.text('Abbrechen'));
        await settle(tester);
      },
    );

    testWidgets('bei gesetzter Einwilligung wird ohne Dialog geladen', (
      tester,
    ) async {
      final env = await TestEnv.create();
      env.web.pages[_url] = recipePage('Linsensuppe');
      final state = await pumpScreen(
        tester,
        env,
        const ImportUrlScreen(),
        size: tallSize,
      );
      await state.settings.setWebImportConsent(true);

      await _enterUrlAndLoad(tester);
      await settle(tester);

      expect(find.text('Webseite aus dem Internet laden?'), findsNothing);
      expect(env.web.requested, <String>[_url]);
      expect(openedEditor(tester).recipe!.name, 'Linsensuppe');
    });

    testWidgets(
      'offline: verständliche Meldung, nichts wird erfunden, "Als Text einfügen" hilft',
      (tester) async {
        final env = await TestEnv.create();
        env.web.error = const WebFetchException(WebFetchError.offline);
        final state = await pumpScreen(
          tester,
          env,
          const ImportUrlScreen(),
          size: tallSize,
        );
        await state.settings.setWebImportConsent(true);

        await _enterUrlAndLoad(tester);
        await settle(tester);

        expect(find.byType(RecipeEditorScreen), findsNothing);
        expect(
          find.text(
            'Keine Internetverbindung. Du kannst das Rezept stattdessen als Text einfügen oder manuell erfassen.',
          ),
          findsOneWidget,
        );
        // Kein technischer Text.
        expect(find.textContaining('WebFetchException'), findsNothing);
        expect(find.textContaining('SocketException'), findsNothing);
        expect(env.state!.recipes.recipes, isEmpty);

        await tester.tap(find.byKey(const ValueKey<String>('importAsText')));
        await settle(tester);

        expect(find.byType(ImportTextScreen), findsOneWidget);
        expect(find.text('Quelle: $_url'), findsOneWidget);

        // Der eingefügte Seitentext wird mit der Webadresse als Quelle übernommen.
        await tester.enterText(
          find.byKey(const ValueKey<String>('importTextField')),
          carbonaraText,
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey<String>('importAnalyze')));
        await settle(tester);

        final recipe = openedEditor(tester).recipe!;
        expect(recipe.name, 'Spaghetti Carbonara');
        expect(recipe.source, _url);
      },
    );

    testWidgets(
      'Fehler beim Laden sind verständlich und bieten erneuten Versuch',
      (tester) async {
        final env = await TestEnv.create();
        final state = await pumpScreen(
          tester,
          env,
          const ImportUrlScreen(),
          size: tallSize,
        );
        await state.settings.setWebImportConsent(true);

        env.web.error = const WebFetchException(WebFetchError.timeout);
        await _enterUrlAndLoad(tester);
        await settle(tester);
        expect(
          find.text(
            'Die Webseite antwortet nicht. Bitte versuche es später noch einmal.',
          ),
          findsOneWidget,
        );

        // Erneuter Versuch klappt, sobald die Seite wieder erreichbar ist.
        env.web.error = null;
        env.web.pages[_url] = recipePage('Linsensuppe');
        await tester.tap(find.byKey(const ValueKey<String>('importRetry')));
        await settle(tester);
        expect(openedEditor(tester).recipe!.name, 'Linsensuppe');
      },
    );

    testWidgets('HTTP-Fehler nennt den Statuscode verständlich', (
      tester,
    ) async {
      final env = await TestEnv.create();
      final state = await pumpScreen(
        tester,
        env,
        const ImportUrlScreen(),
        size: tallSize,
      );
      await state.settings.setWebImportConsent(true);

      // Unbekannte Seite: die Attrappe antwortet mit 404.
      await _enterUrlAndLoad(tester, 'https://www.beispiel.de/gibt-es-nicht');
      await settle(tester);

      expect(
        find.text('Die Webseite konnte nicht geladen werden (Fehler 404).'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('importAsText')),
        findsOneWidget,
      );
    });

    testWidgets(
      'ungültige Adresse wird am Feld erklärt, ohne Dialog und ohne Netzzugriff',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const ImportUrlScreen(), size: tallSize);

        await _enterUrlAndLoad(tester, 'das ist keine adresse');
        await tester.pump();

        expect(find.text('Das ist keine gültige Webadresse.'), findsOneWidget);
        expect(find.text('Webseite aus dem Internet laden?'), findsNothing);
        expect(env.web.requested, isEmpty);

        // Bei weiterer Eingabe verschwindet der Fehler.
        await tester.enterText(find.byKey(_field), 'https://www.beispiel.de/x');
        await tester.pump();
        expect(find.text('Das ist keine gültige Webadresse.'), findsNothing);
      },
    );

    testWidgets('fügt die Adresse aus der Zwischenablage ein', (tester) async {
      final env = await TestEnv.create();
      mockClipboard(tester, '  $_url \n');
      await pumpScreen(tester, env, const ImportUrlScreen(), size: tallSize);

      await tester.tap(find.byKey(const ValueKey<String>('importUrlPaste')));
      await tester.pump();
      await tester.pump();

      final field = tester.widget<TextField>(find.byKey(_field));
      expect(field.controller!.text, _url);
    });

    testWidgets(
      'Laden zeigt Fortschritt und lässt sich nicht blockierend abbrechen',
      (tester) async {
        final env = await TestEnv.create();
        final gated = GatedWebFetcher();
        final services = servicesWithWeb(env, gated);
        final state = await pumpScreen(
          tester,
          env,
          Provider<AppServices>.value(
            value: services,
            child: const ImportUrlScreen(),
          ),
          size: tallSize,
        );
        await state.settings.setWebImportConsent(true);

        await _enterUrlAndLoad(tester);
        await tester.pump();

        expect(find.text('Webseite wird geladen …'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(gated.requested, <String>[_url]);
        // Währenddessen kann man weiterarbeiten: die Eingabe bleibt bedienbar.
        expect(
          tester.widget<TextField>(find.byKey(_field)).enabled,
          isNot(false),
        );

        await tester.tap(find.text('Abbrechen'));
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Import abgebrochen.'), findsOneWidget);

        // Antwortet die Seite später doch noch, wird das Ergebnis verworfen.
        gated.completer.complete(recipePage('Linsensuppe'));
        await settle(tester);
        expect(find.byType(RecipeEditorScreen), findsNothing);
        expect(find.byType(ImportUrlScreen), findsOneWidget);
      },
    );

    testWidgets(
      'mit "Bewegungen reduzieren" zeigt der Fortschritt kein drehendes Symbol',
      (tester) async {
        final env = await TestEnv.create();
        final gated = GatedWebFetcher();
        final services = servicesWithWeb(env, gated);
        final state = await pumpScreen(
          tester,
          env,
          Provider<AppServices>.value(
            value: services,
            child: const ImportUrlScreen(),
          ),
          size: tallSize,
        );
        await state.settings.setWebImportConsent(true);
        await state.settings.setReduceMotion(true);

        await _enterUrlAndLoad(tester);
        await tester.pump();

        expect(find.text('Webseite wird geladen …'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byIcon(Icons.hourglass_top), findsOneWidget);
        // Ohne laufende Animation kann die Seite komplett ausschwingen.
        await tester.pumpAndSettle();

        await tester.tap(find.text('Abbrechen'));
        await tester.pump();
        expect(find.text('Webseite wird geladen …'), findsNothing);
      },
    );

    testWidgets(
      'Verlassen während des Ladens verwirft das Ergebnis ohne Fehler',
      (tester) async {
        final env = await TestEnv.create();
        final gated = GatedWebFetcher();
        final services = servicesWithWeb(env, gated);
        final state = await pumpScreen(
          tester,
          env,
          Provider<AppServices>.value(
            value: services,
            child: const ImportUrlScreen(),
          ),
          size: tallSize,
        );
        await state.settings.setWebImportConsent(true);

        await _enterUrlAndLoad(tester);
        await tester.pump();
        // Bildschirm verschwindet, bevor die Antwort kommt.
        await tester.pumpWidget(const SizedBox.shrink());
        gated.completer.complete(recipePage('Linsensuppe'));
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byType(RecipeEditorScreen), findsNothing);
      },
    );

    for (final locale in const <Locale>[Locale('de'), Locale('en')]) {
      testWidgets(
        'hat bei 360x640 und Textskalierung 1,3 keine Überläufe, auch bei Fehler (${locale.languageCode})',
        (tester) async {
          useTextScale(tester, 1.3);
          final env = await TestEnv.create();
          env.web.error = const WebFetchException(WebFetchError.offline);
          final state = await pumpScreen(
            tester,
            env,
            const ImportUrlScreen(),
            size: phoneSize,
            locale: locale,
          );
          await state.settings.setWebImportConsent(true);
          expect(tester.takeException(), isNull);

          await _enterUrlAndLoad(
            tester,
            'https://www.beispiel.de/ein/sehr/langer/pfad/zum/rezept',
          );
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('importAsText')),
            findsOneWidget,
          );
          await tester.drag(find.byType(ListView), const Offset(0, -900));
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'Einwilligungsdialog hat keine Überläufe bei Textskalierung 1,3',
      (tester) async {
        useTextScale(tester, 1.3);
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const ImportUrlScreen(), size: phoneSize);

        await _enterUrlAndLoad(tester);
        await tester.pump();
        await tester.pump();

        expect(find.text('Webseite aus dem Internet laden?'), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Touch-Ziel der Checkbox-Zeile.
        expect(
          tester.getSize(find.byKey(_consentRemember)).height,
          greaterThanOrEqualTo(48),
        );
      },
    );

    testWidgets(
      'Einfügen-Schaltfläche hat Beschriftung und ein 48-dp-Touch-Ziel',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const ImportUrlScreen(), size: tallSize);
        final handle = tester.ensureSemantics();

        expect(find.byTooltip('Einfügen'), findsOneWidget);
        final size = tester.getSize(
          find.byKey(const ValueKey<String>('importUrlPaste')),
        );
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      },
    );
  });
}
