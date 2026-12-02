import '../importing/ingredient_line_parser.dart';
import '../recipes/category_guesser.dart';
import '../recipes/ingredient_key.dart';
import '../recipes/name_suggestions.dart';
import '../units/quantity.dart';

/// Ein Artikel aus der Schnelleingabe der Einkaufsliste.
class QuickItem {
  const QuickItem({
    required this.name,
    required this.categoryId,
    this.quantity,
  });

  final String name;
  final String categoryId;
  final Quantity? quantity;
}

/// Zerlegt eine Schnelleingabe wie "2 l Milch", "3x Eier", "Äpfel 1 kg" oder
/// "Brot, Butter, 6 Eier". Die Warengruppe kommt aus bekannten Zutaten
/// ([known]), sonst wird sie aus dem Namen geraten.
abstract final class QuickAdd {
  /// Komma zwischen Zahlen ("1,5 l") trennt nicht.
  static final RegExp _separators = RegExp(r'(?<!\d),|,(?!\d)|;|\n');

  /// "3x Eier", "2 × Milch".
  static final RegExp _times = RegExp(
    r'^(\d+)\s*[x×]\s+',
    caseSensitive: false,
  );

  /// Menge hinter dem Namen: "Äpfel 1 kg", "Milch 2l".
  static final RegExp _trailing = RegExp(
    r'^(.*[^\d\s.,])\s+(\d+(?:[.,]\d+)?)\s*'
    r'(kg|g|ml|l|stk\.?|stück|packung(?:en)?|pck\.?|dosen?|bund|flaschen?)$',
    caseSensitive: false,
  );

  static List<QuickItem> parse(
    String input, {
    List<NameSuggestion> known = const <NameSuggestion>[],
  }) {
    final categories = <String, String>{
      for (final s in known.reversed)
        if (s.categoryId != null) IngredientKey.of(s.name): s.categoryId!,
    };
    final result = <QuickItem>[];
    for (var part in input.split(_separators)) {
      part = part.trim().replaceFirstMapped(_times, (m) => '${m[1]} ');
      final behind = _trailing.firstMatch(part);
      if (behind != null) {
        part = '${behind[2]} ${behind[3]} ${behind[1]}';
      }
      for (final parsed in IngredientLineParser.parse(part)) {
        final name = _capitalized(parsed.name.trim());
        if (name.isEmpty) continue;
        result.add(
          QuickItem(
            name: name,
            quantity: parsed.amountDetected
                ? Quantity(parsed.amount, parsed.unitId)
                : null,
            categoryId:
                categories[IngredientKey.of(name)] ??
                CategoryGuesser.guess(name),
          ),
        );
      }
    }
    return result;
  }

  static String _capitalized(String name) => name.isEmpty
      ? name
      : '${name.substring(0, 1).toUpperCase()}${name.substring(1)}';
}
