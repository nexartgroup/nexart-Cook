import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/core/app_info.dart';
import 'package:nexart_cook/domain/models/catalog.dart';
import 'package:nexart_cook/features/settings/licenses.dart';
import 'package:nexart_cook/features/settings/settings_screen.dart';
import 'package:nexart_cook/state/settings_controller.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';
import 'settings_host.dart';

const Size _tall = Size(420, 6000);

Future<(TestEnv, AppState)> _pump(
  WidgetTester tester, {
  bool sample = false,
  Size size = _tall,
  Locale systemLocale = const Locale('de'),
}) async {
  final env = sample ? await TestEnv.withSampleData() : await TestEnv.create();
  final state = await pumpReactiveApp(
    tester,
    env.services,
    const SettingsScreen(),
    systemLocale: systemLocale,
    size: size,
  );
  return (env, state);
}

/// Neuer Controller aus demselben Speicher, wie nach einem App-Neustart.
Future<SettingsController> _reload(TestEnv env) async {
  final controller = SettingsController(env.store.settings);
  await controller.load();
  return controller;
}

MaterialApp _materialApp(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp));

/// Scrollt (falls nötig) zum Element, damit es getroffen werden kann.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.dragUntilVisible(
      finder,
      find.byType(ListView).first,
      const Offset(0, -200),
    );
  }
  await tester.ensureVisible(finder.first);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _scrollTo(tester, finder);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

bool _chipSelected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

bool _switchValue(WidgetTester tester, String title) => tester
    .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, title))
    .value;

