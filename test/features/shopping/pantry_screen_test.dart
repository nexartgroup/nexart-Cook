import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/shopping/pantry_screen.dart';

import '../../support/test_app.dart';
import '../plan/plan_test_support.dart' show useValidSampleImages;

Future<(TestEnv, AppState)> _pump(
  WidgetTester tester, {
  bool sample = true,
  Size size = const Size(420, 1200),
  Locale locale = const Locale('de'),
}) async {
  final env = sample ? await TestEnv.withSampleData() : await TestEnv.create();
  final state = await pumpScreen(
    tester,
    env,
    const PantryScreen(),
    locale: locale,
    size: size,
  );
  return (env, state);
}

void main() {
  group('Vorrat', () {
    testWidgets('zeigt Erklärung und Einträge mit Menge', (tester) async {
      await _pump(tester);
      expect(find.text('Vorrat'), findsOneWidget);
      expect(
        find.textContaining('Vorhandene Zutaten mindern den Einkaufsbedarf'),
        findsOneWidget,
      );
      expect(find.text('Mehl'), findsOneWidget);
      expect(find.text('1 kg'), findsOneWidget);
    });

    testWidgets('Leerzustand mit Hinweis', (tester) async {
      await _pump(tester, sample: false);
      expect(find.text('Dein Vorrat ist leer'), findsOneWidget);
      expect(
        find.textContaining(
          'Hier landet, was du auf der Einkaufsliste abhakst',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Vorhandene Zutaten mindern den Einkaufsbedarf'),
        findsOneWidget,
      );
    });

    testWidgets('hinzufügen: Name, Menge und Einheit; mindert den Bedarf', (
      tester,
    ) async {
      final (_, state) = await _pump(tester);
      expect(
        state.shopping.result.lines
            .firstWhere((l) => l.name == 'Tomaten')
            .quantity,
        const Quantity(400, 'g'),
      );

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(
        find.text('Wie in der Zutatenliste, z. B. „Mehl“'),
        findsOneWidget,
      );
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Tomaten');
      await tester.enterText(find.widgetWithText(TextField, 'Menge'), '1,5');
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('kg · Kilogramm').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pumpAndSettle();

      expect(find.text('Tomaten'), findsOneWidget);
      expect(find.text('1,5 kg'), findsOneWidget);
      expect(
        state.shopping.pantry.map((p) => p.name),
        containsAll(<String>['Mehl', 'Tomaten']),
      );
      // 1,5 kg Vorrat decken die 400 g Bedarf ganz: Tomaten stehen nicht mehr auf der Liste.
      expect(
        state.shopping.result.lines.any((l) => l.name == 'Tomaten'),
        isFalse,
      );
    });

    testWidgets('Menge ist Pflicht und muss größer als 0 sein; Name ebenso', (
      tester,
    ) async {
      final (_, state) = await _pump(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pump();
      expect(find.text('Bitte gib einen Namen ein.'), findsOneWidget);
      expect(
        find.text('Bitte gib eine Menge größer als 0 ein.'),
        findsOneWidget,
      );

      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Zucker');
      await tester.enterText(find.widgetWithText(TextField, 'Menge'), '0');
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pump();
      expect(
        find.text('Bitte gib eine Menge größer als 0 ein.'),
        findsOneWidget,
      );
      expect(state.shopping.pantry, hasLength(1));
    });

    testWidgets('bearbeiten ändert Name, Menge und Einheit', (tester) async {
      final (_, state) = await _pump(tester);
      await tester.tap(find.text('Mehl'));
      await tester.pumpAndSettle();
      expect(find.text('Vorrat bearbeiten'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Mehl'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Mehl'),
        'Weizenmehl',
      );
      await tester.enterText(find.widgetWithText(TextField, '1'), '500');
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('g · Gramm').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
      await tester.pumpAndSettle();

      expect(find.text('Weizenmehl'), findsOneWidget);
      expect(find.text('500 g'), findsOneWidget);
      final item = state.shopping.pantry.single;
      expect(item.id, 'pa1');
      expect(item.name, 'Weizenmehl');
      expect(item.quantity, const Quantity(500, 'g'));
    });

    testWidgets('löschen mit Rückgängig', (tester) async {
      final (_, state) = await _pump(tester);
      await tester.tap(find.byTooltip('Löschen: Mehl'));
      await tester.pumpAndSettle();
      expect(find.text('Mehl'), findsNothing);
      expect(find.text('Dein Vorrat ist leer'), findsOneWidget);
      expect(state.shopping.pantry, isEmpty);
      expect(find.text('„Mehl“ aus dem Vorrat entfernt.'), findsOneWidget);

      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(find.text('Mehl'), findsOneWidget);
      expect(state.shopping.pantry.single.quantity, const Quantity(1, 'kg'));
    });

    testWidgets('Vorrat gleicher Einheitengruppe wird umgerechnet (kg ↔ g)', (
      tester,
    ) async {
      final (_, state) = await _pump(tester);
      await state.shopping.savePantryItem(
        name: 'Nudeln',
        quantity: const Quantity(0.1, 'kg'),
      );
      final noodles = state.shopping.result.lines.firstWhere(
        (l) => l.name == 'Nudeln',
      );
      expect(noodles.quantity, const Quantity(150, 'g'));
    });

    testWidgets('Semantik und Touch-Ziele', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(find.bySemanticsLabel('Mehl, 1 kg'), findsOneWidget);
      for (final button in tester.widgetList<IconButton>(
        find.byType(IconButton),
      )) {
        expect(
          tester.getSize(find.byWidget(button)).shortestSide,
          greaterThanOrEqualTo(48),
        );
      }
      expect(
        tester.getSize(find.byType(FloatingActionButton)).height,
        greaterThanOrEqualTo(48),
      );
      handle.dispose();
    });

    testWidgets('gekaufte Einträge sind markiert, von Hand angelegte nicht', (
      tester,
    ) async {
      final (env, state) = await _pump(tester);
      expect(find.text('gekauft'), findsNothing);
      await env.store.shopping.savePantryItem(
        PantryItem(
          id: PantryItem.purchaseIdForAuto('2026-10-05', 'nudel|g'),
          name: 'Nudeln',
          quantity: const Quantity(250, 'g'),
        ),
      );
      await state.shopping.load();
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('pantry-bought')),
        findsOneWidget,
      );
      expect(find.text('gekauft'), findsOneWidget);
      expect(find.text('Nudeln'), findsOneWidget);
      expect(find.text('Mehl'), findsOneWidget);
    });

    testWidgets('Erklärung nennt den Weg Einkauf, Vorrat, Kochen', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        find.textContaining(
          'Was du auf der Einkaufsliste abhakst, landet automatisch hier',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('beim Kochen wird es wieder abgezogen'),
        findsOneWidget,
      );
    });

    testWidgets('Englisch', (tester) async {
      await _pump(tester, locale: const Locale('en'));
      expect(find.text('Pantry'), findsOneWidget);
      expect(
        find.textContaining('Ingredients you have reduce what you need to buy'),
        findsOneWidget,
      );
      expect(find.text('Add ingredient'), findsOneWidget);
    });

    testWidgets('keine Überläufe bei 360×640 und Textskalierung 1,3', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (_, state) = await _pump(tester, size: const Size(360, 640));
      await state.shopping.savePantryItem(
        name: 'Sehr lange Bezeichnung einer Zutat im Vorrat die umbrechen muss',
        quantity: const Quantity(1234.5, 'g'),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Leerzustand ohne Überlauf bei 360×640 und Textskalierung 1,3',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(tester, sample: false, size: const Size(360, 640));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Haltbarkeit', () {
    Key key(String value) => ValueKey<String>(value);

    Future<void> addDated(
      AppState state,
      String name,
      DateTime date, {
      double amount = 1,
      String unit = 'piece',
    }) => state.shopping.savePantryItem(
      name: name,
      quantity: Quantity(amount, unit),
      expiresOn: date,
    );

    PantryItem named(AppState state, String name) =>
        state.shopping.pantry.firstWhere((p) => p.name == name);

    testWidgets('ein Tipp auf „1 Woche“ setzt das Datum', (tester) async {
      final (_, state) = await _pump(tester);
      expect(find.text('Bald fällig'), findsNothing);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Joghurt');
      await tester.enterText(find.widgetWithText(TextField, 'Menge'), '2');
      expect(find.text('Haltbar bis (optional)'), findsOneWidget);
      await tester.ensureVisible(find.byKey(key('expiry-7')));
      await tester.tap(find.byKey(key('expiry-7')));
      await tester.pumpAndSettle();
      expect(find.text('haltbar bis 14. Okt. 2026'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pumpAndSettle();

      expect(named(state, 'Joghurt').expiresOn, DateTime(2026, 10, 14));
      expect(find.text('Bald fällig'), findsOneWidget);
      expect(find.text('noch 7 Tage'), findsOneWidget);
      expect(find.text('Weiterer Vorrat'), findsOneWidget);
      // Die Erklärung rückt nach unten.
      expect(
        tester.getTopLeft(find.textContaining('Hier steht, was du')).dy,
        greaterThan(tester.getTopLeft(find.text('Bald fällig')).dy),
      );
    });

    testWidgets('Datum lässt sich wieder entfernen', (tester) async {
      final (_, state) = await _pump(tester);
      await addDated(state, 'Joghurt', DateTime(2026, 11, 20));
      await tester.pumpAndSettle();
      expect(find.text('haltbar bis 20. Nov. 2026'), findsOneWidget);
      await tester.tap(find.text('Joghurt'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(key('expiry-none')));
      await tester.tap(find.byKey(key('expiry-none')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
      await tester.pumpAndSettle();
      expect(named(state, 'Joghurt').expiresOn, isNull);
    });

    testWidgets('Abgelaufenes wird erklärt und deckt keinen Bedarf', (
      tester,
    ) async {
      final (_, state) = await _pump(tester);
      await addDated(
        state,
        'Tomaten',
        DateTime(2026, 10, 6),
        amount: 1,
        unit: 'kg',
      );
      await tester.pumpAndSettle();
      expect(find.text('abgelaufen am 6. Okt. 2026'), findsOneWidget);
      expect(find.textContaining('Abgelaufenes zählt nicht'), findsOneWidget);
      expect(find.byKey(key('pantry-leftovers')), findsNothing);
      expect(
        state.shopping.result.lines
            .firstWhere((l) => l.name == 'Tomaten')
            .quantity,
        const Quantity(400, 'g'),
      );
    });

    testWidgets('Reste verwerten: passendes Rezept einplanen', (tester) async {
      final (env, state) = await _pump(tester);
      useValidSampleImages(env);
      await addDated(
        state,
        'Tomaten',
        DateTime(2026, 10, 9),
        amount: 600,
        unit: 'g',
      );
      await tester.pumpAndSettle();
      expect(find.text('noch 2 Tage'), findsOneWidget);
      expect(find.text('Reste verwerten'), findsOneWidget);
      expect(find.text('Pasta mit Tomatensoße'), findsOneWidget);
      expect(find.text('verbraucht Tomaten'), findsOneWidget);

      await addDated(state, 'Knoblauch', DateTime(2026, 10, 8), unit: 'clove');
      await state.plan.addEntry(
        date: DateTime(2026, 10, 8),
        slotId: 'lunch',
        recipeId: 'r-pasta',
        quantity: 1,
      );
      await tester.pumpAndSettle();
      // Der Knoblauch reicht gerade für das neue Essen.
      expect(find.text('Schon eingeplant: Knoblauch'), findsOneWidget);

      final before = state.plan.entries.length;
      await tester.tap(find.byKey(key('leftover-plan-r-pasta')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      final confirm = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(FilledButton),
      );
      await tester.ensureVisible(confirm.last);
      await tester.tap(confirm.last);
      await tester.pumpAndSettle();
      expect(state.plan.entries, hasLength(before + 1));
      // Heute eingeplant: 400 g verkocht, 200 g drohen weiter zu verfallen.
      expect(find.text('Reste verwerten'), findsOneWidget);
    });

    testWidgets('Rückgängig behält das Datum', (tester) async {
      final (_, state) = await _pump(tester, sample: false);
      await addDated(state, 'Sahne', DateTime(2026, 10, 8));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Löschen: Sahne'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(named(state, 'Sahne').expiresOn, DateTime(2026, 10, 8));
      expect(find.text('läuft morgen ab'), findsOneWidget);
    });

    testWidgets('keine Überläufe bei 360×640 und Textskalierung 1,3', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (_, state) = await _pump(tester, size: const Size(360, 640));
      await addDated(state, 'Tomaten', DateTime(2026, 10, 9), unit: 'kg');
      await addDated(
        state,
        'Sehr lange Bezeichnung einer Zutat die bald abläuft',
        DateTime(2026, 10, 1),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(key('expiry-30')));
      await tester.tap(find.byKey(key('expiry-30')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(key('expiry-date')));
      await tester.tap(find.byKey(key('expiry-date')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Vorschläge beim Eintippen', () {
    Future<void> openDialog(WidgetTester tester) async {
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
    }

    Future<void> typeName(WidgetTester tester, String text) async {
      await tester.enterText(find.widgetWithText(TextField, 'Name'), text);
      await tester.pumpAndSettle();
    }

    testWidgets('Zutat aus den Rezepten: Auswahl übernimmt Name und Einheit', (
      tester,
    ) async {
      final (_, state) = await _pump(tester);
      await openDialog(tester);
      await typeName(tester, 'Knob');
      expect(
        find.byKey(const ValueKey<String>('suggestion-Knoblauch')),
        findsOneWidget,
      );
      expect(find.text('Zutat'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('suggestion-Knoblauch')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('item-suggestions')),
        findsNothing,
      );
      expect(find.widgetWithText(TextField, 'Knoblauch'), findsOneWidget);
      // Die im Rezept übliche Einheit (Zehe) ist vorgewählt.
      expect(find.textContaining('Zehe'), findsWidgets);

      await tester.enterText(find.widgetWithText(TextField, 'Menge'), '3');
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pumpAndSettle();
      final saved = state.shopping.pantry.firstWhere(
        (p) => p.name == 'Knoblauch',
      );
      expect(saved.quantity, const Quantity(3, 'clove'));
    });

    testWidgets('Rezeptnamen und frühere Einträge werden mit Art angezeigt', (
      tester,
    ) async {
      await _pump(tester);
      await openDialog(tester);
      await typeName(tester, 'Pasta');
      expect(
        find.byKey(const ValueKey<String>('suggestion-Pasta mit Tomatensoße')),
        findsOneWidget,
      );
      expect(find.text('Rezept'), findsOneWidget);

      await typeName(tester, 'Meh');
      expect(
        find.byKey(const ValueKey<String>('suggestion-Mehl')),
        findsOneWidget,
      );
      expect(find.text('früher'), findsOneWidget);
    });

    testWidgets('ist der Name schon vollständig, erscheint keine Liste', (
      tester,
    ) async {
      await _pump(tester);
      await openDialog(tester);
      await typeName(tester, 'Mehl');
      expect(
        find.byKey(const ValueKey<String>('item-suggestions')),
        findsNothing,
      );
      await typeName(tester, 'xyz');
      expect(
        find.byKey(const ValueKey<String>('item-suggestions')),
        findsNothing,
      );
    });

    testWidgets(
      'selbst gewählte Einheit bleibt, auch wenn ein Vorschlag gewählt wird',
      (tester) async {
        final (_, state) = await _pump(tester);
        await openDialog(tester);
        await tester.tap(find.byType(DropdownButtonFormField<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('kg · Kilogramm').last);
        await tester.pumpAndSettle();
        await typeName(tester, 'Knob');
        await tester.tap(
          find.byKey(const ValueKey<String>('suggestion-Knoblauch')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.widgetWithText(TextField, 'Menge'), '2');
        await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
        await tester.pumpAndSettle();
        expect(
          state.shopping.pantry
              .firstWhere((p) => p.name == 'Knoblauch')
              .quantity,
          const Quantity(2, 'kg'),
        );
      },
    );

    testWidgets('Englisch: Beschriftungen der Vorschläge', (tester) async {
      await _pump(tester, locale: const Locale('en'));
      await openDialog(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Pasta');
      await tester.pumpAndSettle();
      expect(find.text('recipe'), findsOneWidget);
    });

    testWidgets('keine Überläufe bei 360×640 und Textskalierung 1,3', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(tester, size: const Size(360, 640));
      await openDialog(tester);
      await typeName(tester, 'Tom');
      expect(
        find.byKey(const ValueKey<String>('item-suggestions')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
