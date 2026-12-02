import '../../../core/ids.dart';
import '../../../domain/models/catalog.dart';
import '../../../domain/models/recipe.dart';
import '../../../domain/products/product_ingredient.dart';
import '../../../domain/units/amount_parser.dart';
import '../../../domain/units/conversion_info.dart';
import '../../../domain/units/quantity.dart';
import '../../../domain/units/unit_def.dart';
import '../recipe_format.dart';

/// Mengenfeld des Editors: Der Text ist die Wahrheit, solange er sich nicht
/// geändert hat, bleibt aber der ursprüngliche Zahlenwert erhalten (damit z. B.
/// 0,3333 nicht durch das Runden der Anzeige still verändert wird).
class FormAmount {
  FormAmount(this.text, {this.baselineText = '', this.baseline});

  factory FormAmount.fromValue(double? value, String languageCode) {
    final text = value == null ? '' : editAmountText(value, languageCode);
    return FormAmount(text, baselineText: text, baseline: value);
  }

  String text;
  final String baselineText;
  final double? baseline;

  /// Gelesener Wert oder `null`, wenn das Feld leer/ungültig ist.
  double? get value {
    if (baseline != null && text == baselineText) return baseline;
    return AmountParser.parse(text);
  }

  /// Wert für die Prüfung: ungültig ergibt 0 (der Validator meldet das).
  double get valueOrZero => value ?? 0;

  bool get isEmpty => text.trim().isEmpty;
  bool get isInvalid => !isEmpty && (value == null || value! <= 0);

  FormAmount copy() =>
      FormAmount(text, baselineText: baselineText, baseline: baseline);
}

/// Eine Umrechnungszeile ("1 Einheit = x g").
class ConversionForm {
  ConversionForm({required this.unitId, required this.grams});

  String unitId;
  FormAmount grams;

  ConversionForm copy() => ConversionForm(unitId: unitId, grams: grams.copy());
}

/// Bearbeitungsstand einer Zutat.
class IngredientForm {
  IngredientForm({
    required this.id,
    this.name = '',
    FormAmount? amount,
    this.unitId = UnitIds.g,
    this.categoryId = FoodCategory.other,
    this.note = '',
    this.tags = const <String>[],
    List<ConversionForm>? conversions,
    this.categoryTouched = true,
    this.amountFlagged = false,
    String? uid,
  }) : amount = amount ?? FormAmount(''),
       conversions = conversions ?? <ConversionForm>[],
       uid = uid ?? generateId();

  /// Neue, leere Zutat (Warengruppe wird aus dem Namen geraten).
  factory IngredientForm.blank() => IngredientForm(
    id: generateId(),
    unitId: UnitIds.g,
    categoryTouched: false,
  );

  /// Zutat aus einem online gefundenen Produkt.
  factory IngredientForm.fromProduct(
    ProductIngredient product,
    String languageCode,
  ) => IngredientForm(
    id: generateId(),
    name: product.name,
    amount: FormAmount.fromValue(product.amount, languageCode),
    unitId: product.unitId,
    categoryId: product.categoryId,
    note: product.note ?? '',
    conversions: <ConversionForm>[
      for (final e
          in (product.conversion?.gramsPerUnit ?? const <String, double>{})
              .entries)
        ConversionForm(
          unitId: e.key,
          grams: FormAmount.fromValue(e.value, languageCode),
        ),
    ],
  );

  factory IngredientForm.fromIngredient(
    Ingredient i,
    String languageCode, {
    bool amountFlagged = false,
  }) => IngredientForm(
    id: i.id,
    name: i.name,
    amount: FormAmount.fromValue(i.amount, languageCode),
    unitId: i.unitId,
    categoryId: i.categoryId,
    note: i.note ?? '',
    tags: i.tags,
    conversions: <ConversionForm>[
      for (final e
          in (i.conversion?.gramsPerUnit ?? const <String, double>{}).entries)
        ConversionForm(
          unitId: e.key,
          grams: FormAmount.fromValue(e.value, languageCode),
        ),
    ],
    amountFlagged: amountFlagged,
  );

