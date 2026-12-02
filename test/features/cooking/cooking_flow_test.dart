import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../../support/builders.dart';
import 'cooking_test_support.dart';

/// `startCookingFlow`: Hinweis bei fehlenden Schritten, Nachfrage bei laufendem
/// Kochvorgang eines anderen Rezepts, Mengenwahl, Start und Öffnen.
void main() {
  Future<void> startFlow(WidgetTester tester) async {
    await tester.tap(byKeyName('launch-start'));
    await settle(tester);
  }

  Finder stepperText(String text) => find.descendant(
    of: byKeyName('servings-stepper'),
    matching: find.text(text),
  );

  group('Start', () {
    cookingTest(
      'Rezept ohne Schritte: verständlicher Hinweis, kein Kochvorgang',
      (tester) async {
        final empty = recipe(id: 'leer', name: 'Leeres Rezept');
        final h = await pumpCooking(
          tester,
          recipes: <Recipe>[empty],
          start: false,
          open: false,
        );
        await startFlow(tester);
        expect(find.text('Keine Zubereitungsschritte'), findsOneWidget);
        expect(
          find.textContaining('„Leeres Rezept“ hat noch keine Schritte'),
          findsOneWidget,
        );
        expect(byKeyName('servings-stepper'), findsNothing);
        await tester.tap(find.text('OK'));
        await settle(tester);
        expect(find.text('Keine Zubereitungsschritte'), findsNothing);
        expect(h.cooking.isActive, isFalse);
        expect(byKeyName('cooking-pages'), findsNothing);
      },
    );

    cookingTest(
      'Mengenwahl: Standard ist die Rezeptmenge, Start öffnet den Kochmodus',
      (tester) async {
        final h = await pumpCooking(tester, start: false, open: false);
        await startFlow(tester);
        expect(find.text('Kochen starten'), findsWidgets);
        expect(find.text('Wie viel möchtest du kochen?'), findsOneWidget);
        expect(stepperText('2 Portionen'), findsOneWidget);
        expect(find.text('Das Rezept ergibt 2 Portionen.'), findsOneWidget);
        // Der Kochvorgang beginnt erst nach der Bestätigung.
        expect(h.cooking.isActive, isFalse);

        await tester.tap(byKeyName('servings-increase'));
        await tester.pump();
        expect(stepperText('3 Portionen'), findsOneWidget);
        await tapKey(tester, 'servings-confirm');

        expect(h.cooking.isActive, isTrue);
        expect(h.cooking.session!.servings, 3);
        expect(h.cooking.session!.recipeId, 'spag');
        expect(h.cooking.stepIndex, 0);
        expect(find.text('Schritt 1 von 5'), findsOneWidget);
        expect(find.text('Spaghetti Aglio'), findsOneWidget);
        expect((await h.env.store.cooking.load())!.servings, 3);
        // Die gewählte Menge skaliert die Zutaten: 2 → 3 Portionen = ×1,5.
        await tapKey(tester, 'cooking-next');
        expect(find.text('3 Zehen'), findsOneWidget);
        expect(find.text('3 EL'), findsOneWidget);
      },
    );

    cookingTest(
      'Standardmenge unverändert bestätigen: Kochmodus mit Rezeptmenge',
      (tester) async {
        final h = await pumpCooking(tester, start: false, open: false);
        await startFlow(tester);
        await tapKey(tester, 'servings-confirm');
        expect(h.cooking.session!.servings, 2);
        expect(find.text('Schritt 1 von 5'), findsOneWidget);
      },
    );

    cookingTest('Abbrechen der Mengenwahl startet nichts', (tester) async {
      final h = await pumpCooking(tester, start: false, open: false);
      await startFlow(tester);
      await tester.tapAt(const Offset(180, 60)); // außerhalb des Sheets
      await settle(tester);
      expect(byKeyName('servings-stepper'), findsNothing);
      expect(h.cooking.isActive, isFalse);
      expect(await h.env.store.cooking.load(), isNull);
      expect(byKeyName('cooking-pages'), findsNothing);
    });

    cookingTest(
      'die Einheit der Rezeptmenge bestimmt Anzeige und Schrittweite',
      (tester) async {
        final cake = recipe(
          id: 'kuchen',
          name: 'Kuchenteig',
          yieldQuantity: const Quantity(500, 'g'),
          ingredients: <Ingredient>[ing('m', 'Mehl', 300, 'g')],
          steps: <RecipeStep>[
            step('a', 'Rühren', uses: <StepIngredientUse>[use('m', 300, 'g')]),
          ],
        );
        final h = await pumpCooking(
          tester,
          recipes: <Recipe>[cake],
          start: false,
          open: false,
        );
        await startFlow(tester);
        expect(stepperText('500 g'), findsOneWidget);
        await tester.tap(byKeyName('servings-increase'));
        await tester.pump();
        expect(stepperText('550 g'), findsOneWidget);
        await tester.tap(byKeyName('servings-decrease'));
        await tester.tap(byKeyName('servings-decrease'));
        await tester.pump();
        expect(stepperText('450 g'), findsOneWidget);
        await tapKey(tester, 'servings-confirm');
        expect(h.cooking.session!.servings, 450);
        // 450 g statt 500 g: Mehl 300 g × 0,9 = 270 g
        expect(find.text('270 g'), findsOneWidget);
      },
    );

    cookingTest('Stück als Mengeneinheit: ganze Schritte', (tester) async {
      final h = await pumpCooking(
        tester,
        recipes: <Recipe>[pancakes()],
        start: false,
        open: false,
      );
      await startFlow(tester);
      expect(stepperText('4 Stück'), findsOneWidget);
      await tester.tap(byKeyName('servings-increase'));
      await tester.pump();
      expect(stepperText('5 Stück'), findsOneWidget);
      await tapKey(tester, 'servings-confirm');
      expect(h.cooking.session!.servings, 5);
      expect(find.text('Schritt 1 von 2'), findsOneWidget);
      expect(find.text('313 g'), findsNothing);
      expect(find.text('312,5 g'), findsOneWidget);
    });

    cookingTest('englische Oberfläche: Texte der Mengenwahl', (tester) async {
      await pumpCooking(
        tester,
        start: false,
        open: false,
        locale: const Locale('en'),
      );
      await startFlow(tester);
      expect(find.text('How much do you want to cook?'), findsOneWidget);
      expect(stepperText('2 portions'), findsOneWidget);
      expect(find.text('The recipe makes 2 portions.'), findsOneWidget);
    });

    cookingTest(
      'Speicherfehler beim Start: Meldung, Kochen bleibt trotzdem möglich',
      (tester) async {
        final h = await pumpCooking(tester, start: false, open: false);
        await startFlow(tester);
        h.env.store.failWith = StateError('Platte voll');
        await tapKey(tester, 'servings-confirm');
        expect(
          find.text('Etwas ist schiefgelaufen. Bitte versuche es noch einmal.'),
          findsOneWidget,
        );
        expect(find.textContaining('Platte voll'), findsNothing);
        // Der Kochvorgang läuft im Speicher, der Kochmodus ist offen.
        expect(h.cooking.isActive, isTrue);
        expect(find.text('Schritt 1 von 5'), findsOneWidget);
        h.env.store.failWith = null;
      },
    );
  });

  group('laufender Kochvorgang', () {
    cookingTest(
      'dasselbe Rezept läuft bereits: direkt fortsetzen, ohne Nachfrage',
      (tester) async {
        final h = await pumpCooking(tester, open: false);
        await h.cooking.goToStep(2);
        await h.cooking.startTimer(2);
        await startFlow(tester);
        expect(byKeyName('servings-stepper'), findsNothing);
        expect(find.text('Es läuft bereits ein Kochvorgang'), findsNothing);
        expect(find.text('Schritt 3 von 5'), findsOneWidget);
        expect(h.cooking.timerFor(2)!.isRunning, isTrue);
      },
    );

    cookingTest(
      'anderes Rezept läuft: Dialog; „Aktuellen fortsetzen“ öffnet den laufenden',
      (tester) async {
        final h = await pumpCooking(
          tester,
          recipes: <Recipe>[spaghetti(), pancakes()],
          open: false,
          launchRecipe: pancakes(),
        );
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await startFlow(tester);

        expect(find.text('Es läuft bereits ein Kochvorgang'), findsOneWidget);
        expect(
          find.textContaining('„Spaghetti Aglio“ (Schritt 2 von 5)'),
          findsOneWidget,
        );
        expect(
          find.textContaining('„Pfannkuchen“ neu startest'),
          findsOneWidget,
        );

        await tester.tap(find.text('Aktuellen fortsetzen'));
        await settle(tester);
        expect(find.text('Spaghetti Aglio'), findsOneWidget);
        expect(find.text('Schritt 2 von 5'), findsOneWidget);
        expect(h.cooking.session!.recipeId, 'spag');
        expect(h.cooking.timerFor(1)!.isRunning, isTrue);
      },
    );

    cookingTest(
      'anderes Rezept läuft: „Verwerfen und neu starten“ ersetzt Sitzung und Timer',
      (tester) async {
        final h = await pumpCooking(
          tester,
          recipes: <Recipe>[spaghetti(), pancakes()],
          open: false,
          launchRecipe: pancakes(),
        );
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await startFlow(tester);

        await tester.tap(find.text('Verwerfen und neu starten'));
        await settle(tester);
        // Erst jetzt kommt die Mengenwahl für das neue Rezept.
        expect(stepperText('4 Stück'), findsOneWidget);
        expect(h.cooking.session!.recipeId, 'spag'); // noch nichts verworfen
        await tapKey(tester, 'servings-confirm');

        expect(h.cooking.session!.recipeId, 'pan');
        expect(h.cooking.session!.timers, isEmpty);
        expect(h.cooking.stepIndex, 0);
        expect(find.text('Pfannkuchen'), findsOneWidget);
        expect(find.text('Schritt 1 von 2'), findsOneWidget);
        expect((await h.env.store.cooking.load())!.recipeId, 'pan');
      },
    );

    cookingTest('anderes Rezept läuft: Abbrechen lässt alles unverändert', (
      tester,
    ) async {
      final h = await pumpCooking(
        tester,
        recipes: <Recipe>[spaghetti(), pancakes()],
        open: false,
        launchRecipe: pancakes(),
      );
      await h.cooking.goToStep(3);
      await startFlow(tester);
      await tester.tap(find.text('Abbrechen'));
      await settle(tester);
      expect(find.text('Es läuft bereits ein Kochvorgang'), findsNothing);
      expect(h.cooking.session!.recipeId, 'spag');
      expect(h.cooking.stepIndex, 3);
      expect(byKeyName('cooking-pages'), findsNothing);
    });

    cookingTest('Dialog schmal und mit großer Schrift: keine Überläufe', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpCooking(
        tester,
        recipes: <Recipe>[spaghetti(), pancakes()],
        open: false,
        launchRecipe: pancakes(),
      );
      await startFlow(tester);
      expect(find.text('Es läuft bereits ein Kochvorgang'), findsOneWidget);
      expect(find.text('Verwerfen und neu starten'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('kritischer Ablauf (Abschnitt 43, Schritte 7–13)', () {
    cookingTest(
      'Rezept öffnen, durchlaufen, Timer starten, Schritt wechseln, zurück, abschließen',
      (tester) async {
        final h = await pumpCooking(tester, start: false, open: false);
        await startFlow(tester);
        await tapKey(tester, 'servings-confirm');
        expect(find.text('Schritt 1 von 5'), findsOneWidget);

        // Schritt für Schritt durchlaufen, Timer in Schritt 3 starten.
        await tapKey(tester, 'cooking-next');
        await tapKey(tester, 'cooking-next');
        expect(find.text('Schritt 3 von 5'), findsOneWidget);
        await tapKey(tester, 'timer-start');
        await elapse(tester, h, const Duration(seconds: 90));
        expect(find.text('08:30'), findsOneWidget);

        // Zu einem anderen Schritt wechseln …
        await tapKey(tester, 'cooking-next');
        expect(find.text('Schritt 4 von 5'), findsOneWidget);
        await elapse(tester, h, const Duration(seconds: 30));
        // … und zurück: der Timer läuft korrekt weiter.
        await tapKey(tester, 'cooking-back');
        expect(find.text('Schritt 3 von 5'), findsOneWidget);
        expect(find.text('08:00'), findsOneWidget);
        expect(h.cooking.timerFor(2)!.isRunning, isTrue);

        // Rezept abschließen.
        await tapKey(tester, 'cooking-next');
        await tapKey(tester, 'cooking-next');
        expect(find.text('Schritt 5 von 5'), findsOneWidget);
        await tapKey(tester, 'cooking-done');
        expect(find.text('Guten Appetit!'), findsOneWidget);
        expect(h.cooking.isActive, isFalse);
        expect(await h.env.store.cooking.load(), isNull);
        expect(h.state.recipes.byId('spag')!.lastCookedAt, isNotNull);
        await tapKey(tester, 'finish-back');
        expect(byKeyName('launch-open'), findsOneWidget);
      },
    );
  });
}
