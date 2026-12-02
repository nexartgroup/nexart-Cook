import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_services.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/data/services/backup_service.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/data/storage_exception.dart';
import 'package:nexart_cook/domain/backup/backup_codec.dart';
import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/domain/backup/backup_exception.dart';
import 'package:nexart_cook/domain/models/household.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/settings/backup_screen.dart';

import '../../support/builders.dart';
import '../../support/fakes.dart';
import '../../support/test_app.dart';
import 'settings_host.dart';

const Size _tall = Size(420, 2600);
const String _password = 'geheim-1234';

Future<(TestEnv, AppState)> _pump(
  WidgetTester tester, {
  bool sample = true,
  Size size = _tall,
  Locale locale = const Locale('de'),
  AppServicesTransform? transform,
}) async {
  final env = sample ? await TestEnv.withSampleData() : await TestEnv.create();
  final services = transform == null ? env.services : transform(env);
  final state = await pumpReactiveApp(
    tester,
    services,
    const BackupScreen(),
    systemLocale: locale,
    size: size,
  );
  return (env, state);
}

typedef AppServicesTransform = AppServices Function(TestEnv env);

/// Lässt Eingabe-Callbacks, Futures und Dialoganimationen durchlaufen, ohne auf
/// endlose Animationen (Fortschrittsbalken) zu warten.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrollt zum Element, falls die (lazy gebaute) Liste es noch nicht aufgebaut hat.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.dragUntilVisible(
      finder,
      find.byType(ListView).first,
      const Offset(0, -200),
    );
  }
  await tester.ensureVisible(finder.first);
  await tester.pump();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await _reveal(tester, finder);
  await tester.tap(finder.first);
  await _settle(tester);
}

/// Schaltfläche (egal welcher Art) mit dem Beschriftungstext [label].
Finder _button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

Future<void> _tapButton(WidgetTester tester, String label) async {
  final finder = _button(label);
  await _reveal(tester, finder);
  await tester.tap(finder.first);
  await _settle(tester);
}

/// Backup-Datei aus dem Beispielbestand, ohne die Oberfläche zu benutzen.
/// Die Verschlüsselung läuft mit echtem Zeitgeber (`runAsync`).
Future<Uint8List> _sampleBackup(
  WidgetTester tester, {
  bool compress = true,
  String? password,
}) async {
  final bytes = await tester.runAsync(() async {
    final source = await TestEnv.withSampleData();
    final file = await source.services.backup.createBackup(
      compress: compress,
      password: password,
    );
    return file.bytes;
  });
  return bytes!;
}

/// Ein anderes, kleines Backup (ein Rezept, Einstellungen Englisch/Dunkel).
Uint8List _otherBackup() {
  const household = Household(id: 'h9', name: 'Neu');
  final soup = recipe(
    id: 'r-suppe',
    name: 'Gemüsesuppe',
    yieldQuantity: const Quantity(4, 'portion'),
    ingredients: <Ingredient>[
      ing('i1', 'Möhren', 300, 'g', category: 'produce'),
    ],
  );
  final data = BackupData(
    household: household,
    recipes: <Recipe>[soup],
    settings: const <String, Object?>{'themeMode': 'dark', 'language': 'en'},
  );
  return const BackupCodec().encodeJson(data, createdAt: DateTime(2026, 9, 1));
}

PickedFile _file(String name, List<int> bytes) =>
    PickedFile(name: name, bytes: Uint8List.fromList(bytes));

Map<String, Object?> _decodeJson(List<int> bytes) =>
    jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;

/// Teilen-Dienst, der beim ersten Aufruf scheitert und danach funktioniert.
class _FlakyShare extends FakeShareService {
  int calls = 0;

  @override
  Future<void> shareFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? subject,
    String? text,
  }) async {
    calls++;
    if (calls == 1) throw const FileSystemException('intern: share failed');
    await super.shareFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
      subject: subject,
      text: text,
    );
  }
}

Future<R> _failingRunner<Q, R>(
  FutureOr<R> Function(Q message) callback,
  Q message,
) async => throw const StorageException(
  StorageErrorCode.diskFull,
  details: 'SQLITE_FULL /data/x.db',
);

