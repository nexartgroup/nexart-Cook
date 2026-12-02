import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/platform_services.dart';
import '../../domain/importing/recipe_draft.dart';
import '../../domain/models/catalog.dart';
import '../../domain/models/recipe.dart';
import '../../domain/products/product_info.dart';
import '../../domain/products/product_ingredient.dart';
import '../../domain/recipes/consumption_assigner.dart';
import '../../domain/recipes/recipe_validation.dart';
import '../../domain/units/unit_converter.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/recipe_controller.dart';
import '../../state/settings_controller.dart';
import '../online/photo_search_screen.dart';
import '../online/product_search_screen.dart';
import 'editor/basics_section.dart';
import 'editor/consumption_panel.dart';
import 'editor/editor_bars.dart';
import 'editor/form_fields.dart';
import 'editor/image_section.dart';
import 'editor/ingredient_row.dart';
import 'editor/issue_texts.dart';
import 'editor/recipe_form.dart';
import 'editor/step_row.dart';
import 'editor/tags_section.dart';
import 'editor/yield_section.dart';

/// Editor zum Anlegen und Bearbeiten eines Rezepts. Auch das Ziel aller
/// Importwege: das importierte Rezept wird hier geprüft, bevor es gespeichert wird.
class RecipeEditorScreen extends StatefulWidget {
  const RecipeEditorScreen({
    super.key,
    this.recipe,
    this.importWarnings = const <ImportWarning>[],
    this.initialImage,
    this.initialImageCredit,
  });

  /// `null` = neues leeres Rezept.
  final Recipe? recipe;

  /// Hinweise aus dem Import (fehlende Mengen, unsichere Erkennung …).
  final List<ImportWarning> importWarnings;

  /// Vorbelegtes Bild (Bytes aus Kamera/Galerie/Datei).
  final Uint8List? initialImage;

  /// Namensnennung zu [initialImage], wenn es aus einer offenen Quelle kommt.
  final String? initialImageCredit;

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  late final RecipeController _recipes;
  late final FileService _files;
  late Recipe _base;
  late bool _isNew;
  late RecipeForm _form;
  bool _initialized = false;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _source = TextEditingController();
  final TextEditingController _yieldAmount = TextEditingController();
  final TextEditingController _duration = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _tagInput = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final GlobalKey _panelKey = GlobalKey();

  Uint8List? _newImage;
  String? _imageCredit;
  bool _removeImage = false;

  // Zwischenspeicher: Rezept, Prüfbericht und Signatur je Änderungsstand.
  int _version = 0;
  int _cachedVersion = -1;
  Recipe? _cachedRecipe;
  RecipeValidationResult? _cachedResult;
  String _cachedSignature = '';

