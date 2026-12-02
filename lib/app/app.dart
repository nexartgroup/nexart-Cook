import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../features/home/home_shell.dart';
import '../l10n/app_localizations.dart';
import '../shared/theme/app_theme.dart';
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
import 'app_state.dart';

/// Wurzel der App: startet die Dienste, lädt den Bestand und stellt alle
/// Controller per Provider bereit.
class NexartCookApp extends StatefulWidget {
  /// [services] wird von `main` bereitgestellt (Produktion) bzw. von Tests.
  const NexartCookApp({super.key, required this.servicesFuture});

  final Future<AppServices> servicesFuture;

  @override
  State<NexartCookApp> createState() => _NexartCookAppState();
}

class _NexartCookAppState extends State<NexartCookApp>
    with WidgetsBindingObserver {
  AppState? _state;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  Future<void> _start() async {
    try {
      final services = await widget.servicesFuture;
      final state = AppState(services);
      await state.bootstrap();
      if (!mounted) {
        await state.dispose();
        return;
      }
      setState(() {
        _state = state;
        _error = null;
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    final state = _state;
    if (state == null) return;
    if (lifecycle == AppLifecycleState.resumed) {
      state.cooking.onAppResumed();
    }
    // Beim Öffnen und beim Verlassen: nach dem Verlassen sind die Änderungen
    // gerade frisch.
    if (lifecycle == AppLifecycleState.resumed ||
        lifecycle == AppLifecycleState.paused) {
      unawaited(state.autoBackup.runIfDue());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _state?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    if (state == null) {
      return _BootstrapApp(
        error: _error,
        onRetry: () {
          setState(() => _error = null);
          _start();
        },
      );
    }
    return MultiProvider(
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
      child: const _MainApp(),
    );
  }
}

class _MainApp extends StatelessWidget {
  const _MainApp();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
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
      home: const HomeShell(),
    );
  }
}

/// Anzeige während des Starts bzw. bei einem Startfehler.
class _BootstrapApp extends StatelessWidget {
  const _BootstrapApp({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return Scaffold(
            body: Center(
              child: error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            l10n.shellStartupError,
                            style: Theme.of(context).textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.errorDatabaseOpen,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: onRetry,
                            child: Text(l10n.actionRetry),
                          ),
                        ],
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}
