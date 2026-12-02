/// Strichcodes von Lebensmittelpackungen (EAN-13, EAN-8, UPC-A) prüfen und aus
/// Text herauslesen.
abstract final class Barcode {
  /// Reine Ziffern einer Eingabe wie "4 005500 123456" oder "4005500-123456".
  static String digitsOf(String input) => input.replaceAll(RegExp(r'\D'), '');

  /// Prüfziffer nach GS1 (für 8, 12, 13 oder 14 Stellen) stimmt.
  static bool hasValidChecksum(String digits) {
    if (!RegExp(r'^\d+$').hasMatch(digits)) return false;
    if (digits.length < 8) return false;
    var sum = 0;
    // Von rechts, ohne die Prüfziffer: Gewichte 3, 1, 3, 1, ...
    for (var i = digits.length - 2, weight = 3; i >= 0; i--) {
      sum += int.parse(digits[i]) * weight;
      weight = weight == 3 ? 1 : 3;
    }
    final check = (10 - sum % 10) % 10;
    return check == int.parse(digits[digits.length - 1]);
  }

  /// Gültige Nummer in der üblichen Schreibweise (13 oder 8 Stellen; UPC-A mit
  /// 12 Stellen bekommt eine führende 0) oder `null`.
  static String? normalize(String input) {
    final digits = digitsOf(input);
    if (!const <int>{8, 12, 13}.contains(digits.length)) return null;
    if (!hasValidChecksum(digits)) return null;
    return digits.length == 12 ? '0$digits' : digits;
  }

  /// Alle gültigen Nummern, die in [text] stehen (Reihenfolge des Auftretens,
  /// ohne Doppelte). Texterkennung liest die Ziffern unter dem Strichcode oft
  /// in Gruppen ("4 006381 333931"); aufeinanderfolgende Gruppen werden
  /// zusammengesetzt. Zahlen anderer Länge, falsche Prüfziffern und Zahlen,
  /// die in längeren Ziffernfolgen stecken (Chargen, Telefonnummern), zählen
  /// nicht. Eine achtstellige Nummer gilt nur, wenn sie allein steht, weil
  /// sonst zu oft Zufallstreffer entstehen.
  static List<String> findAll(String text) {
    final found = <String>[];
    final cleaned = text.replaceAll(RegExp(r'[ \t\u00A0]+'), ' ');
    for (final run in RegExp(r'\d+(?:[ \-]\d+)*').allMatches(cleaned)) {
      final tokens = RegExp(r'\d+').allMatches(run.group(0)!).map((m) => m[0]!);
      final groups = tokens.toList();
      final used = List<bool>.filled(groups.length, false);
      for (final target in const <int>[13, 12, 8]) {
        if (target == 8 && groups.join().length != 8) continue;
        for (var i = 0; i < groups.length; i++) {
          if (used[i]) continue;
          var digits = '';
          var j = i;
          while (j < groups.length && !used[j] && digits.length < target) {
            digits += groups[j];
            j++;
          }
          if (digits.length != target) continue;
          final normalized = normalize(digits);
          if (normalized == null) continue;
          for (var k = i; k < j; k++) {
            used[k] = true;
          }
          if (!found.contains(normalized)) found.add(normalized);
        }
      }
    }
    return found;
  }
}
