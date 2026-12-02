import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/shared/widgets/common_widgets.dart';

void main() {
  testWidgets('Meldungen mit Aktion verschwinden von selbst', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSnack(
                context,
                'Gespeichert',
                action: SnackBarAction(label: 'Rückgängig', onPressed: () {}),
              ),
              child: const Text('Los'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Los'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Gespeichert'), findsOneWidget);

    // Sonst bliebe die Meldung stehen und würde z. B. den Kochmodus verdecken.
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Gespeichert'), findsNothing);
  });
}
