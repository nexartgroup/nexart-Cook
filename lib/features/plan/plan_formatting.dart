import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../core/week.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/formatting.dart';

/// Datums- und Wochentexte des Wochenplans in der aktuellen Sprache.
///
/// Die Instanz hält nur Sprache und Texte, nicht den [BuildContext]. Deshalb
/// lässt sie sich auch nach einem `await` weiterverwenden (z. B. für SnackBars).
class PlanFormat {
  PlanFormat(this.l10n, this.languageCode);

  factory PlanFormat.of(BuildContext context) =>
      PlanFormat(context.l10n, context.languageCode);

  final AppLocalizations l10n;
  final String languageCode;

  static final Map<String, DateFormat> _cache = <String, DateFormat>{};

  DateFormat _format(String pattern) => _cache.putIfAbsent(
    '$languageCode|$pattern',
    () => DateFormat(pattern, languageCode),
  );

  /// `Montag`.
  String weekdayName(DateTime d) => _format('EEEE').format(d);

  /// `Montag 5. Oktober` (für Überschriften und Screenreader).
  String dayLong(DateTime d) => _format(l10n.planPatternDayLong).format(d);

  /// `5. Okt.`
  String dayShort(DateTime d) => _format(l10n.planPatternDayShort).format(d);

  /// `Mo. 5` (Tagesauswahl).
  String dayChip(DateTime d) => _format(l10n.planPatternDayChip).format(d);

  /// `5.–11. Okt. 2026`.
  String weekRange(DateTime weekStart) {
    final start = startOfWeek(weekStart);
    final end = endOfWeek(start);
    String at(DateTime d, String pattern) => _format(pattern).format(d);
    if (start.year != end.year) {
      return l10n.planWeekRangeCrossYear(
        at(start, l10n.planPatternRangeCrossYearStart),
        at(end, l10n.planPatternRangeCrossYearEnd),
      );
    }
    if (start.month != end.month) {
      return l10n.planWeekRangeSameYear(
        at(start, l10n.planPatternRangeSameYearStart),
        at(end, l10n.planPatternRangeSameYearEnd),
      );
    }
    return l10n.planWeekRangeSameMonth(
      at(start, l10n.planPatternRangeSameMonthStart),
      at(end, l10n.planPatternRangeSameMonthEnd),
    );
  }

  /// `KW 41 · 5.–11. Okt. 2026`.
  String weekLabel(DateTime weekStart) =>
      l10n.planWeekLabel(isoWeekNumber(weekStart), weekRange(weekStart));

  /// Lage der Woche relativ zur aktuellen (`Aktuelle Woche`, `In 3 Wochen`, …).
  String relativeWeek(int offset) {
    if (offset == 0) return l10n.planRelativeThisWeek;
    if (offset == 1) return l10n.planRelativeNextWeek;
    if (offset == -1) return l10n.planRelativePreviousWeek;
    return offset > 0
        ? l10n.planRelativeInWeeks(offset)
        : l10n.planRelativeWeeksAgo(-offset);
  }

  /// `Anna`, `Anna und Ben`, `Anna, Ben und Cora`.
  String names(List<String> names) {
    if (names.isEmpty) return '';
    if (names.length == 1) return names.first;
    return l10n.planNamesJoin(
      names.sublist(0, names.length - 1).join(', '),
      names.last,
    );
  }
}