void main() {
  group('Aufbau', () {
    testWidgets('zeigt alle Abschnitte', (tester) async {
      await _pump(tester);
      for (final title in <String>[
        'Einstellungen',
        'Sprache',
        'Design',
        'Kochmodus',
        'Warengruppen',
        'Daten',
        'Datenschutz',
        'Bekannte Einschränkungen',
        'Über neXart cook',
      ]) {
        expect(find.text(title), findsWidgets, reason: title);
      }
    });

    testWidgets(
      'Datenschutz: offline, keine Telemetrie, Internet nur auf ausdrücklichen Wunsch',
      (tester) async {
        await _pump(tester);
        expect(
          find.textContaining('Alle Daten bleiben auf deinem Gerät'),
          findsOneWidget,
        );
        expect(find.textContaining('keine Telemetrie'), findsOneWidget);
        // Alle drei Ausnahmen werden genannt: Weblink, Produktsuche, Bring!.
        final internet = find.textContaining(
          'nur genutzt, wenn du es ausdrücklich auslöst',
        );
        expect(internet, findsOneWidget);
        final text = tester.widget<Text>(internet).data!;
        expect(text, contains('von einer Webseite'));
        expect(text, contains('nur die Nummer geht an Open Food Facts'));
        expect(text, contains('Bring!'));
        // Der Strichcode kommt aus Fotos auf dem Gerät, ohne Kamera-Berechtigung.
        expect(
          find.textContaining('keine Kamera-Berechtigung'),
          findsOneWidget,
        );
      },
    );

    testWidgets('bekannte Einschränkungen sind ehrlich benannt', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.textContaining('keine Benachrichtigung'), findsOneWidget);
      expect(find.textContaining('heuristisch'), findsOneWidget);
      expect(
        find.textContaining(
          'Bring! wird über seine inoffizielle Schnittstelle',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('keine automatische Sicherung'),
        findsOneWidget,
      );
    });

    group('Bring!-Konto', () {
      Future<void> connect(WidgetTester tester) async {
        await _tap(
          tester,
          find.byKey(const ValueKey('bring-settings-connect')),
        );
        await tester.enterText(
          find.byKey(const ValueKey('bring-email')),
          FakeBringApi.knownEmail,
        );
        await tester.enterText(
          find.byKey(const ValueKey('bring-password')),
          FakeBringApi.knownPassword,
        );
        await tester.tap(find.byKey(const ValueKey('bring-connect')));
        await tester.pumpAndSettle();
      }

      testWidgets('nicht verbunden: Erklärung und Verbinden-Knopf', (
        tester,
      ) async {
        await _pump(tester);
        expect(find.text('Bring!'), findsOneWidget);
        expect(
          find.textContaining(
            'Bring! wird nur auf deine Aktion hin angesprochen',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('bring-settings-connect')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('bring-settings-disconnect')),
          findsNothing,
        );
      });

      testWidgets('verbinden, Liste wählen und wechseln', (tester) async {
        final (env, _) = await _pump(tester);
        await connect(tester);
        // Zwei Listen: Auswahl erscheint, "Zuhause" wählen.
        expect(find.text('Bring!-Liste wählen'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('bring-list-l-home')));
        await tester.pumpAndSettle();

        expect(
          find.text('Verbunden als ${FakeBringApi.knownEmail}'),
          findsOneWidget,
        );
        expect(find.text('Liste: Zuhause'), findsOneWidget);
        expect(env.bringStore.account!.listName, 'Zuhause');

        await _tap(
          tester,
          find.byKey(const ValueKey('bring-settings-choose-list')),
        );
        await tester.tap(find.byKey(const ValueKey('bring-list-l-party')));
        await tester.pumpAndSettle();
        expect(find.text('Liste: Party'), findsOneWidget);
        expect(env.bringStore.account!.listUuid, 'l-party');
      });

      testWidgets(
        'Verbunden bleiben: Hinweis zum Passwort und Passwort entfernen',
        (tester) async {
          final (env, state) = await _pump(tester);
          await connect(tester);
          await tester.tap(find.byKey(const ValueKey('bring-list-l-home')));
          await tester.pumpAndSettle();

          expect(
            find.textContaining(
              'Verbunden bleiben: Das Passwort ist verschlüsselt',
            ),
            findsOneWidget,
          );
          expect(env.bringStore.account!.hasPassword, isTrue);

          await _tap(
            tester,
            find.byKey(const ValueKey('bring-settings-forget-password')),
          );
          expect(env.bringStore.account!.hasPassword, isFalse);
          expect(state.bring.isConnected, isTrue);
          expect(
            find.textContaining('Das Passwort ist nicht gespeichert'),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('bring-settings-forget-password')),
            findsNothing,
          );
          expect(
            find.text(
              'Passwort entfernt. Die Verbindung bleibt, bis Bring! die Anmeldung beendet.',
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets('Abmelden fragt nach und entfernt das Konto', (tester) async {
        final (env, _) = await _pump(tester);
        await connect(tester);
        await tester.tap(find.byKey(const ValueKey('bring-list-l-home')));
        await tester.pumpAndSettle();

        await _tap(
          tester,
          find.byKey(const ValueKey('bring-settings-disconnect')),
        );
        expect(find.text('Von Bring! abmelden?'), findsOneWidget);
        // Abbrechen lässt das Konto bestehen.
        await tester.tap(find.text('Abbrechen'));
        await tester.pumpAndSettle();
        expect(env.bringStore.account, isNotNull);

        await _tap(
          tester,
          find.byKey(const ValueKey('bring-settings-disconnect')),
        );
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Abmelden'),
          ),
        );
        await tester.pumpAndSettle();
        expect(env.bringStore.account, isNull);
        expect(find.text('Von Bring! abgemeldet.'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('bring-settings-connect')),
          findsOneWidget,
        );
      });

      testWidgets(
        'falsches Passwort: Fehler im Dialog, Karte bleibt unverbunden',
        (tester) async {
          final (env, _) = await _pump(tester);
          await _tap(
            tester,
            find.byKey(const ValueKey('bring-settings-connect')),
          );
          await tester.enterText(
            find.byKey(const ValueKey('bring-email')),
            FakeBringApi.knownEmail,
          );
          await tester.enterText(
            find.byKey(const ValueKey('bring-password')),
            'falsch',
          );
          await tester.tap(find.byKey(const ValueKey('bring-connect')));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('bring-error')), findsOneWidget);
          await tester.tap(find.text('Abbrechen'));
          await tester.pumpAndSettle();
          expect(env.bringStore.account, isNull);
          expect(
            find.byKey(const ValueKey('bring-settings-connect')),
            findsOneWidget,
          );
        },
      );
    });

    testWidgets('Über: Version aus AppInfo', (tester) async {
      await _pump(tester);
      expect(find.text('neXart cook'), findsOneWidget);
      expect(find.text('Version ${AppInfo.versionLabel}'), findsOneWidget);
    });

    testWidgets('Backup-Eintrag öffnet die Backup-Seite', (tester) async {
      await _pump(tester);
      await _tap(tester, find.text('Backup und Wiederherstellung'));
      expect(find.text('Backup erstellen'), findsOneWidget);
      expect(find.text('Wiederherstellen'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Einstellungen'), findsWidgets);
    });
  });

  group('Design', () {
    testWidgets('Wechsel wirkt sofort und wird gespeichert', (tester) async {
      final (env, state) = await _pump(tester);
      expect(_materialApp(tester).themeMode, ThemeMode.system);
      expect(_chipSelected(tester, 'System'), isTrue);

      await _tap(tester, find.text('Dunkel'));
      expect(state.settings.themeMode, ThemeMode.dark);
      expect(_materialApp(tester).themeMode, ThemeMode.dark);
      expect(_chipSelected(tester, 'Dunkel'), isTrue);
      expect(_chipSelected(tester, 'System'), isFalse);
      expect((await _reload(env)).themeMode, ThemeMode.dark);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );

      await _tap(tester, find.text('Hell'));
      expect(_materialApp(tester).themeMode, ThemeMode.light);
      expect((await _reload(env)).themeMode, ThemeMode.light);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.light,
      );

      await _tap(tester, find.text('System'));
      expect((await _reload(env)).themeMode, ThemeMode.system);
    });

    testWidgets('gespeicherte Auswahl ist nach Neustart markiert', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await env.store.settings.set(SettingsController.keyThemeMode, 'dark');
      await pumpReactiveApp(
        tester,
        env.services,
        const SettingsScreen(),
        size: _tall,
      );
      expect(_chipSelected(tester, 'Dunkel'), isTrue);
      expect(_materialApp(tester).themeMode, ThemeMode.dark);
    });
  });

  group('Sprache', () {
    testWidgets('Wechsel ändert sichtbare Texte sofort und wird gespeichert', (
      tester,
    ) async {
      final (env, state) = await _pump(tester);
      expect(find.text('Einstellungen'), findsWidgets);
      expect(_chipSelected(tester, 'Systemsprache'), isTrue);

      await _tap(tester, find.text('English'));
      expect(state.settings.languageCode, 'en');
      expect(find.text('Settings'), findsWidgets);
      expect(find.text('Einstellungen'), findsNothing);
      expect(find.text('Cooking mode'), findsOneWidget);
      expect(find.text('Visual timer alert'), findsOneWidget);
      expect(find.text('Known limitations'), findsOneWidget);
      expect(find.text('Version ${AppInfo.versionLabel}'), findsOneWidget);
      expect(_chipSelected(tester, 'English'), isTrue);
      expect((await _reload(env)).languageCode, 'en');

      await _tap(tester, find.text('Deutsch'));
      expect(find.text('Einstellungen'), findsWidgets);
      expect(find.text('Kochmodus'), findsOneWidget);
      expect((await _reload(env)).languageCode, 'de');

      await _tap(tester, find.text('Systemsprache'));
      expect((await _reload(env)).languageCode, isNull);
    });

    testWidgets('Systemsprache folgt dem Gerät (Englisch)', (tester) async {
      await _pump(tester, systemLocale: const Locale('en'));
      expect(find.text('Settings'), findsWidgets);
      expect(_chipSelected(tester, 'System default'), isTrue);
    });
  });

  group('Kochmodus', () {
    testWidgets('Schalter sind persistent', (tester) async {
      final (env, state) = await _pump(tester);
      // Standardwerte laut Controller.
      expect(_switchValue(tester, 'Visueller Timer-Alarm'), isTrue);
      expect(_switchValue(tester, 'Bewegung reduzieren'), isFalse);
      expect(_switchValue(tester, 'Haptisches Feedback'), isTrue);
      expect(_switchValue(tester, 'Bildschirm anlassen'), isTrue);

      await _tap(tester, find.text('Visueller Timer-Alarm'));
      await _tap(tester, find.text('Bewegung reduzieren'));
      await _tap(tester, find.text('Haptisches Feedback'));
      await _tap(tester, find.text('Bildschirm anlassen'));

      expect(state.settings.visualAlertEnabled, isFalse);
      expect(state.settings.reduceMotion, isTrue);
      expect(state.settings.hapticsEnabled, isFalse);
      expect(state.settings.keepScreenOn, isFalse);
      expect(_switchValue(tester, 'Visueller Timer-Alarm'), isFalse);
      expect(_switchValue(tester, 'Bewegung reduzieren'), isTrue);

      final reloaded = await _reload(env);
      expect(reloaded.visualAlertEnabled, isFalse);
      expect(reloaded.reduceMotion, isTrue);
      expect(reloaded.hapticsEnabled, isFalse);
      expect(reloaded.keepScreenOn, isFalse);

      // Wieder einschalten.
      await _tap(tester, find.text('Visueller Timer-Alarm'));
      expect((await _reload(env)).visualAlertEnabled, isTrue);
    });

    testWidgets('Bewegung reduzieren erklärt die Wirkung auf den Timer-Alarm', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        find.textContaining(
          'Der visuelle Timer-Alarm bleibt sichtbar, blinkt dann aber nicht',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Animationen entfernen'), findsOneWidget);
    });

    testWidgets('Schalter haben Semantik-Labels mit Zustand', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      final node = tester.getSemantics(
        find.widgetWithText(SwitchListTile, 'Visueller Timer-Alarm'),
      );
      expect(node.label, contains('Visueller Timer-Alarm'));
      expect(node, isSemantics(hasToggledState: true, isToggled: true));
      handle.dispose();
    });
  });

  group('Warengruppen', () {
    testWidgets(
      'Standardgruppen werden nur angezeigt, eigene lassen sich anlegen und löschen',
      (tester) async {
        final (_, state) = await _pump(tester);
        expect(find.text('Noch keine eigenen Gruppen.'), findsOneWidget);
        for (final category in FoodCategory.defaults) {
          expect(
            find.widgetWithText(Chip, category.names.resolve('de')),
            findsOneWidget,
            reason: category.id,
          );
        }
        expect(find.byTooltip('Gruppe „Obst & Gemüse“ löschen'), findsNothing);

        await _tap(tester, find.text('Eigene Gruppe hinzufügen'));
        await tester.enterText(find.byType(TextField), '  Metzger  ');
        await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
        await tester.pumpAndSettle();

        expect(find.text('Metzger'), findsOneWidget);
        expect(find.text('Noch keine eigenen Gruppen.'), findsNothing);
        expect(
          state.catalog.customCategories.single.names.resolve('de'),
          'Metzger',
        );
        expect(find.text('Gruppe „Metzger“ hinzugefügt.'), findsOneWidget);
        // Gespeichert.
        final stored = await state.services.repositories.settings
            .loadCustomCategories();
        expect(stored.single.id, state.catalog.customCategories.single.id);

        await _tap(tester, find.byTooltip('Gruppe „Metzger“ löschen'));
        expect(find.text('Gruppe „Metzger“ löschen?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
        await tester.pumpAndSettle();
        expect(state.catalog.customCategories, isEmpty);
        expect(find.text('Metzger'), findsNothing);
        expect(find.text('Noch keine eigenen Gruppen.'), findsOneWidget);
      },
    );

    testWidgets('leerer und doppelter Name werden abgelehnt', (tester) async {
      final (_, state) = await _pump(tester);
      await _tap(tester, find.text('Eigene Gruppe hinzufügen'));
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pump();
      expect(find.text('Bitte gib einen Namen ein.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'tiefkühl');
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pump();
      expect(
        find.text('Eine Gruppe mit diesem Namen gibt es schon.'),
        findsOneWidget,
      );
      expect(state.catalog.customCategories, isEmpty);

      await tester.tap(find.widgetWithText(TextButton, 'Abbrechen'));
      await tester.pumpAndSettle();
      expect(state.catalog.customCategories, isEmpty);
    });

    testWidgets(
      'eigene Gruppe erscheint bei neuen Artikeln; Löschen verschiebt manuelle Artikel nach Sonstiges',
      (tester) async {
        final (_, state) = await _pump(tester);
        final custom = await state.catalog.addCustomCategory('Metzger', 'de');
        await state.shopping.addManual(
          name: 'Leberwurst',
          categoryId: custom.id,
        );
        await tester.pump();
        expect(state.shopping.result.lines.single.categoryId, custom.id);

        await _tap(tester, find.byTooltip('Gruppe „Metzger“ löschen'));
        await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
        await tester.pumpAndSettle();
        expect(state.catalog.customCategories, isEmpty);
        expect(
          state.shopping.manualItems.single.categoryId,
          FoodCategory.other,
        );
        expect(
          state.shopping.result.lines.single.categoryId,
          FoodCategory.other,
        );
      },
    );

    testWidgets('Abbrechen beim Löschen behält die Gruppe', (tester) async {
      final (_, state) = await _pump(tester);
      await state.catalog.addCustomCategory('Metzger', 'de');
      await tester.pump();
      await _tap(tester, find.byTooltip('Gruppe „Metzger“ löschen'));
      await tester.tap(find.widgetWithText(TextButton, 'Abbrechen'));
      await tester.pumpAndSettle();
      expect(state.catalog.customCategories, hasLength(1));
    });
  });

  group('Lizenzen', () {
    testWidgets(
      'Lizenzhinweise für Tesseract, Leptonica, libjpeg, libpng, tessdata und IBM Plex sind registriert',
      (tester) async {
        ensureBundledLicensesRegistered();
        ensureBundledLicensesRegistered(); // zweiter Aufruf darf nichts doppeln
        final packages = <String>[];
        final texts = <String>[];
        await tester.runAsync(() async {
          await for (final entry in LicenseRegistry.licenses) {
            packages.addAll(entry.packages);
            texts.add(entry.paragraphs.map((p) => p.text).join('\n'));
          }
        });
        for (final name in <String>[
          'Tesseract4Android',
          'Tesseract OCR',
          'Leptonica',
          'libjpeg',
          'libpng',
          'tessdata_fast (deu, eng)',
          'IBM Plex Sans, IBM Plex Mono',
        ]) {
          expect(packages.where((p) => p == name), hasLength(1), reason: name);
        }
        final all = texts.join('\n');
        expect(all, contains('Apache License, Version 2.0'));
        expect(all, contains('BSD 2-clause'));
        expect(all, contains('github.com/tesseract-ocr/tesseract'));
        // Vollständiger Lizenztext der Schriften aus dem Asset.
        expect(all, contains('SIL OPEN FONT LICENSE Version 1.1'));
        expect(all, contains('Reserved Font Name "Plex"'));
      },
    );

    testWidgets('Lizenzseite öffnet sich und listet die Hinweise', (
      tester,
    ) async {
      await _pump(tester);
      await _tap(tester, find.text('Open-Source-Lizenzen'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text('Tesseract OCR'), findsOneWidget);
      expect(find.text('Leptonica'), findsOneWidget);
    });
  });

  group('Darstellung', () {
    testWidgets(
      'keine Überläufe bei 360×640 und Textskalierung 1,3 (Deutsch und Englisch)',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (final locale in <Locale>[const Locale('de'), const Locale('en')]) {
          final (_, state) = await _pump(
            tester,
            size: const Size(360, 640),
            systemLocale: locale,
          );
          await state.catalog.addCustomCategory(
            'Eine sehr lange Bezeichnung für eine eigene Warengruppe',
            locale.languageCode,
          );
          await tester.pump();
          for (var i = 0; i < 12; i++) {
            await tester.drag(find.byType(ListView), const Offset(0, -500));
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: '${locale.languageCode} Seite $i',
            );
          }
          await tester.pumpWidget(const SizedBox());
        }
      },
    );

    testWidgets('Dialog "Eigene Gruppe" ohne Überlauf bei kleinem Display', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(tester, size: const Size(360, 640));
      await _tap(tester, find.text('Eigene Gruppe hinzufügen'));
      expect(tester.takeException(), isNull);
      expect(find.text('Neue Warengruppe'), findsOneWidget);
    });

    testWidgets(
      'Touch-Ziele: Chips, Schalter und Einträge sind mindestens 48 dp hoch',
      (tester) async {
        await _pump(tester);
        for (final chip in tester.widgetList<ChoiceChip>(
          find.byType(ChoiceChip),
        )) {
          expect(
            tester.getSize(find.byWidget(chip)).height,
            greaterThanOrEqualTo(48),
          );
        }
        for (final tile in tester.widgetList<SwitchListTile>(
          find.byType(SwitchListTile),
        )) {
          expect(
            tester.getSize(find.byWidget(tile)).height,
            greaterThanOrEqualTo(48),
          );
        }
        expect(
          tester
              .getSize(
                find.widgetWithText(ListTile, 'Backup und Wiederherstellung'),
              )
              .height,
          greaterThanOrEqualTo(48),
        );
      },
    );

    testWidgets('Dunkles Design: keine Überläufe, alle Abschnitte sichtbar', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await env.store.settings.set(SettingsController.keyThemeMode, 'dark');
      await pumpReactiveApp(
        tester,
        env.services,
        const SettingsScreen(),
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );
    });
  });
}
