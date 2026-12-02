import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/cooking/cooking_screen.dart';
import 'package:nexart_cook/shared/theme/app_theme.dart';

import 'cooking_test_support.dart';

/// Kochmodus: Anzeige, Navigation, Menü, Pause, Beenden, Fertig, Vollbild.
void main() {
  group('Anzeige und Navigation', () {
    cookingTest(
      'zeigt Rezeptname, „Schritt 1 von 5“, Schritttext und Fortschritt',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpCooking(tester);

        expect(find.text('Spaghetti Aglio'), findsOneWidget);
        expect(find.text('Schritt 1 von 5'), findsOneWidget);
        expect(find.text('Wasser aufsetzen und salzen.'), findsOneWidget);
        final bar = tester.widget<LinearProgressIndicator>(
          byKeyName('cooking-progress'),
        );
        expect(bar.value, closeTo(0.2, 1e-9));
        // Fortschritt ist für Screenreader mit Prozentwert beschriftet.
        final node = tester.getSemantics(
          find.bySemanticsLabel('Kochfortschritt'),
        );
        expect(node.value, '20 %');
        // Am ersten Schritt gibt es kein „Zurück“.
        expect(
          tester.widget<OutlinedButton>(byKeyName('cooking-back')).onPressed,
          isNull,
        );
        expect(byKeyName('cooking-next'), findsOneWidget);
        semantics.dispose();
      },
    );

    cookingTest(
      'Weiter und Zurück wechseln die Schritte, der letzte Schritt zeigt „Fertig“',
      (tester) async {
        final h = await pumpCooking(tester);

        await tapKey(tester, 'cooking-next');
        expect(find.text('Schritt 2 von 5'), findsOneWidget);
        expect(find.text('Knoblauch in Olivenöl anbraten.'), findsOneWidget);
        expect(h.cooking.stepIndex, 1);
        expect(
          tester.widget<OutlinedButton>(byKeyName('cooking-back')).onPressed,
          isNotNull,
        );

        await tapKey(tester, 'cooking-next');
        await tapKey(tester, 'cooking-next');
        await tapKey(tester, 'cooking-next');
        expect(find.text('Schritt 5 von 5'), findsOneWidget);
        expect(byKeyName('cooking-next'), findsNothing);
        expect(byKeyName('cooking-done'), findsOneWidget);
        expect(find.text('Fertig'), findsOneWidget);
        final bar = tester.widget<LinearProgressIndicator>(
          byKeyName('cooking-progress'),
        );
        expect(bar.value, 1.0);

        await tapKey(tester, 'cooking-back');
        expect(find.text('Schritt 4 von 5'), findsOneWidget);
        expect(byKeyName('cooking-next'), findsOneWidget);
        expect(h.cooking.stepIndex, 3);
      },
    );

    cookingTest('Wischen nach links und rechts wechselt den Schritt', (
      tester,
    ) async {
      final h = await pumpCooking(tester);

      await tester.fling(
        byKeyName('cooking-pages'),
        const Offset(-300, 0),
        1200,
      );
      await settle(tester, times: 6);
      expect(h.cooking.stepIndex, 1);
      expect(find.text('Schritt 2 von 5'), findsOneWidget);
      expect(find.text('Knoblauch in Olivenöl anbraten.'), findsOneWidget);

      await tester.fling(
        byKeyName('cooking-pages'),
        const Offset(300, 0),
        1200,
      );
      await settle(tester, times: 6);
      expect(h.cooking.stepIndex, 0);
      expect(find.text('Schritt 1 von 5'), findsOneWidget);
    });

    cookingTest('zeigt die Zutaten des Schritts mit Mengen (Rezeptmenge)', (
      tester,
    ) async {
      await pumpCooking(tester);
      await tapKey(tester, 'cooking-next');
      expect(find.text('Zutaten für diesen Schritt'), findsOneWidget);
      expect(find.text('2 Zehen'), findsOneWidget);
      expect(find.text('Knoblauch'), findsOneWidget);
      expect(find.text('2 EL'), findsOneWidget);
      expect(find.text('Olivenöl'), findsOneWidget);
      // Schritt ohne Zutaten: keine Zutatenkarte.
      await tapKey(tester, 'cooking-back');
      expect(byKeyName('step-ingredients'), findsNothing);
    });

    cookingTest('Portionsänderung skaliert die angezeigten Zutatenmengen', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(2);
      await settle(tester);
      expect(find.text('200 g'), findsOneWidget);

      await openMenu(tester, 'Portionen ändern');
      expect(find.text('Menge anpassen'), findsOneWidget);
      expect(find.text('Das Rezept ergibt 2 Portionen.'), findsOneWidget);
      expect(
        find.descendant(
          of: byKeyName('servings-stepper'),
          matching: find.text('2 Portionen'),
        ),
        findsOneWidget,
      );
      await tester.tap(byKeyName('servings-increase'));
      await tester.pump();
      await tester.tap(byKeyName('servings-increase'));
      await tester.pump();
      expect(
        find.descendant(
          of: byKeyName('servings-stepper'),
          matching: find.text('4 Portionen'),
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'servings-confirm');

      expect(h.cooking.session!.servings, 4);
      expect(find.text('400 g'), findsOneWidget);
      expect(find.text('200 g'), findsNothing);
      // Das Rezept selbst bleibt unverändert.
      expect(h.state.recipes.byId('spag')!.ingredients.first.amount, 200);

      await h.cooking.goToStep(1);
      await settle(tester);
      expect(find.text('4 Zehen'), findsOneWidget);
      expect(find.text('4 EL'), findsOneWidget);
    });

    cookingTest('schnelle Mengenwahl über Vielfache der Rezeptmenge', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await openMenu(tester, 'Portionen ändern');
      await tester.tap(find.widgetWithText(ChoiceChip, '6 Portionen'));
      await tester.pump();
      await tapKey(tester, 'servings-confirm');
      expect(h.cooking.session!.servings, 6);
      // Mehr als „1“ ist nötig: die Menge lässt sich auch verkleinern.
      await openMenu(tester, 'Portionen ändern');
      await tester.tap(byKeyName('servings-decrease'));
      await tester.pump();
      expect(
        find.descendant(
          of: byKeyName('servings-stepper'),
          matching: find.text('5 Portionen'),
        ),
        findsOneWidget,
      );
      // Auf dem Sheet liegt „Übernehmen“ – Abbrechen per Wischen ändert nichts.
      await tester.tapAt(const Offset(180, 20));
      await settle(tester);
      expect(h.cooking.session!.servings, 6);
    });

    cookingTest(
      'die Mengenwahl lässt sich nicht unter eine Einheit verkleinern',
      (tester) async {
        await pumpCooking(tester, servings: 1);
        await openMenu(tester, 'Portionen ändern');
        expect(
          tester.widget<IconButton>(byKeyName('servings-decrease')).onPressed,
          isNull,
        );
      },
    );
  });

  group('Menü', () {
    cookingTest(
      'Schrittübersicht zeigt Status und Timer und springt zum Schritt',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await h.cooking.goToStep(2);
        await settle(tester);
        await elapse(tester, h, const Duration(seconds: 30));

        await openMenu(tester, 'Schrittübersicht');
        expect(find.text('Schritte'), findsOneWidget);
        expect(find.text('1. Wasser aufsetzen und salzen.'), findsOneWidget);
        expect(find.text('3. Nudeln kochen.'), findsOneWidget);
        // erledigt / aktuell / offen
        expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
        expect(find.byIcon(Icons.play_circle_filled), findsOneWidget);
        expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(2));
        // Timer-Status der Schritte
        expect(find.text('Timer läuft · 01:30'), findsOneWidget);
        expect(find.text('Timer 10:00'), findsOneWidget);
        expect(find.text('Timer 05:00'), findsOneWidget);

        await tester.tap(byKeyName('overview-step-3'));
        await settle(tester, times: 6);
        expect(h.cooking.stepIndex, 3);
        expect(find.text('Schritt 4 von 5'), findsOneWidget);
        expect(find.text('Schritte'), findsNothing);
      },
    );

    cookingTest(
      'Kochvorgang pausieren und fortsetzen: sichtbarer Zustand, Timer stehen',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);

        await openMenu(tester, 'Kochvorgang pausieren');
        expect(h.cooking.isPaused, isTrue);
        expect(byKeyName('pause-overlay'), findsOneWidget);
        expect(find.text('Kochvorgang pausiert'), findsOneWidget);
        expect(find.text('Schritt 2 von 5 · Pausiert'), findsOneWidget);
        expect(find.byIcon(Icons.pause_circle_filled), findsWidgets);
        expect(h.cooking.timerFor(1)!.isPaused, isTrue);

        // Die Zeit vergeht, der Timer steht.
        await elapse(tester, h, const Duration(minutes: 5));
        expect(h.cooking.timerFor(1)!.remainingAt(h.cooking.nowMs), 120000);
        expect(h.cooking.pendingAlerts, isEmpty);

        // Der Overlay blockiert die Bedienung darunter.
        await tester.tap(byKeyName('cooking-next'), warnIfMissed: false);
        await settle(tester);
        expect(h.cooking.stepIndex, 1);

        await tapKey(tester, 'pause-resume');
        expect(h.cooking.isPaused, isFalse);
        expect(byKeyName('pause-overlay'), findsNothing);
        expect(find.text('Schritt 2 von 5'), findsOneWidget);
        expect(h.cooking.timerFor(1)!.isRunning, isTrue);
        expect(find.text('02:00'), findsOneWidget);

        // Auch das Menü kann fortsetzen.
        await openMenu(tester, 'Kochvorgang pausieren');
        expect(h.cooking.isPaused, isTrue);
        await openMenu(tester, 'Kochvorgang fortsetzen');
        expect(h.cooking.isPaused, isFalse);
      },
    );

    cookingTest(
      'Kochvorgang beenden fragt nach und verwirft Fortschritt und Timer',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);

        await openMenu(tester, 'Kochvorgang beenden');
        expect(find.text('Kochvorgang beenden?'), findsOneWidget);
        // Abbrechen: alles bleibt.
        await tester.tap(find.text('Abbrechen'));
        await settle(tester);
        expect(h.cooking.isActive, isTrue);

        await openMenu(tester, 'Kochvorgang beenden');
        await tester.tap(find.widgetWithText(FilledButton, 'Beenden'));
        await settle(tester, times: 6);
        expect(h.cooking.isActive, isFalse);
        expect(await h.env.store.cooking.load(), isNull);
        expect(h.state.recipes.byId('spag')!.lastCookedAt, isNull);
        // Zurück in der App, kein Kochmodus mehr.
        expect(byKeyName('launch-open'), findsOneWidget);
        expect(byKeyName('cooking-pages'), findsNothing);
      },
    );

    cookingTest(
      'Minimieren kehrt zur App zurück, der Kochvorgang läuft weiter',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);

        await tapKey(tester, 'cooking-minimize');
        expect(byKeyName('launch-open'), findsOneWidget);
        expect(byKeyName('cooking-pages'), findsNothing);
        expect(h.cooking.isActive, isTrue);
        expect(h.cooking.stepIndex, 1);
        expect(h.cooking.timerFor(1)!.isRunning, isTrue);
        expect((await h.env.store.cooking.load())!.stepIndex, 1);

        // Die Zeit vergeht; beim Wiederöffnen stimmt die Restzeit.
        h.env.clock.advance(const Duration(seconds: 45));
        await tester.tap(byKeyName('launch-open'));
        await settle(tester);
        expect(find.text('Schritt 2 von 5'), findsOneWidget);
        expect(find.text('01:15'), findsOneWidget);
      },
    );

    cookingTest('die Zurück-Geste des Systems minimiert statt zu beenden', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(byKeyName('launch-open'), findsOneWidget);
      expect(h.cooking.isActive, isTrue);
    });
  });

  group('Abschluss und Sonderfälle', () {
    cookingTest(
      'Fertig beendet die Sitzung, vermerkt das Rezept und sagt „Guten Appetit“',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(4);
        await settle(tester);
        expect(h.state.recipes.byId('spag')!.lastCookedAt, isNull);

        await tapKey(tester, 'cooking-done');
        expect(find.text('Guten Appetit!'), findsOneWidget);
        expect(find.textContaining('Spaghetti Aglio'), findsWidgets);
        expect(h.cooking.isActive, isFalse);
        expect(await h.env.store.cooking.load(), isNull);
        expect(h.state.recipes.byId('spag')!.lastCookedAt, h.env.clock.now());

        await tapKey(tester, 'finish-back');
        expect(byKeyName('launch-open'), findsOneWidget);
        expect(find.text('Guten Appetit!'), findsNothing);
      },
    );

    cookingTest(
      'Fertig zieht die Zutaten vom Vorrat ab, meldet es und Rückgängig stellt ihn wieder her',
      (tester) async {
        final h = await pumpCooking(
          tester,
          prepare: (env) => env.store.shopping.savePantryItem(
            const PantryItem(
              id: 'pn',
              name: 'Nudeln',
              quantity: Quantity(1000, 'g'),
            ),
          ),
        );
        await h.cooking.goToStep(4);
        await settle(tester);
        await tapKey(tester, 'cooking-done');

        // Spaghetti Aglio: 200 g Nudeln für 2 Portionen.
        expect(byKeyName('finish-pantry'), findsOneWidget);
        expect(
          find.text('Vorrat angepasst: 1 Zutat abgezogen.'),
          findsOneWidget,
        );
        expect(
          h.state.shopping.pantry.single.quantity,
          const Quantity(800, 'g'),
        );

        await tapKey(tester, 'finish-undo-pantry');
        expect(
          h.state.shopping.pantry.single.quantity,
          const Quantity(1000, 'g'),
        );
        expect(byKeyName('finish-pantry'), findsNothing);
        expect(find.text('Vorrat wiederhergestellt.'), findsOneWidget);
        // Das Rezept bleibt als gekocht vermerkt.
        expect(h.state.recipes.byId('spag')!.lastCookedAt, isNotNull);
      },
    );

    cookingTest('Fertig ohne passenden Vorrat: keine Vorratsmeldung', (
      tester,
    ) async {
      final h = await pumpCooking(tester);
      await h.cooking.goToStep(4);
      await settle(tester);
      await tapKey(tester, 'cooking-done');
      expect(find.text('Guten Appetit!'), findsOneWidget);
      expect(byKeyName('finish-pantry'), findsNothing);
      expect(byKeyName('finish-undo-pantry'), findsNothing);
    });

    cookingTest('Die Portionsmenge bestimmt, wie viel abgezogen wird', (
      tester,
    ) async {
      final h = await pumpCooking(
        tester,
        servings: 4,
        prepare: (env) => env.store.shopping.savePantryItem(
          const PantryItem(
            id: 'pn',
            name: 'Nudeln',
            quantity: Quantity(1000, 'g'),
          ),
        ),
      );
      await h.cooking.goToStep(4);
      await settle(tester);
      await tapKey(tester, 'cooking-done');
      expect(h.state.shopping.pantry.single.quantity, const Quantity(600, 'g'));
    });

    cookingTest('ohne laufenden Kochvorgang öffnet sich nichts', (
      tester,
    ) async {
      final h = await pumpCooking(tester, start: false, open: false);
      await tester.tap(byKeyName('launch-open'));
      await settle(tester);
      expect(byKeyName('launch-open'), findsOneWidget);
      expect(h.cooking.isActive, isFalse);
      expect(byKeyName('cooking-pages'), findsNothing);
    });

    cookingTest('Der Kochmodus wird nicht doppelt geöffnet', (tester) async {
      await pumpCooking(tester);
      final context = tester.element(byKeyName('cooking-pages'));
      await openCookingScreen(context);
      await openCookingScreen(context);
      await settle(tester);
      expect(byKeyName('cooking-pages'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(byKeyName('launch-open'), findsOneWidget);
    });

    cookingTest(
      'wird das Rezept gelöscht, schließt sich der Kochmodus sauber',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.startTimer(0 + 1);
        await h.state.recipes.delete('spag');
        await settle(tester, times: 6);
        expect(h.cooking.isActive, isFalse);
        expect(await h.env.store.cooking.load(), isNull);
        expect(byKeyName('launch-open'), findsOneWidget);
        expect(byKeyName('cooking-pages'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    cookingTest(
      'Speicherfehler beim Weiterschalten: verständliche Meldung, Anzeige bleibt aktuell',
      (tester) async {
        final h = await pumpCooking(tester);
        h.env.store.failWith = StateError('Platte voll');
        await tapKey(tester, 'cooking-next');
        expect(
          find.text('Etwas ist schiefgelaufen. Bitte versuche es noch einmal.'),
          findsOneWidget,
        );
        expect(find.textContaining('Bad state'), findsNothing);
        expect(find.textContaining('StateError'), findsNothing);
        expect(find.text('Schritt 2 von 5'), findsOneWidget);
        h.env.store.failWith = null;
      },
    );
  });

  group('Vollbild, Wachhalten, Darstellung', () {
    cookingTest('Vollbild beim Öffnen, Wiederherstellung beim Verlassen', (
      tester,
    ) async {
      final log = PlatformLog(tester);
      await pumpCooking(tester);
      expect(log.systemUiModes, contains('SystemUiMode.immersiveSticky'));
      expect(log.systemUiModes.last, 'SystemUiMode.immersiveSticky');

      await tapKey(tester, 'cooking-minimize');
      expect(log.systemUiModes.last, 'SystemUiMode.edgeToEdge');
    });

    cookingTest('Bildschirm bleibt an, wenn die Einstellung es verlangt', (
      tester,
    ) async {
      final awake = RecordingScreenAwake();
      await pumpCooking(tester, screenAwake: awake);
      expect(awake.enabled, 1);
      expect(awake.disabled, 0);
      await tapKey(tester, 'cooking-minimize');
      expect(awake.disabled, 1);
    });

    cookingTest('Bildschirm bleibt nicht an, wenn die Einstellung aus ist', (
      tester,
    ) async {
      final awake = RecordingScreenAwake();
      await pumpCooking(
        tester,
        screenAwake: awake,
        open: false,
        prepare: (env) => env.store.settings.set('keepScreenOn', false),
      );
      await tester.tap(byKeyName('launch-open'));
      await settle(tester);
      expect(awake.enabled, 0);
      await tapKey(tester, 'cooking-minimize');
      expect(awake.disabled, 0);
    });

    cookingTest('der Kochmodus ist immer dunkel, auch bei hellem App-Design', (
      tester,
    ) async {
      await pumpCooking(tester);
      final context = tester.element(byKeyName('cooking-title'));
      final theme = Theme.of(context);
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.surface, AppTheme.darkScheme.surface);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
      expect(scaffold.backgroundColor, AppTheme.darkScheme.surface);
      // Die App dahinter bleibt hell.
      final launcher = tester.element(
        find.byKey(const ValueKey<String>('launch-open'), skipOffstage: false),
      );
      expect(Theme.of(launcher).brightness, Brightness.light);
    });

    cookingTest('Texte erscheinen auf Englisch, wenn die App Englisch ist', (
      tester,
    ) async {
      await pumpCooking(tester, locale: const Locale('en'));
      expect(find.text('Step 1 of 5'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Tap for the next step'), findsOneWidget);
    });

    cookingTest('der Zugriff auf die Plattform (Vollbild) darf fehlschlagen', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setEnabledSystemUIMode') {
            throw PlatformException(code: 'nope');
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpCooking(tester);
      expect(find.text('Schritt 1 von 5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
