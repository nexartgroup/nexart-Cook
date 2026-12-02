import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../domain/importing/recipe_draft.dart';
import '../../domain/models/recipe.dart';
import '../recipes/recipe_editor_screen.dart';

/// Ergebnis eines erfolgreichen Imports: ein noch NICHT gespeichertes
/// [Recipe] samt Hinweisen für den Editor.
class ImportOutcome {
  const ImportOutcome({
    required this.recipe,
    required this.warnings,
    this.image,
    this.imageCredit,
  });

  final Recipe recipe;
  final List<ImportWarning> warnings;

  /// Foto, das gleich ins Rezept soll, und seine Namensnennung.
  final Uint8List? image;
  final String? imageCredit;
}

/// Führt einen Import im Hintergrund aus und hält den Zustand für die
/// Oberfläche (Fortschritt, Fehler, "nichts erkannt").
///
/// Abbrechen blockiert nichts: das Ergebnis eines abgebrochenen Laufs wird
/// einfach verworfen. Dasselbe gilt, wenn der Bildschirm währenddessen
/// verlassen wird.
class ImportRunner extends ChangeNotifier {
  ImportRunner({required DateTime Function() now}) : _now = now;

  final DateTime Function() _now;
  bool _busy = false;
  Object? _error;
  bool _nothingRecognized = false;
  int _runId = 0;

  /// Ein Import läuft gerade.
  bool get busy => _busy;

  /// Fehler des letzten Laufs (wird mit `errorMessage` angezeigt).
  Object? get error => _error;

  /// Der Lauf war erfolgreich, aber es wurde kein Rezept erkannt.
  bool get nothingRecognized => _nothingRecognized;

  /// Startet [job]. Liefert `null`, wenn der Lauf abgebrochen wurde, fehlschlug
  /// oder nichts erkannte (der Zustand dazu steht in [error] bzw.
  /// [nothingRecognized]).
  Future<ImportOutcome?> run(Future<RecipeDraft> Function() job) async {
    final id = ++_runId;
    _busy = true;
    _error = null;
    _nothingRecognized = false;
    notifyListeners();
    try {
      final draft = await job();
      if (id != _runId) return null;
      _busy = false;
      if (draft.isEmpty) {
        _nothingRecognized = true;
        notifyListeners();
        return null;
      }
      final recipe = draft.toRecipe(now: _now());
      notifyListeners();
      return ImportOutcome(recipe: recipe, warnings: draft.warnings);
    } catch (e) {
      if (id != _runId) return null;
      _busy = false;
      _error = e;
      notifyListeners();
      return null;
    }
  }

  /// Meldet einen Fehler, der außerhalb von [run] auftrat (z. B. Dateiauswahl).
  void fail(Object error) {
    _runId++;
    _busy = false;
    _nothingRecognized = false;
    _error = error;
    notifyListeners();
  }

  /// Bricht den laufenden Import ab (das Ergebnis wird verworfen).
  void cancel() {
    if (!_busy) return;
    _runId++;
    _busy = false;
    notifyListeners();
  }

  /// Entfernt Fehler- und Leerhinweise (z. B. wenn die Eingabe geändert wird).
  void clearMessages() {
    if (_error == null && !_nothingRecognized) return;
    _error = null;
    _nothingRecognized = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _runId++;
    super.dispose();
  }
}

/// Öffnet den Rezept-Editor mit dem importierten Rezept. Der Editor prüft und
/// der Benutzer bearbeitet; gespeichert wird nur dort, nie automatisch.
Future<void> openImportedRecipe(BuildContext context, ImportOutcome outcome) {
  return pushImportStep(
    context,
    RecipeEditorScreen(
      recipe: outcome.recipe,
      importWarnings: outcome.warnings,
      initialImage: outcome.image,
      initialImageCredit: outcome.imageCredit,
    ),
  );
}

/// Öffnet den Editor für ein leeres, manuell erfasstes Rezept.
Future<void> openManualEditor(BuildContext context) {
  return pushImportStep(context, const RecipeEditorScreen());
}

/// Öffnet [screen] als nächsten Schritt eines Importwegs. Kommt von dort ein
/// gespeichertes [Recipe] zurück (der Editor schließt mit `Navigator.pop`),
/// wird auch der aufrufende Bildschirm geschlossen und das Rezept nach oben
/// weitergereicht.
Future<void> pushImportStep(BuildContext context, Widget screen) async {
  final navigator = Navigator.of(context);
  final result = await navigator.push<Object?>(
    MaterialPageRoute<Object?>(builder: (_) => screen),
  );
  if (result is Recipe && context.mounted) navigator.pop(result);
}
