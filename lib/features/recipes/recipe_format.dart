import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../domain/models/recipe.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/formatting.dart';

/// `10 Min.`, `1 Min. 30 Sek.`, `45 Sek.` für einen Schritt-Timer.
String formatTimerSeconds(AppLocalizations l10n, int seconds) {
  if (seconds < 60) return l10n.durationSeconds(seconds);
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  final base = formatMinutes(l10n, minutes);
  return rest == 0 ? base : '$base ${l10n.durationSeconds(rest)}';
}

/// Zahl für Eingabefelder: bis zu drei Nachkommastellen, ohne Tausendertrenner
/// (lässt sich mit `AmountParser` wieder einlesen).
String editAmountText(double value, String languageCode) {
  if (!value.isFinite || value <= 0) return '';
  return NumberFormat('0.###', languageCode).format(value);
}

/// Rezeptmenge als Text, z. B. `2 Stück` oder `4 Portionen`.
String yieldText(BuildContext context, Recipe recipe) =>
    context.quantityText(recipe.yieldQuantity);

/// Kurzer Hinweistext zur Skalierungsart.
String scalingTitle(AppLocalizations l10n, ScalingMode mode) =>
    mode == ScalingMode.batch
    ? l10n.recipesScalingBatch
    : l10n.recipesScalingProportional;

String scalingHelp(AppLocalizations l10n, ScalingMode mode) =>
    mode == ScalingMode.batch
    ? l10n.recipesScalingBatchHelp
    : l10n.recipesScalingProportionalHelp;