void main() {
  group('Backup erstellen', () {
    testWidgets(
      'komprimiert (.json.gz): Datei wird geteilt, Inhalt ist lesbar',
      (tester) async {
        final (env, _) = await _pump(tester);
        await _tapButton(tester, 'Backup erstellen und teilen');

        expect(env.share.sharedFiles, hasLength(1));
        final shared = env.share.sharedFiles.single;
        expect(shared.fileName, 'nexartcook-backup.json.gz');
        expect(shared.bytes.sublist(0, 2), <int>[0x1f, 0x8b]);
        final json = _decodeJson(gzip.decode(shared.bytes));
        expect(json['format'], 'nexartcook-backup');
        expect(json['version'], isA<int>());
        expect(
          (json['data']! as Map<String, Object?>)['recipes'],
          hasLength(2),
        );
        expect(json['includesImages'], isTrue);

        // Zusammenfassung mit Dateiname, Größe und Anzahlen.
        expect(find.text('Backup erstellt'), findsOneWidget);
        expect(find.text('Datei: nexartcook-backup.json.gz'), findsOneWidget);
        expect(find.textContaining('Größe: '), findsOneWidget);
        expect(find.text('2 Rezepte'), findsOneWidget);
        expect(find.text('2 Personen'), findsOneWidget);
        expect(find.text('2 Einträge im Wochenplan'), findsOneWidget);
        expect(find.text('2 Bilder'), findsOneWidget);
        expect(find.text('Erneut teilen'), findsOneWidget);
      },
    );

    testWidgets('lesbar (.json): Klartext-JSON mit Rezeptnamen', (
      tester,
    ) async {
      final (env, _) = await _pump(tester);
      await _tapText(tester, 'Lesbar (.json)');
      await _tapButton(tester, 'Backup erstellen und teilen');

      final shared = env.share.sharedFiles.single;
      expect(shared.fileName, 'nexartcook-backup.json');
      expect(shared.mimeType, 'application/json');
      final text = utf8.decode(shared.bytes);
      expect(text, contains('"format": "nexartcook-backup"'));
      expect(text, contains('Pasta mit Tomatensoße'));
      expect(
        text,
        contains('\n  '),
        reason: 'eingerückt und damit menschenlesbar',
      );
      expect(find.text('Datei: nexartcook-backup.json'), findsOneWidget);
    });

    testWidgets('ohne Bilder: keine Bilddaten im Backup', (tester) async {
      final (env, _) = await _pump(tester);
      await _tapText(tester, 'Bilder einschließen');
      await _tapButton(tester, 'Backup erstellen und teilen');

      final json = _decodeJson(gzip.decode(env.share.sharedFiles.single.bytes));
      expect(json['includesImages'], isFalse);
      expect(json.containsKey('images'), isFalse);
      expect(find.text('0 Bilder'), findsOneWidget);
    });

    testWidgets(
      'verschlüsselt: Passwortprüfung (zu kurz, ungleich), dann ENC-Datei',
      (tester) async {
        final (env, _) = await _pump(tester);
        expect(find.byType(TextFormField), findsNothing);
        await _tapText(tester, 'Mit Passwort verschlüsseln');
        expect(find.byType(TextFormField), findsNWidgets(2));
        expect(
          find.textContaining(
            'Ohne das Passwort ist das Backup nicht wiederherstellbar',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Verschlüsselte Backups sind immer komprimiert.'),
          findsOneWidget,
        );
        expect(find.text('Komprimiert (.json.gz)'), findsNothing);

        // Zu kurz.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Passwort'),
          'abc',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Passwort wiederholen'),
          'abc',
        );
        await _tapButton(tester, 'Backup erstellen und teilen');
        expect(
          find.text('Das Passwort braucht mindestens 8 Zeichen.'),
          findsOneWidget,
        );
        expect(env.share.sharedFiles, isEmpty);

        // Lang genug, aber ungleich.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Passwort'),
          _password,
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Passwort wiederholen'),
          'anders-1234',
        );
        await _tapButton(tester, 'Backup erstellen und teilen');
        expect(
          find.text('Die Passwörter stimmen nicht überein.'),
          findsOneWidget,
        );
        expect(env.share.sharedFiles, isEmpty);

        // Gültig.
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Passwort wiederholen'),
          _password,
        );
        await _tapButton(tester, 'Backup erstellen und teilen');

        expect(env.share.sharedFiles, hasLength(1));
        final shared = env.share.sharedFiles.single;
        expect(shared.fileName, 'nexartcook-backup.json.gz.enc');
        expect(shared.bytes.sublist(0, 3), <int>[0x45, 0x4E, 0x43]);
        expect(
          utf8.decode(shared.bytes, allowMalformed: true),
          isNot(contains('Pasta')),
        );
        final data = await tester.runAsync(
          () =>
              env.services.backup.readBackup(shared.bytes, password: _password),
        );
        expect(data!.recipes, hasLength(2));
        final wrong = await tester.runAsync(() async {
          try {
            await env.services.backup.readBackup(
              shared.bytes,
              password: 'falsch-falsch',
            );
            return null;
          } on BackupException catch (e) {
            return e.code;
          }
        });
        expect(wrong, BackupErrorCode.wrongPassword);
        // Das Passwort bleibt nicht im Eingabefeld stehen.
        expect(find.text(_password), findsNothing);
        expect(find.text('Backup erstellt'), findsOneWidget);
      },
    );

    testWidgets('Passwortfelder lassen sich ein- und ausblenden', (
      tester,
    ) async {
      await _pump(tester);
      await _tapText(tester, 'Mit Passwort verschlüsseln');
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .obscureText,
        isTrue,
      );
      await tester.tap(find.byTooltip('Passwort anzeigen'));
      await tester.pump();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .obscureText,
        isFalse,
      );
      expect(find.byTooltip('Passwort verbergen'), findsOneWidget);
    });

    testWidgets(
      'Teilen schlägt fehl: verständlicher Hinweis, erneut teilen klappt',
      (tester) async {
        final flaky = _FlakyShare();
        final (_, _) = await _pump(
          tester,
          transform: (env) => withOverrides(env.services, share: flaky),
        );
        await _tapButton(tester, 'Backup erstellen und teilen');
        expect(find.text('Backup erstellt'), findsOneWidget);
        expect(
          find.textContaining(
            'konnte aber nicht über das Teilen-Menü weitergegeben werden',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('FileSystemException'), findsNothing);
        expect(flaky.sharedFiles, isEmpty);

        await _tapButton(tester, 'Erneut teilen');
        expect(flaky.sharedFiles, hasLength(1));
        expect(flaky.sharedFiles.single.fileName, 'nexartcook-backup.json.gz');
        expect(
          find.textContaining(
            'konnte aber nicht über das Teilen-Menü weitergegeben werden',
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Fehler beim Erstellen: verständliche Meldung ohne technische Details',
      (tester) async {
        final (env, _) = await _pump(
          tester,
          transform: (env) => withOverrides(
            env.services,
            backup: BackupService(
              store: env.store.data,
              images: env.images,
              runner: _failingRunner,
            ),
          ),
        );
        await _tapButton(tester, 'Backup erstellen und teilen');
        expect(
          find.text('Das Backup konnte nicht erstellt werden'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Speicher deines Geräts ist voll'),
          findsOneWidget,
        );
        expect(find.textContaining('SQLITE'), findsNothing);
        expect(find.textContaining('StorageException'), findsNothing);
        expect(env.share.sharedFiles, isEmpty);
        // Danach lässt sich erneut versuchen.
        expect(
          tester
              .widget<ButtonStyleButton>(
                _button('Backup erstellen und teilen').first,
              )
              .onPressed,
          isNotNull,
        );
      },
    );
  });

  group('Wiederherstellen', () {
    testWidgets(
      'JSON (Endung egal): Vorschau mit Warnung, Bestätigung, Daten ersetzt, Controller neu geladen',
      (tester) async {
        final (env, state) = await _pump(tester);
        expect(state.recipes.recipes, hasLength(2));
        env.files.files.add(_file('falsch.dat', _otherBackup()));

        await _tapButton(tester, 'Backup-Datei auswählen');

        // Vorschau, noch nichts verändert.
        expect(find.text('Das enthält das Backup'), findsOneWidget);
        expect(find.text('Datei: falsch.dat'), findsOneWidget);
        expect(find.text('Erkannt als: lesbares JSON'), findsOneWidget);
        expect(find.text('1 Rezept'), findsOneWidget);
        expect(find.text('0 Personen'), findsOneWidget);
        expect(find.text('0 Einträge im Wochenplan'), findsOneWidget);
        expect(find.text('0 Bilder'), findsOneWidget);
        expect(find.text('Die aktuellen Daten werden ersetzt'), findsOneWidget);
        expect(
          find.textContaining('lässt sich nicht rückgängig machen'),
          findsOneWidget,
        );
        expect((await env.store.recipes.loadAll()), hasLength(2));

        await _tapButton(tester, 'Daten ersetzen');
        expect(find.text('Aktuelle Daten ersetzen?'), findsOneWidget);
        expect(
          (await env.store.recipes.loadAll()),
          hasLength(2),
          reason: 'erst nach Bestätigung',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Jetzt ersetzen'));
        await _settle(tester);

        // Das Backup enthält die Einstellung "Englisch": die Oberfläche wechselt sofort.
        expect(find.text('Restore complete'), findsOneWidget);
        final recipes = await env.store.recipes.loadAll();
        expect(recipes.map((r) => r.name), <String>['Gemüsesuppe']);
        expect(await env.store.household.loadPersons(), isEmpty);
        expect(await env.store.plan.loadAll(), isEmpty);
        // Controller wurden neu geladen.
        expect(state.recipes.recipes.map((r) => r.name), <String>[
          'Gemüsesuppe',
        ]);
        expect(state.household.persons, isEmpty);
        expect(state.plan.entries, isEmpty);
        expect(state.settings.languageCode, 'en');
        expect(state.settings.themeMode, ThemeMode.dark);
        // Bilder des alten Bestands sind aufgeräumt.
        expect(await env.images.readBytes('img-r1'), isNull);
      },
    );

    testWidgets('GZip mit falscher Endung wird am Inhalt erkannt', (
      tester,
    ) async {
      final (env, state) = await _pump(tester, sample: false);
      env.files.files.add(
        _file('urlaub.txt', await _sampleBackup(tester, compress: true)),
      );

      await _tapButton(tester, 'Backup-Datei auswählen');
      expect(find.text('Erkannt als: komprimiert (GZip)'), findsOneWidget);
      expect(find.text('2 Rezepte'), findsOneWidget);
      expect(find.text('2 Personen'), findsOneWidget);
      expect(find.text('2 Einträge im Wochenplan'), findsOneWidget);
      expect(find.text('2 Bilder'), findsOneWidget);

      await _tapButton(tester, 'Daten ersetzen');
      await tester.tap(find.widgetWithText(FilledButton, 'Jetzt ersetzen'));
      await _settle(tester);

      expect(find.text('Wiederherstellung abgeschlossen'), findsOneWidget);
      expect(state.recipes.recipes, hasLength(2));
      expect(
        state.household.persons.map((p) => p.name),
        containsAll(<String>['Anna', 'Ben']),
      );
      expect(state.plan.entries, hasLength(2));
      expect(await env.images.readBytes('img-r1'), isNotNull);
      expect(find.text('Wiederherstellung abgeschlossen'), findsOneWidget);
    });

    testWidgets('lesbares JSON (.json) mit falscher Endung wird erkannt', (
      tester,
    ) async {
      final (env, state) = await _pump(tester, sample: false);
      env.files.files.add(
        _file('backup.pdf', await _sampleBackup(tester, compress: false)),
      );

      await _tapButton(tester, 'Backup-Datei auswählen');
      expect(find.text('Erkannt als: lesbares JSON'), findsOneWidget);
      await _tapButton(tester, 'Daten ersetzen');
      await tester.tap(find.widgetWithText(FilledButton, 'Jetzt ersetzen'));
      await _settle(tester);
      expect(state.recipes.recipes, hasLength(2));
    });

    testWidgets(
      'verschlüsselt: falsches Passwort → Meldung und erneut versuchen, Bestand unverändert',
      (tester) async {
        final encrypted = await _sampleBackup(tester, password: _password);
        final (env, state) = await _pump(tester, sample: false);
        env.files.files.add(_file('falsch.dat', encrypted));

        await _tapButton(tester, 'Backup-Datei auswählen');
        expect(find.text('Passwort eingeben'), findsOneWidget);

        // Falsches Passwort: freundliche Meldung, Dialog bleibt offen.
        await tester.enterText(find.byType(TextField), 'nicht-das-richtige');
        await tester.tap(find.text('Entschlüsseln'));
        await _settle(tester);
        expect(
          find.text(
            'Das Passwort ist falsch, oder das Backup wurde verändert.',
          ),
          findsOneWidget,
        );
        expect(find.text('Passwort eingeben'), findsOneWidget);
        expect(await env.store.recipes.loadAll(), isEmpty);
        expect(state.recipes.recipes, isEmpty);

        // Zweiter Versuch mit dem richtigen Passwort.
        await tester.enterText(find.byType(TextField), _password);
        await tester.tap(find.text('Entschlüsseln'));
        await _settle(tester);
        expect(find.text('Passwort eingeben'), findsNothing);
        expect(find.text('Erkannt als: verschlüsselt'), findsOneWidget);
        expect(find.text('2 Rezepte'), findsOneWidget);

        await _tapButton(tester, 'Daten ersetzen');
        await tester.tap(find.widgetWithText(FilledButton, 'Jetzt ersetzen'));
        await _settle(tester);
        expect(find.text('Wiederherstellung abgeschlossen'), findsOneWidget);
        expect(state.recipes.recipes, hasLength(2));
      },
    );

    testWidgets('verschlüsselt: Abbrechen im Passwortdialog verändert nichts', (
      tester,
    ) async {
      final encrypted = await _sampleBackup(tester, password: _password);
      final (env, state) = await _pump(tester, sample: false);
      env.files.files.add(_file('x.bin', encrypted));
      await _tapButton(tester, 'Backup-Datei auswählen');
      await tester.tap(find.widgetWithText(TextButton, 'Abbrechen'));
      await _settle(tester);
      expect(find.text('Passwort eingeben'), findsNothing);
      expect(find.text('Das enthält das Backup'), findsNothing);
      expect(find.text('Backup-Datei auswählen'), findsOneWidget);
      expect(state.recipes.recipes, isEmpty);
    });

    testWidgets('leeres Passwort wird abgefangen', (tester) async {
      final encrypted = await _sampleBackup(tester, password: _password);
      final (env, _) = await _pump(tester, sample: false);
      env.files.files.add(_file('x.bin', encrypted));
      await _tapButton(tester, 'Backup-Datei auswählen');
      await tester.tap(find.text('Entschlüsseln'));
      await _settle(tester);
      expect(find.textContaining('Bitte gib das Passwort ein'), findsOneWidget);
    });

    testWidgets('Müll-Datei: verständliche Meldung, Bestand unverändert', (
      tester,
    ) async {
      final (env, state) = await _pump(tester);
      env.files.files.add(
        _file('backup.json', utf8.encode('Das ist kein Backup, nur Text.')),
      );
      await _tapButton(tester, 'Backup-Datei auswählen');

      expect(
        find.text('Das Backup konnte nicht gelesen werden'),
        findsOneWidget,
      );
      expect(
        find.text('Diese Datei ist kein neXart-cook-Backup.'),
        findsOneWidget,
      );
      expect(
        find.text('Deine bisherigen Daten sind unverändert.'),
        findsOneWidget,
      );
      expect(find.textContaining('Exception'), findsNothing);
      expect(find.text('Das enthält das Backup'), findsNothing);
      expect(await env.store.recipes.loadAll(), hasLength(2));
      expect(state.recipes.recipes, hasLength(2));
    });

    testWidgets(
      'beschädigte Dateien (leer, abgeschnitten, kaputtes GZip, fremdes JSON)',
      (tester) async {
        final good = await _sampleBackup(tester, compress: false);
        final gz = await _sampleBackup(tester, compress: true);
        final cases = <String, (List<int>, String)>{
          'leer': (<int>[], 'beschädigt oder unvollständig'),
          'abgeschnittenes JSON': (
            good.sublist(0, 200),
            'beschädigt oder unvollständig',
          ),
          'kaputtes GZip': (gz.sublist(0, 40), 'beschädigt oder unvollständig'),
          'fremdes JSON': (
            utf8.encode('{"hallo": "welt"}'),
            'kein neXart-cook-Backup',
          ),
          'neuere Version': (
            utf8.encode(
              '{"format":"nexartcook-backup","version":999,"data":{}}',
            ),
            'nicht unterstützten Version',
          ),
        };
        for (final entry in cases.entries) {
          final (env, state) = await _pump(tester);
          env.files.files.add(_file('b.dat', entry.value.$1));
          await _tapButton(tester, 'Backup-Datei auswählen');
          expect(
            find.textContaining(entry.value.$2),
            findsOneWidget,
            reason:
                '${entry.key}: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).join(' | ')}',
          );
          expect(
            find.text('Deine bisherigen Daten sind unverändert.'),
            findsOneWidget,
            reason: entry.key,
          );
          expect(state.recipes.recipes, hasLength(2), reason: entry.key);
          await tester.pumpWidget(const SizedBox());
        }
      },
    );

    testWidgets('Dateiauswahl abgebrochen oder fehlgeschlagen', (tester) async {
      final (env, _) = await _pump(tester);
      // Abbruch: nichts passiert.
      await _tapButton(tester, 'Backup-Datei auswählen');
      expect(find.text('Das Backup konnte nicht gelesen werden'), findsNothing);
      expect(find.text('Das enthält das Backup'), findsNothing);

      // Fehler im Dateiauswahldialog.
      env.files.throwOnPick = const FileSystemException(
        'intern: kein Zugriff /storage/emulated/0',
      );
      await _tapButton(tester, 'Backup-Datei auswählen');
      expect(
        find.text('Das Backup konnte nicht gelesen werden'),
        findsOneWidget,
      );
      expect(
        find.text('Die Datei konnte nicht gelesen werden.'),
        findsOneWidget,
      );
      expect(find.textContaining('storage'), findsNothing);
    });

    testWidgets(
      'Abbrechen in der Vorschau und im Bestätigungsdialog ändern nichts',
      (tester) async {
        final (env, state) = await _pump(tester);
        env.files.files.add(_file('b.json', _otherBackup()));
        await _tapButton(tester, 'Backup-Datei auswählen');
        await _tapButton(tester, 'Daten ersetzen');
        expect(find.text('Aktuelle Daten ersetzen?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Abbrechen').last);
        await _settle(tester);
        expect(find.text('Aktuelle Daten ersetzen?'), findsNothing);
        expect(find.text('Das enthält das Backup'), findsOneWidget);
        expect(state.recipes.recipes, hasLength(2));

        await _tapButton(tester, 'Abbrechen');
        expect(find.text('Das enthält das Backup'), findsNothing);
        expect(find.text('Backup-Datei auswählen'), findsOneWidget);
        expect(await env.store.recipes.loadAll(), hasLength(2));
      },
    );

    testWidgets(
      'Fehler beim Wiederherstellen: Hinweis, dass nichts verändert wurde',
      (tester) async {
        final (env, state) = await _pump(tester);
        env.files.files.add(_file('b.json', _otherBackup()));
        await _tapButton(tester, 'Backup-Datei auswählen');
        env.store.failWith = const StorageException(
          StorageErrorCode.operationFailed,
          details: 'db locked',
        );
        await _tapButton(tester, 'Daten ersetzen');
        await tester.tap(find.widgetWithText(FilledButton, 'Jetzt ersetzen'));
        await _settle(tester);

        expect(find.text('Wiederherstellung fehlgeschlagen'), findsOneWidget);
        expect(
          find.textContaining('konnten nicht gespeichert werden'),
          findsOneWidget,
        );
        expect(
          find.text('Deine bisherigen Daten sind unverändert.'),
          findsOneWidget,
        );
        expect(find.textContaining('db locked'), findsNothing);
        env.store.failWith = null;
        expect(await env.store.recipes.loadAll(), hasLength(2));
        expect(state.recipes.recipes, hasLength(2));
      },
    );

    testWidgets(
      'Backup erstellen und wieder einlesen ergibt denselben Bestand',
      (tester) async {
        final (env, state) = await _pump(tester);
        await _tapButton(tester, 'Backup erstellen und teilen');
        final shared = env.share.sharedFiles.single;

        // Alles löschen, dann aus der geteilten Datei wiederherstellen.
        await state.recipes.delete('r-pasta');
        await state.recipes.delete('pizza');
        expect(state.recipes.recipes, isEmpty);
        env.files.files.add(_file(shared.fileName, shared.bytes));
        await _tapButton(tester, 'Backup-Datei auswählen');
        await _tapButton(tester, 'Daten ersetzen');
        await tester.tap(find.widgetWithText(FilledButton, 'Jetzt ersetzen'));
        await _settle(tester);
        expect(
          state.recipes.recipes.map((r) => r.id),
          unorderedEquals(<String>['r-pasta', 'pizza']),
        );
        expect(state.plan.entries, hasLength(2));
        expect(state.shopping.manualItems.single.name, 'Zahnpasta');
      },
    );
  });

  group('Darstellung', () {
    testWidgets('Englisch', (tester) async {
      final (env, state) = await _pump(tester);
      await state.settings.setLanguage('en');
      await tester.pump();
      expect(find.text('Create backup'), findsOneWidget);
      expect(find.text('Restore'), findsOneWidget);
      await _tapButton(tester, 'Create and share backup');
      expect(
        env.share.sharedFiles.single.fileName,
        'nexartcook-backup.json.gz',
      );
      expect(find.text('Backup created'), findsOneWidget);
      expect(find.text('2 recipes'), findsOneWidget);
    });

    testWidgets(
      'keine Überläufe bei 360×640 und Textskalierung 1,3 (Erstellen, Passwort, Vorschau)',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final (env, _) = await _pump(tester, size: const Size(360, 640));
        expect(tester.takeException(), isNull);
        await _tapText(tester, 'Mit Passwort verschlüsseln');
        await tester.drag(find.byType(ListView), const Offset(0, -500));
        await tester.pump();
        expect(tester.takeException(), isNull);

        env.files.files.add(_file('b.json', _otherBackup()));
        await _tapButton(tester, 'Backup-Datei auswählen');
        await tester.drag(find.byType(ListView), const Offset(0, -1500));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Die aktuellen Daten werden ersetzt'), findsOneWidget);
      },
    );

    testWidgets(
      'Passwortdialog ohne Überlauf bei 360×640 und Textskalierung 1,3',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final encrypted = await _sampleBackup(tester, password: _password);
        final (env, _) = await _pump(
          tester,
          size: const Size(360, 640),
          sample: false,
        );
        env.files.files.add(_file('x.bin', encrypted));
        await _tapButton(tester, 'Backup-Datei auswählen');
        expect(find.text('Passwort eingeben'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'falsch-falsch');
        await tester.tap(find.text('Entschlüsseln'));
        await _settle(tester);
        expect(
          find.text(
            'Das Passwort ist falsch, oder das Backup wurde verändert.',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Semantik: Schalter, Statusmeldung und Schaltflächen haben Labels',
      (tester) async {
        final handle = tester.ensureSemantics();
        final (env, _) = await _pump(tester);
        expect(
          find.bySemanticsLabel(RegExp('Bilder einschließen')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp('Mit Passwort verschlüsseln')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Backup erstellen und teilen'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Backup-Datei auswählen'), findsOneWidget);
        env.files.files.add(_file('b.json', utf8.encode('Müll')));
        await _tapButton(tester, 'Backup-Datei auswählen');
        expect(
          find.bySemanticsLabel(
            RegExp('Das Backup konnte nicht gelesen werden'),
          ),
          findsOneWidget,
        );
        handle.dispose();
      },
    );
  });
}
