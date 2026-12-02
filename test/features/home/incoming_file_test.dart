import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/incoming_files.dart';
import 'package:nexart_cook/domain/exchange/week_exchange.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/features/plan/week_import_screen.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';
import '../plan/plan_test_support.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Uint8List _week() {
  final data = sampleBackupData(withImages: false);
  return const WeekExchange().export(
    weekStart: monday,
    entries: data.mealPlan,
    recipes: <String, Recipe>{for (final r in data.recipes) r.id: r},
  );
}

Future<TestEnv> _start(WidgetTester tester, IncomingFile file) async {
  tester.view.physicalSize = const Size(420, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final env = await sampleEnv();
  env.incoming.queue.add(file);
  await pumpApp(tester, env);
  await _settle(tester);
  return env;
}

void main() {
  testWidgets('eine geöffnete Wochendatei zeigt die Vorschau', (tester) async {
    await _start(tester, IncomingFile(_week()));
    expect(find.byType(WeekImportScreen), findsOneWidget);
  });

  testWidgets('beim Zurückkehren in die App wird nachgesehen', (tester) async {
    final env = await _start(tester, const IncomingFile(null));
    expect(find.text('Die Datei ließ sich nicht öffnen.'), findsOneWidget);
    env.incoming.queue.add(IncomingFile(_week()));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);
    expect(find.byType(WeekImportScreen), findsOneWidget);
  });

  testWidgets('eine Sicherung wird als solche erklärt', (tester) async {
    await _start(
      tester,
      IncomingFile(
        Uint8List.fromList(utf8.encode('{"format":"nexartcook-backup"}')),
      ),
    );
    expect(find.textContaining('Das ist eine Sicherung'), findsOneWidget);
  });
}
