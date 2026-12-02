import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/screen_awake.dart';
import '../../data/services/voice_input.dart';
import '../../domain/models/recipe.dart';
import '../../domain/planning/pantry_consumer.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/cooking_controller.dart';
import '../../state/settings_controller.dart';
import '../../state/shopping_controller.dart';
import 'cooking_bottom_bar.dart';
import 'cooking_dialogs.dart';
import 'cooking_haptics.dart';
import 'cooking_header.dart';
import 'cooking_utils.dart';
import 'cooking_voice.dart';
import 'finished_view.dart';
import 'pause_overlay.dart';
import 'servings_sheet.dart';
import 'step_overview_sheet.dart';
import 'step_page.dart';
import 'timer_alert_overlay.dart';
import 'timer_bar.dart';
import 'timer_panel.dart';

/// Kochmodus: Vollbild, immer dunkel, ablenkungsarm. Der Zustand (Schritt,
/// Timer, Pause, Menge) liegt im [CookingController] und überlebt das
/// Schließen des Bildschirms.
class CookingScreen extends StatelessWidget {
  const CookingScreen({super.key});

  static final ThemeData _theme = AppTheme.cooking();

  @override
  Widget build(BuildContext context) {
    return Theme(data: _theme, child: const _CookingView());
  }
}

/// Öffnet den Kochmodus für die laufende Sitzung (nichts, wenn keine läuft
/// oder er bereits offen ist).
Future<void> openCookingScreen(BuildContext context) async {
  final cooking = context.read<CookingController>();
  if (!cooking.isActive) return;
  final navigator = Navigator.of(context);
  Route<dynamic>? top;
  navigator.popUntil((route) {
    top = route;
    return true;
  });
  if (top?.settings.name == cookingRouteName) return;
  await navigator.push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: cookingRouteName),
      builder: (_) => const CookingScreen(),
    ),
  );
}

/// Startet einen Kochvorgang für [recipe]: prüft die Schritte, fragt bei einem
/// bereits laufenden Kochvorgang eines anderen Rezepts nach, lässt die Menge
/// wählen und öffnet dann den Kochmodus.
Future<void> startCookingFlow(BuildContext context, Recipe recipe) async {
  final cooking = context.read<CookingController>();
  final l10n = context.l10n;
  if (recipe.steps.isEmpty) {
    await showNoStepsDialog(context, recipe.name);
    return;
  }
  final running = cooking.isActive ? cooking.recipe : null;
  if (running != null) {
    if (running.id == recipe.id) {
      await openCookingScreen(context);
      return;
    }
    final choice = await showRunningDialog(
      context,
      currentName: running.name,
      step: cooking.stepIndex + 1,
      total: cooking.stepCount,
      newName: recipe.name,
    );
    if (!context.mounted || choice == null) return;
    if (choice == RunningChoice.continueCurrent) {
      await openCookingScreen(context);
      return;
    }
  }
  final servings = await showServingsSheet(
    context,
    recipe: recipe,
    initial: recipe.yieldAmount,
    title: l10n.cookingStartTitle,
    question: l10n.cookingServingsQuestion,
    confirmLabel: l10n.cookingStartConfirm,
  );
  if (servings == null || !context.mounted) return;
  try {
    await cooking.start(recipe, servings: servings);
  } on Object catch (error) {
    if (context.mounted) showSnack(context, errorMessage(context, error));
    // Der Kochvorgang läuft im Speicher auch dann, wenn das Speichern
    // scheiterte: Kochen darf daran nicht scheitern.
    if (!cooking.isActive || cooking.session?.recipeId != recipe.id) return;
  }
  if (!context.mounted) return;
  await openCookingScreen(context);
}

class _CookingView extends StatefulWidget {
  const _CookingView();

  @override
  State<_CookingView> createState() => _CookingViewState();
}

