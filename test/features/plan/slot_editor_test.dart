import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/state/plan_controller.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import 'plan_test_support.dart';

Finder _key(String key) =>
    find.byKey(ValueKey<String>(key), skipOffstage: false);

Finder _inCard(String entryId, Finder matching) =>
    find.descendant(of: _key('editor-entry-$entryId'), matching: matching);

Finder _chip(String entryId, String personId) =>
    _inCard(entryId, _key('person-chip-$personId'));

bool _selected(WidgetTester tester, Finder chip) =>
    tester.widget<FilterChip>(chip).selected;

/// Plan mit Pasta am Montag-Abendbrot für Anna und Ben (Menge 2).
Future<TestEnv> _env() => envWithHousehold(
  entries: <PlannedMealEntry>[
    entry('e1', monday, 'dinner', 'r-pasta', 2, persons: <String>['p1', 'p2']),
  ],
);

Future<void> _openEditor(WidgetTester tester, [String entryId = 'e1']) async {
  await tapEntry(tester, entryId);
  await tester.pumpAndSettle();
}

PlanController _plan(TestEnv env) => env.state!.plan;

void main() {
  group('Öffnen und Anzeige', () {
    testWidgets('Tippen auf einen Eintrag öffnet den Slot-Editor', (
      tester,
    ) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);

      expect(find.text('Abendbrot · Montag 5. Oktober'), findsOneWidget);
      expect(_key('editor-entry-e1'), findsOneWidget);
      expect(_inCard('e1', find.text('Pasta mit Tomatensoße')), findsOneWidget);
      // Menge in der Einheit der Rezeptmenge.
      expect(_inCard('e1', find.text('Portionen')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(_inCard('e1', _key('quantity-field')))
            .controller!
            .text,
        '2',
      );
      // Alle Haushaltspersonen stehen zur Wahl, aktive sind vorgewählt.
      expect(_selected(tester, _chip('e1', 'p1')), isTrue);
      expect(_selected(tester, _chip('e1', 'p2')), isTrue);
      expect(_selected(tester, _chip('e1', 'p3')), isFalse);
      expect(find.text('Cora (inaktiv)'), findsOneWidget);
      expect(_inCard('e1', find.text('neu einkaufen')), findsOneWidget);
    });

    testWidgets('Der Editor funktioniert auch auf Englisch', (tester) async {
      final env = await _env();
      await pumpPlan(tester, env, locale: const Locale('en'));
      await _openEditor(tester);
      expect(find.text('Dinner · Monday, October 5'), findsOneWidget);
      expect(find.text('Add another recipe'), findsOneWidget);
      expect(find.text('Clear whole meal'), findsOneWidget);
      expect(find.text('Move'), findsOneWidget);
      expect(find.text('Cora (inactive)'), findsOneWidget);
    });

    testWidgets('Fertig schließt den Editor', (tester) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);
      await tester.tap(_key('editor-done'));
      await tester.pumpAndSettle();
      expect(_key('editor-entry-e1'), findsNothing);
    });

    testWidgets(
      'Mit "Bewegung reduzieren" öffnet der Editor ohne Übergangsanimation',
      (tester) async {
        final env = await _env();
        await pumpPlan(tester, env, size: smallPhone);
        await env.state!.settings.setReduceMotion(true);
        await tester.pump();
        await tester.ensureVisible(_key('entry-e1'));
        await tester.pump();
        await tester.tap(_key('entry-e1'));
        await tester.pump(); // Route wird eingehängt
        await tester.pump(const Duration(milliseconds: 1));
        // Ohne Animation steht das Sheet sofort an seinem Platz im Bild.
        final titleTop = tester
            .getTopLeft(find.text('Abendbrot · Montag 5. Oktober'))
            .dy;
        expect(titleTop, lessThan(640));
      },
    );

    testWidgets(
      'Ohne diese Einstellung fährt das Sheet animiert ein (Gegenprobe)',
      (tester) async {
        final env = await _env();
        await pumpPlan(tester, env, size: smallPhone);
        await tester.ensureVisible(_key('entry-e1'));
        await tester.pump();
        await tester.tap(_key('entry-e1'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        final titleTop = tester
            .getTopLeft(find.text('Abendbrot · Montag 5. Oktober'))
            .dy;
        expect(titleTop, greaterThan(500));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.text('Abendbrot · Montag 5. Oktober')).dy,
          lessThan(500),
        );
      },
    );
  });

  group('Mehrere Rezepte und Personen', () {
    testWidgets('Eine Mahlzeit kann mehrere Rezepte enthalten', (tester) async {
      final env = await _env();
      final picker = FakePicker(<Recipe?>[fries()]);
      await pumpPlan(tester, env, picker: picker);
      await _openEditor(tester);

      await tester.ensureVisible(_key('editor-add-recipe'));
      await tester.tap(_key('editor-add-recipe'));
      await tester.pumpAndSettle();
      await confirmQuantity(tester);

      expect(picker.calls, 1);
      expect(picker.lastTitle, 'Rezept für Abendbrot wählen');
      final entries = _plan(env).entriesFor(monday, 'dinner');
      expect(entries.length, 2);
      expect(entries.map((e) => e.recipeId), <String>['r-pasta', 'r-fries']);
      // Standard: alle aktiven Personen, eine Einheit je Person.
      expect(entries.last.personIds, <String>['p1', 'p2']);
      expect(entries.last.quantity, 2);
      expect(_inCard(entries.last.id, find.text('Pommes')), findsOneWidget);

      await tester.tap(_key('editor-done'));
      await tester.pumpAndSettle();
      // Beide Rezepte stehen in der Mahlzeit auf der Tageskarte.
      expect(
        find.descendant(
          of: _key('day-card-2026-10-05'),
          matching: find.text('Pommes'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _key('day-card-2026-10-05'),
          matching: find.text('Pasta mit Tomatensoße'),
        ),
        findsOneWidget,
      );
      expect(find.text('1 von 21 Mahlzeiten geplant'), findsOneWidget);
    });

    testWidgets(
      'Jeder Eintrag hat seine eigene Personenliste (verschiedene Rezepte für verschiedene Personen)',
      (tester) async {
        final env = await _env();
        final picker = FakePicker(<Recipe?>[fries()]);
        await pumpPlan(tester, env, picker: picker);
        await _openEditor(tester);
        await tester.ensureVisible(_key('editor-add-recipe'));
        await tester.tap(_key('editor-add-recipe'));
        await tester.pumpAndSettle();
        await confirmQuantity(tester);
        final entries = _plan(env).entriesFor(monday, 'dinner');
        final pastaId = entries[0].id;
        final friesId = entries[1].id;

        // Pasta nur für Anna, Pommes nur für Ben.
        await tester.ensureVisible(_chip(pastaId, 'p2'));
        await tester.tap(_chip(pastaId, 'p2'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(_chip(friesId, 'p1'));
        await tester.tap(_chip(friesId, 'p1'));
        await tester.pumpAndSettle();

        expect(_plan(env).entryById(pastaId)!.personIds, <String>['p1']);
        expect(_plan(env).entryById(friesId)!.personIds, <String>['p2']);
        expect(_selected(tester, _chip(pastaId, 'p1')), isTrue);
        expect(_selected(tester, _chip(pastaId, 'p2')), isFalse);
        expect(_selected(tester, _chip(friesId, 'p1')), isFalse);
        expect(_selected(tester, _chip(friesId, 'p2')), isTrue);

        // Auf der Tageskarte steht je Eintrag nur die eigene Person.
        await tester.tap(_key('editor-done'));
        await tester.pumpAndSettle();
        expect(
          _inKey('entry-$pastaId', find.byType(CircleAvatar)),
          findsNWidgets(1),
        );
        expect(
          _inKey('entry-$friesId', find.byType(CircleAvatar)),
          findsNWidgets(1),
        );
      },
    );

    testWidgets('Eine inaktive Person lässt sich trotzdem zuordnen', (
      tester,
    ) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);
      await tester.ensureVisible(_chip('e1', 'p3'));
      await tester.tap(_chip('e1', 'p3'));
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.personIds, <String>['p1', 'p2', 'p3']);
    });

    testWidgets(
      'Ohne Personen im Haushalt erklärt der Editor, wo man sie anlegt',
      (tester) async {
        final env = await TestEnv.create();
        await env.store.recipes.save(pastaRecipe());
        await env.store.plan.save(entry('e1', monday, 'dinner', 'r-pasta', 2));
        await pumpPlan(tester, env);
        await _openEditor(tester);
        expect(
          find.textContaining('noch keine Personen angelegt'),
          findsOneWidget,
        );
      },
    );
  });

  group('Menge', () {
    testWidgets('Plus und Minus ändern die Menge', (tester) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);

      await tester.tap(_inCard('e1', _key('quantity-increase')));
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.quantity, 3);
      expect(
        tester
            .widget<TextField>(_inCard('e1', _key('quantity-field')))
            .controller!
            .text,
        '3',
      );

      await tester.tap(_inCard('e1', _key('quantity-decrease')));
      await tester.pumpAndSettle();
      await tester.tap(_inCard('e1', _key('quantity-decrease')));
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.quantity, 1);

      // Unter 1 geht es in Halben; bei einer halben Einheit ist Schluss.
      await tester.tap(_inCard('e1', _key('quantity-decrease')));
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.quantity, 0.5);
      expect(
        tester
            .widget<IconButton>(_inCard('e1', _key('quantity-decrease')))
            .onPressed,
        isNull,
      );
      await tester.tap(_inCard('e1', _key('quantity-increase')));
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.quantity, 1);
    });

    testWidgets('Die Menge lässt sich als Zahl eintippen (Komma, Bruch)', (
      tester,
    ) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);
      final field = _inCard('e1', _key('quantity-field'));

      await tester.enterText(field, '1,5');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.quantity, 1.5);

      await tester.enterText(field, '1/2');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.quantity, 0.5);

      await tester.enterText(field, '2.25');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.quantity, 2.25);

      await tester.tap(_key('editor-done'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _key('entry-e1'),
          matching: find.text('2 ¼ Portionen'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Ungültige Mengen werden abgelehnt und nichts wird verändert', (
      tester,
    ) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);
      final field = _inCard('e1', _key('quantity-field'));
      for (final bad in <String>['0', 'abc', '', '1/0', '0,0']) {
        await tester.enterText(field, bad);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(
          find.text('Bitte gib eine Menge größer als 0 ein.'),
          findsOneWidget,
          reason: '"$bad"',
        );
        expect(_plan(env).entryById('e1')!.quantity, 2, reason: '"$bad"');
      }
      // Eine gültige Eingabe nimmt den Hinweis wieder weg.
      await tester.enterText(field, '4');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Bitte gib eine Menge größer als 0 ein.'), findsNothing);
      expect(_plan(env).entryById('e1')!.quantity, 4);
    });

    testWidgets(
      'Eine getippte Menge geht beim Schließen des Editors nicht verloren',
      (tester) async {
        final env = await _env();
        await pumpPlan(tester, env);
        await _openEditor(tester);
        await tester.enterText(_inCard('e1', _key('quantity-field')), '5');
        await tester.tap(_key('editor-done'));
        await tester.pumpAndSettle();
        expect(_plan(env).entryById('e1')!.quantity, 5);
      },
    );

    testWidgets('Die Mengenänderung wirkt sich auf den Vorrats-Hinweis aus', (
      tester,
    ) async {
      final env = await envWithHousehold(
        entries: <PlannedMealEntry>[
          entry('t1', wednesday, 'lunch', 'pizza', 1),
          entry('t2', wednesday, 'dinner', 'pizza', 1),
        ],
      );
      await pumpPlan(tester, env);
      await tester.tap(_key('entry-t1'));
      await tester.pumpAndSettle();
      // Eine Pizza mehr: 2 von 2 Pizzen der Packung sind verbraucht.
      await tester.tap(_inCard('t1', _key('quantity-increase')));
      await tester.pumpAndSettle();
      expect(_inCard('t1', find.text('neu einkaufen')), findsOneWidget);
      await tester.tap(_key('editor-done'));
      await tester.pumpAndSettle();
      // Die zweite Pizza braucht jetzt eine neue Packung.
      expect(
        find.descendant(
          of: _key('entry-t2'),
          matching: find.text('neu einkaufen'),
        ),
        findsOneWidget,
      );
    });
  });

  group('Verschieben', () {
    testWidgets('Per Dialog auf einen anderen Tag und Slot verschieben', (
      tester,
    ) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);
      await tester.ensureVisible(_key('editor-move-e1'));
      await tester.tap(_key('editor-move-e1'));
      await tester.pumpAndSettle();

      expect(find.text('Verschieben nach'), findsOneWidget);
      // Solange Ziel = Herkunft ist, ist "Verschieben" gesperrt.
      expect(
        tester.widget<FilledButton>(_key('move-confirm')).onPressed,
        isNull,
      );

      await tester.tap(_key('day-chip-2026-10-08'));
      await tester.pump();
      await tester.tap(_key('slot-chip-lunch'));
      await tester.pump();
      expect(
        tester.widget<FilledButton>(_key('move-confirm')).onPressed,
        isNotNull,
      );
      await tester.tap(_key('move-confirm'));
      await tester.pumpAndSettle();

      final moved = _plan(env).entryById('e1')!;
      expect(moved.date, thursday);
      expect(moved.slotId, 'lunch');
      expect(moved.quantity, 2);
      expect(moved.personIds, <String>['p1', 'p2']);
      // Die Mahlzeit ist leer: Editor schließt, SnackBar bestätigt.
      expect(_key('editor-entry-e1'), findsNothing);
      expect(
        find.textContaining('Verschoben nach Donnerstag 8. Oktober, Mittag.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _key('day-card-2026-10-08'),
          matching: find.text('Pasta mit Tomatensoße'),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'Der Dialog erlaubt auch andere Wochen (Wochenpfeile und Datumswahl)',
      (tester) async {
        final env = await _env();
        await pumpPlan(tester, env);
        await _openEditor(tester);
        await tester.ensureVisible(_key('editor-move-e1'));
        await tester.tap(_key('editor-move-e1'));
        await tester.pumpAndSettle();

        await tester.tap(_key('day-selector-next-week'));
        await tester.pump();
        expect(find.text('KW 42 · 12.–18. Okt. 2026'), findsOneWidget);
        await tester.tap(_key('day-chip-2026-10-13'));
        await tester.pump();
        await tester.tap(_key('move-confirm'));
        await tester.pumpAndSettle();
        final moved = _plan(env).entryById('e1')!;
        expect(moved.date, DateTime(2026, 10, 13));
        expect(moved.slotId, 'dinner');
        // Angezeigt wird weiter die aktuelle Woche.
        expect(_plan(env).isCurrentWeek, isTrue);
      },
    );

    testWidgets('Der Dialog nimmt ein beliebiges Datum aus dem Kalender', (
      tester,
    ) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);
      await tester.ensureVisible(_key('editor-move-e1'));
      await tester.tap(_key('editor-move-e1'));
      await tester.pumpAndSettle();
      await tester.tap(_key('day-selector-other-date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28'));
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      // Die Tagesauswahl zeigt jetzt die Woche des 28.10.
      expect(find.text('KW 44 · 26. Okt.–1. Nov. 2026'), findsOneWidget);
      await tester.tap(_key('move-confirm'));
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.date, DateTime(2026, 10, 28));
    });

    testWidgets('Abbrechen im Dialog lässt den Eintrag stehen', (tester) async {
      final env = await _env();
      await pumpPlan(tester, env);
      await _openEditor(tester);
      await tester.ensureVisible(_key('editor-move-e1'));
      await tester.tap(_key('editor-move-e1'));
      await tester.pumpAndSettle();
      await tester.tap(_key('day-chip-2026-10-09'));
      await tester.pump();
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(_plan(env).entryById('e1')!.date, monday);
      expect(_key('editor-entry-e1'), findsOneWidget);
    });

    testWidgets(
      'Bei mehreren Rezepten bleibt der Editor nach dem Verschieben offen',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry(
              'a',
              monday,
              'dinner',
              'r-pasta',
              2,
              persons: <String>['p1'],
              position: 0,
            ),
            entry(
              'b',
              monday,
              'dinner',
              'r-fries',
              1,
              persons: <String>['p2'],
              position: 1,
            ),
          ],
        );
        await pumpPlan(tester, env);
        await tapEntry(tester, 'a');
        await tester.pumpAndSettle();
        await tester.ensureVisible(_key('editor-move-b'));
        await tester.tap(_key('editor-move-b'));
        await tester.pumpAndSettle();
        await tester.tap(_key('slot-chip-lunch'));
        await tester.pump();
        await tester.tap(_key('move-confirm'));
        await tester.pumpAndSettle();
        expect(_plan(env).entryById('b')!.slotId, 'lunch');
        expect(_key('editor-entry-a'), findsOneWidget);
        expect(_key('editor-entry-b'), findsNothing);
      },
    );

    testWidgets(
      'Verschieben per moveEntry, während der Editor offen ist, aktualisiert ihn',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry(
              'a',
              monday,
              'dinner',
              'r-pasta',
              2,
              persons: <String>['p1'],
              position: 0,
            ),
            entry(
              'b',
              monday,
              'dinner',
              'r-fries',
              1,
              persons: <String>['p2'],
              position: 1,
            ),
          ],
        );
        await pumpPlan(tester, env);
        await tapEntry(tester, 'a');
        await tester.pumpAndSettle();
        expect(_key('editor-entry-b'), findsOneWidget);
        await _plan(env).moveEntry('b', date: tuesday, slotId: 'dinner');
        await tester.pumpAndSettle();
        expect(_key('editor-entry-b'), findsNothing);
        expect(_key('editor-entry-a'), findsOneWidget);
      },
    );
  });

  group('Löschen und Leeren', () {
    testWidgets(
      'Ein Rezept lässt sich aus der Mahlzeit löschen, mit Rückgängig',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry(
              'a',
              monday,
              'dinner',
              'r-pasta',
              2,
              persons: <String>['p1'],
              position: 0,
            ),
            entry(
              'b',
              monday,
              'dinner',
              'r-fries',
              1,
              persons: <String>['p2'],
              position: 1,
            ),
          ],
        );
        await pumpPlan(tester, env);
        await tapEntry(tester, 'a');
        await tester.pumpAndSettle();

        await tester.ensureVisible(_key('editor-remove-b'));
        await tester.tap(_key('editor-remove-b'));
        await tester.pumpAndSettle();
        expect(_plan(env).entryById('b'), isNull);
        expect(_plan(env).entryById('a'), isNotNull);
        expect(_key('editor-entry-b'), findsNothing);
        expect(find.text('„Pommes“ entfernt.'), findsOneWidget);

        await tester.tap(_key('editor-undo'));
        await tester.pumpAndSettle();
        final restored = _plan(env).entryById('b')!;
        expect(restored.recipeId, 'r-fries');
        expect(restored.personIds, <String>['p2']);
        expect(_key('editor-entry-b'), findsOneWidget);
        expect(find.text('„Pommes“ entfernt.'), findsNothing);
      },
    );

    testWidgets(
      'Wird das letzte Rezept gelöscht, bleibt der Editor mit Hinweis offen',
      (tester) async {
        final env = await _env();
        await pumpPlan(tester, env);
        await _openEditor(tester);
        await tester.ensureVisible(_key('editor-remove-e1'));
        await tester.tap(_key('editor-remove-e1'));
        await tester.pumpAndSettle();
        expect(_plan(env).entries, isEmpty);
        expect(
          find.text('In dieser Mahlzeit ist nichts mehr geplant.'),
          findsOneWidget,
        );
        expect(_key('editor-clear'), findsNothing);
      },
    );

    testWidgets('Ganze Mahlzeit leeren fragt nach und lässt sich abbrechen', (
      tester,
    ) async {
      final env = await envWithHousehold(
        entries: <PlannedMealEntry>[
          entry(
            'a',
            monday,
            'dinner',
            'r-pasta',
            2,
            persons: <String>['p1'],
            position: 0,
          ),
          entry(
            'b',
            monday,
            'dinner',
            'r-fries',
            1,
            persons: <String>['p2'],
            position: 1,
          ),
          entry('c', tuesday, 'dinner', 'r-pasta', 1),
        ],
      );
      await pumpPlan(tester, env);
      await tapEntry(tester, 'a');
      await tester.pumpAndSettle();
      await tester.ensureVisible(_key('editor-clear'));
      await tester.tap(_key('editor-clear'));
      await tester.pumpAndSettle();
      expect(find.text('Mahlzeit leeren?'), findsOneWidget);
      expect(
        find.textContaining(
          'Alle 2 Rezepte werden aus Abendbrot am Montag 5. Oktober entfernt.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(_plan(env).entriesFor(monday, 'dinner').length, 2);
      expect(_key('editor-entry-a'), findsOneWidget);
    });

    testWidgets(
      'Ganze Mahlzeit leeren entfernt nur diese Mahlzeit; Rückgängig stellt sie wieder her',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry(
              'a',
              monday,
              'dinner',
              'r-pasta',
              2,
              persons: <String>['p1'],
              position: 0,
            ),
            entry(
              'b',
              monday,
              'dinner',
              'r-fries',
              1,
              persons: <String>['p2'],
              position: 1,
            ),
            entry('c', tuesday, 'dinner', 'r-pasta', 1),
          ],
        );
        await pumpPlan(tester, env);
        await tapEntry(tester, 'a');
        await tester.pumpAndSettle();
        await tester.ensureVisible(_key('editor-clear'));
        await tester.tap(_key('editor-clear'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Leeren'));
        await tester.pumpAndSettle();

        expect(_plan(env).entriesFor(monday, 'dinner'), isEmpty);
        expect(_plan(env).entryById('c'), isNotNull);
        expect(_key('editor-entry-a'), findsNothing);
        expect(find.text('Mahlzeit geleert.'), findsOneWidget);
        expect(find.text('1 von 21 Mahlzeiten geplant'), findsOneWidget);

        await tester.tap(find.text('Rückgängig'));
        await tester.pumpAndSettle();
        expect(
          _plan(env).entriesFor(monday, 'dinner').map((e) => e.id),
          <String>['a', 'b'],
        );
        expect(find.text('2 von 21 Mahlzeiten geplant'), findsOneWidget);
      },
    );
  });

  group('Fehler und Layout', () {
    testWidgets(
      'Scheitert das Speichern, erscheint eine verständliche Meldung',
      (tester) async {
        final env = await _env();
        await pumpPlan(tester, env);
        await _openEditor(tester);
        env.store.failWith = Exception('disk I/O error 5');
        await tester.tap(_inCard('e1', _key('quantity-increase')));
        await tester.pumpAndSettle();
        expect(find.textContaining('disk I/O'), findsNothing);
        expect(find.textContaining('Etwas ist schiefgelaufen'), findsOneWidget);
        env.store.failWith = null;
        // Der gespeicherte Stand ist unverändert.
        expect(_plan(env).entryById('e1')!.quantity, 2);
      },
    );

    testWidgets(
      'Keine Overflows im Editor bei 360x640 dp und Textskalierung 1,3',
      (tester) async {
        final env = await envWithHousehold(
          entries: <PlannedMealEntry>[
            entry(
              'a',
              monday,
              'dinner',
              'r-pasta',
              2,
              persons: <String>['p1', 'p2'],
              position: 0,
            ),
            entry(
              'b',
              monday,
              'dinner',
              'r-fries',
              1,
              persons: <String>['p2'],
              position: 1,
            ),
          ],
        );
        await pumpPlan(tester, env, size: smallPhone, textScale: 1.3);
        await tapEntry(tester, 'a');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // Den ganzen Editor durchscrollen: jedes Bedienelement kommt ins Bild.
        for (final key in <String>[
          'editor-move-a',
          'editor-remove-b',
          'editor-add-recipe',
          'editor-clear',
          'editor-done',
          'editor-move-a',
        ]) {
          await tester.ensureVisible(_key(key));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: key);
          expect(
            tester.getSize(_key(key)).height,
            greaterThanOrEqualTo(48),
            reason: key,
          );
        }
        // Verschieben-Dialog bei kleinem Display.
        await tester.tap(_key('editor-move-a'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Verschieben nach'), findsOneWidget);
      },
    );

    testWidgets('Die Eingabe der Menge bleibt über der Tastatur erreichbar', (
      tester,
    ) async {
      final env = await _env();
      await pumpPlan(tester, env, size: smallPhone);
      await _openEditor(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await tester.ensureVisible(_inCard('e1', _key('quantity-field')));
      await tester.pump();
      final bottom = tester
          .getBottomLeft(_inCard('e1', _key('quantity-field')))
          .dy;
      expect(bottom, lessThanOrEqualTo(640 - 300));
      expect(tester.takeException(), isNull);
    });
  });
}

Finder _inKey(String key, Finder matching) =>
    find.descendant(of: _key(key), matching: matching);
