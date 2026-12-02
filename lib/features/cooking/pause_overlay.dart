import 'package:flutter/material.dart';

import '../../shared/formatting.dart';

/// Deckt den Kochmodus bei pausiertem Kochvorgang ab: sichtbarer Zustand
/// (Symbol + Text), blockiert Eingaben darunter, großer Button zum Fortsetzen.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Stack(
      key: const ValueKey<String>('pause-overlay'),
      children: <Widget>[
        Positioned.fill(
          child: ModalBarrier(dismissible: false, color: scheme.surface),
        ),
        Positioned.fill(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: Icon(
                        Icons.pause_circle_filled,
                        size: 72,
                        color: scheme.tertiary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.cookingPausedTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.cookingPausedMessage,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      key: const ValueKey<String>('pause-resume'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(160, 56),
                      ),
                      onPressed: onResume,
                      icon: const Icon(Icons.play_arrow),
                      label: Text(l10n.actionContinue),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
