import 'package:flutter/widgets.dart';

import '../domain/models/catalog.dart';
import '../domain/units/amount_formatter.dart';
import '../domain/units/quantity.dart';
import '../domain/units/unit_catalog.dart';
import '../l10n/app_localizations.dart';

extension AppContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  String get languageCode => Localizations.localeOf(this).languageCode;

  /// Formatierer für Zahlen/Mengen in der aktuellen Sprache.
  AmountFormatter get amounts => AmountFormatter(languageCode);

  /// `500 g`, `2 Zehen`, `½ Bund` in der aktuellen Sprache.
  String quantityText(Quantity q) => amounts.quantity(q);

  String unitLabel(String unitId, {bool plural = false}) {
    final unit = UnitCatalog.find(unitId);
    if (unit == null) return unitId;
    return unit.label(languageCode, isPlural: plural);
  }

  String unitPickerLabel(String unitId) =>
      UnitCatalog.find(unitId)?.pickerLabel(languageCode) ?? unitId;

  String dietName(String id) => DietCatalog.name(id, languageCode);
}

/// `45 Min.`, `1 Std.`, `1 Std. 20 Min.`
String formatMinutes(AppLocalizations l10n, int minutes) {
  if (minutes < 60) return l10n.durationMinutes(minutes);
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0
      ? l10n.durationHours(hours)
      : l10n.durationHoursMinutes(hours, rest);
}

/// Countdown `MM:SS` bzw. `H:MM:SS` für eine Restzeit in Millisekunden.
String formatCountdown(int remainingMs) {
  final totalSeconds = (remainingMs / 1000).ceil().clamp(0, 359999);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}
