import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app_services.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/data/services/screen_awake.dart';
import 'package:nexart_cook/domain/cooking/cooking_session.dart';
import 'package:nexart_cook/domain/models/recipe.dart';
import 'package:nexart_cook/domain/units/quantity.dart';
import 'package:nexart_cook/features/cooking/cooking_screen.dart';
import 'package:nexart_cook/l10n/app_localizations.dart';
import 'package:nexart_cook/shared/theme/app_theme.dart';
import 'package:nexart_cook/state/catalog_controller.dart';
import 'package:nexart_cook/state/cooking_controller.dart';
import 'package:nexart_cook/state/household_controller.dart';
import 'package:nexart_cook/state/plan_controller.dart';
import 'package:nexart_cook/state/recipe_controller.dart';
import 'package:nexart_cook/state/settings_controller.dart';
import 'package:nexart_cook/state/shopping_controller.dart';
import 'package:provider/provider.dart';

import '../../support/builders.dart';
import '../../support/test_app.dart';

/// Rezept mit 5 Schritten, drei Timern und skalierbaren Zutaten.
Recipe spaghetti({String id = 'spag', String name = 'Spaghetti Aglio'}) =>
    recipe(
      id: id,
      name: name,
      yieldQuantity: const Quantity(2, 'portion'),
      ingredients: <Ingredient>[
        ing('i-nudeln', 'Nudeln', 200, 'g', category: 'pantry'),
        ing('i-knoblauch', 'Knoblauch', 2, 'clove', category: 'produce'),
        ing('i-oel', 'Olivenöl', 2, 'tbsp', category: 'pantry'),
        ing('i-tomaten', 'Tomaten', 400, 'g', category: 'produce'),
      ],
      steps: <RecipeStep>[
        step('s1', 'Wasser aufsetzen und salzen.'),
        step(
          's2',
          'Knoblauch in Olivenöl anbraten.',
          uses: <StepIngredientUse>[
            use('i-knoblauch', 2, 'clove'),
            use('i-oel', 2, 'tbsp'),
          ],
          timer: 120,
        ),
        step(
          's3',
          'Nudeln kochen.',
          uses: <StepIngredientUse>[use('i-nudeln', 200, 'g')],
          timer: 600,
        ),
        step(
          's4',
          'Tomaten dazugeben und köcheln lassen.',
          uses: <StepIngredientUse>[use('i-tomaten', 400, 'g')],
          timer: 300,
        ),
        step('s5', 'Abschmecken und servieren.'),
      ],
    );

/// Zweites Rezept (für „es läuft bereits ein anderer Kochvorgang“).
Recipe pancakes() => recipe(
  id: 'pan',
  name: 'Pfannkuchen',
  yieldQuantity: const Quantity(4, 'piece'),
  ingredients: <Ingredient>[
    ing('i-mehl', 'Mehl', 250, 'g', category: 'pantry'),
  ],
  steps: <RecipeStep>[
    step(
      'p1',
      'Teig anrühren.',
      uses: <StepIngredientUse>[use('i-mehl', 250, 'g')],
    ),
    step('p2', 'Ausbacken.', timer: 90),
  ],
);

/// Startbildschirm der Tests: öffnet den Kochmodus wie die App es tut.
class Launcher extends StatelessWidget {
  const Launcher({super.key, this.recipeToStart});

  final Recipe? recipeToStart;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: <Widget>[
        TextButton(
          key: const ValueKey<String>('launch-open'),
          onPressed: () => openCookingScreen(context),
          child: const Text('Kochmodus öffnen'),
        ),
        TextButton(
          key: const ValueKey<String>('launch-start'),
          onPressed: recipeToStart == null
              ? null
              : () => startCookingFlow(context, recipeToStart!),
          child: const Text('Kochen starten'),
        ),
      ],
    ),
  );
}

class CookingHarness {
  CookingHarness(this.env, this.state);

  final TestEnv env;
  final AppState state;

  CookingController get cooking => state.cooking;
  SettingsController get settings => state.settings;
}

