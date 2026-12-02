import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/domain/exchange/week_exchange.dart';
import 'package:nexart_cook/domain/models/meal_plan.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/features/plan/week_import_screen.dart';

import '../../support/builders.dart';
import 'plan_test_support.dart';

Key _key(String value) => ValueKey<String>(value);

Future<void> _menu(WidgetTester tester, String item) async {
  await tester.tap(find.byKey(_key('plan-menu')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(_key(item)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Woche teilen erzeugt eine lesbare Datei', (tester) async {
    final env = await sampleEnv();
    await pumpPlan(tester, env);
    await _menu(tester, 'plan-menu-share');
    final shared = env.share.sharedFiles.single;
    expect(shared.fileName, 'nexartcook-woche-2026-KW41.json');
    expect(shared.mimeType, 'application/json');
    final week = const WeekExchange().parse(shared.bytes);
    expect(week.meals, hasLength(2));
    expect(week.images, hasLength(1));
  });

  testWidgets('leere Woche wird nicht geteilt', (tester) async {
    final env = await envWithHousehold();
    await pumpPlan(tester, env);
    await _menu(tester, 'plan-menu-share');
    expect(env.share.sharedFiles, isEmpty);
    expect(find.text('In dieser Woche ist nichts geplant.'), findsOneWidget);
  });

  testWidgets('geteilte Woche in die nächste übernehmen', (tester) async {
    final sender = sampleBackupData(withImages: false);
    final bytes = const WeekExchange().export(
      weekStart: monday,
      entries: sender.mealPlan,
      recipes: <String, Recipe>{for (final r in sender.recipes) r.id: r},
      personNames: <String, String>{
        for (final p in sender.persons) p.id: p.name,
      },
    );
    final env = await envWithHousehold(
      entries: <PlannedMealEntry>[
        entry('mine', DateTime(2026, 10, 12), 'dinner', 'r-fries', 1),
      ],
    );
    env.files.files.add(
      PickedFile(name: 'woche.json', bytes: Uint8List.fromList(bytes)),
    );
    await pumpPlan(tester, env);
    await _menu(tester, 'plan-menu-import');
    expect(find.byType(WeekImportScreen), findsOneWidget);
    // Diese oder nächste Woche; geteilt wurde die aktuelle.
    await tapVisible(tester, find.byKey(_key('week-target-2026-10-12')));
    await tapVisible(tester, find.byKey(_key('week-import-replace')));
    await tapVisible(tester, find.byKey(_key('week-import-apply')));

    final entries = env.state!.plan.entries;
    expect(entries.map((e) => e.id), isNot(contains('mine')));
    expect(entries, hasLength(2));
    expect(env.state!.plan.weekStart, DateTime(2026, 10, 12));
    // Die Nudeln heißen hier anders zusammengesetzt, also neu.
    expect(env.state!.recipes.recipes, hasLength(4));
    expect(find.textContaining('2 Mahlzeiten übernommen.'), findsOneWidget);
  });
}
