import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/domain/cooking/step_timer.dart';
import 'package:nexart_cook/shared/theme/app_theme.dart';

import 'cooking_test_support.dart';

/// Layout im Kochmodus: keine Überläufe (360×640, 640×360, Schriftgröße 1,3,
/// Deutsch und Englisch, alle Zustände), Touch-Ziele und Kontrast.
void main() {
  const portrait = Size(360, 640);
  const landscape = Size(640, 360);
  const tiny = Size(320, 568);

  /// Menüeinträge je Sprache.
  const menuLabels =
      <String, ({String servings, String overview, String cancel})>{
        'de': (
          servings: 'Portionen ändern',
          overview: 'Schrittübersicht',
          cancel: 'Kochvorgang beenden',
        ),
        'en': (
          servings: 'Change servings',
          overview: 'Step overview',
          cancel: 'End cooking',
        ),
      };

  /// Alle Zustände des Kochmodus, die ein eigenes Layout haben.
  final states =
      <
        String,
        Future<void> Function(
          WidgetTester tester,
          CookingHarness h,
          String lang,
        )
      >{
        'Schritt ohne Timer': (tester, h, lang) async {},
        'Schritt mit Timer (bereit)': (tester, h, lang) async {
          await h.cooking.goToStep(2);
          await settle(tester);
        },
        'laufender Timer mit Chips anderer Schritte': (tester, h, lang) async {
          await h.cooking.goToStep(1);
          await h.cooking.startTimer(1);
          await h.cooking.goToStep(2);
          await h.cooking.startTimer(2);
          await h.cooking.goToStep(3);
          await h.cooking.startTimer(3);
          await h.cooking.pauseTimer(3);
          await h.cooking.goToStep(4);
          await settle(tester);
          await elapse(tester, h, const Duration(seconds: 5));
        },
        'letzter Schritt': (tester, h, lang) async {
          await h.cooking.goToStep(4);
          await settle(tester);
        },
        'Alarm (zwei Timer)': (tester, h, lang) async {
          await h.cooking.goToStep(1);
          await h.cooking.startTimer(1);
          await h.cooking.goToStep(3);
          await h.cooking.startTimer(3);
          await settle(tester);
          await elapse(tester, h, const Duration(minutes: 20));
          await settle(tester, times: 4);
        },
        'abgelaufener Timer ohne visuellen Alarm': (tester, h, lang) async {
          await h.settings.setVisualAlertEnabled(false);
          await h.cooking.goToStep(1);
          await h.cooking.startTimer(1);
          await h.cooking.goToStep(3);
          await settle(tester);
          await elapse(tester, h, const Duration(minutes: 3));
        },
        'pausierter Kochvorgang': (tester, h, lang) async {
          await h.cooking.goToStep(1);
          await h.cooking.startTimer(1);
          await h.cooking.pauseSession();
          await settle(tester);
        },
        'Menü': (tester, h, lang) async {
          await tester.tap(byKeyName('cooking-menu'));
          await settle(tester);
        },
        'Mengenwahl': (tester, h, lang) async {
          await openMenu(tester, menuLabels[lang]!.servings);
          expect(byKeyName('servings-confirm'), findsOneWidget);
        },
        'Schrittübersicht': (tester, h, lang) async {
          await h.cooking.goToStep(1);
          await h.cooking.startTimer(1);
          await openMenu(tester, menuLabels[lang]!.overview);
          expect(byKeyName('overview-list'), findsOneWidget);
        },
        'Beenden-Dialog': (tester, h, lang) async {
          await openMenu(tester, menuLabels[lang]!.cancel);
        },
        'Abschluss "Guten Appetit"': (tester, h, lang) async {
          await h.cooking.goToStep(4);
          await settle(tester);
          await tapKey(tester, 'cooking-done');
          expect(byKeyName('finish-back'), findsOneWidget);
        },
      };

  final configs = <String, ({Size size, double scale, Locale locale})>{
    '360×640': (size: portrait, scale: 1.0, locale: const Locale('de')),
    '360×640, Schrift 1,3': (
      size: portrait,
      scale: 1.3,
      locale: const Locale('de'),
    ),
    '640×360': (size: landscape, scale: 1.0, locale: const Locale('de')),
    '640×360, Schrift 1,3': (
      size: landscape,
      scale: 1.3,
      locale: const Locale('de'),
    ),
    '360×640 englisch, Schrift 1,3': (
      size: portrait,
      scale: 1.3,
      locale: const Locale('en'),
    ),
    '640×360 englisch, Schrift 1,3': (
      size: landscape,
      scale: 1.3,
      locale: const Locale('en'),
    ),
    '320×568 (kleines Gerät), Schrift 1,3': (
      size: tiny,
      scale: 1.3,
      locale: const Locale('de'),
    ),
  };

  group('keine Überläufe', () {
    for (final config in configs.entries) {
      for (final state in states.entries) {
        cookingTest('${config.key}: ${state.key}', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue =
              config.value.scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final h = await pumpCooking(
            tester,
            size: config.value.size,
            locale: config.value.locale,
          );
          await state.value(tester, h, config.value.locale.languageCode);
          await settle(tester, times: 3);
          // Überläufe melden sich als Framework-Ausnahme.
          expect(
            tester.takeException(),
            isNull,
            reason: '${config.key} / ${state.key}',
          );
        });
      }
    }
  });

  group('Touch-Ziele', () {
    Future<void> checkTargets(
      WidgetTester tester,
      Size size,
      double scale,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      final h = await pumpCooking(tester, size: size);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await h.cooking.goToStep(2);
      await h.cooking.startTimer(2);
      await h.cooking.goToStep(3);
      await settle(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    }

    cookingTest(
      'Hochformat: alle antippbaren Elemente ≥ 48 dp und beschriftet',
      (tester) async {
        await checkTargets(tester, portrait, 1.0);
      },
    );

    cookingTest(
      'Querformat: alle antippbaren Elemente ≥ 48 dp und beschriftet',
      (tester) async {
        await checkTargets(tester, landscape, 1.0);
      },
    );

    cookingTest(
      'Schrift 1,3: alle antippbaren Elemente ≥ 48 dp und beschriftet',
      (tester) async {
        await checkTargets(tester, portrait, 1.3);
      },
    );

    for (final size in <Size>[portrait, landscape]) {
      cookingTest('Hauptbuttons haben mindestens 56 dp Höhe ($size)', (
        tester,
      ) async {
        final h = await pumpCooking(tester, size: size);
        await h.cooking.goToStep(1);
        await settle(tester);
        for (final key in <String>[
          'cooking-next',
          'cooking-back',
          'timer-start',
        ]) {
          final box = tester.getSize(byKeyName(key));
          expect(box.height, greaterThanOrEqualTo(56), reason: key);
          expect(box.width, greaterThanOrEqualTo(56), reason: key);
        }
        await h.cooking.startTimer(1);
        await settle(tester, times: 2);
        for (final key in <String>[
          'timer-pause',
          'timer-plus',
          'timer-reset',
        ]) {
          final box = tester.getSize(byKeyName(key));
          expect(box.height, greaterThanOrEqualTo(56), reason: key);
          expect(box.width, greaterThanOrEqualTo(48), reason: key);
        }
        for (final key in <String>['cooking-menu', 'cooking-minimize']) {
          final box = tester.getSize(byKeyName(key));
          expect(box.shortestSide, greaterThanOrEqualTo(48), reason: key);
        }
        await h.cooking.goToStep(4);
        await settle(tester);
        expect(
          tester.getSize(byKeyName('cooking-done')).height,
          greaterThanOrEqualTo(56),
        );
      });

      cookingTest('Alarm-Buttons sind groß ($size)', (tester) async {
        final h = await pumpCooking(tester, size: size);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester, times: 2);
        await elapse(tester, h, const Duration(minutes: 3));
        await settle(tester, times: 3);
        for (final key in <String>[
          'alert-ack',
          'alert-plus',
          'alert-restart',
        ]) {
          final box = tester.getSize(byKeyName(key));
          expect(box.height, greaterThanOrEqualTo(56), reason: key);
          expect(box.width, greaterThanOrEqualTo(56), reason: key);
        }
      });

      cookingTest(
        'abgelaufener, bestätigter Timer: "+1 Min." bleibt lesbar breit '
        '($size)',
        (tester) async {
          final h = await pumpCooking(tester, size: size);
          await h.cooking.goToStep(1);
          await h.cooking.startTimer(1);
          await settle(tester, times: 2);
          await elapse(tester, h, const Duration(minutes: 3));
          await settle(tester, times: 3);
          await tapKey(tester, 'alert-ack');
          final plus = tester.getSize(byKeyName('timer-plus'));
          expect(plus.height, greaterThanOrEqualTo(56));
          expect(plus.width, greaterThanOrEqualTo(96));
        },
      );
    }

    cookingTest(
      'Buttons bleiben vollständig im sichtbaren Bereich (kein Wegscrollen nötig)',
      (tester) async {
        for (final size in <Size>[portrait, landscape, tiny]) {
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final h = await pumpCooking(tester, size: size);
          await h.cooking.goToStep(1);
          await settle(tester);
          final screen = Offset.zero & size;
          for (final key in <String>['cooking-next', 'cooking-back']) {
            final rect = tester.getRect(byKeyName(key));
            expect(
              screen.contains(rect.topLeft) &&
                  screen.contains(rect.bottomRight),
              isTrue,
              reason: '$key in $size: $rect',
            );
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await h.cooking.cancel();
        }
      },
    );
  });

  group('Kontrast (dunkel, ≥ 4,5 : 1)', () {
    double luminance(Color c) {
      double channel(double v) => v <= 0.03928
          ? v / 12.92
          : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * channel(c.r) +
          0.7152 * channel(c.g) +
          0.0722 * channel(c.b);
    }

    double contrast(Color a, Color b) {
      final la = luminance(a);
      final lb = luminance(b);
      final hi = la > lb ? la : lb;
      final lo = la > lb ? lb : la;
      return (hi + 0.05) / (lo + 0.05);
    }

    Color over(Color fg, Color bg) => Color.alphaBlend(fg, bg);

    test('Farbpaare des Kochmodus-Themes erreichen mindestens 4,5 : 1', () {
      final scheme = AppTheme.cooking().colorScheme;
      final pairs = <String, (Color, Color)>{
        'Text auf Hintergrund': (scheme.onSurface, scheme.surface),
        'Text auf Karte': (scheme.onSurface, scheme.surfaceContainerHighest),
        'Sekundärtext auf Hintergrund': (
          scheme.onSurfaceVariant,
          scheme.surface,
        ),
        'Primärbutton': (scheme.onPrimary, scheme.primary),
        'Primär auf Hintergrund': (scheme.primary, scheme.surface),
        'Sekundärcontainer': (
          scheme.onSecondaryContainer,
          scheme.secondaryContainer,
        ),
        'Tertiärcontainer': (
          scheme.onTertiaryContainer,
          scheme.tertiaryContainer,
        ),
        'Fehlercontainer (Alarm)': (
          scheme.onErrorContainer,
          scheme.errorContainer,
        ),
        'Fehler auf Hintergrund': (scheme.error, scheme.surface),
      };
      for (final entry in pairs.entries) {
        final (fg, bg) = entry.value;
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: entry.key);
      }
    });

    test('Kochmodus-Theme ist dunkel', () {
      final theme = AppTheme.cooking();
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(luminance(theme.colorScheme.surface), lessThan(0.05));
      expect(
        over(const Color(0x00000000), theme.colorScheme.surface),
        theme.colorScheme.surface,
      );
    });

    Future<void> checkText(
      WidgetTester tester,
      Future<void> Function(CookingHarness h) prepare,
      Size size,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = await pumpCooking(tester, size: size);
      await prepare(h);
      await settle(tester, times: 3);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    }

    cookingTest('Schritt, Zutaten, Timer und Chips (Hochformat)', (
      tester,
    ) async {
      await checkText(tester, (h) async {
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await h.cooking.goToStep(2);
        await h.cooking.startTimer(2);
        await h.cooking.goToStep(3);
      }, portrait);
    });

    cookingTest('Schritt mit Timer und Chips (Querformat)', (tester) async {
      await checkText(tester, (h) async {
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await h.cooking.goToStep(2);
      }, landscape);
    });

    cookingTest('letzter Schritt mit Hinweis', (tester) async {
      await checkText(tester, (h) async => h.cooking.goToStep(4), portrait);
    });

    cookingTest('pausierter Kochvorgang', (tester) async {
      await checkText(tester, (h) async {
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await h.cooking.pauseSession();
      }, portrait);
    });

    cookingTest('Abschluss „Guten Appetit“', (tester) async {
      await checkText(tester, (h) async {
        await h.cooking.goToStep(4);
        await settle(tester);
        await tapKey(tester, 'cooking-done');
      }, portrait);
    });
  });

  group('Alarm-Zustände sind kontrastreich', () {
    cookingTest(
      'der Alarm-Text bleibt in beiden Alarmfarben lesbar (Hochformat)',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester, times: 2);
        await elapse(tester, h, const Duration(minutes: 3));
        expect(byKeyName('alert-overlay'), findsOneWidget);
        // Beide Phasen der Blink-Animation prüfen (Korall und Türkis).
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 350));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        semantics.dispose();
      },
    );

    cookingTest('ohne Bewegung: statischer Alarm ist kontrastreich', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = await pumpCooking(tester);
      await h.settings.setReduceMotion(true);
      await h.cooking.goToStep(1);
      await h.cooking.startTimer(1);
      await settle(tester, times: 2);
      await elapse(tester, h, const Duration(minutes: 3));
      expect(byKeyName('alert-static'), findsOneWidget);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    cookingTest(
      'Timer-Leiste „abgelaufen – bestätigen“ ohne visuellen Alarm ist kontrastreich',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await pumpCooking(tester);
        await h.settings.setVisualAlertEnabled(false);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await h.cooking.goToStep(3);
        await settle(tester, times: 2);
        await elapse(tester, h, const Duration(minutes: 3));
        expect(find.text('Abgelaufen – bestätigen'), findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      },
    );
  });

  group('Drehen des Geräts', () {
    cookingTest(
      'Hoch- zu Querformat und zurück behält Schritt, Seite, Timer und Alarm',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);
        expect(find.text('Schritt 2 von 5'), findsOneWidget);
        expect(find.text('Knoblauch in Olivenöl anbraten.'), findsOneWidget);

        for (final size in <Size>[landscape, portrait, landscape, portrait]) {
          tester.view.physicalSize = size;
          await settle(tester, times: 3);
          expect(find.text('Schritt 2 von 5'), findsOneWidget, reason: '$size');
          // Die angezeigte Seite gehört zum Schritt der Kopfzeile.
          expect(
            find.text('Knoblauch in Olivenöl anbraten.'),
            findsOneWidget,
            reason: '$size',
          );
          expect(find.text('02:00'), findsOneWidget, reason: '$size');
          expect(h.cooking.timerFor(1)!.status, TimerStatus.running);
          expect(h.cooking.stepIndex, 1);
          expect(tester.takeException(), isNull);
        }

        // Nach dem Drehen funktioniert die Navigation weiter.
        await h.cooking.goToStep(3);
        await settle(tester);
        tester.view.physicalSize = landscape;
        await settle(tester, times: 3);
        expect(
          find.text('Tomaten dazugeben und köcheln lassen.'),
          findsOneWidget,
        );
        await tapKey(tester, 'cooking-back');
        expect(h.cooking.stepIndex, 2);
        expect(find.text('Nudeln kochen.'), findsOneWidget);
      },
    );

    cookingTest(
      'Drehen mit offenem Alarm: Alarm bleibt bestehen und lässt sich bestätigen',
      (tester) async {
        final h = await pumpCooking(tester);
        await h.cooking.goToStep(1);
        await h.cooking.startTimer(1);
        await settle(tester);
        await elapse(tester, h, const Duration(minutes: 3));
        expect(byKeyName('alert-overlay'), findsOneWidget);
        tester.view.physicalSize = landscape;
        await settle(tester, times: 3);
        expect(byKeyName('alert-overlay'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tapKey(tester, 'alert-ack');
        expect(byKeyName('alert-overlay'), findsNothing);
        expect(h.cooking.pendingAlerts, isEmpty);
      },
    );
  });
}
