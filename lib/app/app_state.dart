import 'dart:async';
import 'dart:ui' as ui;

import '../state/auto_backup_controller.dart';
import '../state/bring_controller.dart';
import '../state/catalog_controller.dart';
import '../state/cooking_controller.dart';
import '../state/household_controller.dart';
import '../state/plan_controller.dart';
import '../state/recipe_controller.dart';
import '../state/settings_controller.dart';
import '../state/shopping_controller.dart';
import 'app_services.dart';

/// Verdrahtet Dienste und Controller (Composition Root).
class AppState {
  AppState(this.services) {
    final repos = services.repositories;
    settings = SettingsController(repos.settings);
    catalog = CatalogController(repos.settings);
    household = HouseholdController(
      repository: repos.household,
      images: services.images,
      onPersonRemoved: () => plan.reload(),
    );
    recipes = RecipeController(
      repository: repos.recipes,
      images: services.images,
      clock: services.clock,
      onRecipeRemoved: (_) => plan.reload(),
    );
    plan = PlanController(
      repository: repos.plan,
      recipes: recipes,
      catalog: catalog,
      clock: services.clock,
    );
    shopping = ShoppingController(
      repository: repos.shopping,
      plan: plan,
      recipes: recipes,
      catalog: catalog,
      clock: services.clock,
    );
    cooking = CookingController(
      repository: repos.cooking,
      recipes: recipes,
      clock: services.clock,
      onCooked: (cooked) async {
        await shopping.consumeRecipe(cooked);
      },
    );
    bring = BringController(
      api: services.bringApi,
      store: services.bringStore,
      clock: services.clock,
    );
    autoBackup = AutoBackupController(
      backup: services.backup,
      folders: services.folders,
      store: services.autoBackupStore,
      clock: services.clock,
    );
  }

  final AppServices services;

  late final SettingsController settings;
  late final CatalogController catalog;
  late final HouseholdController household;
  late final RecipeController recipes;
  late final PlanController plan;
  late final ShoppingController shopping;
  late final CookingController cooking;
  late final BringController bring;
  late final AutoBackupController autoBackup;

  /// Standardname des Haushalts in der Sprache des Geräts.
  static String defaultHouseholdName() =>
      ui.PlatformDispatcher.instance.locale.languageCode == 'de'
      ? 'Haushalt'
      : 'Household';

  /// Lädt den gesamten Bestand beim Start.
  Future<void> bootstrap() async {
    await settings.load();
    await catalog.load();
    await household.load(defaultHouseholdName: defaultHouseholdName());
    await recipes.load();
    await plan.load();
    await shopping.load();
    await cooking.restore();
    // Der Schlüsselspeicher darf den Start nicht aufhalten; das Konto erscheint,
    // sobald es gelesen ist.
    unawaited(bring.load());
    await autoBackup.load();
    // Eine fällige Sicherung läuft nebenher.
    unawaited(autoBackup.runIfDue());
  }

  /// Liest nach einer Wiederherstellung alles neu aus dem Speicher.
  Future<void> reloadAll() async {
    await settings.load();
    await catalog.load();
    await household.reload(defaultHouseholdName: defaultHouseholdName());
    await recipes.load();
    await plan.load();
    await shopping.load();
    await cooking.restore();
  }

  Future<void> dispose() async {
    autoBackup.dispose();
    bring.dispose();
    cooking.dispose();
    shopping.dispose();
    plan.dispose();
    recipes.dispose();
    household.dispose();
    catalog.dispose();
    settings.dispose();
    await services.onClose?.call();
  }
}
