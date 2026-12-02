import 'dart:convert';

import '../models/catalog.dart';
import '../units/unit_def.dart';
import 'duration_parser.dart';
import 'html_text.dart';
import 'ingredient_line_parser.dart';
import 'recipe_draft.dart';
import 'recipe_text_parser.dart';

/// Liest ein Rezept aus dem HTML einer Webseite (Weblink-Import, geteilte
/// Seiten, gespeicherte HTML-Dateien).
///
/// Reihenfolge der Quellen:
/// 1. schema.org/Recipe als JSON-LD (`<script type="application/ld+json">`),
///    auch in `@graph`, Arrays und verschachtelten Objekten,
/// 2. Microdata (`itemprop="recipeIngredient"` usw.),
/// 3. Fliesstext der Seite über [RecipeTextParser].
///
/// Der Parser wirft nie wegen kaputtem HTML oder JSON; im schlimmsten Fall
/// entsteht ein leerer [RecipeDraft] mit passenden [ImportWarning]s. Bei den
/// Rückfallebenen 2 und 3 enthält der Entwurf [ImportWarningCode.partialExtraction].
class HtmlRecipeParser {
  const HtmlRecipeParser();

  /// Obergrenze für den Fliesstext-Rückfall (Zeichen); Rest wird abgeschnitten.
  static const int maxFallbackTextLength = 100000;

  static final RegExp _tagLike = RegExp(
    r'</?(?:!doctype|html|head|body|div|p|span|script|style|meta|link|title|h[1-6]|ul|ol|li|a|br|table|tr|td|'
    r'section|article|main|img|strong|em|b|i|form|nav|header|footer)\b[^>]*>',
    caseSensitive: false,
  );

  /// `true`, wenn [text] nach HTML aussieht (Dokument oder Ausschnitt mit
  /// mehreren Tags). Reiner Text mit einzelnen "<" gilt nicht als HTML.
  static bool looksLikeHtml(String text) {
    final head = text.length > 20000 ? text.substring(0, 20000) : text;
    final trimmed = head.trimLeft().toLowerCase();
    if (trimmed.startsWith('<!doctype html') || trimmed.startsWith('<html')) {
      return true;
    }
    var count = 0;
    for (final _ in _tagLike.allMatches(head)) {
      if (++count >= 2) return true;
    }
    return false;
  }

  RecipeDraft parse(String html, {String? sourceUrl}) {
    if (html.trim().isEmpty) return _finish(const RecipeDraft(), sourceUrl);

    // (a) JSON-LD
    RecipeDraft? primary;
    try {
      primary = _fromJsonLd(html, sourceUrl);
    } catch (_) {
      primary = null;
    }
    if (primary != null && _isComplete(primary)) {
      return _finish(primary, sourceUrl);
    }

    // (b) Microdata
    RecipeDraft? micro;
    try {
      micro = _fromMicrodata(html, sourceUrl);
    } catch (_) {
      micro = null;
    }

    var result = primary;
    var partial = false;
    var truncated = false;
    if (micro != null) {
      result = result == null ? micro : _fill(result, micro);
      partial = true;
    }
    if (result == null || !_isComplete(result)) {
      // (c) Fliesstext
      final text = _fromText(html, sourceUrl);
      result = result == null ? text.draft : _fill(result, text.draft);
      truncated = text.truncated;
      partial = true;
    }
    return _finish(
      result,
      sourceUrl,
      extra: <ImportWarning>[
        if (partial) const ImportWarning(ImportWarningCode.partialExtraction),
        if (truncated) const ImportWarning(ImportWarningCode.textTruncated),
      ],
    );
  }

  // ------------------------------------------------------------------
  // Gemeinsames Ergebnis
  // ------------------------------------------------------------------

  static bool _isComplete(RecipeDraft d) =>
      d.ingredients.isNotEmpty && d.steps.isNotEmpty;

