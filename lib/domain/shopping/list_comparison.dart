import '../models/shopping.dart';
import '../recipes/ingredient_key.dart';

/// Vergleich der Einkaufsliste mit einer anderen Liste (Bring!) nach Namen.
class ListComparison<T> {
  const ListComparison({
    required this.missing,
    required this.onBoth,
    required this.doneThere,
    required this.onlyThere,
  });

  /// Offene Zeilen, die dort fehlen.
  final List<ShoppingLine> missing;

  /// Offene Zeilen, die auch dort offen sind.
  final List<ShoppingLine> onBoth;

  /// Hier offene Zeilen, die dort zuletzt erledigt wurden.
  final List<ShoppingLine> doneThere;

  /// Dort offene Artikel, die hier ganz fehlen.
  final List<T> onlyThere;

  bool get isInSync =>
      missing.isEmpty && doneThere.isEmpty && onlyThere.isEmpty;

  /// [open] und [recently] sind die Artikel der anderen Liste, [nameOf] liefert
  /// ihren Namen. Gleich heißt gleicher Zutatenschlüssel ("Zwiebel" und
  /// "Zwiebeln").
  static ListComparison<T> of<T>({
    required List<ShoppingLine> lines,
    required List<T> open,
    required List<T> recently,
    required String Function(T) nameOf,
  }) {
    String key(String name) => IngredientKey.of(name);
    final openKeys = <String>{for (final e in open) key(nameOf(e))};
    final recentKeys = <String>{for (final e in recently) key(nameOf(e))};
    final here = <String>{for (final l in lines) key(l.name)};
    final missing = <ShoppingLine>[];
    final onBoth = <ShoppingLine>[];
    final doneThere = <ShoppingLine>[];
    for (final line in lines) {
      if (line.checked) continue;
      final k = key(line.name);
      if (openKeys.contains(k)) {
        onBoth.add(line);
      } else if (recentKeys.contains(k)) {
        doneThere.add(line);
      } else {
        missing.add(line);
      }
    }
    return ListComparison<T>(
      missing: missing,
      onBoth: onBoth,
      doneThere: doneThere,
      onlyThere: <T>[
        for (final e in open)
          if (!here.contains(key(nameOf(e)))) e,
      ],
    );
  }
}
