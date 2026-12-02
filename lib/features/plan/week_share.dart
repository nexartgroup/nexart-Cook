import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../domain/exchange/week_exchange.dart';
import '../../domain/models/recipe.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/household_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import 'plan_formatting.dart';
import 'week_import_screen.dart';

/// Gibt die angezeigte Woche samt Rezepten und Fotos als Datei an die
/// Android-Freigabe, z. B. für den Messenger zum Rest des Haushalts.
Future<void> shareWeek(BuildContext context) async {
  final plan = context.read<PlanController>();
  final recipes = context.read<RecipeController>();
  final persons = context.read<HouseholdController>().persons;
  final services = context.read<AppServices>();
  final l10n = context.l10n;
  final format = PlanFormat.of(context);
  final entries = plan.weekEntries;
  final used = <String, Recipe>{
    for (final e in entries) e.recipeId: ?recipes.byId(e.recipeId),
  };
  if (used.isEmpty) {
    showSnack(context, l10n.weekShareNothing);
    return;
  }
  final weekStart = plan.weekStart;
  try {
    final bytes = const WeekExchange().export(
      weekStart: weekStart,
      entries: entries,
      recipes: used,
      personNames: <String, String>{for (final p in persons) p.id: p.name},
      images: await recipes.imagesOf(used.values),
      createdAt: services.clock.now(),
    );
    await services.share.shareFile(
      fileName: WeekExchange.fileName(weekStart),
      bytes: bytes,
      mimeType: 'application/json',
      subject: l10n.weekShareSubject(format.weekLabel(weekStart)),
    );
  } on Object catch (e) {
    if (context.mounted) showSnack(context, errorMessage(context, e));
  }
}

/// Zeigt eine geteilte Woche zur Auswahl und übernimmt sie auf Wunsch. Wirft
/// `ExchangeException`, wenn die Datei nicht lesbar ist.
Future<void> openSharedWeek(BuildContext context, Uint8List bytes) async {
  final recipes = context.read<RecipeController>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final week = const WeekExchange().parse(
    bytes,
    now: context.read<AppServices>().clock.now(),
  );
  final before = recipes.recipes.length;
  final added = await Navigator.of(context).push<int>(
    MaterialPageRoute<int>(builder: (_) => WeekImportScreen(week: week)),
  );
  if (added == null) return;
  final newRecipes = recipes.recipes.length - before;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          <String>[
            l10n.weekImportDone(added),
            if (newRecipes > 0) l10n.recipesImportDone(newRecipes),
          ].join(' '),
        ),
      ),
    );
}
