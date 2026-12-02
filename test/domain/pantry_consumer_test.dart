import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/models/shopping.dart';
import 'package:nexart_cook/domain/planning/pantry_consumer.dart';
import 'package:nexart_cook/domain/units/conversion_info.dart';
import 'package:nexart_cook/domain/units/quantity.dart';

import '../support/builders.dart';

PantryItem item(String id, String name, double amount, String unit) =>
    PantryItem(id: id, name: name, quantity: Quantity(amount, unit));

void main() {
  const consumer = PantryConsumer();

  group('Vorrat beim Kochen abziehen', () {
    test('was zuerst abläuft, wird zuerst verbraucht', () {
      PantryItem dated(String id, DateTime? date) => PantryItem(
        id: id,
        name: 'Sahne',
        quantity: const Quantity(100, 'ml'),
        expiresOn: date,
      );
      final usage = consumer.consume(
        pantry: <PantryItem>[
          dated('ohne', null),
          dated('spät', DateTime(2026, 10, 30)),
          dated('bald', DateTime(2026, 10, 9)),
        ],
        ingredients: <Ingredient>[ing('i1', 'Sahne', 150, 'ml')],
      );
      final byId = {for (final c in usage.changes) c.before.id: c.after};
      expect(byId.keys, unorderedEquals(<String>['bald', 'spät']));
      expect(byId['bald'], isNull);
      expect(byId['spät']!.quantity, const Quantity(50, 'ml'));
      expect(byId['spät']!.expiresOn, DateTime(2026, 10, 30));
    });

    test('zieht die Menge ab und lässt den Rest stehen', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[item('p1', 'Mehl', 1000, 'g')],
        ingredients: <Ingredient>[ing('i1', 'Mehl', 250, 'g')],
      );
      expect(usage.count, 1);
      expect(usage.changes.single.before.quantity, const Quantity(1000, 'g'));
      expect(usage.changes.single.after!.quantity, const Quantity(750, 'g'));
      expect(usage.names, <String>['Mehl']);
    });

    test('verbrauchte Einträge entfallen', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[item('p1', 'Nudeln', 250, 'g')],
        ingredients: <Ingredient>[ing('i1', 'Nudeln', 250, 'g')],
      );
      expect(usage.changes.single.after, isNull);
    });

    test('rechnet Einheiten um (kg im Vorrat, g im Rezept)', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[item('p1', 'Mehl', 1, 'kg')],
        ingredients: <Ingredient>[ing('i1', 'Mehl', 250, 'g')],
      );
      expect(usage.changes.single.after!.quantity, const Quantity(0.75, 'kg'));
    });

    test('Name wird tolerant verglichen (Zwiebel/Zwiebeln, Umlaute)', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[item('p1', 'Zwiebeln', 3, 'piece')],
        ingredients: <Ingredient>[ing('i1', 'Zwiebel', 1, 'piece')],
      );
      expect(usage.changes.single.after!.quantity, const Quantity(2, 'piece'));
    });

    test('reicht der Vorrat nicht, wird er aufgebraucht, nie negativ', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[item('p1', 'Tomaten', 300, 'g')],
        ingredients: <Ingredient>[ing('i1', 'Tomaten', 400, 'g')],
      );
      expect(usage.changes.single.after, isNull);
    });

    test('verteilt auf mehrere Einträge derselben Zutat', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[
          item('p1', 'Mehl', 100, 'g'),
          item('p2', 'Mehl', 500, 'g'),
        ],
        ingredients: <Ingredient>[ing('i1', 'Mehl', 250, 'g')],
      );
      expect(usage.count, 2);
      final byId = {for (final c in usage.changes) c.before.id: c.after};
      expect(byId['p1'], isNull);
      expect(byId['p2']!.quantity, const Quantity(350, 'g'));
    });

    test('unverträgliche Einheiten und fremde Zutaten bleiben unberührt', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[
          item('p1', 'Eier', 6, 'piece'),
          item('p2', 'Zucker', 500, 'g'),
        ],
        ingredients: <Ingredient>[
          ing(
            'i1',
            'Eier',
            200,
            'g',
          ), // Stück und Gramm: ohne Umrechnung nicht vergleichbar
          ing('i2', 'Mehl', 100, 'g'),
        ],
      );
      expect(usage.isEmpty, isTrue);
      expect(usage.count, 0);
    });

    test('Umrechnungsangaben der Zutat helfen (Zehen und Gramm)', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[item('p1', 'Knoblauch', 20, 'g')],
        ingredients: <Ingredient>[
          const Ingredient(
            id: 'i1',
            name: 'Knoblauch',
            amount: 2,
            unitId: 'clove',
            categoryId: 'produce',
            conversion: ConversionInfo(<String, double>{'clove': 5}),
          ),
        ],
      );
      // 2 Zehen sind 10 g: 20 g - 10 g.
      expect(usage.changes.single.after!.quantity, const Quantity(10, 'g'));
    });

    test('Mengen von 0 oder ohne Namen werden ignoriert', () {
      final usage = consumer.consume(
        pantry: <PantryItem>[item('p1', 'Salz', 100, 'g')],
        ingredients: <Ingredient>[
          ing('i1', 'Salz', 0, 'g'),
          ing('i2', '', 5, 'g'),
        ],
      );
      expect(usage.isEmpty, isTrue);
    });

    test(
      'rechnet nur in der Kopie: die übergebene Liste bleibt unverändert',
      () {
        final pantry = <PantryItem>[item('p1', 'Mehl', 1000, 'g')];
        consumer.consume(
          pantry: pantry,
          ingredients: <Ingredient>[ing('i1', 'Mehl', 250, 'g')],
        );
        expect(pantry.single.quantity, const Quantity(1000, 'g'));
      },
    );
  });

  group('Herkunft eines Vorratseintrags', () {
    test('von Hand angelegt: keine Einkaufsherkunft', () {
      final manual = item('abc', 'Mehl', 1, 'kg');
      expect(manual.isPurchase, isFalse);
      expect(manual.purchaseKey, isNull);
    });

    test(
      'abgehakte Plan-Zeile: Woche und Zeilenschlüssel stecken in der ID',
      () {
        final id = PantryItem.purchaseIdForAuto('2026-10-05', 'nudel|g');
        final bought = item(id, 'Nudeln', 250, 'g');
        expect(bought.isPurchase, isTrue);
        expect(bought.purchaseKey, '2026-10-05|nudel|g');
      },
    );

    test('abgehakter manueller Artikel', () {
      final bought = item(
        PantryItem.purchaseIdForManual('m7'),
        'Milch',
        1,
        'none',
      );
      expect(bought.purchaseKey, 'manual:m7');
    });

    test('überlebt die Sicherung als JSON (ID bleibt erhalten)', () {
      final bought = item(
        PantryItem.purchaseIdForAuto('2026-10-05', 'mehl|g'),
        'Mehl',
        400,
        'g',
      );
      final copy = PantryItem.fromJson(bought.toJson(), 'pantry[0]');
      expect(copy.id, bought.id);
      expect(copy.isPurchase, isTrue);
    });
  });
}
