import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/data/storage_exception.dart';
import 'package:nexart_cook/domain/models/household.dart';

import '../../support/test_app.dart';
import 'household_test_support.dart';

Person _person(TestEnv env, String id) => householdOf(env).personById(id)!;

Future<void> _openEditorFor(WidgetTester tester, String personId) async {
  await tapVisible(tester, key('person-edit-$personId'));
}

Future<void> _addTag(WidgetTester tester, String fieldKey, String text) async {
  await tester.ensureVisible(key(fieldKey));
  await tester.pump();
  await tester.enterText(key(fieldKey), text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

void main() {
  group('Liste und Haushaltsname', () {
    testWidgets('Ohne Personen lädt ein Leerzustand zum Anlegen ein', (
      tester,
    ) async {
      final env = await TestEnv.create();
      await pumpHousehold(tester, env);
      expect(find.text('Lege die Personen an, die mitessen'), findsOneWidget);
      expect(
        find.textContaining('verschiedene Rezepte für verschiedene Leute'),
        findsOneWidget,
      );
      expect(key('household-add-person'), findsNothing);

      await tester.tap(key('household-empty-add'));
      await tester.pumpAndSettle();
      // Der Editor öffnet sich leer.
      expect(find.text('Person hinzufügen'), findsWidgets);
      expect(
        tester.widget<TextField>(key('person-name')).controller!.text,
        isEmpty,
      );
      expect(key('person-delete'), findsNothing);
    });

    testWidgets(
      'Die Liste zeigt Haushalt, Personen, Ernährungsform, Einschränkungen, Tags und Status',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);

        expect(find.text('Familie Muster'), findsOneWidget);
        expect(find.text('Anna'), findsOneWidget);
        expect(find.text('Ben'), findsOneWidget);
        expect(find.text('Vegetarisch'), findsOneWidget);
        expect(find.text('Eltern'), findsOneWidget);
        expect(find.text('Erdnüsse'), findsOneWidget);
        // Status steht als Text da, nicht nur als Schalterstellung.
        expect(tester.widget<Text>(key('person-status-p1')).data, 'Aktiv');
        expect(tester.widget<Text>(key('person-status-p2')).data, 'Inaktiv');
        expect(tester.widget<Switch>(key('person-active-p1')).value, isTrue);
        expect(tester.widget<Switch>(key('person-active-p2')).value, isFalse);
        // Einschränkung trägt zusätzlich ein Symbol.
        expect(find.byIcon(Icons.block), findsOneWidget);
        expect(key('household-add-person'), findsOneWidget);
      },
    );

    testWidgets('Den Haushalt umbenennen', (tester) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await tester.tap(key('household-rename'));
      await tester.pumpAndSettle();
      expect(find.text('Haushalt umbenennen'), findsWidgets);
      expect(
        tester.widget<TextField>(key('household-name-field')).controller!.text,
        'Familie Muster',
      );

      await tester.enterText(key('household-name-field'), '  Meine WG  ');
      await tester.tap(key('household-rename-confirm'));
      await tester.pumpAndSettle();
      expect(householdOf(env).household.name, 'Meine WG');
      expect(find.text('Meine WG'), findsOneWidget);
      // Dauerhaft gespeichert.
      expect((await env.store.household.loadHousehold())!.name, 'Meine WG');
    });

    testWidgets(
      'Ein leerer Haushaltsname wird abgelehnt, Abbrechen ändert nichts',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await tester.tap(key('household-rename'));
        await tester.pumpAndSettle();
        await tester.enterText(key('household-name-field'), '   ');
        await tester.tap(key('household-rename-confirm'));
        await tester.pumpAndSettle();
        expect(find.text('Bitte gib einen Namen ein.'), findsOneWidget);
        expect(householdOf(env).household.name, 'Familie Muster');
        await tester.tap(find.text('Abbrechen'));
        await tester.pumpAndSettle();
        expect(householdOf(env).household.name, 'Familie Muster');
      },
    );

    testWidgets(
      'Aktiv/Inaktiv lässt sich per Schalter umstellen und bleibt gespeichert',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await tester.tap(key('person-active-p2'));
        await tester.pumpAndSettle();
        expect(_person(env, 'p2').active, isTrue);
        expect(tester.widget<Text>(key('person-status-p2')).data, 'Aktiv');
        expect(householdOf(env).activePersons.map((p) => p.id), <String>[
          'p1',
          'p2',
        ]);
        expect(
          (await env.store.household.loadPersons())
              .firstWhere((p) => p.id == 'p2')
              .active,
          isTrue,
        );

        await tester.tap(key('person-active-p1'));
        await tester.pumpAndSettle();
        expect(_person(env, 'p1').active, isFalse);
        expect(tester.widget<Text>(key('person-status-p1')).data, 'Inaktiv');
      },
    );

    testWidgets('Der Schalter hat ein Semantics-Label mit Name und Zustand', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      final anna = find.bySemanticsLabel('Anna aktiv');
      expect(anna, findsOneWidget);
      final data = tester.getSemantics(anna);
      // ignore: deprecated_member_use
      expect(data.hasFlag(SemanticsFlag.hasToggledState), isTrue);
      // ignore: deprecated_member_use
      expect(data.hasFlag(SemanticsFlag.isToggled), isTrue);
      final ben = tester.getSemantics(find.bySemanticsLabel('Ben aktiv'));
      // ignore: deprecated_member_use
      expect(ben.hasFlag(SemanticsFlag.isToggled), isFalse);
      // Die Personenzeile nennt Name, Status und Angaben.
      expect(
        find.bySemanticsLabel(RegExp(r'^Anna, Aktiv, Vegetarisch, Eltern$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Ben, Inaktiv, Einschränkungen: Erdnüsse$'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Der Schalter lässt sich per Screenreader umschalten', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      tester.semantics.tap(find.semantics.byLabel('Ben aktiv'));
      await tester.pumpAndSettle();
      expect(_person(env, 'p2').active, isTrue);
      handle.dispose();
    });

    testWidgets('Touch-Ziele sind mindestens 48 dp groß', (tester) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      for (final k in <String>[
        'household-rename',
        'person-edit-p1',
        'person-active-p1',
        'household-add-person',
      ]) {
        final size = tester.getSize(key(k));
        expect(size.height, greaterThanOrEqualTo(48), reason: k);
        expect(size.width, greaterThanOrEqualTo(48), reason: k);
      }
    });

    testWidgets('Englisch: Texte und Leerzustand', (tester) async {
      final env = await TestEnv.create();
      await pumpHousehold(tester, env, locale: const Locale('en'));
      expect(find.text('Add the people who eat with you'), findsOneWidget);
      expect(find.text('Add person'), findsOneWidget);
      expect(find.text('Household name'), findsOneWidget);
    });
  });

  group('Person anlegen', () {
    testWidgets('Der Name ist Pflicht', (tester) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await tester.tap(key('household-add-person'));
      await tester.pumpAndSettle();
      await tapVisible(tester, key('person-save'));
      expect(find.text('Bitte gib einen Namen ein.'), findsOneWidget);
      expect(householdOf(env).persons.length, 2);
      // Mit Leerzeichen allein ebenfalls nicht.
      await tester.enterText(key('person-name'), '   ');
      await tapVisible(tester, key('person-save'));
      expect(find.text('Bitte gib einen Namen ein.'), findsOneWidget);
      expect(householdOf(env).persons.length, 2);
      // Tippen räumt den Fehler weg.
      await tester.enterText(key('person-name'), 'C');
      await tester.pump();
      expect(find.text('Bitte gib einen Namen ein.'), findsNothing);
    });

    testWidgets(
      'Person mit Ernährungsformen, Einschränkungen und Tags anlegen',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await tester.tap(key('household-add-person'));
        await tester.pumpAndSettle();

        await tester.enterText(key('person-name'), '  Clara  ');
        await tapVisible(tester, key('diet-vegan'));
        await tapVisible(tester, key('diet-gluten_free'));
        await _addTag(tester, 'person-restrictions-field', 'Nüsse');
        await _addTag(tester, 'person-restrictions-field', 'koriander');
        await _addTag(tester, 'person-tags-field', 'Kind');
        expect(find.byTooltip('„Nüsse“ entfernen'), findsOneWidget);
        await tapVisible(tester, key('person-save'));

        // Zurück in der Liste, Person ist da.
        expect(find.text('Haushalt'), findsOneWidget);
        final clara = householdOf(
          env,
        ).persons.firstWhere((p) => p.name == 'Clara');
        expect(clara.dietIds, <String>['vegan', 'gluten_free']);
        expect(clara.restrictions, <String>['Nüsse', 'koriander']);
        expect(clara.tags, <String>['Kind']);
        expect(clara.active, isTrue);
        expect(clara.householdId, 'h1');
        expect(clara.sortOrder, 2);
        expect(find.text('Clara'), findsOneWidget);
        expect(find.text('Vegan'), findsOneWidget);
        expect(find.text('Glutenfrei'), findsOneWidget);
        // Dauerhaft gespeichert.
        expect(
          (await env.store.household.loadPersons()).any(
            (p) => p.name == 'Clara',
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'Noch nicht bestätigter Text im Einschränkungsfeld geht beim Speichern nicht verloren',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await tester.tap(key('household-add-person'));
        await tester.pumpAndSettle();
        await tester.enterText(key('person-name'), 'Dora');
        await tester.ensureVisible(key('person-restrictions-field'));
        await tester.pump();
        await tester.enterText(key('person-restrictions-field'), 'Soja');
        await tester.ensureVisible(key('person-tags-field'));
        await tester.pump();
        await tester.enterText(key('person-tags-field'), 'Gast');
        await tapVisible(tester, key('person-save'));
        final dora = householdOf(
          env,
        ).persons.firstWhere((p) => p.name == 'Dora');
        expect(dora.restrictions, <String>['Soja']);
        expect(dora.tags, <String>['Gast']);
      },
    );

    testWidgets(
      'Doppelte Einträge werden ignoriert, Chips lassen sich entfernen',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await tester.tap(key('household-add-person'));
        await tester.pumpAndSettle();
        await _addTag(tester, 'person-restrictions-field', 'Erdnüsse');
        await _addTag(tester, 'person-restrictions-field', 'erdnüsse');
        await _addTag(tester, 'person-restrictions-field', '   ');
        expect(find.text('Erdnüsse'), findsOneWidget);
        await tester.tap(find.byTooltip('„Erdnüsse“ entfernen'));
        await tester.pumpAndSettle();
        expect(find.text('Erdnüsse'), findsNothing);
      },
    );

    testWidgets('Der Plus-Knopf fügt Einschränkungen hinzu', (tester) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await tester.tap(key('household-add-person'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(key('person-restrictions-field'));
      await tester.pump();
      await tester.enterText(key('person-restrictions-field'), 'Fisch');
      await tester.tap(find.byTooltip('Einschränkung hinzufügen'));
      await tester.pumpAndSettle();
      expect(find.text('Fisch'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(key('person-restrictions-field'))
            .controller!
            .text,
        isEmpty,
      );
    });

    testWidgets('Eine neue Person kann gleich inaktiv angelegt werden', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await tester.tap(key('household-add-person'));
      await tester.pumpAndSettle();
      await tester.enterText(key('person-name'), 'Gast');
      await tapVisible(tester, key('person-active'));
      await tapVisible(tester, key('person-save-action'));
      final guest = householdOf(
        env,
      ).persons.firstWhere((p) => p.name == 'Gast');
      expect(guest.active, isFalse);
      expect(householdOf(env).activePersons.map((p) => p.name), <String>[
        'Anna',
      ]);
    });
  });

  group('Person bearbeiten', () {
    testWidgets('Der Editor zeigt die gespeicherten Angaben', (tester) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await _openEditorFor(tester, 'p2');
      expect(find.text('Person bearbeiten'), findsOneWidget);
      expect(
        tester.widget<TextField>(key('person-name')).controller!.text,
        'Ben',
      );
      expect(
        tester.widget<SwitchListTile>(key('person-active')).value,
        isFalse,
      );
      expect(find.text('Erdnüsse'), findsOneWidget);
      expect(
        tester.widget<FilterChip>(key('diet-vegetarian')).selected,
        isFalse,
      );
      expect(key('person-delete'), findsOneWidget);
    });

    testWidgets(
      'Name, Ernährungsform, Einschränkungen, Tags und Status ändern',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await _openEditorFor(tester, 'p1');
        expect(
          tester.widget<FilterChip>(key('diet-vegetarian')).selected,
          isTrue,
        );

        await tester.enterText(key('person-name'), 'Anna Maria');
        await tapVisible(tester, key('diet-vegetarian')); // abwählen
        await tapVisible(tester, key('diet-lactose_free'));
        await _addTag(tester, 'person-restrictions-field', 'Sellerie');
        await tester.ensureVisible(find.byTooltip('„Eltern“ entfernen'));
        await tester.pump();
        await tester.tap(find.byTooltip('„Eltern“ entfernen'));
        await tester.pumpAndSettle();
        await tapVisible(tester, key('person-active'));
        await tapVisible(tester, key('person-save'));

        final anna = _person(env, 'p1');
        expect(anna.name, 'Anna Maria');
        expect(anna.dietIds, <String>['lactose_free']);
        expect(anna.restrictions, <String>['Sellerie']);
        expect(anna.tags, isEmpty);
        expect(anna.active, isFalse);
        // Wird nicht neu angelegt: gleiche ID, gleiche Reihenfolge.
        expect(householdOf(env).persons.length, 2);
        expect(anna.sortOrder, 0);
        expect(find.text('Anna Maria'), findsOneWidget);
        expect(find.text('Laktosefrei'), findsOneWidget);
      },
    );

    testWidgets('Das Foto lässt sich aus der Galerie wählen und entfernen', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await _openEditorFor(tester, 'p2'); // Ben hat kein Foto
      expect(key('person-photo-remove'), findsNothing);

      env.files.images.add(fakePhoto());
      await tester.tap(key('person-photo-gallery'));
      await tester.pumpAndSettle();
      expect(key('person-photo-preview'), findsOneWidget);
      expect(key('person-photo-remove'), findsOneWidget);
      await tapVisible(tester, key('person-save'));

      final ben = _person(env, 'p2');
      expect(ben.imageId, isNotNull);
      expect(env.images.files.containsKey(ben.imageId), isTrue);

      // Wieder öffnen und entfernen: auch die Bilddatei wird gelöscht.
      final imageId = ben.imageId!;
      await _openEditorFor(tester, 'p2');
      await tester.tap(key('person-photo-remove'));
      await tester.pumpAndSettle();
      await tapVisible(tester, key('person-save'));
      expect(_person(env, 'p2').imageId, isNull);
      expect(env.images.files.containsKey(imageId), isFalse);
    });

    testWidgets(
      'Das Foto lässt sich mit der Kamera aufnehmen; Abbrechen der Auswahl ändert nichts',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await _openEditorFor(tester, 'p2');
        await tester.tap(
          key('person-photo-camera'),
        ); // nichts vorbereitet = abgebrochen
        await tester.pumpAndSettle();
        expect(key('person-photo-preview'), findsNothing);
        env.files.images.add(fakePhoto());
        await tester.tap(key('person-photo-camera'));
        await tester.pumpAndSettle();
        expect(key('person-photo-preview'), findsOneWidget);
      },
    );

    testWidgets(
      'Scheitert die Foto-Auswahl, erscheint eine verständliche Meldung',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await _openEditorFor(tester, 'p2');
        env.files.throwOnPick = Exception(
          'PlatformException(camera_access_denied)',
        );
        await tester.tap(key('person-photo-camera'));
        await tester.pumpAndSettle();
        expect(find.textContaining('PlatformException'), findsNothing);
        expect(find.textContaining('Etwas ist schiefgelaufen'), findsOneWidget);
      },
    );

    testWidgets(
      'Scheitert das Speichern, bleibt der Editor offen und zeigt eine verständliche Meldung',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await _openEditorFor(tester, 'p2');
        await tester.enterText(key('person-name'), 'Benno');
        env.store.failWith = const StorageException(
          StorageErrorCode.diskFull,
          details: 'SQLITE_FULL',
        );
        await tapVisible(tester, key('person-save'));
        expect(find.text('Person bearbeiten'), findsOneWidget);
        expect(find.textContaining('SQLITE'), findsNothing);
        expect(
          find.textContaining('Speicher deines Geräts ist voll'),
          findsOneWidget,
        );
        env.store.failWith = null;
        expect(_person(env, 'p2').name, 'Ben');
        // Erneut speichern klappt, sobald das Problem behoben ist.
        await tapVisible(tester, key('person-save'));
        expect(_person(env, 'p2').name, 'Benno');
      },
    );

    testWidgets('Ungespeicherte Änderungen: Zurück fragt nach', (tester) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await _openEditorFor(tester, 'p2');
      await tester.enterText(key('person-name'), 'Benjamin');
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Änderungen verwerfen?'), findsOneWidget);

      await tester.tap(find.text('Weiter bearbeiten'));
      await tester.pumpAndSettle();
      expect(find.text('Person bearbeiten'), findsOneWidget);

      // Auch die Zurück-Taste des Systems fragt nach.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Änderungen verwerfen?'), findsOneWidget);
      await tester.tap(find.text('Verwerfen'));
      await tester.pumpAndSettle();
      expect(find.text('Person bearbeiten'), findsNothing);
      expect(_person(env, 'p2').name, 'Ben');
    });

    testWidgets('Ohne Änderungen schließt Zurück den Editor sofort', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await _openEditorFor(tester, 'p1');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Änderungen verwerfen?'), findsNothing);
      expect(find.text('Person bearbeiten'), findsNothing);
    });

    testWidgets(
      'Mit "Bewegung reduzieren" öffnet der Editor ohne Seitenübergang',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await env.state!.settings.setReduceMotion(true);
        await tester.pump();
        await tester.tap(key('person-edit-p1'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        expect(find.text('Person bearbeiten'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Person bearbeiten')).dx,
          lessThan(100),
        );
      },
    );
  });

  group('Person löschen', () {
    testWidgets(
      'Löschen erklärt die Folgen und entfernt die Person aus geplanten Mahlzeiten',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        final plan = env.state!.plan;
        // Vorher: Anna ist in beiden Mahlzeiten, Ben in einer.
        expect(plan.entryById('e1')!.personIds, <String>['p1', 'p2']);
        expect(plan.entryById('e2')!.personIds, <String>['p1']);

        await _openEditorFor(tester, 'p1');
        await tapVisible(tester, key('person-delete'));
        expect(find.text('Anna löschen?'), findsOneWidget);
        expect(
          find.textContaining(
            'Anna wird auch aus allen geplanten Mahlzeiten entfernt',
          ),
          findsOneWidget,
        );
        // Noch ist nichts passiert.
        expect(householdOf(env).persons.length, 2);

        await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
        await tester.pumpAndSettle();
        expect(householdOf(env).persons.map((p) => p.name), <String>['Ben']);
        expect(find.text('Anna'), findsNothing);
        expect(find.text('Anna wurde gelöscht.'), findsOneWidget);
        // Die Plan-Einträge bleiben, verlieren aber die Person.
        expect(plan.entryById('e1')!.personIds, <String>['p2']);
        expect(plan.entryById('e2'), isNotNull);
        expect(plan.entryById('e2')!.personIds, isEmpty);
        // Auch im Speicher.
        final stored = await env.store.plan.loadAll();
        expect(stored.firstWhere((e) => e.id == 'e2').personIds, isEmpty);
        // Das Foto der Person ist weg.
        expect(env.images.files.containsKey('img-p1'), isFalse);
      },
    );

    testWidgets('Abbrechen behält die Person', (tester) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      await _openEditorFor(tester, 'p1');
      await tapVisible(tester, key('person-delete'));
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(householdOf(env).persons.length, 2);
      expect(env.state!.plan.entryById('e2')!.personIds, <String>['p1']);
      expect(find.text('Person bearbeiten'), findsOneWidget);
    });

    testWidgets('Die letzte Person zu löschen führt zurück zum Leerzustand', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpHousehold(tester, env);
      for (final id in <String>['p1', 'p2']) {
        await _openEditorFor(tester, id);
        await tapVisible(tester, key('person-delete'));
        await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
        await tester.pumpAndSettle();
        // Die Meldung der ersten Löschung würde sonst den Knopf verdecken.
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
      }
      expect(householdOf(env).persons, isEmpty);
      expect(find.text('Lege die Personen an, die mitessen'), findsOneWidget);
    });

    testWidgets(
      'Scheitert das Löschen, bleibt die Person und die Meldung ist verständlich',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env);
        await _openEditorFor(tester, 'p1');
        env.store.failWith = Exception('database is locked');
        await tapVisible(tester, key('person-delete'));
        await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
        await tester.pumpAndSettle();
        expect(find.textContaining('database is locked'), findsNothing);
        expect(find.textContaining('Etwas ist schiefgelaufen'), findsOneWidget);
        env.store.failWith = null;
        expect(householdOf(env).persons.length, 2);
      },
    );
  });

  group('Layout', () {
    testWidgets(
      'Keine Overflows bei 360x640 dp und Textskalierung 1,3 (Liste)',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env, size: smallPhone, textScale: 1.3);
        // Mehr Angaben, damit die Chips umbrechen müssen.
        await householdOf(env).savePerson(
          _person(env, 'p1').copyWith(
            name: 'Anna-Lena Müller-Schmidt',
            dietIds: <String>[
              'vegetarian',
              'gluten_free',
              'lactose_free',
              'nut_free',
            ],
            restrictions: <String>['Erdnüsse', 'Sellerie', 'Koriander'],
            tags: <String>['Eltern', 'Kochbegeistert'],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final list = find.byType(Scrollable).first;
        for (var i = 0; i < 4; i++) {
          await tester.drag(list, const Offset(0, -250));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'Scrollschritt $i');
        }
        await tester.tap(key('household-rename'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Keine Overflows bei 360x640 dp und Textskalierung 1,3 (Editor)',
      (tester) async {
        final env = await sampleEnv();
        await pumpHousehold(tester, env, size: smallPhone, textScale: 1.3);
        await tester.tap(key('person-edit-p1'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final k in <String>[
          'person-photo-camera',
          'person-photo-gallery',
        ]) {
          expect(
            tester.getSize(key(k)).height,
            greaterThanOrEqualTo(48),
            reason: k,
          );
        }
        for (final k in <String>[
          'person-photo-gallery',
          'person-name',
          'person-active',
          'diet-kosher',
          'person-restrictions-field',
          'person-tags-field',
          'person-save',
          'person-delete',
        ]) {
          await tester.ensureVisible(key(k));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: k);
        }
        for (final k in <String>['person-save', 'person-delete']) {
          expect(
            tester.getSize(key(k)).height,
            greaterThanOrEqualTo(48),
            reason: k,
          );
        }
      },
    );

    testWidgets('Englisch und dunkles Theme laufen ohne Fehler', (
      tester,
    ) async {
      final env = await sampleEnv();
      await pumpHousehold(
        tester,
        env,
        size: smallPhone,
        textScale: 1.3,
        locale: const Locale('en'),
        themeMode: ThemeMode.dark,
      );
      expect(find.text('Household name'), findsOneWidget);
      await tester.tap(key('person-edit-p2'));
      await tester.pumpAndSettle();
      expect(find.text('Edit person'), findsOneWidget);
      expect(find.text('Vegetarian'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
