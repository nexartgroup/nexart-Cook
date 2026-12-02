import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/week.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';

import '../../support/builders.dart';
import 'plan_test_support.dart';

Finder _key(String key) => find.byKey(ValueKey<String>(key));

Finder _inKey(String key, Finder matching) =>
    find.descendant(of: _key(key), matching: matching);

void main() {
  group('Woche und Kopf', () {
    testWidgets(
      'Die Woche beginnt am Montag: sieben Tageskarten Montag bis Sonntag',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        final plan = env.state!.plan;

        expect(plan.daysOfWeek.first.weekday, DateTime.monday);
        expect(plan.weekStart, DateTime(2026, 10, 5));
        final order = <double>[];
        for (final day in plan.daysOfWeek) {
          final card = _key('day-card-${dateKey(day)}');
          expect(card, findsOneWidget, reason: dateKey(day));
          order.add(tester.getTopLeft(card).dy);
        }
        expect(order, orderedEquals(<double>[...order]..sort()));
        expect(order.toSet().length, 7);
        for (final name in <String>[
          'Montag',
          'Dienstag',
          'Mittwoch',
          'Donnerstag',
          'Freitag',
          'Samstag',
          'Sonntag',
        ]) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
        // Montag steht vor Dienstag, Sonntag zuletzt.
        expect(
          tester.getTopLeft(find.text('Montag')).dy,
          lessThan(tester.getTopLeft(find.text('Dienstag')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Sonntag')).dy,
          greaterThan(tester.getTopLeft(find.text('Samstag')).dy),
        );
      },
    );

    testWidgets('Der Kopf zeigt Kalenderwoche und Datumsbereich (Deutsch)', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      expect(find.text('KW 41 · 5.–11. Okt. 2026'), findsOneWidget);
      expect(_key('plan-week-relative'), findsOneWidget);
      expect(
        tester.widget<Text>(_key('plan-week-relative')).data,
        'Aktuelle Woche',
      );
      expect(find.text('2 von 21 Mahlzeiten geplant'), findsOneWidget);
    });

    testWidgets('Der Kopf zeigt Kalenderwoche und Datumsbereich (Englisch)', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env, locale: const Locale('en'));
      expect(find.text('Week 41 · Oct 5–11, 2026'), findsOneWidget);
      expect(find.text('Monday'), findsOneWidget);
      expect(find.text('Dinner'), findsWidgets);
      expect(find.text('2 of 21 meals planned'), findsOneWidget);
      expect(find.text('add'), findsWidgets);
    });

    testWidgets(
      'Datumsbereiche über Monats- und Jahreswechsel werden richtig formatiert',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        final plan = env.state!.plan;
        plan.goToWeekOf(DateTime(2026, 9, 30));
        await tester.pump();
        expect(find.text('KW 40 · 28. Sept.–4. Okt. 2026'), findsOneWidget);
        plan.goToWeekOf(DateTime(2026, 12, 30));
        await tester.pump();
        expect(find.text('KW 53 · 28. Dez. 2026–3. Jan. 2027'), findsOneWidget);
      },
    );

    testWidgets('Wochenwechsel: vor, zurück und Heute', (tester) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      final plan = env.state!.plan;

      await tester.tap(_key('plan-next-week'));
      await tester.pump();
      expect(find.text('KW 42 · 12.–18. Okt. 2026'), findsOneWidget);
      expect(plan.weekStart, DateTime(2026, 10, 12));
      expect(_key('day-card-2026-10-12'), findsOneWidget);
      expect(_key('day-card-2026-10-05'), findsNothing);

      await tester.tap(_key('plan-previous-week'));
      await tester.pump();
      await tester.tap(_key('plan-previous-week'));
      await tester.pump();
      expect(find.text('KW 40 · 28. Sept.–4. Okt. 2026'), findsOneWidget);
      expect(plan.weekOffset, -1);

      await tester.tap(_key('plan-today'));
      await tester.pump();
      expect(find.text('KW 41 · 5.–11. Okt. 2026'), findsOneWidget);
      expect(plan.isCurrentWeek, isTrue);
      // In der aktuellen Woche gibt es den Heute-Knopf nicht mehr.
      expect(_key('plan-today'), findsNothing);
    });

    testWidgets(
      'Weiter in die Zukunft: nächste und weitere Wochen sind planbar',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        for (var i = 0; i < 5; i++) {
          await tester.tap(_key('plan-next-week'));
          await tester.pump();
        }
        final plan = env.state!.plan;
        expect(plan.weekOffset, 5);
        expect(
          tester.widget<Text>(_key('plan-week-relative')).data,
          'In 5 Wochen',
        );
        expect(find.text('hinzufügen'), findsNWidgets(21));
      },
    );

    testWidgets('Direkte Wochenwahl über die Wochenliste', (tester) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      await tester.tap(_key('plan-week-title'));
      await tester.pumpAndSettle();
      expect(find.text('Woche wählen'), findsOneWidget);
      // Die aktuelle Woche ist markiert und mit "2 von 21" beschriftet.
      expect(
        find.descendant(
          of: _key('week-item-2026-10-05'),
          matching: find.textContaining('2 von 21 geplant'),
        ),
        findsOneWidget,
      );

      await tester.tap(_key('week-item-2026-11-02'));
      await tester.pumpAndSettle();
      expect(env.state!.plan.weekStart, DateTime(2026, 11, 2));
      expect(find.text('KW 45 · 2.–8. Nov. 2026'), findsOneWidget);
      expect(find.text('Woche wählen'), findsNothing);
    });

    testWidgets('Direkte Wochenwahl über den Kalender (beliebiges Datum)', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      await tester.tap(_key('plan-week-title'));
      await tester.pumpAndSettle();
      await tester.tap(_key('week-picker-calendar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('21'));
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      // Der 21.10.2026 ist ein Mittwoch; die Woche beginnt am 19.10.
      expect(env.state!.plan.weekStart, DateTime(2026, 10, 19));
      expect(find.text('KW 43 · 19.–25. Okt. 2026'), findsOneWidget);
    });

    testWidgets('Hinweis, wenn nicht die aktuelle Woche angezeigt wird', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      expect(_key('plan-not-current-hint'), findsNothing);

      await tester.tap(_key('plan-next-week'));
      await tester.pump();
      expect(
        find.textContaining(
          'Du siehst nicht die aktuelle Woche (Nächste Woche)',
        ),
        findsOneWidget,
      );

      await tester.tap(_key('plan-go-current'));
      await tester.pump();
      expect(_key('plan-not-current-hint'), findsNothing);
      expect(env.state!.plan.isCurrentWeek, isTrue);
    });
  });

  group('Unvollständige Wochen und Leerzustand', () {
    testWidgets(
      'Eine unvollständige Woche ist erlaubt: leere Slots zeigen "hinzufügen"',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        // 2 von 21 Mahlzeiten sind geplant, 19 Slots sind leer.
        expect(find.text('hinzufügen'), findsNWidgets(19));
        expect(find.text('2 von 21 Mahlzeiten geplant'), findsOneWidget);
        // Keine Pflicht, keine Fehlermeldung.
        expect(_key('plan-empty'), findsNothing);
      },
    );

    testWidgets(
      'Ganz leerer Plan: freundlicher Hinweis und alle Slots antippbar',
      (tester) async {
        final env = await envWithHousehold();
        await pumpPlan(tester, env);
        expect(find.text('Dein Wochenplan ist noch leer'), findsOneWidget);
        expect(
          find.textContaining('auch eine unvollständige Woche'),
          findsOneWidget,
        );
        expect(find.text('0 von 21 Mahlzeiten geplant'), findsOneWidget);
        expect(find.text('hinzufügen'), findsNWidgets(21));
      },
    );

    testWidgets(
      'Leere Folgewoche bei vorhandenem Plan zeigt einen eigenen Hinweis',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        await tester.tap(_key('plan-next-week'));
        await tester.pump();
        expect(
          find.text('In dieser Woche ist noch nichts geplant'),
          findsOneWidget,
        );
        expect(find.text('Dein Wochenplan ist noch leer'), findsNothing);
      },
    );
  });

  group('Tageskarten und Mahlzeiten', () {
    testWidgets('Der heutige Tag ist mit Text und Symbol hervorgehoben', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      final today = _key('day-card-2026-10-07');
      expect(
        find.descendant(of: today, matching: find.text('Heute')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: today, matching: find.byIcon(Icons.today)),
        findsOneWidget,
      );
      // Andere Tage haben weder Text noch Symbol.
      expect(
        find.descendant(
          of: _key('day-card-2026-10-06'),
          matching: find.text('Heute'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: _key('day-card-2026-10-06'),
          matching: find.byIcon(Icons.today),
        ),
        findsNothing,
      );
    });

    testWidgets(
      'Belegter Slot zeigt Rezept, Menge in Rezepteinheit, Personen und Vorrats-Hinweis',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        final monday = _key('entry-e1');
        expect(
          find.descendant(
            of: monday,
            matching: find.text('Pasta mit Tomatensoße'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: monday, matching: find.text('2 Portionen')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: monday, matching: find.text('neu einkaufen')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: monday,
            matching: find.byIcon(Icons.shopping_cart_outlined),
          ),
          findsOneWidget,
        );
        // Zwei Personen = zwei Avatare (Initialen oder Bild).
        expect(
          find.descendant(of: monday, matching: find.byType(CircleAvatar)),
          findsNWidgets(2),
        );
        // Dienstag: TK-Pizza, 2 Stück je Packung.
        final tuesday = _key('entry-e2');
        expect(
          find.descendant(of: tuesday, matching: find.text('TK-Pizza')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: tuesday, matching: find.text('2 Stück')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'TK-Pizza: erste Pizza "neu einkaufen", zweite Pizza "aus Vorrat"',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry(
              't1',
              wednesday,
              'lunch',
              'pizza',
              1,
              persons: <String>['p1'],
            ),
            entry(
              't2',
              wednesday,
              'dinner',
              'pizza',
              1,
              persons: <String>['p2'],
            ),
          ],
        );
        await pumpPlan(tester, env);
        expect(_inKey('entry-t1', find.text('neu einkaufen')), findsOneWidget);
        expect(_inKey('entry-t1', find.text('aus Vorrat')), findsNothing);
        expect(_inKey('entry-t2', find.text('aus Vorrat')), findsOneWidget);
        expect(_inKey('entry-t2', find.text('neu einkaufen')), findsNothing);
        expect(
          _inKey('entry-t2', find.byIcon(Icons.inventory_2_outlined)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Reicht der Vorrat nur teilweise, steht "teils aus Vorrat" dabei',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry('t1', wednesday, 'lunch', 'pizza', 1),
            entry('t2', thursday, 'lunch', 'pizza', 2),
          ],
        );
        await pumpPlan(tester, env);
        expect(_inKey('entry-t1', find.text('neu einkaufen')), findsOneWidget);
        expect(
          _inKey('entry-t2', find.text('teils aus Vorrat')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Der Hinweis folgt Änderungen am Plan sofort (Vorrat wird fortgeschrieben)',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry('t1', wednesday, 'lunch', 'pizza', 1),
            entry('t2', wednesday, 'dinner', 'pizza', 1),
          ],
        );
        await pumpPlan(tester, env);
        expect(_inKey('entry-t2', find.text('aus Vorrat')), findsOneWidget);
        // Die erste Pizza wird gelöscht: die zweite muss jetzt eingekauft werden.
        await env.state!.plan.removeEntry('t1');
        await tester.pump();
        expect(_inKey('entry-t2', find.text('neu einkaufen')), findsOneWidget);
      },
    );

    testWidgets('Mehrere Rezepte in einer Mahlzeit stehen untereinander', (
      tester,
    ) async {
      final env = await envWithHousehold(
        entries: <PlannedMealEntry>[
          entry(
            'm1',
            tuesday,
            'dinner',
            'r-pasta',
            1,
            persons: <String>['p1'],
            position: 0,
          ),
          entry(
            'm2',
            tuesday,
            'dinner',
            'r-fries',
            1,
            persons: <String>['p2'],
            position: 1,
          ),
        ],
      );
      await pumpPlan(tester, env);
      expect(
        _inKey('entry-m1', find.text('Pasta mit Tomatensoße')),
        findsOneWidget,
      );
      expect(_inKey('entry-m2', find.text('Pommes')), findsOneWidget);
      expect(
        tester.getTopLeft(_key('entry-m1')).dy,
        lessThan(tester.getTopLeft(_key('entry-m2')).dy),
      );
      // Es ist trotzdem nur eine geplante Mahlzeit.
      expect(find.text('1 von 21 Mahlzeiten geplant'), findsOneWidget);
    });

    testWidgets(
      'Leerer Slot: Tippen öffnet die Rezeptauswahl und plant mit Standardwerten ein',
      (tester) async {
        final env = await envWithHousehold();
        final picker = FakePicker(<Recipe?>[pastaRecipe()]);
        await pumpPlan(tester, env, picker: picker);
        final plan = env.state!.plan;

        await tester.tap(_key('slot-add-2026-10-07-lunch'));
        await tester.pumpAndSettle();

        expect(picker.calls, 1);
        expect(picker.lastPersons!.map((p) => p.name), <String>['Anna', 'Ben']);
        expect(picker.lastTitle, 'Rezept für Mittag wählen');
        // Vor dem Einplanen fragt die App nach der Menge.
        expect(find.text('Wie viel einplanen?'), findsOneWidget);
        expect(plan.entriesFor(wednesday, 'lunch'), isEmpty);
        await confirmQuantity(tester);
        final added = plan.entriesFor(wednesday, 'lunch').single;
        expect(added.recipeId, 'r-pasta');
        // Eine Einheit je aktiver Person (Cora ist inaktiv).
        expect(added.quantity, 2);
        expect(added.personIds, <String>['p1', 'p2']);
        expect(
          find.textContaining(
            '„Pasta mit Tomatensoße“ geplant: Mittwoch 7. Oktober, Mittag.',
          ),
          findsOneWidget,
        );
        expect(
          _inKey('entry-${added.id}', find.text('2 Portionen')),
          findsOneWidget,
        );

        // Rückgängig nimmt den Eintrag wieder heraus.
        await tester.tap(find.text('Rückgängig'));
        await tester.pumpAndSettle();
        expect(plan.entriesFor(wednesday, 'lunch'), isEmpty);
        expect(find.text('hinzufügen'), findsNWidgets(21));
      },
    );

    testWidgets(
      'Bricht der Benutzer die Rezeptauswahl ab, bleibt der Plan unverändert',
      (tester) async {
        final env = await envWithHousehold();
        final picker = FakePicker();
        await pumpPlan(tester, env, picker: picker);
        await tester.tap(_key('slot-add-2026-10-07-lunch'));
        await tester.pumpAndSettle();
        expect(picker.calls, 1);
        expect(env.state!.plan.entries, isEmpty);
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets('Im belegten Slot fügt "+" ein weiteres Rezept hinzu', (
      tester,
    ) async {
      final env = await envWithHousehold(
        entries: <PlannedMealEntry>[
          entry(
            'm1',
            tuesday,
            'dinner',
            'r-pasta',
            2,
            persons: <String>['p1', 'p2'],
          ),
        ],
      );
      final picker = FakePicker(<Recipe?>[fries()]);
      await pumpPlan(tester, env, picker: picker);
      await tester.tap(
        find.byTooltip('Weiteres Rezept für Abendbrot hinzufügen'),
      );
      await tester.pumpAndSettle();
      await confirmQuantity(tester);
      final entries = env.state!.plan.entriesFor(tuesday, 'dinner');
      expect(entries.map((e) => e.recipeId), <String>['r-pasta', 'r-fries']);
      expect(find.text('Pommes'), findsOneWidget);
    });

    testWidgets('Fehler beim Speichern zeigen eine verständliche Meldung', (
      tester,
    ) async {
      final env = await envWithHousehold();
      final picker = FakePicker(<Recipe?>[pastaRecipe()]);
      await pumpPlan(tester, env, picker: picker);
      env.store.failWith = Exception('SQLITE_IOERR 10: kaputt');
      await tester.tap(_key('slot-add-2026-10-07-lunch'));
      await tester.pumpAndSettle();
      await confirmQuantity(tester);
      expect(find.textContaining('SQLITE'), findsNothing);
      expect(find.textContaining('Etwas ist schiefgelaufen'), findsOneWidget);
      env.store.failWith = null;
    });
  });

  group('Kopieren in die Folgewoche', () {
    testWidgets('Woche kopieren mit Bestätigung, SnackBar und "Ansehen"', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      final plan = env.state!.plan;

      await tester.tap(_key('plan-menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Woche in nächste Woche kopieren'));
      await tester.pumpAndSettle();
      expect(find.text('Woche kopieren?'), findsOneWidget);
      expect(
        find.textContaining('2 Einträge aus 5.–11. Okt. 2026'),
        findsOneWidget,
      );
      expect(find.textContaining('(12.–18. Okt. 2026)'), findsOneWidget);
      // Noch nichts kopiert.
      expect(plan.entries.length, 2);

      await tester.tap(find.text('Kopieren'));
      await tester.pumpAndSettle();
      expect(plan.entries.length, 4);
      final copies = plan.entries
          .where((e) => e.date.isAfter(DateTime(2026, 10, 11)))
          .toList();
      expect(
        copies.map((e) => dateKey(e.date)),
        unorderedEquals(<String>['2026-10-12', '2026-10-13']),
      );
      expect(
        copies.map((e) => e.recipeId),
        unorderedEquals(<String>['r-pasta', 'pizza']),
      );
      expect(
        copies.firstWhere((e) => e.recipeId == 'r-pasta').personIds,
        <String>['p1', 'p2'],
      );
      expect(
        find.text('2 Einträge in die nächste Woche kopiert.'),
        findsOneWidget,
      );
      // Die angezeigte Woche bleibt, bis man "Ansehen" tippt.
      expect(plan.weekOffset, 0);

      await tester.tap(find.text('Ansehen'));
      await tester.pumpAndSettle();
      expect(plan.weekStart, DateTime(2026, 10, 12));
      expect(find.text('KW 42 · 12.–18. Okt. 2026'), findsOneWidget);
      expect(find.text('2 von 21 Mahlzeiten geplant'), findsOneWidget);
      expect(find.text('Pasta mit Tomatensoße'), findsOneWidget);
    });

    testWidgets('Abbrechen kopiert nichts', (tester) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      await tester.tap(_key('plan-menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Woche in nächste Woche kopieren'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(env.state!.plan.entries.length, 2);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('Eine leere Woche lässt sich nicht kopieren und sagt warum', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      await tester.tap(_key('plan-next-week'));
      await tester.pump();
      await tester.tap(_key('plan-menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Woche in nächste Woche kopieren'));
      await tester.pumpAndSettle();
      expect(find.text('Woche kopieren?'), findsNothing);
      expect(
        find.textContaining('nichts geplant, das sich kopieren ließe'),
        findsOneWidget,
      );
      expect(env.state!.plan.entries.length, 2);
    });
  });

  group('Drag & Drop', () {
    Future<TestGesture> startDrag(WidgetTester tester, String entryKey) async {
      final gesture = await tester.startGesture(
        tester.getCenter(_key(entryKey)),
      );
      await tester.pump(const Duration(milliseconds: 700));
      return gesture;
    }

    testWidgets(
      'Ein Eintrag lässt sich per Ziehen auf einen anderen Slot verschieben',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        final plan = env.state!.plan;

        final gesture = await startDrag(tester, 'entry-e1');
        await gesture.moveTo(
          tester.getCenter(_key('slot-add-2026-10-08-lunch')),
        );
        await tester.pump();
        // Beim Darüberziehen erscheint ein Text (nicht nur eine Farbe).
        expect(find.text('Hier ablegen'), findsOneWidget);
        await gesture.up();
        await tester.pumpAndSettle();

        final moved = plan.entryById('e1')!;
        expect(moved.date, DateTime(2026, 10, 8));
        expect(moved.slotId, 'lunch');
        expect(find.text('Hier ablegen'), findsNothing);
        expect(
          find.textContaining('Verschoben nach Donnerstag 8. Oktober, Mittag.'),
          findsOneWidget,
        );
        expect(
          _inKey('day-card-2026-10-08', find.text('Pasta mit Tomatensoße')),
          findsOneWidget,
        );
        expect(
          _inKey('day-card-2026-10-05', find.text('Pasta mit Tomatensoße')),
          findsNothing,
        );
        // Menge und Personen bleiben erhalten.
        expect(moved.quantity, 2);
        expect(moved.personIds, <String>['p1', 'p2']);
      },
    );

    testWidgets(
      'Der Eintrag lässt sich auch in einen belegten Slot ziehen (mehrere Rezepte)',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        final gesture = await startDrag(tester, 'entry-e1');
        await gesture.moveTo(tester.getCenter(_key('entry-e2')));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
        final onTuesday = env.state!.plan.entriesFor(tuesday, 'dinner');
        expect(onTuesday.map((e) => e.id), <String>['e2', 'e1']);
      },
    );

    testWidgets('Loslassen außerhalb eines Slots ändert nichts', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      final gesture = await startDrag(tester, 'entry-e1');
      await gesture.moveTo(const Offset(790, 5));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      final e1 = env.state!.plan.entryById('e1')!;
      expect(e1.date, monday);
      expect(e1.slotId, 'dinner');
    });

    testWidgets('Auf den eigenen Slot gezogen passiert nichts', (tester) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      final gesture = await startDrag(tester, 'entry-e1');
      await gesture.moveTo(
        tester.getCenter(_key('entry-e1')) + const Offset(0, 8),
      );
      await tester.pump();
      expect(find.text('Hier ablegen'), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(env.state!.plan.entryById('e1')!.date, monday);
    });

    testWidgets('Verschieben per moveEntry aktualisiert die Oberfläche', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      await env.state!.plan.moveEntry(
        'e2',
        date: DateTime(2026, 10, 9),
        slotId: 'breakfast',
      );
      await tester.pump();
      expect(
        _inKey('day-card-2026-10-09', find.text('TK-Pizza')),
        findsOneWidget,
      );
      expect(
        _inKey('day-card-2026-10-06', find.text('TK-Pizza')),
        findsNothing,
      );
    });

    testWidgets('Am unteren Rand scrollt die Liste beim Ziehen automatisch', (
      tester,
    ) async {
      final env = await envWithHousehold(
        entries: <PlannedMealEntry>[
          entry(
            'w1',
            wednesday,
            'lunch',
            'r-pasta',
            1,
            persons: <String>['p1'],
          ),
        ],
      );
      await pumpPlan(tester, env, size: smallPhone);
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final before = scrollable.position.pixels;

      final gesture = await startDrag(tester, 'entry-w1');
      await gesture.moveTo(const Offset(180, 630));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(scrollable.position.pixels, greaterThan(before));
      await gesture.up();
      await tester.pumpAndSettle();
      // Nach dem Loslassen ist der Zeitgeber gestoppt (kein weiteres Scrollen).
      final after = scrollable.position.pixels;
      await tester.pump(const Duration(milliseconds: 200));
      expect(scrollable.position.pixels, after);
    });
  });

  group('Barrierefreiheit', () {
    testWidgets('Einträge haben ein sprechendes Semantics-Label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'^Montag 5\. Oktober, Abendbrot: Pasta mit Tomatensoße, 2 Portionen für Anna und Ben, neu einkaufen$',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'^Dienstag 6\. Oktober, Abendbrot: TK-Pizza, 2 Stück für Anna',
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets(
      'Leere Slots sagen, dass noch nichts geplant ist, und sind Schaltflächen',
      (tester) async {
        final handle = tester.ensureSemantics();
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        final finder = find.bySemanticsLabel(
          'Mittwoch 7. Oktober, Frühstück: noch nichts geplant',
        );
        expect(finder, findsOneWidget);
        final data = tester.getSemantics(finder);
        // ignore: deprecated_member_use
        expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
        expect(data.hint, 'Tippen, um ein Rezept hinzuzufügen');
        handle.dispose();
      },
    );

    testWidgets('Der heutige Tag wird für Screenreader als "heute" angesagt', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      expect(
        find.bySemanticsLabel('Mittwoch 7. Oktober, Heute'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Montag 5. Oktober'), findsOneWidget);
      handle.dispose();
    });

    testWidgets(
      'Eintrag bietet Verschieben und Löschen als Screenreader-Aktionen',
      (tester) async {
        final handle = tester.ensureSemantics();
        final env = await sampleEnv();
        await pumpPlan(tester, env);
        final node = tester.getSemantics(
          find.bySemanticsLabel(
            RegExp(r'^Dienstag 6\. Oktober, Abendbrot: TK-Pizza'),
          ),
        );
        expect(node.getSemanticsData().customSemanticsActionIds, isNotEmpty);
        final labels = node
            .getSemanticsData()
            .customSemanticsActionIds!
            .map((id) => CustomSemanticsAction.getAction(id)!.label)
            .toList();
        expect(labels, containsAll(<String>['Verschieben', 'Löschen']));
        handle.dispose();
      },
    );

    testWidgets('Löschen per Screenreader-Aktion bietet "Rückgängig" an', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      final node = tester.getSemantics(
        find.bySemanticsLabel(
          RegExp(r'^Dienstag 6\. Oktober, Abendbrot: TK-Pizza'),
        ),
      );
      final id = node.getSemanticsData().customSemanticsActionIds!.firstWhere(
        (id) => CustomSemanticsAction.getAction(id)!.label == 'Löschen',
      );
      tester.semantics.performAction(
        find.semantics.byLabel(
          RegExp(r'^Dienstag 6\. Oktober, Abendbrot: TK-Pizza'),
        ),
        SemanticsAction.customAction,
        args: id,
      );
      await tester.pumpAndSettle();
      final plan = env.state!.plan;
      expect(plan.entryById('e2'), isNull);
      expect(find.textContaining('„TK-Pizza“ entfernt.'), findsOneWidget);
      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(plan.entryById('e2'), isNotNull);
      handle.dispose();
    });

    testWidgets('Touch-Ziele im Plan sind mindestens 48 dp hoch', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env);
      for (final key in <String>[
        'plan-previous-week',
        'plan-next-week',
        'plan-week-title',
        'slot-add-2026-10-07-lunch',
        'entry-e1',
      ]) {
        final size = tester.getSize(_key(key));
        expect(size.height, greaterThanOrEqualTo(48), reason: key);
        expect(size.width, greaterThanOrEqualTo(48), reason: key);
      }
    });
  });

  group('Layout', () {
    testWidgets('Keine Overflows bei 360x640 dp und Textskalierung 1,3', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env, size: smallPhone, textScale: 1.3);
      expect(tester.takeException(), isNull);
      // Die ganze Woche durchscrollen: jede Karte kommt einmal ins Bild.
      final list = find.byType(Scrollable).first;
      for (var i = 0; i < 8; i++) {
        await tester.drag(list, const Offset(0, -300));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Scrollschritt $i');
      }
      for (var i = 0; i < 8; i++) {
        await tester.drag(list, const Offset(0, 300));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Keine Overflows in einer anderen Woche mit Hinweisen bei Skalierung 1,3',
      (tester) async {
        final env = await sampleEnv();
        await pumpPlan(tester, env, size: smallPhone, textScale: 1.3);
        await tester.tap(_key('plan-next-week'));
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('plan-not-current-hint')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(_key('plan-week-title'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Englisch und dunkles Theme laufen ohne Fehler', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(
        tester,
        env,
        size: smallPhone,
        textScale: 1.3,
        locale: const Locale('en'),
        themeMode: ThemeMode.dark,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Week 41 · Oct 5–11, 2026'), findsOneWidget);
    });

    testWidgets('Beim Öffnen springt die aktuelle Woche zum heutigen Tag', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpPlan(tester, env, size: smallPhone);
      await tester.pump();
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.pixels, greaterThan(0));
      // Heute (Mittwoch) steht im sichtbaren Bereich.
      final top = tester.getTopLeft(_key('day-card-2026-10-07')).dy;
      expect(top, lessThan(640));
      expect(top, greaterThanOrEqualTo(0));
    });
  });
}
