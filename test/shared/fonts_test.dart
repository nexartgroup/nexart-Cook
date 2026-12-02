import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/features/settings/plex_license.dart';
import 'package:nexart_cook/shared/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Schriften (IBM Plex wie auf nexart.de)', () {
    test('Familien sind im Schriftverzeichnis der App eingetragen', () async {
      final manifest =
          json.decode(await rootBundle.loadString('FontManifest.json'))
              as List<dynamic>;
      final families = <String, List<String>>{
        for (final entry in manifest.cast<Map<String, dynamic>>())
          entry['family'] as String: <String>[
            for (final font in (entry['fonts'] as List<dynamic>))
              (font as Map<String, dynamic>)['asset'] as String,
          ],
      };
      expect(
        families.keys,
        containsAll(<String>[AppTheme.sansFamily, AppTheme.monoFamily]),
      );
      expect(
        families[AppTheme.sansFamily],
        containsAll(<String>[
          'assets/fonts/IBMPlexSans-Regular.ttf',
          'assets/fonts/IBMPlexSans-SemiBold.ttf',
        ]),
      );
      expect(
        families[AppTheme.monoFamily],
        contains('assets/fonts/IBMPlexMono-Regular.ttf'),
      );
    });

    test('Schriftdateien lassen sich laden', () async {
      for (final path in <String>[
        'assets/fonts/IBMPlexSans-Regular.ttf',
        'assets/fonts/IBMPlexSans-SemiBold.ttf',
        'assets/fonts/IBMPlexMono-Regular.ttf',
      ]) {
        final data = await rootBundle.load(path);
        final bytes = data.buffer.asUint8List();
        expect(bytes.length, greaterThan(100000), reason: path);
        // TrueType-Kennung 0x00010000.
        expect(bytes.sublist(0, 4), <int>[0, 1, 0, 0], reason: path);
      }
    });

    test('Der eingebettete Lizenztext entspricht der Datei im Projekt', () {
      final file = File('assets/fonts/IBM-Plex-LICENSE.txt');
      expect(file.existsSync(), isTrue);
      // Die Datei stammt aus dem Repository von IBM (Windows-Zeilenenden).
      final original = file.readAsStringSync().replaceAll('\r\n', '\n');
      expect(plexLicenseText, original.trimRight());
      expect(plexLicenseText, contains('SIL OPEN FONT LICENSE Version 1.1'));
      expect(plexLicenseText, contains('Reserved Font Name "Plex"'));
    });

    test('Beide Themes nutzen Plex Sans, Beschriftungen Plex Mono', () {
      for (final theme in <ThemeData>[AppTheme.light(), AppTheme.dark()]) {
        expect(theme.textTheme.bodyMedium?.fontFamily, AppTheme.sansFamily);
        expect(theme.textTheme.titleLarge?.fontFamily, AppTheme.sansFamily);
        expect(theme.textTheme.labelSmall?.fontFamily, AppTheme.sansFamily);
      }
      expect(AppTheme.monoFamily, 'IBMPlexMono');
    });

    testWidgets('metaStyle zeichnet in Plex Mono', (tester) async {
      late TextStyle style;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) {
              style = context.metaStyle;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(style.fontFamily, AppTheme.monoFamily);
    });
  });
}
