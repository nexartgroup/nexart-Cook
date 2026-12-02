import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_services.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/data/services/backup_service.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/l10n/app_localizations.dart';
import 'package:nexart_cook/shared/theme/app_theme.dart';
import 'package:nexart_cook/state/auto_backup_controller.dart';
import 'package:nexart_cook/state/bring_controller.dart';
import 'package:nexart_cook/state/catalog_controller.dart';
import 'package:nexart_cook/state/cooking_controller.dart';
import 'package:nexart_cook/state/household_controller.dart';
import 'package:nexart_cook/state/plan_controller.dart';
import 'package:nexart_cook/state/recipe_controller.dart';
import 'package:nexart_cook/state/settings_controller.dart';
import 'package:nexart_cook/state/shopping_controller.dart';
import 'package:provider/provider.dart';

/// Kopie der Dienste mit einzelnen ausgetauschten Bausteinen (z. B. ein
/// Teilen-Dienst, der Fehler wirft).
AppServices withOverrides(
  AppServices base, {
  BackupService? backup,
  ShareService? share,
  FileService? files,
}) => base.copyWith(backup: backup, share: share, files: files);

/// Startet [home] in einer App, die wie die echte Wurzel auf
/// [SettingsController] reagiert (Design und Sprache ändern sich sofort).
Future<AppState> pumpReactiveApp(
  WidgetTester tester,
  AppServices services,
  Widget home, {
  Locale systemLocale = const Locale('de'),
  Size? size,
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  tester.platformDispatcher.localeTestValue = systemLocale;
  tester.platformDispatcher.localesTestValue = <Locale>[systemLocale];
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);

  final state = AppState(services);
  await state.bootstrap();
  addTearDown(() async {
    await state.dispose();
  });
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AppState>.value(value: state),
        Provider<AppServices>.value(value: state.services),
        ChangeNotifierProvider<SettingsController>.value(value: state.settings),
        ChangeNotifierProvider<CatalogController>.value(value: state.catalog),
        ChangeNotifierProvider<HouseholdController>.value(
          value: state.household,
        ),
        ChangeNotifierProvider<RecipeController>.value(value: state.recipes),
        ChangeNotifierProvider<PlanController>.value(value: state.plan),
        ChangeNotifierProvider<ShoppingController>.value(value: state.shopping),
        ChangeNotifierProvider<CookingController>.value(value: state.cooking),
        ChangeNotifierProvider<BringController>.value(value: state.bring),
        ChangeNotifierProvider<AutoBackupController>.value(
          value: state.autoBackup,
        ),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settings, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        ),
      ),
    ),
  );
  await tester.pump();
  return state;
}
