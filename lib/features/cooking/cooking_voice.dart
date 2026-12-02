import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/services/voice_input.dart';
import '../../domain/cooking/step_timer.dart';
import '../../domain/cooking/voice_commands.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/formatting.dart';
import '../../state/cooking_controller.dart';

/// Sprachsteuerung im Kochmodus: hört zu, solange eingeschaltet, und führt
/// erkannte Befehle aus. Nichts wird beendet oder verworfen.
class CookingVoice extends ChangeNotifier {
  CookingVoice({
    required VoiceInput input,
    required CookingController cooking,
    required this.onCommand,
    required this.onProblem,
  }) : _input = input,
       _cooking = cooking {
    _events = _input.events.listen(_onEvent);
  }

  final VoiceInput _input;
  final CookingController _cooking;

  /// Nach jedem ausgeführten Befehl (z. B. für Haptik).
  final VoidCallback onCommand;
  final ValueChanged<VoiceProblem> onProblem;

  late final StreamSubscription<VoiceEvent> _events;
  Timer? _fade;
  bool _active = false;
  bool _suspended = false;
  bool _disposed = false;
  String _language = 'de';
  VoiceCommand? _last;

  bool get active => _active;

  /// Der zuletzt ausgeführte Befehl, kurz nach dem Hören.
  VoiceCommand? get lastCommand => _last;

  String get _tag => _language == 'de' ? 'de-DE' : 'en-US';

  /// Schaltet ein. Liefert das Hindernis, falls es nicht geht.
  Future<VoiceProblem?> enable(String languageCode) async {
    _language = languageCode;
    if (!await _input.isAvailable()) return VoiceProblem.unsupported;
    if (!await _input.requestPermission()) return VoiceProblem.permission;
    if (_disposed) return null;
    _active = true;
    notifyListeners();
    if (!_suspended) await _input.start(_tag);
    return null;
  }

  Future<void> disable() async {
    _active = false;
    _clearLast();
    if (!_disposed) notifyListeners();
    await _input.stop();
  }

  /// Die App ist im Hintergrund: das Mikrofon bleibt aus.
  Future<void> suspend() async {
    _suspended = true;
    if (_active) await _input.stop();
  }

  Future<void> resume() async {
    _suspended = false;
    if (_active) await _input.start(_tag);
  }

  void _onEvent(VoiceEvent event) {
    if (!_active || _disposed) return;
    switch (event) {
      case VoiceHeard(:final candidates):
        final command = VoiceCommands.parse(
          candidates,
          languageCode: _language,
        );
        if (command != null) unawaited(_execute(command));
      case VoiceStopped(:final problem):
        _active = false;
        _clearLast();
        notifyListeners();
        onProblem(problem);
    }
  }

  Future<void> _execute(VoiceCommand command) async {
    final done = await run(command);
    if (!done || _disposed) return;
    _last = command;
    _fade?.cancel();
    _fade = Timer(const Duration(seconds: 3), () {
      _last = null;
      if (!_disposed) notifyListeners();
    });
    notifyListeners();
    onCommand();
  }

  /// Führt [command] aus; `false`, wenn er gerade nichts bewirkt.
  Future<bool> run(VoiceCommand command) async {
    final cooking = _cooking;
    if (!cooking.isActive) return false;
    final alerts = cooking.pendingAlerts;
    // Klingelt es, heißt "weiter" erst einmal: Alarm aus.
    if (alerts.isNotEmpty &&
        (command == VoiceCommand.next ||
            command == VoiceCommand.stopAlarm ||
            command == VoiceCommand.pauseTimer)) {
      for (final timer in alerts) {
        await cooking.acknowledgeTimer(timer.stepIndex);
      }
      return true;
    }
    if (cooking.isPaused) {
      if (command != VoiceCommand.next) return false;
      await cooking.resumeSession();
      return true;
    }
    final current = cooking.timerFor(cooking.stepIndex);
    StepTimer? pick(bool Function(StepTimer t) fits) {
      if (current != null && fits(current)) return current;
      return cooking.activeTimers.where(fits).firstOrNull;
    }

    switch (command) {
      case VoiceCommand.next:
        if (cooking.isLastStep) return false;
        await cooking.nextStep();
      case VoiceCommand.back:
        if (cooking.isFirstStep) return false;
        await cooking.previousStep();
      case VoiceCommand.startTimer:
        final timer = current != null && !current.isRunning
            ? current
            : pick((t) => t.isPaused);
        if (timer == null) return false;
        await cooking.startTimer(timer.stepIndex);
      case VoiceCommand.resumeTimer:
        final timer = pick((t) => t.isPaused);
        if (timer == null) return false;
        await cooking.resumeTimer(timer.stepIndex);
      case VoiceCommand.pauseTimer || VoiceCommand.stopAlarm:
        final timer = pick((t) => t.isRunning);
        if (timer == null) return false;
        await cooking.pauseTimer(timer.stepIndex);
      case VoiceCommand.addMinute:
        final timer =
            alerts.firstOrNull ?? pick((t) => t.isRunning || t.isPaused);
        if (timer == null) return false;
        await cooking.extendTimer(timer.stepIndex, const Duration(minutes: 1));
    }
    return true;
  }

  void _clearLast() {
    _fade?.cancel();
    _last = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _fade?.cancel();
    unawaited(_events.cancel());
    if (_active) unawaited(_input.stop());
    super.dispose();
  }
}

/// Text zu einem Hindernis.
String voiceProblemText(AppLocalizations l10n, VoiceProblem problem) =>
    switch (problem) {
      VoiceProblem.unsupported => l10n.cookingVoiceUnsupported,
      VoiceProblem.permission => l10n.cookingVoicePermission,
      VoiceProblem.language => l10n.cookingVoiceLanguage,
      VoiceProblem.failed => l10n.cookingVoiceFailed,
    };

/// Streifen unter der Kopfzeile, solange zugehört wird.
class VoiceBanner extends StatelessWidget {
  const VoiceBanner({super.key, required this.voice});

  final CookingVoice voice;

  static String _name(AppLocalizations l10n, VoiceCommand command) =>
      switch (command) {
        VoiceCommand.next => l10n.cookingVoiceNext,
        VoiceCommand.back => l10n.cookingVoiceBack,
        VoiceCommand.startTimer => l10n.cookingVoiceStartTimer,
        VoiceCommand.pauseTimer => l10n.cookingVoicePauseTimer,
        VoiceCommand.resumeTimer => l10n.cookingVoiceResumeTimer,
        VoiceCommand.addMinute => l10n.cookingVoiceAddMinute,
        VoiceCommand.stopAlarm => l10n.cookingVoiceStopAlarm,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        if (!voice.active) return const SizedBox.shrink();
        final last = voice.lastCommand;
        return Padding(
          key: const ValueKey<String>('cooking-voice-banner'),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Semantics(
            liveRegion: true,
            child: Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(
                    last == null ? Icons.hearing : Icons.check_circle,
                    size: 18,
                    color: scheme.secondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    last == null
                        ? l10n.cookingVoiceHint
                        : l10n.cookingVoiceHeard(_name(l10n, last)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: last == null
                          ? scheme.onSurfaceVariant
                          : scheme.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