  String _baseline = '';
  bool _forceDirty = false;
  bool _showErrors = false;
  bool _saving = false;
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _recipes = context.read<RecipeController>();
    _files = context.read<AppServices>().files;
    _base = widget.recipe ?? _recipes.newRecipe();
    _isNew = _recipes.byId(_base.id) == null;
    final flagged = <String>{
      for (final w in widget.importWarnings)
        if (w.code == ImportWarningCode.amountMissing &&
            (w.detail?.trim().isNotEmpty ?? false))
          w.detail!.trim().toLowerCase(),
    };
    _form = RecipeForm.fromRecipe(
      _base,
      context.languageCode,
      flaggedIngredientNames: flagged,
    );
    _newImage = widget.initialImage;
    _imageCredit = widget.initialImage != null
        ? widget.initialImageCredit
        : _base.imageCredit;
    _syncControllers();
    _evaluate();
    _baseline = _cachedSignature;
    // Importierte Entwürfe existieren nur im Editor: Verlassen ohne Speichern
    // würde sie verwerfen, also immer nachfragen.
    _forceDirty = _isNew && (!_isBlank(_base) || widget.initialImage != null);
  }

  @override
  void dispose() {
    for (final c in <TextEditingController>[
      _name,
      _description,
      _source,
      _yieldAmount,
      _duration,
      _notes,
      _tagInput,
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  static bool _isBlank(Recipe r) =>
      r.name.trim().isEmpty &&
      r.ingredients.isEmpty &&
      r.steps.isEmpty &&
      (r.description ?? '').isEmpty &&
      r.tags.isEmpty;

  void _syncControllers() {
    _name.text = _form.name;
    _description.text = _form.description;
    _source.text = _form.source;
    _yieldAmount.text = _form.yieldAmount.text;
    _duration.text = _form.durationText;
    _notes.text = _form.notes;
  }

  /// Baut Rezept, Prüfbericht und Signatur neu, wenn sich etwas geändert hat.
  void _evaluate() {
    if (_cachedVersion == _version && _cachedRecipe != null) return;
    final recipe = _form.toRecipe(_base);
    _cachedRecipe = recipe;
    _cachedResult = _recipes.validate(recipe);
    _cachedSignature = jsonEncode(recipe.toJson());
    _cachedVersion = _version;
  }

  Recipe get _currentRecipe {
    _evaluate();
    return _cachedRecipe!;
  }

  RecipeValidationResult get _result {
    _evaluate();
    return _cachedResult!;
  }

  bool get _imageDirty =>
      (_newImage != null && !identical(_newImage, widget.initialImage)) ||
      _removeImage;

  bool get _dirty {
    if (_closing) return false;
    _evaluate();
    return _forceDirty ||
        _cachedSignature != _baseline ||
        _imageDirty ||
        _tagInput.text.trim().isNotEmpty;
  }

  void _touch() => setState(() => _version++);

  // --- Zutaten -----------------------------------------------------------

  void _addIngredient() {
    _form.ingredients.add(IngredientForm.blank());
    _touch();
  }

  /// Sucht ein Produkt und fügt es als Zutat hinzu (1 Packung). Eine noch
  /// leere letzte Zeile wird dabei ersetzt.
  Future<void> _addIngredientOnline() async {
    final ProductInfo? product = await openProductSearch(context);
    if (product == null || !mounted) return;
    final found = ProductIngredient.of(product);
    final list = _form.ingredients;
    if (list.isNotEmpty &&
        list.last.name.trim().isEmpty &&
        list.last.amount.isEmpty) {
      final blank = list.removeLast();
      for (final step in _form.steps) {
        step.uses.removeWhere((u) => u.ingredientId == blank.id);
      }
    }
    list.add(IngredientForm.fromProduct(found, context.languageCode));
    _touch();
    showSnack(context, context.l10n.onlineIngredientAdded(found.name));
  }

  void _ingredientAction(IngredientForm form, RowAction action) {
    final list = _form.ingredients;
    final index = list.indexOf(form);
    if (index < 0) return;
    switch (action) {
      case RowAction.moveUp:
        if (index > 0) _swap(list, index, index - 1);
      case RowAction.moveDown:
        if (index < list.length - 1) _swap(list, index, index + 1);
      case RowAction.delete:
        _deleteIngredient(form, index);
    }
  }

  void _swap<T>(List<T> list, int a, int b) {
    final tmp = list[a];
    list[a] = list[b];
    list[b] = tmp;
    _touch();
  }

  void _deleteIngredient(IngredientForm form, int index) {
    final removedUses = <(StepForm, int, UseForm)>[];
    for (final step in _form.steps) {
      for (var i = 0; i < step.uses.length; i++) {
        if (step.uses[i].ingredientId == form.id) {
          removedUses.add((step, i, step.uses[i]));
        }
      }
      step.uses.removeWhere((u) => u.ingredientId == form.id);
    }
    _form.ingredients.removeAt(index);
    _touch();
    final l10n = context.l10n;
    final name = form.name.trim().isEmpty
        ? l10n.editorIngredientUnnamed
        : form.name.trim();
    showSnack(
      context,
      l10n.editorIngredientDeleted(name),
      action: SnackBarAction(
        label: l10n.actionUndo,
        onPressed: () {
          if (!mounted) return;
          _form.ingredients.insert(
            math.min(index, _form.ingredients.length),
            form,
          );
          for (final (step, i, use) in removedUses) {
            if (_form.steps.contains(step)) {
              step.uses.insert(math.min(i, step.uses.length), use);
            }
          }
          _touch();
        },
      ),
    );
  }

  /// Ändert sich die Einheit einer Zutat, werden nicht mehr passende
  /// Einheiten in Schritten auf die Zutateneinheit gesetzt.
  void _ingredientUnitChanged(IngredientForm form) {
    const converter = UnitConverter();
    for (final step in _form.steps) {
      for (final use in step.uses) {
        if (use.ingredientId != form.id) continue;
        if (!converter.areCompatible(
          use.unitId,
          form.unitId,
          info: form.conversionInfo,
        )) {
          use.unitId = form.unitId;
        }
      }
    }
    _touch();
  }

  // --- Schritte ----------------------------------------------------------

  void _addStep() {
    _form.steps.add(StepForm.blank());
    _touch();
  }

  void _stepAction(StepForm form, RowAction action) {
    final list = _form.steps;
    final index = list.indexOf(form);
    if (index < 0) return;
    switch (action) {
      case RowAction.moveUp:
        if (index > 0) _swap(list, index, index - 1);
      case RowAction.moveDown:
        if (index < list.length - 1) _swap(list, index, index + 1);
      case RowAction.delete:
        list.removeAt(index);
        _touch();
        final l10n = context.l10n;
        showSnack(
          context,
          l10n.editorStepDeleted,
          action: SnackBarAction(
            label: l10n.actionUndo,
            onPressed: () {
              if (!mounted) return;
              list.insert(math.min(index, list.length), form);
              _touch();
            },
          ),
        );
    }
  }

  /// "Automatisch zuordnen": nur ein Vorschlag, alles bleibt editierbar.
  void _autoAssign() {
    final l10n = context.l10n;
    final lang = context.languageCode;
    if (_form.steps.isEmpty) {
      showSnack(context, l10n.editorAutoAssignNeedSteps);
      return;
    }
    final recipe = _currentRecipe;
    final assigned = const ConsumptionAssigner().autoAssign(recipe);
    final previous = <StepForm, List<UseForm>>{};
    for (var i = 0; i < _form.steps.length && i < assigned.steps.length; i++) {
      final before = jsonEncode(
        recipe.steps[i].toJson()['uses'] ?? const <Object?>[],
      );
      final after = jsonEncode(
        assigned.steps[i].toJson()['uses'] ?? const <Object?>[],
      );
      if (before == after) continue;
      final step = _form.steps[i];
      previous[step] = <UseForm>[for (final u in step.uses) u.copy()];
      step.uses = <UseForm>[
        for (final u in assigned.steps[i].uses)
          UseForm(
            ingredientId: u.ingredientId,
            amount: FormAmount.fromValue(u.amount, lang),
            unitId: u.unitId,
          ),
      ];
    }
    if (previous.isEmpty) {
      showSnack(context, l10n.editorAutoAssignNothing);
      return;
    }
    _touch();
    showSnack(
      context,
      l10n.editorAutoAssignDone,
      action: SnackBarAction(
        label: l10n.actionUndo,
        onPressed: () {
          if (!mounted) return;
          previous.forEach((step, uses) {
            if (_form.steps.contains(step)) step.uses = uses;
          });
          _touch();
        },
      ),
    );
  }

  // --- Tags --------------------------------------------------------------

  void _addTags(String raw) {
    for (final part in raw.split(',')) {
      final tag = part.trim();
      if (tag.isEmpty) continue;
      if (_form.tags.any((t) => t.toLowerCase() == tag.toLowerCase())) continue;
      _form.tags.add(tag);
    }
    _tagInput.clear();
    _touch();
  }

  List<String> _tagSuggestions() {
    final counts = _recipes.tagCounts;
    final taken = _form.tags.map((t) => t.toLowerCase()).toSet();
    final tags =
        counts.keys.where((t) => !taken.contains(t.toLowerCase())).toList()
          ..sort((a, b) {
            final byCount = counts[b]!.compareTo(counts[a]!);
            return byCount != 0 ? byCount : a.compareTo(b);
          });
    return tags.take(8).toList();
  }

  // --- Bild --------------------------------------------------------------

  Future<void> _pickImage(ImageSourceKind kind) =>
      _pick(() => _files.pickImage(kind));

  Future<void> _pickImageFile() => _pick(
    () => _files.pickFile(
      extensions: const <String>['jpg', 'jpeg', 'png', 'webp'],
    ),
  );

  Future<void> _pick(Future<PickedFile?> Function() picker) async {
    try {
      final picked = await picker();
      if (picked == null || !mounted) return;
      _setImage(picked.bytes, credit: null);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _searchPhoto() async {
    final picked = await openPhotoSearch(
      context,
      initialQuery: _form.name.trim(),
    );
    if (picked == null || !mounted) return;
    _setImage(picked.bytes, credit: picked.credit);
  }

  void _setImage(Uint8List bytes, {required String? credit}) {
    setState(() {
      _newImage = bytes;
      _imageCredit = credit;
      _removeImage = false;
      _version++;
    });
  }

  void _removeImageTapped() {
    setState(() {
      _newImage = null;
      _imageCredit = null;
      _removeImage = _base.imageId != null;
      _version++;
    });
  }

  // --- Speichern und Verlassen -------------------------------------------

  Future<void> _scrollToPanel() async {
    if (!_scroll.hasClients) return;
    final instant = context.read<SettingsController>().effectiveReduceMotion(
      context,
    );
    if (_panelKey.currentContext == null) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
      await WidgetsBinding.instance.endOfFrame;
    }
    final target = _panelKey.currentContext;
    if (target == null || !target.mounted) return;
    await Scrollable.ensureVisible(
      target,
      alignment: 0.02,
      duration: instant ? Duration.zero : const Duration(milliseconds: 250),
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = context.l10n;
    if (_tagInput.text.trim().isNotEmpty) _addTags(_tagInput.text);
    final recipe = _currentRecipe;
    final result = _result;
    if (result.hasErrors) {
      setState(() => _showErrors = true);
      showSnack(context, l10n.editorSaveBlocked(result.errors.length));
      unawaited(_scrollToPanel());
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await _recipes.save(
        // Die Namensnennung gehört zum Bild, das gespeichert wird.
        recipe.copyWith(
          imageCredit: _imageCredit,
          clearImageCredit: _imageCredit == null,
        ),
        newImage: _newImage,
        removeImage: _removeImage,
      );
      if (!mounted) return;
      showSnack(context, l10n.editorSaved(saved.name));
      setState(() {
        _saving = false;
        _closing = true;
      });
      Navigator.pop(context, saved);
    } on RecipeInvalidException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _showErrors = true;
      });
      showSnack(context, l10n.editorSaveBlocked(e.issues.length));
      unawaited(_scrollToPanel());
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, errorMessage(context, e));
    }
  }

  Future<void> _onPopInvoked(bool didPop, Object? result) async {
    if (didPop) return;
    final l10n = context.l10n;
    final discard = await confirmDialog(
      context,
      title: l10n.commonUnsavedChangesTitle,
      message: l10n.commonUnsavedChangesMessage,
      confirmLabel: l10n.commonDiscardChanges,
      cancelLabel: l10n.commonKeepEditing,
      destructive: true,
    );
    if (discard && mounted) {
      setState(() => _closing = true);
      Navigator.pop(context);
    }
  }

  // --- Oberfläche --------------------------------------------------------

  Widget _ingredientRow(int index, List<FoodCategory> categories) {
    final form = _form.ingredients[index];
    return IngredientRow(
      key: ValueKey<String>('ingredient-${form.uid}'),
      form: form,
      index: index,
      count: _form.ingredients.length,
      categories: categories,
      showErrors: _showErrors,
      onChanged: _touch,
      onUnitChanged: () => _ingredientUnitChanged(form),
      onAction: (action) => _ingredientAction(form, action),
    );
  }

  Widget _stepRow(int index, Map<String, IngredientConsumption> consumption) {
    final form = _form.steps[index];
    return StepRow(
      key: ValueKey<String>('step-${form.uid}'),
      form: form,
      index: index,
      count: _form.steps.length,
      ingredients: _form.ingredients,
      consumption: consumption,
      showErrors: _showErrors,
      onChanged: _touch,
      onAction: (action) => _stepAction(form, action),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final recipe = _currentRecipe;
    final result = _result;
    final catalog = context.watch<CatalogController>();
    final derived = recipe.derivedDuration;
    final consumption = <String, IngredientConsumption>{
      for (final c in result.consumption) c.ingredient.id: c,
    };
    final warningLines = <String>[
      for (final w in widget.importWarnings) importWarningText(l10n, w),
    ];

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: _onPopInvoked,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isNew ? l10n.editorTitleNew : l10n.editorTitleEdit),
        ),
        body: ListView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: <Widget>[
            if (warningLines.isNotEmpty) ...<Widget>[
              ImportNotice(lines: warningLines),
              const SizedBox(height: 12),
            ],
            PanelCard(
              padding: const EdgeInsets.all(16),
              child: BasicsSection(
                form: _form,
                name: _name,
                description: _description,
                source: _source,
                autofocusName:
                    _isNew && _isBlank(_base) && widget.importWarnings.isEmpty,
                showErrors: _showErrors,
                onChanged: _touch,
              ),
            ),
            SectionTitle(
              l10n.editorImage,
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            ),
            PanelCard(
              padding: const EdgeInsets.all(12),
              child: ImageSection(
                existingImageId: _base.imageId,
                newImage: _newImage,
                removed: _removeImage,
                onPick: _pickImage,
                onPickFile: _pickImageFile,
                onSearchOnline: _searchPhoto,
                onRemove: _removeImageTapped,
                credit: _imageCredit,
              ),
            ),
            SectionTitle(
              l10n.editorSectionYield,
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            ),
            PanelCard(
              padding: const EdgeInsets.all(16),
              child: YieldSection(
                form: _form,
                amount: _yieldAmount,
                duration: _duration,
                derived: derived,
                showErrors: _showErrors,
                onChanged: _touch,
              ),
            ),
            SectionTitle(
              l10n.editorTags,
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            ),
            PanelCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TagsSection(
                    tags: _form.tags,
                    input: _tagInput,
                    suggestions: _tagSuggestions(),
                    onAdd: _addTags,
                    onRemove: (tag) {
                      _form.tags.remove(tag);
                      _touch();
                    },
                    onInputChanged: _touch,
                  ),
                  const SizedBox(height: 16),
                  DietSection(selected: _form.dietIds, onChanged: _touch),
                ],
              ),
            ),
            SectionTitle(
              l10n.editorNotes,
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            ),
            PanelCard(
              padding: const EdgeInsets.all(16),
              child: TextField(
                key: const ValueKey<String>('editor-notes'),
                controller: _notes,
                minLines: 2,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.editorNotes,
                  alignLabelWithHint: true,
                ),
                onChanged: (v) {
                  _form.notes = v;
                  _touch();
                },
              ),
            ),
            SectionTitle(
              l10n.editorIngredients,
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            ),
            if (_form.ingredients.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
                child: Text(l10n.editorIngredientsEmpty),
              ),
            for (var i = 0; i < _form.ingredients.length; i++)
              _ingredientRow(i, catalog.categories),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.tonalIcon(
                  key: const ValueKey<String>('add-ingredient'),
                  onPressed: _addIngredient,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.editorIngredientAdd),
                ),
                OutlinedButton.icon(
                  key: const ValueKey<String>('add-ingredient-online'),
                  onPressed: _addIngredientOnline,
                  icon: const Icon(Icons.travel_explore),
                  label: Text(l10n.onlineAddIngredient),
                ),
              ],
            ),
            SectionTitle(
              l10n.editorSteps,
              padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
            ),
            if (_form.steps.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
                child: Text(l10n.editorStepsEmpty),
              ),
            for (var i = 0; i < _form.steps.length; i++)
              _stepRow(i, consumption),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                key: const ValueKey<String>('add-step'),
                onPressed: _addStep,
                icon: const Icon(Icons.add),
                label: Text(l10n.editorStepAdd),
              ),
            ),
            const SizedBox(height: 28),
            KeyedSubtree(
              key: _panelKey,
              child: ConsumptionPanel(
                result: result,
                onAutoAssign: _autoAssign,
              ),
            ),
          ],
        ),
        bottomNavigationBar: EditorSaveBar(
          errors: result.errors.length,
          warnings: result.warnings.length,
          saving: _saving,
          onShowPanel: _scrollToPanel,
          onSave: _save,
        ),
      ),
    );
  }
}