/// Zeigt den Launcher mit allen Providern. Mit [start] läuft bereits ein
/// Kochvorgang; mit [open] ist der Kochmodus geöffnet.
Future<CookingHarness> pumpCooking(
  WidgetTester tester, {
  List<Recipe>? recipes,
  CookingSession? session,
  bool start = true,
  bool open = true,
  double? servings,
  Size size = const Size(360, 640),
  Locale locale = const Locale('de'),
  Recipe? launchRecipe,
  ScreenAwake? screenAwake,
  Future<void> Function(TestEnv env)? prepare,
}) async {
  final env = await TestEnv.create();
  final all = recipes ?? <Recipe>[spaghetti()];
  for (final r in all) {
    await env.store.recipes.save(r);
  }
  if (session != null) await env.store.cooking.save(session);
  if (prepare != null) await prepare(env);
  final home = Launcher(recipeToStart: launchRecipe ?? all.first);
  final AppState state;
  if (screenAwake == null) {
    state = await pumpScreen(tester, env, home, size: size, locale: locale);
  } else {
    state = await _pumpWithAwake(tester, env, home, size, locale, screenAwake);
  }
  final harness = CookingHarness(env, state);
  if (start && session == null) {
    await state.cooking.start(all.first, servings: servings);
  }
  if (open && state.cooking.isActive) {
    await tester.tap(find.byKey(const ValueKey<String>('launch-open')));
    await settle(tester);
  }
  _open.add(harness);
  return harness;
}

/// Wie `pumpScreen`, aber mit eigener Wachhalte-Attrappe.
Future<AppState> _pumpWithAwake(
  WidgetTester tester,
  TestEnv env,
  Widget home,
  Size size,
  Locale locale,
  ScreenAwake awake,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final services = env.services.copyWith(screenAwake: awake);
  final state = AppState(services);
  env.state = state;
  await state.bootstrap();
  addTearDown(() async => state.dispose());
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
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        locale: locale,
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
  );
  await tester.pump();
  return state;
}

final List<CookingHarness> _open = <CookingHarness>[];

/// `testWidgets` für den Kochmodus: räumt am Ende auf (Bildschirm schließen,
/// Kochvorgang beenden), damit keine Timer offen bleiben.
void cookingTest(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      for (final h in _open) {
        await h.cooking.cancel();
      }
      _open.clear();
    }
  });
}

/// Controller der laufenden App (für Tests mit `pumpApp`).
CookingController cookingOf(WidgetTester tester) =>
    Provider.of<CookingController>(
      tester.element(find.byType(Scaffold).first),
      listen: false,
    );

/// Lässt Navigation, Sheets und Seitenwechsel auslaufen (kein pumpAndSettle,
/// weil der Alarm endlos animiert).
Future<void> settle(WidgetTester tester, {int times = 8}) async {
  for (var i = 0; i < times; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// Verbucht [elapsed] auf der FakeClock und lässt den Sekundentakt laufen.
Future<void> elapse(
  WidgetTester tester,
  CookingHarness h,
  Duration elapsed,
) async {
  h.env.clock.advance(elapsed);
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

Finder byKeyName(String key) => find.byKey(ValueKey<String>(key));

/// Antippen mit anschließendem Auslaufen der Animationen.
Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(byKeyName(key));
  await settle(tester);
}

Future<void> openMenu(WidgetTester tester, String item) async {
  await tester.tap(byKeyName('cooking-menu'));
  await settle(tester);
  await tester.tap(find.text(item));
  await settle(tester);
}

/// Zeichnet Plattformaufrufe auf: Haptik (`HapticFeedback.*`) und
/// System-UI-Modus (`SystemChrome.setEnabledSystemUIMode`).
class PlatformLog {
  PlatformLog(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        switch (call.method) {
          case 'HapticFeedback.vibrate':
            if (failHaptics) throw PlatformException(code: 'unsupported');
            haptics.add(call.arguments as String? ?? '');
          case 'SystemChrome.setEnabledSystemUIMode':
            systemUiModes.add(call.arguments as String? ?? '');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  final List<String> haptics = <String>[];
  final List<String> systemUiModes = <String>[];

  /// Haptik-Aufrufe lösen einen Plattformfehler aus (Gerät ohne Vibration).
  bool failHaptics = false;

  int count(String type) =>
      haptics.where((c) => c == 'HapticFeedbackType.$type').length;
}

/// Wachhalte-Attrappe, die Aufrufe zählt.
class RecordingScreenAwake implements ScreenAwake {
  int enabled = 0;
  int disabled = 0;

  @override
  Future<void> enable() async => enabled++;

  @override
  Future<void> disable() async => disabled++;
}
