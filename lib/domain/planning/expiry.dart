import '../../core/week.dart';
import '../models/shopping.dart';

/// Wie dringend ein Vorratseintrag verbraucht werden sollte.
enum ExpiryState {
  /// Ohne Datum oder noch länger haltbar.
  fine,

  /// Läuft innerhalb einer Woche ab.
  soon,

  /// Läuft heute oder in den nächsten zwei Tagen ab.
  urgent,

  /// Schon abgelaufen.
  expired,
}

/// Haltbarkeit im Vorrat. Das Datum ist der letzte Tag, an dem etwas noch gut
/// ist.
class Expiry {
  const Expiry._();

  /// So viele Tage vorher gilt ein Eintrag als bald fällig.
  static const int soonDays = 7;

  /// So viele Tage vorher ist es dringend.
  static const int urgentDays = 2;

  /// Tage bis zum Ablauf (0 = heute, negativ = abgelaufen), `null` ohne Datum.
  static int? daysLeft(PantryItem item, DateTime today) {
    final date = item.expiresOn;
    if (date == null) return null;
    // UTC, damit Sommerzeitwechsel die Tagesdifferenz nicht verfälschen.
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  }

  static ExpiryState stateOf(PantryItem item, DateTime today) {
    final days = daysLeft(item, today);
    if (days == null || days > soonDays) return ExpiryState.fine;
    if (days < 0) return ExpiryState.expired;
    return days <= urgentDays ? ExpiryState.urgent : ExpiryState.soon;
  }

  /// Ob der Eintrag am Tag [day] noch gut ist.
  static bool usableOn(PantryItem item, DateTime day) {
    final date = item.expiresOn;
    return date == null || !date.isBefore(dateOnly(day));
  }

  /// Abgelaufenes und bald Fälliges, das Dringendste zuerst.
  static List<PantryItem> due(Iterable<PantryItem> pantry, DateTime today) {
    final list = <PantryItem>[
      for (final item in pantry)
        if (stateOf(item, today) != ExpiryState.fine) item,
    ];
    list.sort((a, b) {
      final byDate = a.expiresOn!.compareTo(b.expiresOn!);
      if (byDate != 0) return byDate;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }
}
