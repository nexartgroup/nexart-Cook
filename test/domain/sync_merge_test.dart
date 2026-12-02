import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/json_utils.dart';
import 'package:nexart_cook/domain/sync/sync_data.dart';
import 'package:nexart_cook/domain/sync/sync_merge.dart';

import '../support/builders.dart';

SyncData _data({
  List<JsonMap> persons = const <JsonMap>[],
  List<JsonMap> recipes = const <JsonMap>[],
  List<JsonMap> meals = const <JsonMap>[],
  List<JsonMap> manual = const <JsonMap>[],
  List<JsonMap> pantry = const <JsonMap>[],
}) => SyncData.fromJson(<String, Object?>{
  'persons': persons,
  'recipes': recipes,
  'meals': meals,
  'manualItems': manual,
  'pantry': pantry,
}, 'test');

JsonMap _person(String id, String name) => <String, Object?>{
  'id': id,
  'name': name,
};

JsonMap _recipe(
  String id,
  String name, {
  double grams = 250,
  String updated = '2026-10-01T10:00:00.000Z',
  String? description,
}) => <String, Object?>{
  'id': id,
  'name': name,
  'yield': <String, Object?>{'amount': 2.0, 'unit': 'portion'},
  'ingredients': <Object?>[
    <String, Object?>{
      'id': 'i',
      'name': 'Nudeln',
      'amount': grams,
      'unit': 'g',
    },
  ],
  'description': ?description,
  'updatedAt': updated,
};

JsonMap _meal(
  String id,
  String recipe, {
  String date = '2026-10-07',
  List<String> persons = const <String>[],
  double quantity = 2,
}) => <String, Object?>{
  'id': id,
  'date': date,
  'slot': 'dinner',
  'recipe': recipe,
  'quantity': quantity,
  'persons': persons,
};

JsonMap _stock(String id, double amount, {String? expires}) =>
    <String, Object?>{
      'id': id,
      'name': 'Mehl',
      'amount': amount,
      'unit': 'g',
      'expiresOn': ?expires,
    };

JsonMap _item(String id, {double amount = 1, bool checked = false}) =>
    <String, Object?>{
      'id': id,
      'name': 'Milch',
      'amount': amount,
      'unit': 'l',
      'checked': checked,
    };

SyncData _merge(SyncData local, SyncData remote, [SyncData? base]) =>
    const SyncMerger().merge(local: local, remote: remote, base: base);