  /// Ergänzt in [base] fehlende Felder aus [other].
  static RecipeDraft _fill(RecipeDraft base, RecipeDraft other) => RecipeDraft(
    name: base.name.isEmpty ? other.name : base.name,
    description: base.description ?? other.description,
    source: base.source ?? other.source,
    yieldAmount: base.yieldAmount ?? other.yieldAmount,
    yieldUnitId: base.yieldAmount != null
        ? base.yieldUnitId
        : other.yieldUnitId,
    durationMinutes: base.durationMinutes ?? other.durationMinutes,
    tags: base.tags.isNotEmpty ? base.tags : other.tags,
    dietIds: base.dietIds.isNotEmpty ? base.dietIds : other.dietIds,
    ingredients: base.ingredients.isNotEmpty
        ? base.ingredients
        : other.ingredients,
    steps: base.steps.isNotEmpty ? base.steps : other.steps,
    imageUrl: base.imageUrl ?? other.imageUrl,
  );

  /// Berechnet die Hinweise neu (wie [RecipeTextParser]).
  static RecipeDraft _finish(
    RecipeDraft d,
    String? sourceUrl, {
    List<ImportWarning> extra = const <ImportWarning>[],
  }) {
    final warnings = <ImportWarning>[
      for (final i in d.ingredients)
        if (!i.amountDetected)
          ImportWarning(ImportWarningCode.amountMissing, detail: i.name),
    ];
    if (d.name.isEmpty) {
      warnings.insert(0, const ImportWarning(ImportWarningCode.titleNotFound));
    }
    if (d.ingredients.isEmpty) {
      warnings.add(const ImportWarning(ImportWarningCode.noIngredientsFound));
    }
    if (d.steps.isEmpty) {
      warnings.add(const ImportWarning(ImportWarningCode.noStepsFound));
    }
    if (d.yieldAmount == null) {
      warnings.add(const ImportWarning(ImportWarningCode.yieldNotFound));
    }
    warnings.addAll(extra);
    return RecipeDraft(
      name: d.name,
      description: d.description,
      source: d.source ?? sourceUrl,
      yieldAmount: d.yieldAmount,
      yieldUnitId: d.yieldUnitId,
      durationMinutes: d.durationMinutes,
      tags: d.tags,
      dietIds: d.dietIds,
      ingredients: d.ingredients,
      steps: d.steps,
      imageUrl: d.imageUrl,
      warnings: warnings,
    );
  }

  // ------------------------------------------------------------------
  // (a) JSON-LD
  // ------------------------------------------------------------------

  static final RegExp _scriptTag = RegExp(
    r'<script\b([^>]*)>([\s\S]*?)</script\s*>',
    caseSensitive: false,
  );

  RecipeDraft? _fromJsonLd(String html, String? sourceUrl) {
    final recipes = <Map<String, Object?>>[];
    final index = <String, Map<String, Object?>>{};
    for (final m in _scriptTag.allMatches(html)) {
      if (!RegExp(r'ld\+json', caseSensitive: false).hasMatch(m.group(1)!)) {
        continue;
      }
      final doc = _decodeJson(m.group(2)!);
      if (doc != null) _collect(doc, recipes, index, 0);
    }
    RecipeDraft? best;
    var bestScore = -1;
    for (final node in recipes) {
      final draft = _fromNode(node, index, sourceUrl);
      if (draft.isEmpty) continue;
      final score =
          draft.ingredients.length +
          draft.steps.length +
          (draft.name.isNotEmpty ? 1 : 0);
      if (score > bestScore) {
        best = draft;
        bestScore = score;
      }
    }
    return best;
  }

  static void _collect(
    Object? value,
    List<Map<String, Object?>> recipes,
    Map<String, Map<String, Object?>> index,
    int depth,
  ) {
    if (depth > 40) return;
    if (value is List) {
      for (final e in value) {
        _collect(e, recipes, index, depth + 1);
      }
    } else if (value is Map<String, dynamic>) {
      final id = value['@id'];
      if (id is String && value.length > 1) index.putIfAbsent(id, () => value);
      if (_isType(value['@type'], 'recipe')) recipes.add(value);
      for (final v in value.values) {
        if (v is Map || v is List) _collect(v, recipes, index, depth + 1);
      }
    }
  }

  static bool _isType(Object? type, String name) {
    bool match(Object? t) {
      if (t is! String) return false;
      final lower = t.trim().toLowerCase();
      final cut = lower.lastIndexOf(RegExp(r'[/:#]'));
      return (cut >= 0 ? lower.substring(cut + 1) : lower) == name;
    }

    if (type is List) return type.any(match);
    return match(type);
  }

