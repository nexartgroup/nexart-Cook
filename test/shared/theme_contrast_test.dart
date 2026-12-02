import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/shared/theme/app_colors.dart';
import 'package:nexart_cook/shared/theme/app_theme.dart';
import 'package:nexart_cook/shared/widgets/common_widgets.dart';

/// Kontrastverhältnis nach WCAG 2.x (1 bis 21).
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  const text = 4.5; // Text normaler Größe (AA)
  const ui = 3.0; // Rahmen von Bedienelementen und Symbole (AA)

  void checkTheme(String name, ColorScheme scheme, NexColors nex) {
    group('Kontrast im $name Theme', () {
      final pairs = <String, (Color, Color, double)>{
        'Text auf Seite': (scheme.onSurface, scheme.surface, text),
        'Text auf Karte': (scheme.onSurface, nex.card, text),
        'Text auf Dialog': (scheme.onSurface, nex.raised, text),
        'Zweittext auf Seite': (scheme.onSurfaceVariant, scheme.surface, text),
        'Zweittext auf Karte': (scheme.onSurfaceVariant, nex.card, text),
        'Beschriftung (muted) auf Seite': (nex.muted, scheme.surface, text),
        'Beschriftung (muted) auf Karte': (nex.muted, nex.card, text),
        'Akzentschrift auf Seite': (scheme.primary, scheme.surface, text),
        'Akzentschrift auf Karte': (scheme.primary, nex.card, text),
        'Schrift auf Akzent': (scheme.onPrimary, scheme.primary, text),
        'Schrift auf Akzent-Fläche': (
          scheme.onPrimaryContainer,
          scheme.primaryContainer,
          text,
        ),
        'Petrol auf Karte': (scheme.secondary, nex.card, text),
        'Schrift auf Petrol': (scheme.onSecondary, scheme.secondary, text),
        'Schrift auf Petrol-Fläche': (
          scheme.onSecondaryContainer,
          scheme.secondaryContainer,
          text,
        ),
        'Bernstein auf Karte': (scheme.tertiary, nex.card, text),
        'Schrift auf Bernstein': (scheme.onTertiary, scheme.tertiary, text),
        'Schrift auf Bernstein-Fläche': (
          scheme.onTertiaryContainer,
          scheme.tertiaryContainer,
          text,
        ),
        'Fehlerfarbe auf Karte': (scheme.error, nex.card, text),
        'Schrift auf Fehlerfarbe': (scheme.onError, scheme.error, text),
        'Schrift auf Fehler-Fläche': (
          scheme.onErrorContainer,
          scheme.errorContainer,
          text,
        ),
        'Hinweiskasten (Akzent)': (
          scheme.onSurface,
          nex.tint(scheme.primary),
          text,
        ),
        'Hinweiskasten (Warnung)': (scheme.onSurface, nex.tint(nex.warn), text),
        'Hinweiskasten (Fehler)': (
          scheme.onSurface,
          nex.tint(scheme.error),
          text,
        ),
        'Rahmen der Eingabefelder auf Seite': (
          scheme.outline,
          scheme.surface,
          ui,
        ),
        'Rahmen der Eingabefelder auf Karte': (scheme.outline, nex.card, ui),
        'Akzent als Symbol auf Seite': (scheme.primary, scheme.surface, ui),
      };
      pairs.forEach((label, p) {
        test(label, () {
          final ratio = contrast(p.$1, p.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(p.$3),
            reason: '$label: ${ratio.toStringAsFixed(2)}:1, verlangt ${p.$3}:1',
          );
        });
      });

      // Kennzeichen (TagChip) zeichnen die Signalfarbe als Schrift auf einer
      // leicht getönten Fläche.
      final signals = <String, Color>{
        'ok': nex.ok,
        'sec': nex.sec,
        'dsn': nex.dsn,
        'ki': nex.ki,
        'gen': nex.gen,
        'warn': nex.warn,
      };
      signals.forEach((label, color) {
        test('Kennzeichen $label auf getönter Fläche', () {
          final ratio = contrast(
            color,
            nex.tint(color, alpha: TagChip.tintAlpha),
          );
          expect(ratio, greaterThanOrEqualTo(text), reason: '$ratio');
        });
      });
    });
  }

  checkTheme('hellen', AppTheme.lightScheme, NexColors.light);
  checkTheme('dunklen', AppTheme.darkScheme, NexColors.dark);

  group('Themes', () {
    test('Das Theme trägt die Farben als Erweiterung', () {
      expect(AppTheme.light().extension<NexColors>(), NexColors.light);
      expect(AppTheme.dark().extension<NexColors>(), NexColors.dark);
    });

    test('Der Kochmodus nutzt immer das dunkle Theme', () {
      final cooking = AppTheme.cooking();
      expect(cooking.brightness, Brightness.dark);
      expect(cooking.colorScheme.surface, AppTheme.darkScheme.surface);
    });

    test('Hell und dunkel haben je eine eigene Fläche', () {
      expect(AppTheme.lightScheme.surface, isNot(AppTheme.darkScheme.surface));
      expect(AppTheme.light().brightness, Brightness.light);
      expect(AppTheme.dark().brightness, Brightness.dark);
    });
  });
}
