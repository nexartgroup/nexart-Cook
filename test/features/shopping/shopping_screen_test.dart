import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/core/week.dart';
import 'package:nexart_cook/data/services/bring_api.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/shopping/shopping_screen.dart';
import 'package:nexart_cook/features/shopping/shopping_widgets.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';

/// Großes Testfenster, damit alle Gruppen der (lazy gebauten) Liste sichtbar sind.
const Size _tall = Size(420, 1800);

Future<(TestEnv, AppState)> _pump(
  WidgetTester tester, {
  bool sample = true,
  Locale locale = const Locale('de'),
  Size size = _tall,
}) async {
  final env = sample ? await TestEnv.withSampleData() : await TestEnv.create();
  final state = await pumpScreen(
    tester,
    env,
    const ShoppingScreen(),
    locale: locale,
    size: size,
  );
  return (env, state);
}

ShoppingLine _line(AppState state, String name) =>
    state.shopping.result.lines.firstWhere((l) => l.name == name);

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

void main() {
  group('Einkaufsliste berechnen und anzeigen', () {
    testWidgets(
      'wird aus dem Wochenplan berechnet und nach Warengruppen sortiert',
      (tester) async {
        final (_, state) = await _pump(tester);

        expect(find.text('KW 41'), findsOneWidget);
        for (final name in <String>[
          'Obst & Gemüse',
          'Tiefkühl',
          'Trockenwaren',
          'Haushalt',
        ]) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
        // Reihenfolge wie im Katalog: Obst & Gemüse, Tiefkühl, Trockenwaren, Haushalt.
        expect(
          _top(tester, 'Obst & Gemüse'),
          lessThan(_top(tester, 'Tiefkühl')),
        );
        expect(
          _top(tester, 'Tiefkühl'),
          lessThan(_top(tester, 'Trockenwaren')),
        );
        expect(
          _top(tester, 'Trockenwaren'),
          lessThan(_top(tester, 'Haushalt')),
        );

        // Zutaten der Pasta mit Mengen; Nudeln liegen unter Trockenwaren.
        expect(find.text('Tomaten'), findsOneWidget);
        expect(find.text('400 g'), findsOneWidget);
        expect(find.text('Knoblauch'), findsOneWidget);
        expect(find.text('2 Zehen'), findsOneWidget);
        expect(find.text('Nudeln'), findsOneWidget);
        expect(
          _top(tester, 'Nudeln'),
          greaterThan(_top(tester, 'Trockenwaren')),
        );
        expect(state.shopping.result.lines, hasLength(5));
      },
    );

    testWidgets(
      'TK-Pizza: 2 Pizzen = 1 Packung, die 3. Pizza macht 2 Packungen',
      (tester) async {
        final (_, state) = await _pump(tester);
        expect(find.text('Pizza'), findsOneWidget);
        expect(find.text('1 Packung'), findsWidgets);
        expect(_line(state, 'Pizza').quantity, const Quantity(1, 'pack'));

        // Eine weitere Pizza am Mittwoch: insgesamt 3 Pizzen = 2 Packungen.
        await state.plan.addEntry(
          date: DateTime(2026, 10, 7),
          slotId: 'dinner',
          recipeId: 'pizza',
          quantity: 1,
        );
        await tester.pump();
        expect(_line(state, 'Pizza').quantity, const Quantity(2, 'pack'));
        expect(find.text('2 Packungen'), findsOneWidget);
      },
    );

    testWidgets(
      'Fortschritt zählt erledigte Artikel; offene stehen vor erledigten',
      (tester) async {
        final (_, state) = await _pump(tester);
        // Beispiel: Pizza ist bereits abgehakt.
        expect(find.text('1 von 5 erledigt'), findsOneWidget);

        await tester.tap(find.text('Knoblauch'));
        await tester.pump();
        await tester.pump();
        expect(find.text('2 von 5 erledigt'), findsOneWidget);
        // Erledigter Artikel rutscht hinter den offenen der Gruppe.
        expect(_top(tester, 'Tomaten'), lessThan(_top(tester, 'Knoblauch')));
        expect(_line(state, 'Knoblauch').checked, isTrue);
      },
    );

    testWidgets('Wochenwahl: vor, zurück und wie Wochenplan', (tester) async {
      final (_, state) = await _pump(tester);
      expect(find.text('Aktuelle Woche'), findsOneWidget);

      await tester.tap(find.byTooltip('Nächste Woche'));
      await tester.pump();
      expect(find.text('KW 42'), findsOneWidget);
      expect(find.text('Aktuelle Woche'), findsNothing);
      // In der nächsten Woche ist nichts geplant; nur manuelle Artikel bleiben.
      expect(find.text('Tomaten'), findsNothing);
      expect(find.text('Zahnpasta'), findsOneWidget);

      await tester.tap(find.byTooltip('Vorherige Woche'));
      await tester.tap(find.byTooltip('Vorherige Woche'));
      await tester.pump();
      expect(find.text('KW 40'), findsOneWidget);

      // Der Wochenplan steht auf der Folgewoche, "Wie Wochenplan" folgt ihm.
      state.plan.nextWeek();
      await tester.pump();
      await tester.tap(find.text('Wie Wochenplan'));
      await tester.pump();
      expect(state.shopping.targetWeek, state.plan.weekStart);
      expect(find.text('KW 42'), findsOneWidget);
      expect(
        find.textContaining('Reste aus früheren Mahlzeiten'),
        findsOneWidget,
      );
    });
  });

  group('Abhaken', () {
    testWidgets(
      'Tippen auf die Zeile hakt ab: durchgestrichen mit Haken, Semantik "erledigt"',
      (tester) async {
        final handle = tester.ensureSemantics();
        final (_, state) = await _pump(tester);
        expect(find.bySemanticsLabel('Tomaten 400 g, offen'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Pizza 1 Packung, erledigt'),
          findsOneWidget,
        );

        await tester.tap(find.text('Tomaten'));
        await tester.pump();
        await tester.pump();

        expect(
          find.bySemanticsLabel('Tomaten 400 g, erledigt'),
          findsOneWidget,
        );
        final text = tester.widget<Text>(find.text('Tomaten'));
        expect(text.style?.decoration, TextDecoration.lineThrough);
        final tile = find.ancestor(
          of: find.text('Tomaten'),
          matching: find.byType(ShoppingLineTile),
        );
        expect(
          tester
              .widget<Checkbox>(
                find.descendant(of: tile, matching: find.byType(Checkbox)),
              )
              .value,
          isTrue,
        );
        expect(_line(state, 'Tomaten').checked, isTrue);

        // Wieder antippen: offen, nicht mehr durchgestrichen.
        await tester.tap(find.text('Tomaten'));
        await tester.pump();
        await tester.pump();
        expect(
          tester.widget<Text>(find.text('Tomaten')).style?.decoration,
          isNot(TextDecoration.lineThrough),
        );
        expect(_line(state, 'Tomaten').checked, isFalse);
        handle.dispose();
      },
    );

    testWidgets(
      'Abhaken legt den Artikel im Vorrat ab, Wiederantippen nimmt ihn zurück',
      (tester) async {
        final (_, state) = await _pump(tester);
        expect(state.shopping.pantry.map((p) => p.name), <String>['Mehl']);

        await tester.tap(find.text('Tomaten'));
        await tester.pump();
        await tester.pump();
        final bought = state.shopping.pantry.firstWhere(
          (p) => p.name == 'Tomaten',
        );
        expect(bought.isPurchase, isTrue);
        expect(bought.quantity, const Quantity(400, 'g'));
        // Die Zeile bleibt abgehakt in der Liste stehen.
        expect(_line(state, 'Tomaten').checked, isTrue);

        await tester.tap(find.text('Tomaten'));
        await tester.pump();
        await tester.pump();
        expect(state.shopping.pantry.map((p) => p.name), <String>['Mehl']);
      },
    );

    testWidgets('Haken bleibt nach Neuaufbau (App-Neustart) erhalten', (
      tester,
    ) async {
      final (env, state) = await _pump(tester);
      await tester.tap(find.text('Tomaten'));
      await tester.pump();
      await tester.pump();
      expect(_line(state, 'Tomaten').checked, isTrue);

      // "Neustart": frische Controller aus demselben Speicher.
      final fresh = AppState(env.services);
      addTearDown(fresh.dispose);
      await fresh.bootstrap();
      expect(_line(fresh, 'Tomaten').checked, isTrue);
      expect(_line(fresh, 'Pizza').checked, isTrue);
      expect(_line(fresh, 'Knoblauch').checked, isFalse);
    });

    testWidgets('Haken gelten pro Woche', (tester) async {
      final (_, state) = await _pump(tester);
      await tester.tap(find.text('Tomaten'));
      await tester.pump();
      await tester.pump();
      final key = _line(state, 'Tomaten').key;
      state.shopping.nextWeek();
      state.shopping.previousWeek();
      expect(
        state.shopping.weekKey,
        dateKey(startOfWeek(DateTime(2026, 10, 7))),
      );
      expect(
        state.shopping.result.lines.firstWhere((l) => l.key == key).checked,
        isTrue,
      );
    });

    testWidgets('Menü: Alle Haken zurücksetzen und Abgehakte entfernen', (
      tester,
    ) async {
      final (_, state) = await _pump(tester);
      // Zahnpasta (manuell) abhaken, Pizza ist schon abgehakt.
      await tester.tap(find.text('Zahnpasta'));
      await tester.pump();
      await tester.pump();
      expect(state.shopping.result.lines.where((l) => l.checked), hasLength(2));

      await tester.tap(find.byTooltip('Mehr'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abgehakte entfernen'));
      await tester.pumpAndSettle();
      expect(find.text('Abgehakte Artikel entfernen?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Entfernen'));
      await tester.pumpAndSettle();

      // Der manuelle Artikel ist weg. Die gekaufte Pizza steht im Vorrat und
      // deckt den Bedarf: die Zeile kommt nicht als offen zurück.
      expect(find.text('Zahnpasta'), findsNothing);
      expect(state.shopping.manualItems, isEmpty);
      expect(
        state.shopping.result.lines.any((l) => l.name == 'Pizza'),
        isFalse,
      );
      expect(
        state.shopping.pantry.any((p) => p.name == 'Pizza' && p.isPurchase),
        isTrue,
      );

      await tester.tap(find.text('Tomaten'));
      await tester.pump();
      await tester.pump();
      expect(_line(state, 'Tomaten').checked, isTrue);
      await tester.tap(find.byTooltip('Mehr'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alle Haken zurücksetzen'));
      await tester.pumpAndSettle();
      expect(state.shopping.result.lines.any((l) => l.checked), isFalse);
      expect(find.text('0 von 3 erledigt'), findsOneWidget);
      // Zurückgesetzt heißt: nicht gekauft, also auch nicht im Vorrat.
      expect(state.shopping.pantry.any((p) => p.name == 'Tomaten'), isFalse);
    });
  });

  group('Manuelle Artikel', () {
    testWidgets('sind von automatischen unterscheidbar (Icon und Text)', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Manuell hinzugefügt'), findsOneWidget);
      expect(find.text('Aus dem Wochenplan'), findsNWidgets(4));
      expect(find.byIcon(Icons.edit_note), findsOneWidget);
      expect(find.byIcon(Icons.event_note_outlined), findsNWidgets(4));
    });

    testWidgets(
      'hinzufügen mit Menge, Einheit und automatisch vorgeschlagener Gruppe',
      (tester) async {
        final (_, state) = await _pump(tester);
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        expect(find.text('Artikel hinzufügen'), findsWidgets);

        // Leerer Name wird abgelehnt.
        await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
        await tester.pump();
        expect(find.text('Bitte gib einen Namen ein.'), findsOneWidget);

        await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Milch');
        await tester.pump();
        await tester.enterText(
          find.widgetWithText(TextField, 'Menge (optional)'),
          '1,5',
        );
        await tester.tap(find.byType(DropdownButtonFormField<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('l · Liter').last);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
        await tester.pumpAndSettle();

        expect(find.text('Milch'), findsOneWidget);
        expect(find.text('1,5 l'), findsOneWidget);
        expect(find.text('Milchprodukte & Eier'), findsOneWidget);
        final milk = _line(state, 'Milch');
        expect(milk.source, ShoppingSource.manual);
        expect(milk.categoryId, 'dairy');
        expect(milk.quantity, const Quantity(1.5, 'l'));
        expect(find.text('„Milch“ hinzugefügt.'), findsOneWidget);
      },
    );

    testWidgets('ungültige Menge wird mit verständlicher Meldung abgelehnt', (
      tester,
    ) async {
      final (_, state) = await _pump(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Brot');
      await tester.enterText(
        find.widgetWithText(TextField, 'Menge (optional)'),
        'abc',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pump();
      expect(find.textContaining('Zahl größer als 0'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Menge (optional)'),
        '0',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Hinzufügen'));
      await tester.pump();
      expect(find.textContaining('Zahl größer als 0'), findsOneWidget);
      expect(state.shopping.manualItems, hasLength(1));
    });

    testWidgets('bearbeiten über das Menü', (tester) async {
      final (_, state) = await _pump(tester);
      await tester.tap(find.byTooltip('Aktionen für Zahnpasta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bearbeiten'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Zahnpasta'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Zahnpasta'),
        'Zahncreme',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Menge (optional)'),
        '',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
      await tester.pumpAndSettle();

      expect(find.text('Zahnpasta'), findsNothing);
      expect(find.text('Zahncreme'), findsOneWidget);
      final item = state.shopping.manualItems.single;
      expect(item.name, 'Zahncreme');
      expect(item.quantity, isNull);
      expect(item.id, 'm1');
    });

    testWidgets(
      'löschen über das Menü, Rückgängig stellt den Artikel wieder her',
      (tester) async {
        final (_, state) = await _pump(tester);
        await tester.tap(find.byTooltip('Aktionen für Zahnpasta'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Löschen'));
        await tester.pumpAndSettle();
        expect(find.text('Zahnpasta'), findsNothing);
        expect(state.shopping.manualItems, isEmpty);
        expect(find.text('„Zahnpasta“ gelöscht.'), findsOneWidget);

        await tester.tap(find.text('Rückgängig'));
        await tester.pumpAndSettle();
        expect(find.text('Zahnpasta'), findsOneWidget);
        expect(state.shopping.manualItems.single.id, 'm1');
      },
    );

    testWidgets('löschen durch Wischen', (tester) async {
      final (_, state) = await _pump(tester);
      await tester.drag(find.text('Zahnpasta'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Zahnpasta'), findsNothing);
      expect(state.shopping.manualItems, isEmpty);
      expect(find.text('Rückgängig'), findsOneWidget);
    });

    testWidgets('automatische Artikel haben kein Bearbeiten-/Löschen-Menü', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.byTooltip('Aktionen für Tomaten'), findsNothing);
      expect(find.byTooltip('Aktionen für Zahnpasta'), findsOneWidget);
    });
  });

  group('Wochenwahl und Gruppen', () {
    testWidgets('"Wie Wochenplan" ist nur bei gleicher Woche ausgewählt', (
      tester,
    ) async {
      await _pump(tester);
      bool selected() =>
          tester.widget<FilterChip>(find.byType(FilterChip)).selected;
      expect(selected(), isTrue);

      await tester.tap(find.byTooltip('Nächste Woche'));
      await tester.pump();
      expect(selected(), isFalse);

      await tester.tap(find.byType(FilterChip));
      await tester.pump();
      expect(selected(), isTrue);
      expect(find.text('KW 41'), findsOneWidget);
    });

    testWidgets('Artikel einer gelöschten Gruppe erscheinen unter Sonstiges', (
      tester,
    ) async {
      final (_, state) = await _pump(tester);
      await state.shopping.addManual(
        name: 'Kerzen',
        categoryId: 'gibt-es-nicht',
      );
      await tester.pump();
      expect(find.text('Kerzen'), findsOneWidget);
      expect(find.text('Sonstiges'), findsOneWidget);
      expect(_top(tester, 'Kerzen'), greaterThan(_top(tester, 'Sonstiges')));
    });

    testWidgets(
      'Manuelle Artikel bieten Bearbeiten und Löschen als Screenreader-Aktionen',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _pump(tester);
        final manual = tester.getSemantics(
          find.bySemanticsLabel('Zahnpasta 1 Packung, offen'),
        );
        final auto = tester.getSemantics(
          find.bySemanticsLabel('Tomaten 400 g, offen'),
        );
        expect(manual.getSemanticsData().customSemanticsActionIds, isNotEmpty);
        expect(
          auto.getSemanticsData().customSemanticsActionIds,
          anyOf(isNull, isEmpty),
        );
        handle.dispose();
      },
    );
  });

  group('Vorrat', () {
    testWidgets('mindert den Einkaufsbedarf', (tester) async {
      final (_, state) = await _pump(tester);
      expect(_line(state, 'Tomaten').quantity, const Quantity(400, 'g'));

      await state.shopping.savePantryItem(
        name: 'Tomaten',
        quantity: const Quantity(150, 'g'),
      );
      await tester.pump();
      expect(find.text('250 g'), findsWidgets);
      expect(_line(state, 'Tomaten').quantity, const Quantity(250, 'g'));

      // Reicht der Vorrat ganz, verschwindet der Artikel.
      await state.shopping.savePantryItem(
        name: 'Nudeln',
        quantity: const Quantity(1, 'kg'),
      );
      await tester.pump();
      expect(find.text('Nudeln'), findsNothing);
      expect(
        state.shopping.result.lines.any((l) => l.name == 'Nudeln'),
        isFalse,
      );
    });

    testWidgets('Button "Vorrat verwalten" öffnet den Vorrat', (tester) async {
      await _pump(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Vorrat verwalten'));
      await tester.pumpAndSettle();
      expect(find.text('Vorrat'), findsOneWidget);
      expect(find.text('Mehl'), findsOneWidget);
    });
  });

  group('Teilen', () {
    testWidgets(
      'Teilen: Text enthält offene Artikel mit Überschriften, keine erledigten',
      (tester) async {
        final (env, _) = await _pump(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Teilen'));
        await tester.pumpAndSettle();

        expect(env.share.sharedTexts, hasLength(1));
        final text = env.share.sharedTexts.single;
        expect(text, startsWith('Einkaufsliste KW 41'));
        expect(
          text,
          contains('Obst & Gemüse\n- Knoblauch 2 Zehen\n- Tomaten 400 g'),
        );
        expect(text, contains('Trockenwaren\n- Nudeln 250 g'));
        expect(text, contains('Haushalt\n- Zahnpasta 1 Packung'));
        // Pizza ist abgehakt und deshalb nicht enthalten, auch nicht ihre Gruppe.
        expect(text, isNot(contains('Pizza')));
        expect(text, isNot(contains('Tiefkühl')));
      },
    );

    testWidgets(
      'Teilen nach Abhaken lässt den Artikel weg; alles erledigt: Hinweis',
      (tester) async {
        final (env, state) = await _pump(tester);
        await tester.tap(find.text('Tomaten'));
        await tester.pump();
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Teilen'));
        await tester.pumpAndSettle();
        expect(env.share.sharedTexts.single, isNot(contains('Tomaten')));

        for (final line
            in state.shopping.result.lines.where((l) => !l.checked).toList()) {
          await state.shopping.setChecked(line, checked: true);
        }
        await tester.pump();
        expect(find.textContaining('Alles erledigt'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Teilen'));
        await tester.pump();
        expect(env.share.sharedTexts, hasLength(1));
        expect(
          find.text('Es gibt nichts zu teilen: Alle Artikel sind erledigt.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Bring!-Übergabe', () {
    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(ValueKey<String>(key)));
      await tester.pumpAndSettle();
    }

    Future<void> login(
      WidgetTester tester, {
      String email = FakeBringApi.knownEmail,
      String password = FakeBringApi.knownPassword,
    }) async {
      await tester.enterText(find.byKey(const ValueKey('bring-email')), email);
      await tester.enterText(
        find.byKey(const ValueKey('bring-password')),
        password,
      );
      await tapKey(tester, 'bring-connect');
    }

    /// Verbunden mit gewählter Liste "Zuhause" (ohne gespeichertes Passwort,
    /// außer [remember]).
    Future<void> connectedState(
      WidgetTester tester,
      TestEnv env, {
      bool remember = false,
    }) async {
      final bring = env.state!.bring;
      await bring.connect(
        FakeBringApi.knownEmail,
        FakeBringApi.knownPassword,
        remember: remember,
      );
      await bring.selectList(env.bringApi.lists.first);
      await tester.pump();
    }

    Set<String> sent(TestEnv env, int call) => <String>{
      for (final e in env.bringApi.added[call].items) '${e.name}|${e.spec}',
    };

    testWidgets(
      'erste Übergabe: anmelden, Liste wählen, danach geht es sofort los',
      (tester) async {
        final (env, _) = await _pump(tester);
        await tapKey(tester, 'shopping-bring');
        expect(find.text('Mit Bring! verbinden'), findsOneWidget);
        // "Verbunden bleiben" ist vorausgewählt.
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(const ValueKey('bring-remember')),
              )
              .value,
          isTrue,
        );

        // Leere Felder werden nicht abgeschickt.
        await tapKey(tester, 'bring-connect');
        expect(find.text('Bitte ausfüllen.'), findsNWidgets(2));
        expect(env.bringApi.logins, 0);

        // Falsches Passwort: verständliche Meldung, Dialog bleibt offen.
        await login(tester, password: 'falsch');
        expect(find.byKey(const ValueKey('bring-error')), findsOneWidget);
        expect(
          find.textContaining('E-Mail oder Passwort stimmen nicht'),
          findsOneWidget,
        );
        expect(find.text('Mit Bring! verbinden'), findsOneWidget);

        // Richtig angemeldet: Listen des Kontos zur Auswahl.
        await login(tester);
        expect(find.text('Bring!-Liste wählen'), findsOneWidget);
        expect(find.text('Zuhause'), findsOneWidget);
        expect(find.text('Party'), findsOneWidget);
        expect(env.bringApi.added, isEmpty);

        // Nach der Listenwahl wird ohne weitere Rückfrage gesendet.
        await tapKey(tester, 'bring-list-l-home');
        expect(env.bringApi.added, hasLength(1));
        expect(env.bringApi.added.single.listUuid, 'l-home');
        expect(
          sent(env, 0),
          containsAll(<String>[
            'Knoblauch|2 Zehen',
            'Tomaten|400 g',
            'Nudeln|250 g',
            'Zahnpasta|1 Packung',
          ]),
        );
        // Erledigte Artikel (Pizza) gehen nicht mit.
        expect(sent(env, 0).any((e) => e.startsWith('Pizza')), isFalse);
        expect(
          find.text('4 Artikel an Bring! gesendet („Zuhause“).'),
          findsOneWidget,
        );
        expect(env.bringStore.account!.hasPassword, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ohne Haken bei "Verbunden bleiben" wird kein Passwort gespeichert',
      (tester) async {
        final (env, _) = await _pump(tester);
        await tapKey(tester, 'shopping-bring');
        await tapKey(tester, 'bring-remember');
        await login(tester);
        await tapKey(tester, 'bring-list-l-home');
        expect(env.bringApi.added, hasLength(1));
        expect(env.bringStore.account!.hasPassword, isFalse);
        expect(env.state!.bring.hasStoredPassword, isFalse);
      },
    );

    testWidgets(
      'hat das Konto nur eine Liste, wird sie ohne Auswahl genommen',
      (tester) async {
        final (env, _) = await _pump(tester);
        env.bringApi.lists = const <BringList>[
          BringList(uuid: 'l-solo', name: 'Einzige'),
        ];
        await tapKey(tester, 'shopping-bring');
        await login(tester);
        expect(find.text('Bring!-Liste wählen'), findsNothing);
        expect(env.bringApi.added.single.listUuid, 'l-solo');
        expect(
          find.text('4 Artikel an Bring! gesendet („Einzige“).'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'bereits verbunden: ein Tipp sendet sofort, Liste lässt sich ändern',
      (tester) async {
        final (env, _) = await _pump(tester);
        await connectedState(tester, env);
        await tapKey(tester, 'shopping-bring');
        // Kein Anmelde- und kein Bestätigungsdialog: es wurde direkt gesendet.
        expect(find.text('Mit Bring! verbinden'), findsNothing);
        expect(env.bringApi.added.single.listUuid, 'l-home');
        expect(
          find.text('4 Artikel an Bring! gesendet („Zuhause“).'),
          findsOneWidget,
        );

        // Über die Meldung lässt sich die Liste für die nächste Übergabe ändern.
        await tester.tap(find.text('Liste ändern'));
        await tester.pumpAndSettle();
        expect(find.text('Bring!-Liste wählen'), findsOneWidget);
        await tapKey(tester, 'bring-list-l-party');
        expect(env.state!.bring.listName, 'Party');
        expect(
          env.bringApi.added,
          hasLength(1),
          reason: 'Ändern sendet nichts',
        );

        await tapKey(tester, 'shopping-bring');
        expect(env.bringApi.added, hasLength(2));
        expect(env.bringApi.added.last.listUuid, 'l-party');
      },
    );

    testWidgets('kein Netz: verständliche Meldung, Teilen als Ausweg', (
      tester,
    ) async {
      final (env, _) = await _pump(tester);
      await connectedState(tester, env);
      env.bringApi.failNext = const BringException(BringError.offline);
      await tapKey(tester, 'shopping-bring');

      expect(find.text('Senden an Bring! fehlgeschlagen'), findsOneWidget);
      expect(find.textContaining('Keine Internetverbindung'), findsOneWidget);
      expect(env.bringApi.added, isEmpty);
      expect(env.state!.bring.isConnected, isTrue);

      await tapKey(tester, 'bring-share-instead');
      expect(env.share.sharedTexts, hasLength(1));
      expect(env.share.sharedTexts.single, contains('Tomaten 400 g'));
    });

    testWidgets(
      'lehnt Bring! die Anfrage ab, nennt die Meldung den Fehlercode',
      (tester) async {
        final (env, _) = await _pump(tester);
        await connectedState(tester, env);
        env.bringApi.failNext = const BringException(
          BringError.unexpectedResponse,
          statusCode: 400,
        );
        await tapKey(tester, 'shopping-bring');
        expect(find.text('Senden an Bring! fehlgeschlagen'), findsOneWidget);
        expect(find.textContaining('Fehlercode 400'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('bring-share-instead')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'abgelaufene Anmeldung mit gespeichertem Passwort: still erneuert, kein Dialog',
      (tester) async {
        final (env, _) = await _pump(tester);
        await connectedState(tester, env, remember: true);
        env.bringApi
          ..invalidateAccessToken()
          ..refreshRejected = true;
        await tapKey(tester, 'shopping-bring');

        expect(find.text('Mit Bring! verbinden'), findsNothing);
        expect(env.bringApi.added.single.listUuid, 'l-home');
        expect(env.bringApi.logins, 2, reason: 'zweite Anmeldung lief still');
        expect(
          find.text('4 Artikel an Bring! gesendet („Zuhause“).'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'abgelaufene Anmeldung ohne Passwort: neu anmelden, Liste bleibt, dann gesendet',
      (tester) async {
        final (env, _) = await _pump(tester);
        await connectedState(tester, env);
        env.bringApi
          ..invalidateAccessToken()
          ..refreshRejected = true;
        await tapKey(tester, 'shopping-bring');

        // Anmeldedialog mit Hinweis und vorausgefüllter E-Mail.
        expect(find.text('Mit Bring! verbinden'), findsOneWidget);
        expect(find.textContaining('abgelaufen'), findsOneWidget);
        expect(
          tester
              .widget<TextFormField>(find.byKey(const ValueKey('bring-email')))
              .controller!
              .text,
          FakeBringApi.knownEmail,
        );
        env.bringApi.refreshRejected = false;
        await tester.enterText(
          find.byKey(const ValueKey('bring-password')),
          FakeBringApi.knownPassword,
        );
        await tapKey(tester, 'bring-connect');

        // Die gewählte Liste ist noch da: es wird direkt gesendet.
        expect(find.text('Bring!-Liste wählen'), findsNothing);
        expect(env.bringApi.added.single.listUuid, 'l-home');
      },
    );

    testWidgets('Anmeldung abbrechen beendet den Ablauf ohne Senden', (
      tester,
    ) async {
      final (env, _) = await _pump(tester);
      await tapKey(tester, 'shopping-bring');
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(find.text('Mit Bring! verbinden'), findsNothing);
      expect(env.bringApi.added, isEmpty);
      expect(env.state!.bring.isConnected, isFalse);
    });

    testWidgets('alles erledigt: nichts zu senden, kein Dialog', (
      tester,
    ) async {
      final (env, state) = await _pump(tester);
      for (final line
          in state.shopping.result.lines.where((l) => !l.checked).toList()) {
        await state.shopping.setChecked(line, checked: true);
      }
      await tester.pump();
      await connectedState(tester, env);
      await tester.tap(find.byKey(const ValueKey('shopping-bring')));
      await tester.pump();
      expect(
        find.text('Es gibt nichts zu teilen: Alle Artikel sind erledigt.'),
        findsOneWidget,
      );
      expect(env.bringApi.added, isEmpty);
    });
  });

  group('Leerzustand', () {
    testWidgets(
      'ohne Plan: Hinweis, manuelle Artikel möglich, keine Teilen-Buttons',
      (tester) async {
        final (_, state) = await _pump(tester, sample: false);
        expect(find.text('Nichts zu kaufen'), findsOneWidget);
        expect(
          find.textContaining('Plane Mahlzeiten im Wochenplan'),
          findsOneWidget,
        );
        expect(find.textContaining('eigene Artikel von Hand'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Teilen'), findsNothing);
        expect(
          find.widgetWithText(OutlinedButton, 'Vorrat verwalten'),
          findsOneWidget,
        );

        await state.shopping.addManual(name: 'Zeitung', categoryId: 'other');
        await tester.pump();
        expect(find.text('Nichts zu kaufen'), findsNothing);
        expect(find.text('Zeitung'), findsOneWidget);
        expect(find.text('Sonstiges'), findsOneWidget);
      },
    );
  });

  group('Englisch und Darstellung', () {
    testWidgets('Englisch: Überschriften, Beschriftungen und Teilen-Text', (
      tester,
    ) async {
      final (env, _) = await _pump(tester, locale: const Locale('en'));
      expect(find.text('Fruit & Vegetables'), findsOneWidget);
      expect(find.text('Week 41'), findsOneWidget);
      expect(find.text('1 of 5 done'), findsOneWidget);
      expect(find.text('Added by hand'), findsOneWidget);
      expect(find.text('2 cloves'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Share'));
      await tester.pumpAndSettle();
      expect(env.share.sharedTexts.single, startsWith('Shopping list Week 41'));
      // Rezeptdaten sind deutsch; Format der Zeilen bleibt "- Name Menge".
      expect(env.share.sharedTexts.single, contains('- Tomaten 400 g'));
    });

    testWidgets(
      'keine Überläufe im dunklen Theme bei 360×640 und Textskalierung 1,3',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final env = await TestEnv.withSampleData();
        await pumpScreen(
          tester,
          env,
          const ShoppingScreen(),
          themeMode: ThemeMode.dark,
          size: const Size(360, 640),
        );
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView), const Offset(0, -800));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('keine Überläufe bei 360×640 und Textskalierung 1,3', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pump(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Dialog bei kleinem Display.
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Leerzustand ohne Überlauf bei 360×640 und Textskalierung 1,3',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(tester, sample: false, size: const Size(360, 640));
        expect(tester.takeException(), isNull);
        expect(find.text('Nichts zu kaufen'), findsOneWidget);
      },
    );

    testWidgets(
      'Touch-Ziele der Zeilen und Schaltflächen sind mindestens 48 dp hoch',
      (tester) async {
        await _pump(tester);
        for (final label in <String>['Tomaten', 'Zahnpasta', 'Pizza']) {
          final tile = find.ancestor(
            of: find.text(label),
            matching: find.byType(ShoppingLineTile),
          );
          expect(
            tester.getSize(tile).height,
            greaterThanOrEqualTo(48),
            reason: label,
          );
        }
        expect(
          tester.getSize(find.byType(FloatingActionButton)).height,
          greaterThanOrEqualTo(48),
        );
        for (final button in tester.widgetList<IconButton>(
          find.byType(IconButton),
        )) {
          final size = tester.getSize(find.byWidget(button));
          expect(
            size.shortestSide,
            greaterThanOrEqualTo(48),
            reason: '${button.tooltip}',
          );
        }
        final menu = find.byTooltip('Aktionen für Zahnpasta');
        expect(menu, findsOneWidget);
        expect(
          tester
              .getSize(
                find.ancestor(
                  of: menu,
                  matching: find.byType(PopupMenuButton<ManualItemAction>),
                ),
              )
              .shortestSide,
          greaterThanOrEqualTo(48),
        );
      },
    );
  });
}
