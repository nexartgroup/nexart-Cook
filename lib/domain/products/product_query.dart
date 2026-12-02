import 'dart:math' as math;

import '../recipes/ingredient_key.dart';
import 'product_info.dart';

/// Eine Namenssuche nach Produkten. Die Datenbank verlangt sonst, dass jedes
/// Wort vorkommt; Packungen sind dort aber oft anders geschrieben ("La Famila
/// 4 Käse"). Deshalb fragt die App zuerst nach mindestens zwei der Wörter,
/// bei Bedarf noch fehlertolerant, und sortiert die Treffer selbst danach, wie
/// viele Wörter passen.
class ProductQuery {
  ProductQuery(String input) : terms = _termsOf(input);

  /// Mehr Wörter bringen keine besseren Treffer.
  static const int maxTerms = 6;

  /// Bedeutsame Wörter der Eingabe, klein geschrieben.
  final List<String> terms;

  bool get isEmpty => terms.isEmpty;

  static const Set<String> _stopWords = <String>{
    'la', 'le', 'il', 'der', 'die', 'das', 'den', 'dem', 'ein', 'eine', //
    'mit', 'und', 'oder', 'von', 'vom', 'für', 'fur', 'fuer', 'im', 'in', //
    'am', 'the', 'an', 'of', 'with', 'and', 'or', 'not', 'dr',
  };

  static const Map<String, String> _numberWords = <String, String>{
    'eins': '1',
    'zwei': '2',
    'drei': '3',
    'vier': '4',
    'fünf': '5',
    'funf': '5',
    'sechs': '6',
    'sieben': '7',
    'acht': '8',
    'neun': '9',
    'zehn': '10',
  };

  static final RegExp _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static List<String> _termsOf(String input) {
    final all = input
        .toLowerCase()
        .replaceAll(RegExp(r"['’`´]"), '')
        .split(_separators)
        .where((w) => w.isNotEmpty)
        .toList();
    var kept = <String>[
      for (final w in all)
        if (!_stopWords.contains(w) &&
            (w.length > 1 || int.tryParse(w) != null))
          w,
    ];
    if (kept.isEmpty) kept = all;
    return <String>{...kept}.take(maxTerms).toList(growable: false);
  }

  /// Abfrage für die Datenbank: bei einem Wort dieses, bei zweien beide, bei
  /// mehr mindestens zwei davon.
  String get primary {
    final parts = <String>[for (final t in terms) _server(t)];
    if (parts.length <= 1) return parts.join();
    if (parts.length == 2) return parts.join(' AND ');
    return <String>[
      for (var i = 0; i < parts.length; i++)
        for (var j = i + 1; j < parts.length; j++)
          '(${parts[i]} AND ${parts[j]})',
    ].join(' OR ');
  }

  /// Weiter gefasste Abfrage: irgendeines der Wörter, lange auch mit einem
  /// Tippfehler.
  String get relaxed => <String>[
    for (final t in terms)
      if (_numberOf(t) == null && t.length >= 5) '$t~1' else _server(t),
  ].join(' OR ');

  /// Zahlwörter und Ziffern werden in beiden Schreibweisen gesucht.
  static String _server(String term) {
    final digits = _numberWords[term];
    if (digits != null) return '($term OR $digits)';
    for (final entry in _numberWords.entries) {
      if (entry.value == term) return '(${entry.key} OR $term)';
    }
    return term;
  }

  static String? _numberOf(String term) =>
      _numberWords[term] ?? (int.tryParse(term) == null ? null : term);

  /// Anteil der Suchwörter (0 bis 1), die in Name, Marke oder Menge des
  /// Produkts vorkommen.
  double scoreOf(ProductInfo product) {
    if (terms.isEmpty) return 0;
    final words = _words(
      <String>[
        product.name,
        product.brand ?? '',
        ...product.otherBrands,
        product.genericName ?? '',
        product.quantity ?? '',
      ].join(' '),
    );
    var sum = 0.0;
    for (final term in terms) {
      final wanted = _words(term);
      if (wanted.isEmpty) continue;
      var best = 0.0;
      for (final word in words) {
        final value = _match(wanted.first, word);
        if (value > best) best = value;
        if (best == 1) break;
      }
      sum += best;
    }
    return sum / terms.length;
  }

  /// Treffer ohne Doppelte, die besten zuerst. Wer weniger als die Hälfte der
  /// Wörter trifft, fällt weg, solange es bessere Treffer gibt.
  List<ProductInfo> rank(Iterable<ProductInfo> hits, {int limit = 25}) {
    final seen = <String>{};
    final scored = <(ProductInfo, double, int)>[];
    for (final hit in hits) {
      if (!seen.add(hit.barcode)) continue;
      scored.add((hit, scoreOf(hit), scored.length));
    }
    var good = scored;
    if (terms.length >= 2) {
      final better = <(ProductInfo, double, int)>[
        for (final s in scored)
          if (s.$2 >= 0.5) s,
      ];
      if (better.isNotEmpty) good = better;
    }
    good.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      if (byScore != 0) return byScore;
      final aImage = a.$1.thumbnailUrl == null ? 1 : 0;
      final bImage = b.$1.thumbnailUrl == null ? 1 : 0;
      if (aImage != bImage) return aImage - bImage;
      return a.$3 - b.$3;
    });
    return <ProductInfo>[for (final s in good.take(limit)) s.$1];
  }

  static List<String> _words(String text) => <String>[
    for (final w in IngredientKey.normalizeText(
      text.replaceAll(RegExp(r'[()]'), ' '),
    ).split(' '))
      if (w.isNotEmpty) _numberWords[w] ?? w,
  ];

  static double _match(String term, String word) {
    if (term == word) return 1;
    if (term.length < 4) return 0;
    if (word.startsWith(term) || (word.length >= 4 && term.startsWith(word))) {
      return 0.8;
    }
    if (word.contains(term)) return 0.7;
    if (term.length >= 5 && _oneEditApart(term, word)) return 0.8;
    return 0;
  }

  /// Ob sich die Wörter nur in einem Buchstaben unterscheiden (ersetzt, zu
  /// viel oder zu wenig).
  static bool _oneEditApart(String a, String b) {
    if ((a.length - b.length).abs() > 1) return false;
    final longer = a.length >= b.length ? a : b;
    final shorter = a.length >= b.length ? b : a;
    var i = 0;
    while (i < shorter.length && longer[i] == shorter[i]) {
      i++;
    }
    final replaced = longer.length == shorter.length;
    return longer.substring(math.min(i + 1, longer.length)) ==
        shorter.substring(math.min(replaced ? i + 1 : i, shorter.length));
  }
}
