/// Erkennt Zeitangaben in Rezepttexten ("20 Minuten", "1 Std. 30 Min.",
/// "5-7 Min.", "eine halbe Stunde", ISO-8601 "PT1H30M").
abstract final class DurationParser {
  static const String _num = r'(\d+(?:[.,]\d+)?)';
  static const String _unit =
      r'(stunden?|std\.?|h|hours?|hrs?|minuten?|min\.?|minutes?|mins?|sekunden?|sek\.?|sec\.?|seconds?|secs?)';

  static final RegExp _range = RegExp(
    '$_num\\s*(?:-|–|—|bis|to)\\s*$_num\\s*$_unit(?![a-zäöü])',
    caseSensitive: false,
  );
  static final RegExp _single = RegExp(
    '$_num\\s*$_unit(?![a-zäöü])',
    caseSensitive: false,
  );
  static final RegExp _half = RegExp(
    r'(?:eine\s+)?halbe[nr]?\s+stunde|half\s+an\s+hour',
    caseSensitive: false,
  );
  static final RegExp _quarter = RegExp(
    r'(?:eine\s+)?viertel\s*stunde|(?:a\s+)?quarter\s+of\s+an\s+hour',
    caseSensitive: false,
  );

  /// Erste Zeitangabe im Text in Sekunden oder `null`. Bei Bereichen
  /// ("5-7 Minuten") gilt der obere Wert. Folgt auf Stunden direkt eine
  /// Minutenangabe ("1 Std. 30 Min."), werden beide addiert.
  static int? firstSeconds(String text) {
    final matches = <({int start, int end, int seconds})>[];

    for (final m in _range.allMatches(text)) {
      final upper = _toDouble(m.group(2)!);
      final seconds = _toSeconds(upper, m.group(3)!);
      if (seconds != null) {
        matches.add((start: m.start, end: m.end, seconds: seconds));
      }
    }
    for (final m in _single.allMatches(text)) {
      if (matches.any((r) => m.start >= r.start && m.start < r.end)) continue;
      final seconds = _toSeconds(_toDouble(m.group(1)!), m.group(2)!);
      if (seconds != null) {
        matches.add((start: m.start, end: m.end, seconds: seconds));
      }
    }
    for (final m in _half.allMatches(text)) {
      matches.add((start: m.start, end: m.end, seconds: 1800));
    }
    for (final m in _quarter.allMatches(text)) {
      matches.add((start: m.start, end: m.end, seconds: 900));
    }
    if (matches.isEmpty) return null;
    matches.sort((a, b) => a.start.compareTo(b.start));

    var total = matches.first.seconds;
    var lastEnd = matches.first.end;
    for (var i = 1; i < matches.length; i++) {
      final between = text.substring(lastEnd, matches[i].start);
      // Zusammenhängende Angaben wie "1 Stunde 30 Minuten" addieren.
      if (RegExp(r'^[\s,und]*$', caseSensitive: false).hasMatch(between) &&
          between.length <= 6) {
        total += matches[i].seconds;
        lastEnd = matches[i].end;
      } else {
        break;
      }
    }
    return _clamp(total);
  }

  /// ISO-8601-Dauer (schema.org): `PT1H30M`, `P0DT45M`.
  static int? fromIso8601(String? value) {
    if (value == null) return null;
    final m = RegExp(
      r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?)?$',
      caseSensitive: false,
    ).firstMatch(value.trim());
    if (m == null) return null;
    final days = int.tryParse(m.group(1) ?? '') ?? 0;
    final hours = int.tryParse(m.group(2) ?? '') ?? 0;
    final minutes = int.tryParse(m.group(3) ?? '') ?? 0;
    final seconds = double.tryParse(m.group(4) ?? '') ?? 0;
    final total = days * 86400 + hours * 3600 + minutes * 60 + seconds.round();
    return total <= 0 ? null : total;
  }

  static double _toDouble(String s) => double.parse(s.replaceAll(',', '.'));

  static int? _toSeconds(double value, String unit) {
    final u = unit.toLowerCase();
    final double factor;
    if (u.startsWith('std') || u.startsWith('h') || u.startsWith('stunde')) {
      factor = 3600;
    } else if (u.startsWith('min')) {
      factor = 60;
    } else if (u.startsWith('sek') || u.startsWith('sec')) {
      factor = 1;
    } else {
      return null;
    }
    final seconds = (value * factor).round();
    return seconds <= 0 ? null : seconds;
  }

  static int? _clamp(int seconds) {
    if (seconds < 5) return null;
    return seconds > 24 * 3600 ? 24 * 3600 : seconds;
  }
}