void main() {
  test('Beispielbestand übersteht Hin und Zurück', () {
    final backup = sampleBackupData(withImages: false);
    final data = SyncData.fromBackup(backup);
    expect(
      data.of(SyncKind.persons).values.first,
      isNot(contains('householdId')),
    );
    expect(data.of(SyncKind.checks).keys, <String>['2026-10-05|pizza|pack']);
    final again = SyncData.fromBackup(
      SyncData.fromJson(data.toJson(), 'x').toBackup(backup),
    );
    for (final kind in SyncKind.values) {
      expect(again.of(kind).keys, data.of(kind).keys, reason: kind.name);
      for (final id in data.of(kind).keys) {
        expect(
          SyncMerger.same(again.of(kind)[id], data.of(kind)[id]),
          isTrue,
          reason: '${kind.name} $id',
        );
      }
    }
    expect(data.imageIds, <String>{'img-r1', 'img-p1'});
  });

  test('erster Abgleich: alles zusammen, Gleiches nur einmal', () {
    final local = _data(
      persons: <JsonMap>[_person('a', 'Anna')],
      recipes: <JsonMap>[_recipe('r1', 'Pasta')],
      meals: <JsonMap>[
        _meal('m1', 'r1', persons: <String>['a']),
      ],
      pantry: <JsonMap>[_stock('p1', 500)],
    );
    final remote = _data(
      persons: <JsonMap>[_person('x', 'anna'), _person('y', 'Ben')],
      recipes: <JsonMap>[_recipe('r9', 'pasta'), _recipe('r2', 'Suppe')],
      meals: <JsonMap>[
        _meal('m9', 'r9', persons: <String>['x']),
        _meal('m2', 'r2', date: '2026-10-08', persons: <String>['y']),
      ],
      pantry: <JsonMap>[_stock('p9', 800)],
    );
    final merged = _merge(local, remote);
    expect(merged.of(SyncKind.persons).keys, <String>['a', 'y']);
    expect(merged.of(SyncKind.recipes).keys, <String>['r1', 'r2']);
    expect(merged.of(SyncKind.meals).keys, <String>['m1', 'm2']);
    expect(merged.of(SyncKind.meals)['m2']!['persons'], <Object?>['y']);
    // Derselbe Vorrat auf beiden Handys wird nicht verdoppelt.
    expect(merged.of(SyncKind.pantry).values.single['amount'], 500);
  });

  test('Änderungen und Löschungen einer Seite wandern mit', () {
    final base = _data(
      recipes: <JsonMap>[_recipe('r1', 'Pasta'), _recipe('r2', 'Suppe')],
      manual: <JsonMap>[_item('s1'), _item('s2', amount: 3)],
    );
    final local = _data(
      recipes: <JsonMap>[_recipe('r1', 'Pasta'), _recipe('r2', 'Suppe')],
      manual: <JsonMap>[_item('s1'), _item('s2', amount: 3)],
    );
    final remote = _data(
      recipes: <JsonMap>[_recipe('r1', 'Pasta neu')],
      manual: <JsonMap>[_item('s1', checked: true), _item('s2', amount: 3)],
    );
    final merged = _merge(local, remote, base);
    expect(merged.of(SyncKind.recipes).keys, <String>['r1']);
    expect(merged.of(SyncKind.recipes)['r1']!['name'], 'Pasta neu');
    expect(merged.of(SyncKind.manualItems)['s1']!['checked'], isTrue);
  });

  test('Ändern gewinnt gegen Löschen', () {
    final base = _data(recipes: <JsonMap>[_recipe('r1', 'Pasta')]);
    final local = _data();
    final remote = _data(
      recipes: <JsonMap>[_recipe('r1', 'Pasta', description: 'neu')],
    );
    expect(_merge(local, remote, base).of(SyncKind.recipes).keys, <String>[
      'r1',
    ]);
    expect(_merge(remote, local, base).of(SyncKind.recipes).keys, <String>[
      'r1',
    ]);
  });

  test('beide geändert: Rezept neuer, sonst Feld für Feld', () {
    final base = _data(
      recipes: <JsonMap>[_recipe('r1', 'Pasta')],
      manual: <JsonMap>[_item('s1')],
    );
    final local = _data(
      recipes: <JsonMap>[
        _recipe('r1', 'Lokal', updated: '2026-10-02T10:00:00.000Z'),
      ],
      manual: <JsonMap>[_item('s1', checked: true)],
    );
    final remote = _data(
      recipes: <JsonMap>[
        _recipe('r1', 'Fern', updated: '2026-10-03T10:00:00.000Z'),
      ],
      manual: <JsonMap>[_item('s1', amount: 2)],
    );
    final merged = _merge(local, remote, base);
    expect(merged.of(SyncKind.recipes)['r1']!['name'], 'Fern');
    final item = merged.of(SyncKind.manualItems)['s1']!;
    expect(item['checked'], isTrue);
    expect(item['amount'], 2);
  });

  test('Vorrat: Verbrauch und Einkauf addieren sich', () {
    final base = _data(pantry: <JsonMap>[_stock('p', 500)]);
    // Hier 200 g verkocht, dort 500 g gekauft.
    final merged = _merge(
      _data(pantry: <JsonMap>[_stock('p', 300)]),
      _data(pantry: <JsonMap>[_stock('p', 1000, expires: '2026-12-01')]),
      base,
    );
    expect(merged.of(SyncKind.pantry)['p']!['amount'], 800);
    expect(merged.of(SyncKind.pantry)['p']!['expiresOn'], '2026-12-01');
    // Hier alles verbraucht, dort nur ein Teil: weg.
    expect(
      _merge(
        _data(),
        _data(pantry: <JsonMap>[_stock('p', 300)]),
        base,
      ).of(SyncKind.pantry),
      isEmpty,
    );
    // Hier alles verbraucht, dort nachgekauft: der Nachkauf bleibt.
    expect(
      _merge(
        _data(),
        _data(pantry: <JsonMap>[_stock('p', 900)]),
        base,
      ).of(SyncKind.pantry)['p']!['amount'],
      400,
    );
  });

  test('geplante Mahlzeit hält das Rezept, fehlende Personen fallen weg', () {
    final base = _data(
      persons: <JsonMap>[_person('a', 'Anna'), _person('b', 'Ben')],
      recipes: <JsonMap>[_recipe('r1', 'Pasta')],
    );
    final local = _data(persons: <JsonMap>[_person('a', 'Anna')]);
    final remote = _data(
      persons: <JsonMap>[_person('a', 'Anna'), _person('b', 'Ben')],
      recipes: <JsonMap>[_recipe('r1', 'Pasta')],
      meals: <JsonMap>[
        _meal('m', 'r1', persons: <String>['a', 'b']),
      ],
    );
    final merged = _merge(local, remote, base);
    expect(merged.of(SyncKind.recipes).keys, <String>['r1']);
    expect(merged.of(SyncKind.meals)['m']!['persons'], <Object?>['a']);
  });

  test('gleich trotz anderer Schreibweise', () {
    expect(
      SyncMerger.same(
        <String, Object?>{'a': 2, 'createdAt': '2026-10-07T08:00:00.000123Z'},
        <String, Object?>{'createdAt': '2026-10-07T08:00:00.000Z', 'a': 2.0},
      ),
      isTrue,
    );
  });

  test('Änderungen werden gezählt', () {
    final changes = SyncMerger.changes(
      _data(manual: <JsonMap>[_item('a'), _item('b')]),
      _data(manual: <JsonMap>[_item('a', checked: true), _item('c')]),
    );
    expect(changes.added[SyncKind.manualItems], 1);
    expect(changes.changed[SyncKind.manualItems], 1);
    expect(changes.removed[SyncKind.manualItems], 1);
    expect(changes.count(SyncKind.recipes), 0);
  });
}
