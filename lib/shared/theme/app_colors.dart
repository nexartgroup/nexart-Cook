import 'package:flutter/material.dart';

/// Farben, die außerhalb des Themes gebraucht werden.
abstract final class AppColors {
  /// Kochmodus-Signalfarben (Korall und Petrol wechseln sich ab).
  static const Color alertCoral = Color(0xFFFF6B57);
  static const Color alertTeal = Color(0xFF2BB5AE);
}

/// Zusätzliche, themenabhängige Farben im Stil von nexart.de.
///
/// Die Werte stammen aus den Design-Variablen der Website (dunkles Marineblau als
/// Standard, kühles Hellgrau als helle Variante, Akzent Blau). Wo die Website ein
/// Grau für kleine Schrift nutzt, das knapp unter dem Kontrast 4,5:1 liegt, ist es
/// hier etwas aufgehellt bzw. abgedunkelt (siehe `test/shared/theme_contrast_test.dart`).
@immutable
class NexColors extends ThemeExtension<NexColors> {
  const NexColors({
    required this.card,
    required this.raised,
    required this.line,
    required this.lineStrong,
    required this.muted,
    required this.grid,
    required this.ok,
    required this.sec,
    required this.dsn,
    required this.ki,
    required this.gen,
    required this.warn,
  });

  /// Fläche von Karten (Website: `--panel`).
  final Color card;

  /// Etwas abgehobene Fläche für Dialoge, Menüs und Leisten.
  final Color raised;

  /// Haarlinie um Karten und für Trennlinien (`--line`).
  final Color line;

  /// Kräftigere Linie, z. B. für Rahmen bei Berührung oder Fokus (`--line-strong`).
  final Color lineStrong;

  /// Zurückgenommener Text für Beschriftungen in Monospace (`--muted`).
  final Color muted;

  /// Linien des feinen Rasters im Hintergrund (`--grid`).
  final Color grid;

  /// Signalfarben der Website: Erfolg, Security (Korall), Design (Violett),
  /// Technik (Petrol), Allgemein (Schiefer) und Warnung (Bernstein).
  final Color ok;
  final Color sec;
  final Color dsn;
  final Color ki;
  final Color gen;
  final Color warn;

  static const NexColors dark = NexColors(
    card: Color(0xFF122029),
    raised: Color(0xFF172733),
    line: Color(0xFF203240),
    lineStrong: Color(0xFF2D4252),
    muted: Color(0xFF8196AA),
    grid: Color(0x093FA9F5),
    ok: Color(0xFF6CC3A0),
    sec: Color(0xFFEF8A7A),
    dsn: Color(0xFFB3A6EC),
    ki: Color(0xFF5FD0C0),
    gen: Color(0xFF9FB2C4),
    warn: Color(0xFFE3B25E),
  );

  static const NexColors light = NexColors(
    card: Color(0xFFF8FAFC),
    raised: Color(0xFFFFFFFF),
    line: Color(0xFFD8E0E8),
    lineStrong: Color(0xFFBCC8D4),
    muted: Color(0xFF5B6F84),
    grid: Color(0x14203240),
    ok: Color(0xFF1B7A55),
    sec: Color(0xFFB23A2E),
    dsn: Color(0xFF5B4AB0),
    ki: Color(0xFF0E7266),
    gen: Color(0xFF566B80),
    warn: Color(0xFF93600C),
  );

  /// Getönte Füllung einer Signalfarbe auf der Kartenfläche (Chips, Hinweise).
  Color tint(Color signal, {double alpha = 0.14}) =>
      Color.alphaBlend(signal.withValues(alpha: alpha), card);

  @override
  NexColors copyWith({
    Color? card,
    Color? raised,
    Color? line,
    Color? lineStrong,
    Color? muted,
    Color? grid,
    Color? ok,
    Color? sec,
    Color? dsn,
    Color? ki,
    Color? gen,
    Color? warn,
  }) => NexColors(
    card: card ?? this.card,
    raised: raised ?? this.raised,
    line: line ?? this.line,
    lineStrong: lineStrong ?? this.lineStrong,
    muted: muted ?? this.muted,
    grid: grid ?? this.grid,
    ok: ok ?? this.ok,
    sec: sec ?? this.sec,
    dsn: dsn ?? this.dsn,
    ki: ki ?? this.ki,
    gen: gen ?? this.gen,
    warn: warn ?? this.warn,
  );

  @override
  NexColors lerp(ThemeExtension<NexColors>? other, double t) {
    if (other is! NexColors) return this;
    return NexColors(
      card: Color.lerp(card, other.card, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      grid: Color.lerp(grid, other.grid, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      sec: Color.lerp(sec, other.sec, t)!,
      dsn: Color.lerp(dsn, other.dsn, t)!,
      ki: Color.lerp(ki, other.ki, t)!,
      gen: Color.lerp(gen, other.gen, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
    );
  }
}

extension NexThemeContext on BuildContext {
  NexColors get nex => Theme.of(this).extension<NexColors>() ?? NexColors.light;
}
