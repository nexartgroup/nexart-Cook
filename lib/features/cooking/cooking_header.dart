import 'package:flutter/material.dart';

import '../../shared/formatting.dart';

/// Einträge des Menüs oben rechts.
enum CookingMenuAction { servings, togglePause, overview, cancel }

/// Kopfzeile des Kochmodus: Minimieren, Rezeptname, „Schritt 3 von 8“,
/// Menü und Fortschrittsbalken (mit Prozentwert für Screenreader).
class CookingHeader extends StatelessWidget {
  const CookingHeader({
    super.key,
    required this.recipeName,
    required this.stepIndex,
    required this.stepCount,
    required this.progress,
    required this.paused,
    required this.onMinimize,
    required this.onMenuAction,
    required this.voiceActive,
    required this.onToggleVoice,
  });

  final String recipeName;
  final int stepIndex;
  final int stepCount;
  final double progress;
  final bool paused;
  final VoidCallback onMinimize;
  final ValueChanged<CookingMenuAction> onMenuAction;
  final bool voiceActive;
  final VoidCallback onToggleVoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final percent = (progress * 100).round();
    final stepText = l10n.cookingStepOf(stepIndex + 1, stepCount);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
          child: Row(
            children: <Widget>[
              IconButton(
                key: const ValueKey<String>('cooking-minimize'),
                tooltip: l10n.cookingMinimize,
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onMinimize,
                icon: const Icon(Icons.keyboard_arrow_down, size: 32),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipeName,
                      key: const ValueKey<String>('cooking-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Semantics(
                      liveRegion: true,
                      child: Row(
                        children: <Widget>[
                          if (paused) ...<Widget>[
                            ExcludeSemantics(
                              child: Icon(
                                Icons.pause_circle_filled,
                                size: 16,
                                color: scheme.tertiary,
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              paused
                                  ? '$stepText · ${l10n.cookingPausedLabel}'
                                  : stepText,
                              key: const ValueKey<String>('cooking-step-label'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: paused
                                    ? scheme.tertiary
                                    : scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey<String>('cooking-voice'),
                tooltip: voiceActive
                    ? l10n.cookingVoiceOff
                    : l10n.cookingVoiceOn,
                isSelected: voiceActive,
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onToggleVoice,
                icon: const Icon(Icons.mic_off_outlined),
                selectedIcon: Icon(Icons.mic, color: scheme.secondary),
              ),
              PopupMenuButton<CookingMenuAction>(
                key: const ValueKey<String>('cooking-menu'),
                tooltip: l10n.cookingMenuTooltip,
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(Icons.more_vert),
                onSelected: onMenuAction,
                itemBuilder: (context) => <PopupMenuEntry<CookingMenuAction>>[
                  _item(
                    CookingMenuAction.servings,
                    Icons.people_outline,
                    l10n.cookingMenuServings,
                  ),
                  _item(
                    CookingMenuAction.togglePause,
                    paused
                        ? Icons.play_circle_outline
                        : Icons.pause_circle_outline,
                    paused ? l10n.cookingMenuResume : l10n.cookingMenuPause,
                  ),
                  _item(
                    CookingMenuAction.overview,
                    Icons.format_list_numbered,
                    l10n.cookingMenuOverview,
                  ),
                  const PopupMenuDivider(),
                  _item(
                    CookingMenuAction.cancel,
                    Icons.stop_circle_outlined,
                    l10n.cookingMenuCancel,
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Semantics(
            label: l10n.cookingProgressLabel,
            value: l10n.cookingProgressValue(percent),
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  key: const ValueKey<String>('cooking-progress'),
                  minHeight: 6,
                  value: progress,
                  color: scheme.secondary,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  PopupMenuItem<CookingMenuAction> _item(
    CookingMenuAction action,
    IconData icon,
    String label,
  ) {
    return PopupMenuItem<CookingMenuAction>(
      value: action,
      child: Row(
        children: <Widget>[
          Icon(icon),
          const SizedBox(width: 12),
          Flexible(child: Text(label)),
        ],
      ),
    );
  }
}
