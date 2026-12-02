import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/services/bring_account_store.dart';
import 'package:nexart_cook/data/services/bring_api.dart';
import 'package:nexart_cook/features/shopping/shopping_screen.dart';

import '../../support/fakes.dart';
import '../../support/test_app.dart';

Key _key(String value) => ValueKey<String>(value);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Abgleich: senden, abhaken und übernehmen', (tester) async {
    final env = await TestEnv.withSampleData();
    final session = await env.bringApi.login(
      FakeBringApi.knownEmail,
      FakeBringApi.knownPassword,
    );
    env.bringStore.account = BringAccount(
      session: session,
      listUuid: 'l-home',
      listName: 'Zuhause',
    );
    final state = await pumpScreen(
      tester,
      env,
      const ShoppingScreen(),
      size: const Size(420, 2400),
    );
    final open = state.shopping.result.lines.where((l) => !l.checked).toList();
    expect(open.length, greaterThanOrEqualTo(2));
    final done = open.first;
    final missing = open.skip(1).toList();
    env.bringApi.content = BringListContent(
      purchase: const <BringEntry>[BringEntry(name: 'Kaffee', spec: '500 g')],
      recently: <BringEntry>[BringEntry(name: done.name)],
    );

    await _tap(tester, find.byKey(_key('shopping-compare')));
    expect(env.bringApi.readLocales, <String>['de-DE']);
    expect(find.text('Bring!-Liste „Zuhause“'), findsOneWidget);
    expect(find.text('Fehlt in Bring! (${missing.length})'), findsOneWidget);
    expect(find.text('In Bring! schon erledigt (1)'), findsOneWidget);
    expect(find.text('Nur in Bring! (1)'), findsOneWidget);

    await _tap(tester, find.byKey(_key('bring-compare-send')));
    expect(
      env.bringApi.added.single.items.map((e) => e.name),
      missing.map((l) => l.name),
    );

    await _tap(tester, find.byKey(_key('bring-compare-check')));
    expect(
      state.shopping.result.lines.firstWhere((l) => l.key == done.key).checked,
      isTrue,
    );

    await _tap(tester, find.byKey(_key('bring-compare-take')));
    final coffee = state.shopping.manualItems.firstWhere(
      (i) => i.name == 'Kaffee',
    );
    expect(coffee.quantity!.amount, 500);
  });
}
