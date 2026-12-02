import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/app_info.dart';
import 'package:nexart_cook/features/home/home_screen.dart';
import 'package:nexart_cook/features/home/more_screen.dart';

import '../../support/test_app.dart';

void main() {
  // Hohes Fenster, damit die Listeneinträge ohne Scrollen gebaut werden.
  const phone = Size(360, 1800);
  const smallPhone = Size(360, 640);

  group('Startseite', () {
    testWidgets(
      'leere App: Willkommenskarte mit Aktionen, keine Wochenübersicht',
      (tester) async {
        final env = await TestEnv.create();
        await pumpScreen(tester, env, const HomeScreen(), size: phone);
        expect(
          find.byKey(const ValueKey<String>('home-first-run')),
          findsOneWidget,
        );
        expect(find.text('Willkommen bei neXart cook'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('home-week')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('zeigt den heutigen Tag und die Kalenderwoche', (tester) async {
      final env = await TestEnv.withSampleData();
      await pumpScreen(tester, env, const HomeScreen(), size: phone);
      // Mittwoch, 7. Oktober 2026 = KW 41.
      expect(find.textContaining('Mittwoch'), findsWidgets);
      expect(find.text('Woche 41'), findsOneWidget);
      expect(find.text('Heute'), findsWidgets);
    });

    testWidgets(
      'heutige Mahlzeit erscheint unter "Heute" und als nächste Mahlzeit',
      (tester) async {
        final env = await TestEnv.withSampleData();
        final state = await pumpScreen(
          tester,
          env,
          const HomeScreen(),
          size: phone,
        );
        await state.plan.addEntry(
          date: DateTime(2026, 10, 7),
          slotId: 'dinner',
          recipeId: 'r-pasta',
          quantity: 2,
          personIds: <String>['p1'],
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('home-next-meal')),
          findsOneWidget,
        );
        expect(find.text('Als Nächstes'), findsOneWidget);
        expect(find.text('Heute, Abendbrot'), findsOneWidget);
        expect(find.textContaining('Pasta mit Tomatensoße'), findsWidgets);
        expect(find.text('Nichts geplant'), findsWidgets);
      },
    );

    testWidgets('Wochenübersicht zählt Mahlzeiten je Tag', (tester) async {
      final env = await TestEnv.withSampleData();
      await pumpScreen(tester, env, const HomeScreen(), size: phone);
      // Beispielplan: Mo (Pasta) und Di (Pizza) → 2 von 21.
      expect(find.text('2 von 21 Mahlzeiten geplant'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Montag: eine Mahlzeit geplant'),
        findsOneWidget,
      );
    });

    testWidgets(
      'zuletzt gekochte Rezepte: leer, dann nach dem Kochen sichtbar',
      (tester) async {
        final env = await TestEnv.withSampleData();
        final state = await pumpScreen(
          tester,
          env,
          const HomeScreen(),
          size: phone,
        );
        expect(
          find.text('Sobald du ein Rezept gekocht hast, erscheint es hier.'),
          findsOneWidget,
        );
        await state.recipes.markCooked('r-pasta');
        await tester.pump();
        expect(
          find.text('Sobald du ein Rezept gekocht hast, erscheint es hier.'),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('home-recent')),
            matching: find.text('Pasta mit Tomatensoße'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('Einkaufskarte fasst offene Artikel zusammen', (tester) async {
      final env = await TestEnv.withSampleData();
      await pumpScreen(tester, env, const HomeScreen(), size: phone);
      final card = find.byKey(const ValueKey<String>('home-shopping'));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.textContaining('offen')),
        findsOneWidget,
      );
    });

    testWidgets('laufender Kochvorgang wird oben mit "Fortsetzen" angezeigt', (
      tester,
    ) async {
      final env = await TestEnv.withSampleData();
      final state = await pumpScreen(
        tester,
        env,
        const HomeScreen(),
        size: phone,
      );
      await state.cooking.start(state.recipes.byId('r-pasta')!);
      await tester.pump();
      final card = find.byKey(const ValueKey<String>('home-cooking-now'));
      expect(card, findsOneWidget);
      expect(find.text('Du kochst gerade'), findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('Fortsetzen')),
        findsOneWidget,
      );
    });

    testWidgets('englische Oberfläche', (tester) async {
      final env = await TestEnv.withSampleData();
      await pumpScreen(
        tester,
        env,
        const HomeScreen(),
        locale: const Locale('en'),
        size: phone,
      );
      expect(find.text('Week 41'), findsOneWidget);
      expect(find.text('Recently cooked'), findsOneWidget);
      expect(find.text('Add a recipe'), findsOneWidget);
    });

    testWidgets(
      'Tageskarte: Spalte der Mahlzeitennamen wächst mit der Systemschrift',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final env = await TestEnv.withSampleData();
        final state = await pumpScreen(
          tester,
          env,
          const HomeScreen(),
          size: const Size(411, 1800),
        );
        await state.plan.addEntry(
          date: DateTime(2026, 10, 7),
          slotId: 'dinner',
          recipeId: 'r-pasta',
          quantity: 2,
        );
        await tester.pump();
        // 92 dp bei normaler Schrift, 138 dp bei 150 %: "Frühstück" und
        // "Abendbrot" brechen sonst mitten im Wort um.
        final labelColumn = find
            .ancestor(
              of: find.text('Frühstück'),
              matching: find.byWidgetPredicate(
                (w) => w is SizedBox && w.width != null && w.width! >= 92,
              ),
            )
            .first;
        expect(tester.getSize(labelColumn).width, closeTo(138, 0.001));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('kein Überlauf bei kleinem Bildschirm und Textskalierung 1,3', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final env = await TestEnv.withSampleData();
      final state = await pumpScreen(
        tester,
        env,
        const HomeScreen(),
        size: smallPhone,
      );
      await state.plan.addEntry(
        date: DateTime(2026, 10, 7),
        slotId: 'lunch',
        recipeId: 'pizza',
        quantity: 2,
      );
      await state.recipes.markCooked('pizza');
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'kein Überlauf in allen Karten bei Textskalierung 1,3 (hohes Fenster)',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final env = await TestEnv.withSampleData();
        final state = await pumpScreen(
          tester,
          env,
          const HomeScreen(),
          size: const Size(360, 3200),
        );
        await state.plan.addEntry(
          date: DateTime(2026, 10, 7),
          slotId: 'dinner',
          recipeId: 'r-pasta',
          quantity: 2,
        );
        await state.recipes.markCooked('r-pasta');
        await state.cooking.start(state.recipes.byId('pizza')!);
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('home-recent')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Mehr', () {
    testWidgets('listet alle Bereiche mit Beschreibung', (tester) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const MoreScreen(), size: phone);
      for (final text in <String>[
        'Haushalt und Personen',
        'Vorrat',
        'Rezept importieren',
        'Backup und Wiederherstellung',
        'Einstellungen',
        'Über neXart cook',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('Über-Dialog nennt Version und Offline-Hinweis', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpScreen(tester, env, const MoreScreen(), size: phone);
      await tester.tap(find.byKey(const ValueKey<String>('more-about')));
      await tester.pumpAndSettle();
      expect(find.text(AppInfo.versionLabel), findsOneWidget);
      expect(find.textContaining('offline'), findsOneWidget);
    });
  });
}
