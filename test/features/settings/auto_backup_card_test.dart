import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/data/services/folder_service.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/settings/backup_screen.dart';

import '../../support/test_app.dart';
import 'settings_host.dart';

const String _uri = 'content://test/tree/Sicherungen';

Key _key(String value) => ValueKey<String>(value);

Future<(TestEnv, AppState)> _pump(
  WidgetTester tester, {
  Size size = const Size(420, 2600),
}) async {
  final env = await TestEnv.withSampleData();
  final state = await pumpReactiveApp(
    tester,
    env.services,
    const BackupScreen(),
    size: size,
  );
  return (env, state);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  testWidgets('Einschalten: Ordner wählen, sofort sichern', (tester) async {
    final (env, state) = await _pump(tester);
    expect(find.text('Automatische Sicherung'), findsOneWidget);
    expect(find.byKey(_key('auto-backup-now')), findsNothing);

    await _tap(tester, find.byKey(_key('auto-backup-switch')));
    expect(env.folders.picks, 1);
    expect(state.autoBackup.state.enabled, isTrue);
    expect(env.folders.filesIn(_uri), hasLength(1));
    expect(find.text('Gesichert.'), findsOneWidget);
    expect(find.text('Sicherungen'), findsOneWidget);
    expect(find.textContaining('Zuletzt gesichert: 7. Okt. 2026'), findsOne);
    expect(
      find.byKey(_key('auto-file-nexartcook-auto-2026-10-07_10-00-00.json.gz')),
      findsOneWidget,
    );

    await _tap(tester, find.text('Wöchentlich'));
    expect(env.autoBackupStore.state.interval.name, 'weekly');
  });

  testWidgets('Zurückholen sichert vorher den jetzigen Stand', (tester) async {
    final (env, state) = await _pump(tester);
    await _tap(tester, find.byKey(_key('auto-backup-switch')));
    await state.shopping.savePantryItem(
      name: 'Eier',
      quantity: const Quantity(6, 'piece'),
    );
    env.clock.advance(const Duration(minutes: 5));
    await _settle(tester);

    await _tap(tester, find.text('Zurückholen'));
    expect(find.textContaining('Stand vom 7. Okt. 2026'), findsOneWidget);
    await _tap(tester, find.byKey(_key('auto-restore-confirm')));
    expect(state.shopping.pantry.map((p) => p.name), <String>['Mehl']);
    // Vorher gesichert: auch der Stand mit den Eiern liegt im Ordner.
    expect(env.folders.filesIn(_uri), hasLength(2));
    final saved = await env.services.backup.readBackup(
      env.folders.filesIn(_uri).entries.last.value,
    );
    expect(saved.pantry.map((p) => p.name), contains('Eier'));
    expect(state.autoBackup.state.enabled, isTrue);
  });

  testWidgets('abgebrochene Ordnerwahl lässt die Sicherung aus', (
    tester,
  ) async {
    final (env, state) = await _pump(tester);
    env.folders.choice = null;
    await _tap(tester, find.byKey(_key('auto-backup-switch')));
    expect(state.autoBackup.state.enabled, isFalse);
    expect(env.folders.folders, isEmpty);
  });

  testWidgets('nicht erreichbarer Ordner wird erklärt', (tester) async {
    final (env, _) = await _pump(tester);
    await _tap(tester, find.byKey(_key('auto-backup-switch')));
    env.folders.failure = const FolderException(unavailable: true);
    await _tap(tester, find.byKey(_key('auto-backup-now')));
    expect(
      find.text('Der Ordner ist nicht mehr erreichbar. Wähle ihn neu.'),
      findsOneWidget,
    );
  });

  testWidgets('keine Überläufe bei 360×640 und Textskalierung 1,3', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, size: const Size(360, 640));
    await _tap(tester, find.byKey(_key('auto-backup-switch')));
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Zurückholen'));
    expect(tester.takeException(), isNull);
  });
}