  /// Rezept-ID der Zutat (Schritte verweisen darauf).
  final String id;

  /// Eindeutiger Widget-Schlüssel (auch bei doppelten IDs aus fehlerhaften Daten).
  final String uid;
  String name;
  FormAmount amount;
  String unitId;
  String categoryId;
  String note;
  final List<String> tags;
  List<ConversionForm> conversions;

  /// `false`: Warengruppe darf aus dem Namen geraten werden.
  bool categoryTouched;

  /// Beim Import wurde keine Menge erkannt: Zeile wird hervorgehoben, bis die
  /// Menge angefasst wurde.
  bool amountFlagged;

  ConversionInfo? get conversionInfo {
    final map = <String, double>{};
    for (final c in conversions) {
      final grams = c.grams.value;
      if (grams != null && grams > 0 && grams.isFinite) map[c.unitId] = grams;
    }
    return map.isEmpty ? null : ConversionInfo(map);
  }

  Ingredient toIngredient() {
    final trimmedNote = note.trim();
    return Ingredient(
      id: id,
      name: name.trim(),
      amount: amount.valueOrZero,
      unitId: unitId,
      categoryId: categoryId,
      tags: tags,
      conversion: conversionInfo,
      note: trimmedNote.isEmpty ? null : trimmedNote,
    );
  }

  IngredientForm copy() => IngredientForm(
    id: id,
    uid: uid,
    name: name,
    amount: amount.copy(),
    unitId: unitId,
    categoryId: categoryId,
    note: note,
    tags: tags,
    conversions: <ConversionForm>[for (final c in conversions) c.copy()],
    categoryTouched: categoryTouched,
    amountFlagged: amountFlagged,
  );
}

/// Verbrauch einer Zutat in einem Schritt.
class UseForm {
  UseForm({
    required this.ingredientId,
    FormAmount? amount,
    required this.unitId,
    String? uid,
  }) : amount = amount ?? FormAmount(''),
       uid = uid ?? generateId();

  final String uid;
  final String ingredientId;
  FormAmount amount;
  String unitId;

  UseForm copy() => UseForm(
    uid: uid,
    ingredientId: ingredientId,
    amount: amount.copy(),
    unitId: unitId,
  );
}

/// Bearbeitungsstand eines Zubereitungsschritts.
class StepForm {
  StepForm({
    required this.id,
    this.text = '',
    this.minutesText = '',
    this.secondsText = '',
    List<UseForm>? uses,
    String? uid,
  }) : uses = uses ?? <UseForm>[],
       uid = uid ?? generateId();

  factory StepForm.blank() => StepForm(id: generateId());

  factory StepForm.fromStep(RecipeStep s, String languageCode) {
    final timer = s.timerSeconds;
    return StepForm(
      id: s.id,
      text: s.text,
      minutesText: timer == null ? '' : '${timer ~/ 60}',
      secondsText: timer == null ? '' : '${timer % 60}',
      uses: <UseForm>[
        for (final u in s.uses)
          UseForm(
            ingredientId: u.ingredientId,
            amount: FormAmount.fromValue(u.amount, languageCode),
            unitId: u.unitId,
          ),
      ],
    );
  }

  final String id;
  final String uid;
  String text;
  String minutesText;
  String secondsText;
  List<UseForm> uses;

  /// Timer in Sekunden; `null`, wenn kein (oder ein leerer) Timer eingetragen ist.
  int? get timerSeconds {
    final minutes = int.tryParse(minutesText.trim()) ?? 0;
    final seconds = int.tryParse(secondsText.trim()) ?? 0;
    final total = minutes * 60 + seconds;
    return total > 0 ? total : null;
  }

  RecipeStep toStep() => RecipeStep(
    id: id,
    text: text.trim(),
    timerSeconds: timerSeconds,
    uses: <StepIngredientUse>[
      for (final u in uses)
        StepIngredientUse(
          ingredientId: u.ingredientId,
          amount: u.amount.valueOrZero,
          unitId: u.unitId,
        ),
    ],
  );

  StepForm copy() => StepForm(
    id: id,
    uid: uid,
    text: text,
    minutesText: minutesText,
    secondsText: secondsText,
    uses: <UseForm>[for (final u in uses) u.copy()],
  );
}

