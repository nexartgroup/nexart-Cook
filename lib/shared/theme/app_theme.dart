import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material-3-Themes im Stil von nexart.de: dunkles Marineblau (Standard der
/// Website) oder kühles Hellgrau, ein blauer Akzent, Haarlinien statt Schatten,
/// kleine Radien und Beschriftungen in Monospace. Bewusst schlicht gehalten:
/// keine Bilder, keine Animationen, nur Farben, Linien und Formen.
abstract final class AppTheme {
  /// Schriftfamilie der Oberfläche: IBM Plex Sans wie auf nexart.de. Dateien und
  /// Lizenz liegen in `assets/fonts` und sind in `pubspec.yaml` eingetragen.
  static const String sansFamily = 'IBMPlexSans';

  /// Monospace für Beschriftungen und Metadaten: IBM Plex Mono wie auf nexart.de.
  static const String monoFamily = 'IBMPlexMono';

  // Dunkel: --bg #0e1720, --text #dfe6ee, --accent #3fa9f5 der Website.
  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF3FA9F5),
    onPrimary: Color(0xFF06121C),
    primaryContainer: Color(0xFF1B3B52),
    onPrimaryContainer: Color(0xFFCFE8FC),
    secondary: Color(0xFF5FD0C0),
    onSecondary: Color(0xFF06121C),
    secondaryContainer: Color(0xFF204044),
    onSecondaryContainer: Color(0xFFC6F1EA),
    tertiary: Color(0xFFE3B25E),
    onTertiary: Color(0xFF06121C),
    tertiaryContainer: Color(0xFF4A3B16),
    onTertiaryContainer: Color(0xFFFFE7B0),
    error: Color(0xFFEF8A7A),
    onError: Color(0xFF3A0B05),
    errorContainer: Color(0xFF5A2822),
    onErrorContainer: Color(0xFFFFD9D3),
    surface: Color(0xFF0E1720),
    onSurface: Color(0xFFDFE6EE),
    onSurfaceVariant: Color(0xFFA9B7C6),
    outline: Color(0xFF71869A),
    outlineVariant: Color(0xFF203240),
    surfaceContainerLowest: Color(0xFF0C141C),
    surfaceContainerLow: Color(0xFF101B25),
    surfaceContainer: Color(0xFF122029),
    surfaceContainerHigh: Color(0xFF172733),
    surfaceContainerHighest: Color(0xFF1D2F3C),
    inverseSurface: Color(0xFFDFE6EE),
    onInverseSurface: Color(0xFF0E1720),
    inversePrimary: Color(0xFF1570B0),
    scrim: Colors.black,
  );

  // Hell: --bg #eef2f6, --text #10202c, --accent #1570b0 der Website.
  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1570B0),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFDDE9F3),
    onPrimaryContainer: Color(0xFF0B3A5C),
    secondary: Color(0xFF0E7266),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFDCEAEA),
    onSecondaryContainer: Color(0xFF07403A),
    tertiary: Color(0xFF93600C),
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFF4E6C5),
    onTertiaryContainer: Color(0xFF4A3000),
    error: Color(0xFFB23A2E),
    onError: Colors.white,
    errorContainer: Color(0xFFF8DAD6),
    onErrorContainer: Color(0xFF5C1710),
    surface: Color(0xFFEEF2F6),
    onSurface: Color(0xFF10202C),
    onSurfaceVariant: Color(0xFF33475A),
    outline: Color(0xFF6B7F94),
    outlineVariant: Color(0xFFD8E0E8),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFF8FAFC),
    surfaceContainer: Color(0xFFF1F5F8),
    surfaceContainerHigh: Color(0xFFE8EEF3),
    surfaceContainerHighest: Color(0xFFDFE7EE),
    inverseSurface: Color(0xFF10202C),
    onInverseSurface: Color(0xFFEEF2F6),
    inversePrimary: Color(0xFF3FA9F5),
    scrim: Colors.black,
  );

  /// Die Farbschemata, z. B. für Prüfungen des Kontrasts.
  static ColorScheme get lightScheme => _lightScheme;
  static ColorScheme get darkScheme => _darkScheme;

  static ThemeData light() => _build(_lightScheme, NexColors.light);

  static ThemeData dark() => _build(_darkScheme, NexColors.dark);

  /// Dunkles Theme für den Kochmodus (unabhängig von der Systemeinstellung).
  static ThemeData cooking() => dark();

  static ThemeData _build(ColorScheme scheme, NexColors nex) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
      fontFamily: sansFamily,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
    final text = base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    // Radien wie auf der Website: Karten 12, Bedienelemente 8, Chips 6.
    const cardRadius = BorderRadius.all(Radius.circular(12));
    const controlRadius = BorderRadius.all(Radius.circular(8));
    const chipRadius = BorderRadius.all(Radius.circular(6));
    final controlShape = RoundedRectangleBorder(borderRadius: controlRadius);
    final labelStyle = text.labelLarge?.copyWith(fontWeight: FontWeight.w600);
    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[nex],
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        shape: Border(bottom: BorderSide(color: nex.line)),
      ),
      cardTheme: CardThemeData(
        color: nex.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: cardRadius,
          side: BorderSide(color: nex.line),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dividerTheme: DividerThemeData(color: nex.line, space: 1, thickness: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: nex.card,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: controlShape,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: nex.card,
        border: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: controlShape,
          textStyle: labelStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          side: BorderSide(color: scheme.outline),
          shape: controlShape,
          textStyle: labelStyle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: controlShape,
          textStyle: labelStyle,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: nex.card,
        side: BorderSide(color: scheme.outline),
        shape: RoundedRectangleBorder(borderRadius: chipRadius),
        selectedColor: scheme.primaryContainer,
        checkmarkColor: scheme.onPrimaryContainer,
        labelStyle: text.labelLarge,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        shape: controlShape,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: nex.raised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: controlRadius,
          side: BorderSide(color: nex.line),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: controlShape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: nex.raised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: cardRadius,
          side: BorderSide(color: nex.line),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: nex.raised,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: nex.lineStrong,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          side: BorderSide(color: nex.line),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 2,
        highlightElevation: 2,
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.surfaceContainerHighest,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.transparent
              : scheme.outline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        side: WidgetStateBorderSide.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? BorderSide.none
              : BorderSide(color: scheme.outline, width: 1.5),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: nex.line,
        circularTrackColor: nex.line,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}

extension NexTextContext on BuildContext {
  /// Beschriftungen und Metadaten in Monospace, wie auf nexart.de (Datum, Zähler,
  /// Kennzeichen). Wächst mit der Systemschrift mit.
  TextStyle get metaStyle => TextStyle(
    fontFamily: AppTheme.monoFamily,
    fontSize: 12,
    height: 1.3,
    letterSpacing: 0.2,
    color: Theme.of(this).colorScheme.onSurfaceVariant,
  );
}