class _CookingViewState extends State<_CookingView>
    with WidgetsBindingObserver {
  late final CookingController _cooking;
  late final SettingsController _settings;
  late final ScreenAwake _screenAwake;
  late final CookingHaptics _haptics;
  late final CookingVoice _voice;
  late final PageController _pages;
  StreamSubscription<int>? _finishedSub;
  Timer? _nudgeTimer;

  bool _syncingPage = false;
  bool _wakelockOn = false;
  bool _leaving = false;
  bool _nudge = false;
  String? _finishedName;
  PantryUsage? _pantryUsage;

  @override
  void initState() {
    super.initState();
    _cooking = context.read<CookingController>();
    _settings = context.read<SettingsController>();
    _screenAwake = context.read<AppServices>().screenAwake;
    _haptics = CookingHaptics(enabled: () => _settings.hapticsEnabled);
    _pages = PageController(initialPage: _cooking.stepIndex);
    _voice = CookingVoice(
      input: context.read<AppServices>().voice,
      cooking: _cooking,
      onCommand: () => unawaited(_haptics.tap()),
      onProblem: _onVoiceProblem,
    )..addListener(_onVoiceChanged);
    // Zuletzt eingeschaltet: wieder zuhören.
    if (_settings.voiceControl) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_enableVoice());
      });
    }
    WidgetsBinding.instance.addObserver(this);
    _enterImmersive();
    if (_settings.keepScreenOn) {
      _wakelockOn = true;
      unawaited(_screenAwake.enable());
    }
    _cooking.attachView();
    _cooking.addListener(_onControllerChanged);
    _finishedSub = _cooking.timerFinished.listen(_onTimerFinished);
    if (!_cooking.isActive) {
      _scheduleLeave();
    } else if (_cooking.pendingAlerts.isNotEmpty) {
      // Wiederaufnahme: Timer sind in der Zwischenzeit abgelaufen.
      _haptics.alarm();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nudgeTimer?.cancel();
    unawaited(_finishedSub?.cancel());
    _cooking.removeListener(_onControllerChanged);
    _cooking.detachView();
    _voice.dispose();
    _haptics.dispose();
    _pages.dispose();
    if (_wakelockOn) unawaited(_screenAwake.disable());
    _leaveImmersive();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _enterImmersive();
      unawaited(_voice.resume());
    } else if (state == AppLifecycleState.paused) {
      unawaited(_voice.suspend());
    }
  }

  // --- Sprachsteuerung ---------------------------------------------------

  void _onVoiceChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _enableVoice() async {
    final problem = await _voice.enable(context.languageCode);
    if (problem != null) _onVoiceProblem(problem);
  }

  /// Erklärt das Hindernis und merkt sich "aus", damit beim nächsten Kochen
  /// nichts von selbst nachfragt.
  void _onVoiceProblem(VoiceProblem problem) {
    if (!mounted) return;
    showSnack(context, voiceProblemText(context.l10n, problem));
    unawaited(_settings.setVoiceControl(false));
  }

  Future<void> _toggleVoice() async {
    final on = !_voice.active;
    if (on) {
      await _enableVoice();
    } else {
      await _voice.disable();
    }
    // Gemerkt wird, was wirklich läuft.
    await _settings.setVoiceControl(_voice.active);
  }

  // --- System-UI ---------------------------------------------------------

  void _enterImmersive() {
    unawaited(_safeSystemUi(SystemUiMode.immersiveSticky));
  }

  void _leaveImmersive() {
    unawaited(_safeSystemUi(SystemUiMode.edgeToEdge));
  }

  Future<void> _safeSystemUi(SystemUiMode mode) async {
    try {
      await SystemChrome.setEnabledSystemUIMode(mode);
    } on Object {
      // Ohne Vollbild bleibt der Kochmodus nutzbar.
    }
  }

  // --- Controller-Ereignisse ---------------------------------------------

  void _onControllerChanged() {
    if (!mounted) return;
    if (_cooking.pendingAlerts.isEmpty) _haptics.stop();
    if (!_cooking.isActive) {
      _scheduleLeave();
      return;
    }
    _syncPage();
  }

  void _onTimerFinished(int stepIndex) {
    if (!mounted) return;
    _haptics.alarm();
    if (_settings.visualAlertEnabled) {
      // Dialoge/Sheets darüber schließen, damit der Alarm nicht verdeckt wird.
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) {
        Navigator.of(context).popUntil((r) => r == route);
      }
    }
  }

  /// Verlässt den Bildschirm, wenn keine Sitzung mehr existiert (Rezept
  /// gelöscht, beendet, Wiederherstellung ohne Kochvorgang).
  void _scheduleLeave() {
    if (_leaving || _finishedName != null) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route == null) return;
      if (route.isCurrent) {
        Navigator.of(context).pop();
      } else if (route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    });
  }

  // --- Seitenwechsel -------------------------------------------------------

  void _syncPage() {
    if (!_pages.hasClients) return;
    final target = _cooking.stepIndex;
    final current = (_pages.page ?? target.toDouble()).round();
    if (current == target) return;
    _syncingPage = true;
    final reduce = _settings.effectiveReduceMotion(context);
    if (!reduce && (target - current).abs() == 1) {
      unawaited(
        _pages
            .animateToPage(
              target,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
            )
            .whenComplete(() => _syncingPage = false),
      );
    } else {
      _pages.jumpToPage(target);
      _syncingPage = false;
    }
  }

  void _onPageChanged(int index) {
    if (_syncingPage || index == _cooking.stepIndex) return;
    unawaited(runCookingAction(context, () => _cooking.goToStep(index)));
  }

  // --- Aktionen ----------------------------------------------------------------

  /// Quick Tap auf den Schritttext: nächster Schritt mit Haptik. Auf dem
  /// letzten Schritt nur ein dezenter Hinweis – nie versehentlich beenden.
  void _quickTap() {
    if (_cooking.isPaused) return;
    if (_cooking.isLastStep) {
      unawaited(_haptics.nudge());
      _nudgeTimer?.cancel();
      setState(() => _nudge = true);
      _nudgeTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _nudge = false);
      });
      return;
    }
    unawaited(_haptics.tap());
    unawaited(runCookingAction(context, _cooking.nextStep));
  }

  Future<void> _finish() async {
    final name = _cooking.recipe?.name ?? '';
    final shopping = context.read<ShoppingController>()..clearLastUsage();
    unawaited(_voice.disable());
    setState(() => _finishedName = name);
    try {
      await _cooking.finish();
      if (mounted) setState(() => _pantryUsage = shopping.lastUsage);
    } on Object catch (error) {
      if (!mounted) return;
      // Noch aktiv: der Benutzer kann „Fertig“ erneut antippen.
      if (_cooking.isActive) setState(() => _finishedName = null);
      showSnack(context, errorMessage(context, error));
    }
  }

  Future<void> _undoPantry() async {
    final usage = _pantryUsage;
    if (usage == null) return;
    try {
      await context.read<ShoppingController>().undoUsage(usage);
    } on Object catch (error) {
      if (mounted) showSnack(context, errorMessage(context, error));
      return;
    }
    if (!mounted) return;
    setState(() => _pantryUsage = null);
    showSnack(context, context.l10n.cookingPantryRestored);
  }

  Future<void> _onMenu(CookingMenuAction action) async {
    switch (action) {
      case CookingMenuAction.servings:
        await _changeServings();
      case CookingMenuAction.togglePause:
        await runCookingAction(
          context,
          _cooking.isPaused ? _cooking.resumeSession : _cooking.pauseSession,
        );
      case CookingMenuAction.overview:
        await showStepOverviewSheet(context, _cooking);
      case CookingMenuAction.cancel:
        await _confirmCancel();
    }
  }

  Future<void> _changeServings() async {
    final recipe = _cooking.recipe;
    final session = _cooking.session;
    if (recipe == null || session == null) return;
    final servings = await showServingsSheet(
      context,
      recipe: recipe,
      initial: session.servings,
      title: context.l10n.cookingServingsTitle,
      confirmLabel: context.l10n.actionApply,
    );
    if (servings == null || !mounted) return;
    await runCookingAction(context, () => _cooking.setServings(servings));
  }

  Future<void> _confirmCancel() async {
    final l10n = context.l10n;
    final confirmed = await confirmDialog(
      context,
      title: l10n.cookingCancelTitle,
      message: l10n.cookingCancelMessage(_cooking.recipe?.name ?? ''),
      confirmLabel: l10n.cookingCancelConfirm,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await runCookingAction(context, _cooking.cancel);
  }

  // --- Oberfläche ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final cooking = context.watch<CookingController>();
    final settings = context.watch<SettingsController>();
    final scheme = Theme.of(context).colorScheme;
    final finished = _finishedName;
    final recipe = cooking.scaledRecipe ?? cooking.recipe;

    Widget body;
    if (finished != null) {
      body = FinishedView(
        recipeName: finished,
        onBack: () => Navigator.of(context).maybePop(),
        pantryUsage: _pantryUsage,
        onUndoPantry: _pantryUsage == null ? null : _undoPantry,
      );
    } else if (!cooking.isActive || recipe == null) {
      body = const SizedBox.shrink();
    } else {
      final reduceMotion = settings.effectiveReduceMotion(context);
      final alerts = cooking.pendingAlerts;
      final size = MediaQuery.sizeOf(context);
      final wide = size.width >= 600 && size.width > size.height;
      // Hochformat: der Timer steht fest unter dem scrollenden Text, damit
      // Start/Pause ohne Scrollen erreichbar sind (nur bei genug Höhe).
      final stickyTimer = !wide && size.height >= 560;
      body = Stack(
        children: <Widget>[
          SafeArea(
            child: Column(
              children: <Widget>[
                CookingHeader(
                  recipeName: recipe.name,
                  stepIndex: cooking.stepIndex,
                  stepCount: cooking.stepCount,
                  progress: cooking.progress,
                  paused: cooking.isPaused,
                  onMinimize: () => Navigator.of(context).maybePop(),
                  onMenuAction: (action) => unawaited(_onMenu(action)),
                  voiceActive: _voice.active,
                  onToggleVoice: () => unawaited(_toggleVoice()),
                ),
                VoiceBanner(voice: _voice),
                Expanded(
                  child: Stack(
                    children: <Widget>[
                      Column(
                        children: <Widget>[
                          if (!wide) TimerBar(cooking: cooking),
                          // Fester Schlüssel: Beim Drehen des Geräts ändert sich die
                          // Anzahl der Geschwister (Timer-Leiste), die Seiten dürfen
                          // dabei ihre Position nicht verlieren.
                          Expanded(
                            key: const ValueKey<String>('cooking-pages-slot'),
                            child: PageView.builder(
                              key: const ValueKey<String>('cooking-pages'),
                              controller: _pages,
                              itemCount: cooking.stepCount,
                              onPageChanged: _onPageChanged,
                              itemBuilder: (context, index) => StepPage(
                                cooking: cooking,
                                stepIndex: index,
                                onQuickTap: _quickTap,
                                nudge: _nudge,
                                wide: wide,
                                timerInline: !stickyTimer,
                                timerBar: wide
                                    ? TimerBar(cooking: cooking, wrap: true)
                                    : null,
                              ),
                            ),
                          ),
                          if (stickyTimer &&
                              cooking.timerFor(cooking.stepIndex) != null)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: size.height * 0.5,
                              ),
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  4,
                                ),
                                child: TimerPanel(
                                  cooking: cooking,
                                  stepIndex: cooking.stepIndex,
                                ),
                              ),
                            ),
                          CookingBottomBar(
                            isFirst: cooking.isFirstStep,
                            isLast: cooking.isLastStep,
                            onBack: () => unawaited(
                              runCookingAction(context, cooking.previousStep),
                            ),
                            onNext: () => unawaited(
                              runCookingAction(context, cooking.nextStep),
                            ),
                            onDone: () => unawaited(_finish()),
                          ),
                        ],
                      ),
                      if (cooking.isPaused)
                        Positioned.fill(
                          child: PauseOverlay(
                            onResume: () => unawaited(
                              runCookingAction(context, cooking.resumeSession),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (settings.visualAlertEnabled && alerts.isNotEmpty)
            Positioned.fill(
              child: TimerAlertOverlay(
                cooking: cooking,
                recipe: recipe,
                alerts: alerts,
                reduceMotion: reduceMotion,
              ),
            ),
        ],
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(backgroundColor: scheme.surface, body: body),
    );
  }
}