/// Gesamter Bearbeitungsstand eines Rezepts (reine Daten, kopierbar für
/// "Rückgängig").
class RecipeForm {
  RecipeForm({
    this.name = '',
    this.description = '',
    this.source = '',
    this.notes = '',
    FormAmount? yieldAmount,
    this.yieldUnitId = UnitIds.portion,
    this.scaling = ScalingMode.batch,
    this.durationText = '',
    List<String>? tags,
    List<String>? dietIds,
    List<IngredientForm>? ingredients,
    List<StepForm>? steps,
  }) : yieldAmount = yieldAmount ?? FormAmount(''),
       tags = tags ?? <String>[],
       dietIds = dietIds ?? <String>[],
       ingredients = ingredients ?? <IngredientForm>[],
       steps = steps ?? <StepForm>[];

  /// [flaggedIngredientNames]: Namen (klein) von Zutaten ohne erkannte Menge.
  factory RecipeForm.fromRecipe(
    Recipe r,
    String languageCode, {
    Set<String> flaggedIngredientNames = const <String>{},
  }) => RecipeForm(
    name: r.name,
    description: r.description ?? '',
    source: r.source ?? '',
    notes: r.notes ?? '',
    yieldAmount: FormAmount.fromValue(r.yieldAmount, languageCode),
    yieldUnitId: r.yieldQuantity.unitId,
    scaling: r.scalingMode,
    durationText: r.durationMinutes == null ? '' : '${r.durationMinutes}',
    tags: List<String>.of(r.tags),
    dietIds: List<String>.of(r.dietIds),
    ingredients: <IngredientForm>[
      for (final i in r.ingredients)
        IngredientForm.fromIngredient(
          i,
          languageCode,
          amountFlagged: flaggedIngredientNames.contains(
            i.name.trim().toLowerCase(),
          ),
        ),
    ],
    steps: <StepForm>[
      for (final s in r.steps) StepForm.fromStep(s, languageCode),
    ],
  );

  String name;
  String description;
  String source;
  String notes;
  FormAmount yieldAmount;
  String yieldUnitId;
  ScalingMode scaling;
  String durationText;
  List<String> tags;
  List<String> dietIds;
  List<IngredientForm> ingredients;
  List<StepForm> steps;

  IngredientForm? ingredientById(String id) {
    for (final i in ingredients) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Baut das zu speichernde Rezept. Ungültige Mengen werden zu 0, damit der
  /// Validator sie meldet (nie stillschweigend korrigiert).
  Recipe toRecipe(Recipe base) {
    String? opt(String value) {
      final t = value.trim();
      return t.isEmpty ? null : t;
    }

    final minutes = int.tryParse(durationText.trim());
    return Recipe(
      id: base.id,
      name: name.trim(),
      description: opt(description),
      source: opt(source),
      imageId: base.imageId,
      imageCredit: base.imageCredit,
      yieldQuantity: Quantity(yieldAmount.valueOrZero, yieldUnitId),
      scalingMode: scaling,
      durationMinutes: minutes != null && minutes > 0 ? minutes : null,
      tags: List<String>.of(tags),
      dietIds: List<String>.of(dietIds),
      notes: opt(notes),
      favorite: base.favorite,
      createdAt: base.createdAt,
      updatedAt: base.updatedAt,
      lastCookedAt: base.lastCookedAt,
      ingredients: <Ingredient>[for (final i in ingredients) i.toIngredient()],
      steps: <RecipeStep>[for (final s in steps) s.toStep()],
    );
  }

  RecipeForm copy() => RecipeForm(
    name: name,
    description: description,
    source: source,
    notes: notes,
    yieldAmount: yieldAmount.copy(),
    yieldUnitId: yieldUnitId,
    scaling: scaling,
    durationText: durationText,
    tags: List<String>.of(tags),
    dietIds: List<String>.of(dietIds),
    ingredients: <IngredientForm>[for (final i in ingredients) i.copy()],
    steps: <StepForm>[for (final s in steps) s.copy()],
  );
}