  static Object? _decodeJson(String raw) {
    var text = raw.trim();
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    text = text
        .replaceFirst(
          RegExp(
            r'^(?:<!--|//\s*<!\[CDATA\[|/\*\s*<!\[CDATA\[\s*\*/|<!\[CDATA\[)\s*',
          ),
          '',
        )
        .replaceFirst(
          RegExp(r'\s*(?:-->|//\s*\]\]>|/\*\s*\]\]>\s*\*/|\]\]>)$'),
          '',
        )
        .trim();
    if (text.isEmpty) return null;
    final attempts = <String Function()>[
      () => text,
      () => _repairJson(text),
      () => _repairJson(HtmlText.decodeEntities(text)),
    ];
    for (final attempt in attempts) {
      try {
        return jsonDecode(attempt());
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  /// Behebt typische JSON-LD-Fehler: Steuerzeichen (rohe Zeilenumbrüche) in
  /// Strings und überzählige Kommas vor `}` / `]`.
  static String _repairJson(String text) {
    final out = <String>[];
    var inString = false;
    var escaped = false;
    var lastComma = -1;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      final code = ch.codeUnitAt(0);
      if (inString) {
        if (escaped) {
          escaped = false;
          out.add(ch);
        } else if (ch == r'\') {
          escaped = true;
          out.add(ch);
        } else if (ch == '"') {
          inString = false;
          out.add(ch);
        } else if (code < 0x20) {
          out.add(switch (code) {
            0x0A => r'\n',
            0x0D => r'\r',
            0x09 => r'\t',
            _ => '\\u${code.toRadixString(16).padLeft(4, '0')}',
          });
        } else {
          out.add(ch);
        }
        continue;
      }
      if (ch == '"') {
        inString = true;
        lastComma = -1;
      } else if (ch == ',') {
        lastComma = out.length;
      } else if ((ch == '}' || ch == ']') && lastComma >= 0) {
        out[lastComma] = '';
        lastComma = -1;
      } else if (ch.trim().isNotEmpty) {
        lastComma = -1;
      }
      out.add(ch);
    }
    return out.join();
  }

  // ------------------------------------------------------------------
  // Recipe-Knoten (JSON-LD und Microdata) → Entwurf
  // ------------------------------------------------------------------

  RecipeDraft _fromNode(
    Map<String, Object?> node,
    Map<String, Map<String, Object?>> index,
    String? sourceUrl,
  ) {
    final name = _text(node['name']).isNotEmpty
        ? _text(node['name'])
        : _text(node['headline']);
    final description = _text(node['description']);

    final ingredientSource = node['recipeIngredient'] ?? node['ingredients'];
    final ingredients = <DraftIngredient>[];
    for (final line in _lines(ingredientSource, index)) {
      for (final parsed in IngredientLineParser.parse(line)) {
        ingredients.add(
          DraftIngredient(
            name: parsed.name,
            amount: parsed.amount,
            unitId: parsed.unitId,
            note: parsed.note,
            amountDetected: parsed.amountDetected,
          ),
        );
      }
    }

    var stepTexts = _stepTexts(node['recipeInstructions'], index, 0);
    if (stepTexts.length == 1 && stepTexts.first.length > _longStep) {
      stepTexts = _splitSentences(stepTexts.first);
    }
    final steps = <DraftStep>[
      for (final t in stepTexts)
        DraftStep(text: t, timerSeconds: DurationParser.firstSeconds(t)),
    ];

    final yieldInfo = _yield(node['recipeYield']);
    final minutes = _minutes(node);

    final tags = <String>[];
    final seenTags = <String>{};
    for (final key in const <String>[
      'recipeCategory',
      'recipeCuisine',
      'keywords',
    ]) {
      for (final tag in _stringList(node[key])) {
        if (tag.length > 30 || tags.length >= _maxTags) continue;
        if (seenTags.add(tag.toLowerCase())) tags.add(tag);
      }
    }

    final diets = <String>[];
    for (final d in _stringList(node['suitableForDiet'])) {
      final id = _dietId(d);
      if (id != null && !diets.contains(id)) diets.add(id);
    }

    return RecipeDraft(
      name: name,
      description: description.isEmpty ? null : _shorten(description),
      source: sourceUrl,
      yieldAmount: yieldInfo?.amount,
      yieldUnitId: yieldInfo?.unitId ?? UnitIds.portion,
      durationMinutes: minutes,
      tags: tags,
      dietIds: diets,
      ingredients: ingredients,
      steps: steps,
      imageUrl: _imageUrl(node['image'] ?? node['thumbnailUrl'], sourceUrl),
    );
  }

  static final RegExp _ws = RegExp(r'\s+');
  static const int _longStep = 220;
  static const int _maxTags = 12;

  static String _shorten(String text) =>
      text.length > 400 ? '${text.substring(0, 397)}...' : text;

  static final RegExp _entityLeft = RegExp(
    r'&(?:#[xX]?[0-9a-fA-F]+|[A-Za-z][A-Za-z0-9]+);',
  );
  static final RegExp _markup = RegExp(r'</?[A-Za-z][^>]*>');

  /// Bereinigt einen Wert: Entities (auch doppelt kodierte) und eingebettetes
  /// HTML entfernen. Ohne [keepLines] wird alles zu einer Zeile.
  static String _clean(String raw, {bool keepLines = false}) {
    var t = HtmlText.decodeEntities(raw);
    if (_markup.hasMatch(t)) {
      t = HtmlText.toPlainText(t);
    } else if (_entityLeft.hasMatch(t)) {
      t = HtmlText.decodeEntities(t);
    }
    if (keepLines) {
      return t
          .split(RegExp(r'\r\n|\r|\n'))
          .map((l) => l.replaceAll(_ws, ' ').trim())
          .where((l) => l.isNotEmpty)
          .join('\n');
    }
    return t.replaceAll(_ws, ' ').trim();
  }

  /// Erster brauchbarer Text eines Werts (String, Zahl, Liste, Objekt).
  static String _text(Object? v) {
    if (v == null) return '';
    if (v is String) return _clean(v);
    if (v is num || v is bool) return v.toString();
    if (v is List) {
      for (final e in v) {
        final t = _text(e);
        if (t.isNotEmpty) return t;
      }
      return '';
    }
    if (v is Map) {
      return _text(v['name'] ?? v['text'] ?? v['@value'] ?? v['value']);
    }
    return '';
  }

  /// Auflösung von `{"@id": ...}`-Verweisen innerhalb desselben Dokuments.
  static Object? _resolve(Object? v, Map<String, Map<String, Object?>> index) {
    if (v is Map<String, dynamic> && v.length == 1 && v['@id'] is String) {
      return index[v['@id']] ?? v;
    }
    return v;
  }

  /// Einzelne Zeilen (z. B. Zutaten) aus String, Liste oder Objekten.
  static List<String> _lines(
    Object? v,
    Map<String, Map<String, Object?>> index,
  ) {
    final out = <String>[];
    void add(Object? x, int depth) {
      final value = _resolve(x, index);
      if (value == null || depth > 4) return;
      if (value is String) {
        out.addAll(
          _clean(value, keepLines: true).split('\n').where((l) => l.isNotEmpty),
        );
      } else if (value is num) {
        out.add(value.toString());
      } else if (value is List) {
        for (final e in value) {
          add(e, depth + 1);
        }
      } else if (value is Map) {
        add(value['text'] ?? value['name'], depth + 1);
      }
    }

    add(v, 0);
    return out;
  }

  /// Kommagetrennter String oder Liste → bereinigte Einzelwerte.
  static List<String> _stringList(Object? v) {
    final out = <String>[];
    void add(Object? x, int depth) {
      if (x == null || depth > 3) return;
      if (x is String) {
        for (final part in _clean(x).split(RegExp(r'[,;|\n]'))) {
          final t = part.trim();
          if (t.isNotEmpty) out.add(t);
        }
      } else if (x is List) {
        for (final e in x) {
          add(e, depth + 1);
        }
      } else if (x is Map) {
        add(x['name'] ?? x['@id'] ?? x['value'], depth + 1);
      }
    }

    add(v, 0);
    return out;
  }

  // ----- Zubereitung -------------------------------------------------

  static final RegExp _stepPrefix = RegExp(
    r'^(?:(?:schritt|step)\s*\d{1,2}\s*[.):\-–]?\s*|\d{1,2}\s*[.)]\s+)',
    caseSensitive: false,
  );
  static final RegExp _stepLabelOnly = RegExp(
    r'^(?:schritt|step)\s*\d{1,3}\s*[.:]?$',
    caseSensitive: false,
  );

  static List<String> _stepTexts(
    Object? v,
    Map<String, Map<String, Object?>> index,
    int depth,
  ) {
    final value = _resolve(v, index);
    if (value == null || depth > 6) return const <String>[];
    if (value is String) return _stepsFromString(value);
    if (value is List) {
      return <String>[
        for (final e in value) ..._stepTexts(e, index, depth + 1),
      ];
    }
    if (value is Map) {
      final nested = value['itemListElement'] ?? value['steps'];
      final text = value['text'];
      if (text != null) {
        final joined = _clean(
          text is String ? text : _text(text),
          keepLines: true,
        ).split('\n').join(' ').trim();
        final step = _stripStepPrefix(joined);
        if (step.isNotEmpty) return <String>[step];
      }
      if (nested != null) return _stepTexts(nested, index, depth + 1);
      final name = _stripStepPrefix(_text(value['name']));
      return name.isEmpty || _stepLabelOnly.hasMatch(name)
          ? const <String>[]
          : <String>[name];
    }
    return const <String>[];
  }

  static String _stripStepPrefix(String line) =>
      line.replaceFirst(_stepPrefix, '').trim();

  /// Zerlegt einen Anleitungstext in Schritte (eine Zeile = ein Schritt,
  /// sehr lange Zeilen werden satzweise geteilt).
  static List<String> _stepsFromString(String raw) {
    final out = <String>[];
    for (final line in _clean(raw, keepLines: true).split('\n')) {
      if (line.isEmpty || _stepLabelOnly.hasMatch(line)) continue;
      final step = _stripStepPrefix(line);
      if (step.isEmpty) continue;
      if (step.length > _longStep) {
        out.addAll(_splitSentences(step));
      } else {
        out.add(step);
      }
    }
    return out;
  }

  /// Wie `RecipeTextParser`: Absatz satzweise teilen, kurze Sätze bündeln.
  static List<String> _splitSentences(String paragraph) {
    final parts = paragraph
        .split(RegExp(r'(?<=[.!?])\s+(?=[A-ZÄÖÜ0-9])'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final result = <String>[];
    var buffer = '';
    for (final part in parts) {
      buffer = buffer.isEmpty ? part : '$buffer $part';
      if (buffer.length >= 60) {
        result.add(buffer);
        buffer = '';
      }
    }
    if (buffer.isNotEmpty) {
      if (result.isNotEmpty && buffer.length < 30) {
        result[result.length - 1] = '${result.last} $buffer';
      } else {
        result.add(buffer);
      }
    }
    return result;
  }

  // ----- Portionen ---------------------------------------------------

  static final RegExp _yieldNumber = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*([A-Za-zÄÖÜäöüß.]+)?',
  );
  static final RegExp _portionWord = RegExp(
    r'portion|person|pers\b|servings?|serves|people|esser|erwachsene|kinder|\bpax\b|\bguests?\b|\bgäste',
    caseSensitive: false,
  );
  static final RegExp _measureWord = RegExp(
    r'^(?:cm|mm|g|kg|ml|l|dl|cl|°c|grad|min|minuten|std|h)\.?$',
    caseSensitive: false,
  );

  static ({double amount, String unitId})? _yield(Object? v) {
    final candidates = <String>[];
    void collect(Object? x, int depth) {
      if (x == null || depth > 3) return;
      if (x is num) {
        candidates.add(x.toString());
      } else if (x is String) {
        final t = _clean(x);
        if (t.isNotEmpty) candidates.add(t);
      } else if (x is List) {
        for (final e in x) {
          collect(e, depth + 1);
        }
      } else if (x is Map) {
        collect(x['value'] ?? x['name'] ?? x['@value'], depth + 1);
      }
    }

    collect(v, 0);
    ({double amount, String unitId, bool hasUnit})? first;
    for (final c in candidates) {
      final parsed = _yieldFromString(c);
      if (parsed == null) continue;
      if (parsed.hasUnit) return (amount: parsed.amount, unitId: parsed.unitId);
      first ??= parsed;
    }
    return first == null ? null : (amount: first.amount, unitId: first.unitId);
  }

  static ({double amount, String unitId, bool hasUnit})? _yieldFromString(
    String text,
  ) {
    for (final m in _yieldNumber.allMatches(text)) {
      final amount = double.tryParse(m.group(1)!.replaceAll(',', '.'));
      if (amount == null || amount <= 0 || amount > 500) continue;
      final word = (m.group(2) ?? '').trim();
      if (_measureWord.hasMatch(word)) continue;
      if (_portionWord.hasMatch(text)) {
        return (amount: amount, unitId: UnitIds.portion, hasUnit: true);
      }
      if (word.isNotEmpty) {
        return (amount: amount, unitId: UnitIds.piece, hasUnit: true);
      }
      return (amount: amount, unitId: UnitIds.portion, hasUnit: false);
    }
    return null;
  }

  // ----- Zeiten --------------------------------------------------------

  static int? _seconds(Object? v) {
    final text = _text(v);
    if (text.isEmpty) return null;
    // "P0Y0M0DT0H20M0S" → "PT0H20M0S"
    final cleaned = text.replaceFirst(
      RegExp(r'^P(?:0+Y)?(?:0+M)?(?:0+W)?', caseSensitive: false),
      'P',
    );
    return DurationParser.fromIso8601(cleaned) ??
        (text.startsWith(RegExp(r'[Pp]\d|[Pp]T'))
            ? null
            : DurationParser.firstSeconds(text));
  }

  static int? _minutes(Map<String, Object?> node) {
    var seconds = _seconds(node['totalTime']);
    if (seconds == null) {
      final prep = _seconds(node['prepTime']);
      final cook = _seconds(node['cookTime']);
      if (prep != null || cook != null) seconds = (prep ?? 0) + (cook ?? 0);
    }
    return seconds == null ? null : (seconds / 60).ceil();
  }

  // ----- Ernährung, Bild -----------------------------------------------

  static String? _dietId(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('lowlactose') || lower.contains('low lactose')) {
      return DietCatalog.lactoseFree;
    }
    if (lower.contains('halal')) return DietCatalog.halal;
    if (lower.contains('kosher') || lower.contains('koscher')) {
      return DietCatalog.kosher;
    }
    return dietFromText(text);
  }

  static String? _imageUrl(Object? v, String? sourceUrl) {
    String? find(Object? x, int depth) {
      if (x == null || depth > 3) return null;
      if (x is String) return x.trim().isEmpty ? null : x.trim();
      if (x is List) {
        for (final e in x) {
          final r = find(e, depth + 1);
          if (r != null) return r;
        }
      } else if (x is Map) {
        return find(x['url'] ?? x['contentUrl'] ?? x['@id'], depth + 1);
      }
      return null;
    }

    final raw = find(v, 0);
    if (raw == null) return null;
    return _absoluteUrl(HtmlText.decodeEntities(raw), sourceUrl);
  }

  static String? _absoluteUrl(String raw, String? base) {
    try {
      var uri = Uri.parse(raw.trim());
      if (!uri.hasScheme) {
        final baseUri = base == null ? null : Uri.tryParse(base);
        if (baseUri != null && baseUri.hasScheme) {
          uri = baseUri.resolveUri(uri);
        } else if (raw.startsWith('//')) {
          uri = Uri.parse('https:${raw.trim()}');
        } else {
          return null;
        }
      }
      return (uri.scheme == 'http' || uri.scheme == 'https') &&
              uri.host.isNotEmpty
          ? uri.toString()
          : null;
    } on FormatException {
      return null;
    }
  }

  // ------------------------------------------------------------------
  // (b) Microdata
  // ------------------------------------------------------------------

  static final RegExp _itemprop = RegExp(
    r'''<([A-Za-z][A-Za-z0-9]*)\b([^>]*?)\bitemprop\s*=\s*(?:"([^"]*)"|'([^']*)')([^>]*)>''',
    caseSensitive: false,
  );
  static final RegExp _recipeScope = RegExp(
    r'''<([A-Za-z][A-Za-z0-9]*)\b[^>]*\bitemtype\s*=\s*["'][^"']*schema\.org/Recipe["'][^>]*>''',
    caseSensitive: false,
  );
  static final RegExp _itemscope = RegExp(
    r'<([A-Za-z][A-Za-z0-9]*)\b[^>]*\bitemscope\b[^>]*>',
    caseSensitive: false,
  );
  static const Set<String> _voidTags = <String>{
    'meta',
    'link',
    'img',
    'input',
    'br',
    'hr',
    'source',
    'area',
    'base',
    'col',
    'embed',
    'wbr',
    'track',
  };
  static const Set<String> _listProps = <String>{
    'recipeIngredient',
    'recipeInstructions',
  };
  static const Map<String, String> _microdataKeys = <String, String>{
    'name': 'name',
    'description': 'description',
    'image': 'image',
    'thumbnailurl': 'thumbnailUrl',
    'recipeingredient': 'recipeIngredient',
    'ingredients': 'recipeIngredient',
    'recipeinstructions': 'recipeInstructions',
    'recipeyield': 'recipeYield',
    'totaltime': 'totalTime',
    'preptime': 'prepTime',
    'cooktime': 'cookTime',
    'keywords': 'keywords',
    'recipecategory': 'recipeCategory',
    'recipecuisine': 'recipeCuisine',
    'suitablefordiet': 'suitableForDiet',
  };

  RecipeDraft? _fromMicrodata(String html, String? sourceUrl) {
    var scope = html;
    final root = _recipeScope.firstMatch(html);
    if (root != null) scope = _balancedInner(html, root.group(1)!, root.end);

    // Verschachtelte Objekte (Autor, HowToStep ...) liefern keine Rezeptfelder.
    final nested = <(int, int)>[];
    for (final m in _itemscope.allMatches(scope)) {
      nested.add((
        m.start,
        m.end + _balancedInner(scope, m.group(1)!, m.end).length,
      ));
    }

    final node = <String, Object?>{};
    final consumedUntil = <String, int>{};
    for (final m in _itemprop.allMatches(scope)) {
      final tag = m.group(1)!.toLowerCase();
      final attrs = '${m.group(2)}${m.group(5)}';
      final names = (m.group(3) ?? m.group(4) ?? '')
          .split(_ws)
          .where((n) => n.isNotEmpty);
      final inner = _voidTags.contains(tag)
          ? ''
          : _balancedInner(scope, tag, m.end);
      final end = m.end + inner.length;
      for (final prop in names) {
        final key = _microdataKeys[prop.toLowerCase()];
        if (key == null || m.start < (consumedUntil[key] ?? -1)) continue;
        final isList = _listProps.contains(key);
        if (!isList &&
            (node.containsKey(key) ||
                nested.any((r) => m.start > r.$1 && m.start < r.$2))) {
          continue;
        }
        consumedUntil[key] = end;
        final value = _microdataValue(
          tag,
          attrs,
          inner,
          imageLike: key == 'image' || key == 'thumbnailUrl',
        );
        if (value.isEmpty) continue;
        if (isList) {
          final list = node.putIfAbsent(key, () => <String>[])! as List<String>;
          list.add(value);
        } else {
          node[key] = value;
        }
      }
    }
    if (node.isEmpty) return null;
    final draft = _fromNode(
      node,
      const <String, Map<String, Object?>>{},
      sourceUrl,
    );
    return draft.ingredients.isEmpty && draft.steps.isEmpty ? null : draft;
  }

  static String _attr(String attrs, String name) {
    final m = RegExp(
      '\\b$name\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\')',
      caseSensitive: false,
    ).firstMatch(attrs);
    return m == null ? '' : (m.group(1) ?? m.group(2) ?? '');
  }

  static String _microdataValue(
    String tag,
    String attrs,
    String inner, {
    required bool imageLike,
  }) {
    final content = _attr(attrs, 'content');
    if (content.isNotEmpty) return content;
    if (tag == 'time' && _attr(attrs, 'datetime').isNotEmpty) {
      return _attr(attrs, 'datetime');
    }
    if (tag == 'meta') return '';
    if (imageLike || tag == 'img' || tag == 'link' || tag == 'a') {
      final url = tag == 'img' ? _attr(attrs, 'src') : _attr(attrs, 'href');
      if (url.isNotEmpty) return url;
      if (tag == 'img' || imageLike) {
        // Bild-Container: erstes <img> darin.
        final img = RegExp(
          r'<img\b[^>]*',
          caseSensitive: false,
        ).firstMatch(inner);
        return img == null ? '' : _attr(img.group(0)!, 'src');
      }
    }
    final text = HtmlText.toPlainText(inner);
    return text;
  }

  /// Inhalt eines Elements bis zum passenden Schluss-Tag (verschachtelte Tags
  /// gleichen Namens werden mitgezählt). Ohne Schluss-Tag: Rest des Texts.
  static String _balancedInner(String s, String tag, int from) {
    final pattern = RegExp('<(/?)$tag(?=[\\s/>])[^>]*>', caseSensitive: false);
    var depth = 1;
    for (final m in pattern.allMatches(s, from)) {
      if (m.group(1) == '/') {
        depth--;
        if (depth == 0) return s.substring(from, m.start);
      } else if (!m.group(0)!.endsWith('/>')) {
        depth++;
      }
    }
    return s.substring(from);
  }

  // ------------------------------------------------------------------
  // (c) Fliesstext
  // ------------------------------------------------------------------

  static final RegExp _h1 = RegExp(
    r'<h1\b[^>]*>([\s\S]*?)</h1\s*>',
    caseSensitive: false,
  );
  static final RegExp _ogTitle = RegExp(
    r'''<meta\b[^>]*\bproperty\s*=\s*["']og:title["'][^>]*\bcontent\s*=\s*(?:"([^"]*)"|'([^']*)')|'''
    r'''<meta\b[^>]*\bcontent\s*=\s*(?:"([^"]*)"|'([^']*)')[^>]*\bproperty\s*=\s*["']og:title["']''',
    caseSensitive: false,
  );
  static final RegExp _titleTag = RegExp(
    r'<title\b[^>]*>([\s\S]*?)</title\s*>',
    caseSensitive: false,
  );

  ({RecipeDraft draft, bool truncated}) _fromText(
    String html,
    String? sourceUrl,
  ) {
    var text = HtmlText.toPlainText(_mainRegion(html) ?? html);
    if (text.trim().isEmpty) text = HtmlText.toPlainText(html);

    final title = _pageTitle(html);
    if (title.isNotEmpty) {
      final lines = text.split('\n');
      final at = lines.indexWhere(
        (l) => l.trim().toLowerCase() == title.toLowerCase(),
      );
      if (at >= 0) lines.removeAt(at);
      text = '$title\n${lines.join('\n')}';
    }

    var truncated = false;
    if (text.length > maxFallbackTextLength) {
      text = text.substring(0, maxFallbackTextLength);
      truncated = true;
    }
    final draft = const RecipeTextParser().parse(text, source: sourceUrl);
    return (draft: draft, truncated: truncated);
  }

  /// Inhalt von `<main>` bzw. `<article>`, wenn dort die Zutaten stehen;
  /// sonst `null` (dann zählt die ganze Seite).
  static String? _mainRegion(String html) {
    for (final tag in const <String>['main', 'article']) {
      final open = RegExp(
        '<$tag(?=[\\s/>])[^>]*>',
        caseSensitive: false,
      ).firstMatch(html);
      if (open == null) continue;
      final inner = _balancedInner(html, tag, open.end);
      if (RegExp(
        r'zutaten|ingredients',
        caseSensitive: false,
      ).hasMatch(inner)) {
        return inner;
      }
    }
    return null;
  }

  static String _pageTitle(String html) {
    final h1 = _h1.firstMatch(html);
    if (h1 != null) {
      final t = HtmlText.toPlainText(h1.group(1)!).replaceAll(_ws, ' ').trim();
      if (t.isNotEmpty && t.length <= 100) return t;
    }
    final og = _ogTitle.firstMatch(html);
    final raw = og != null
        ? (og.group(1) ?? og.group(2) ?? og.group(3) ?? og.group(4) ?? '')
        : (_titleTag.firstMatch(html)?.group(1) ?? '');
    final cleaned = HtmlText.decodeEntities(raw).replaceAll(_ws, ' ').trim();
    // Seitenname am Ende ("Rezept | Chefkoch") abschneiden.
    final parts = cleaned.split(RegExp(r'\s+(?:\||–|—|·|»|::)\s+|\s+-\s+'));
    final title = parts.length > 1
        ? parts.sublist(0, parts.length - 1).join(' - ')
        : cleaned;
    return title.length <= 100 ? title : '';
  }
}
