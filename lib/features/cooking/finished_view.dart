import 'package:flutter/material.dart';

import '../../domain/planning/pantry_consumer.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';

/// Abschlussansicht nach „Fertig“: Guten Appetit, zurück zur App. Hat das
/// Kochen etwas aus dem Vorrat abgezogen, steht das hier und lässt sich
/// zurücknehmen.
class FinishedView extends StatelessWidget {
  const FinishedView({
    super.key,
    required this.recipeName,
    required this.onBack,
    this.pantryUsage,
    this.onUndoPantry,
  });

  final String recipeName;
  final VoidCallback onBack;
  final PantryUsage? pantryUsage;
  final VoidCallback? onUndoPantry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SafeArea(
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
                    Icons.restaurant,
                    size: 80,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  header: true,
                  child: Text(
                    l10n.cookingFinishTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.cookingFinishMessage(recipeName),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (pantryUsage != null && !pantryUsage!.isEmpty) ...<Widget>[
                  const SizedBox(height: 20),
                  NoticeBox(
                    key: const ValueKey<String>('finish-pantry'),
                    icon: Icons.kitchen_outlined,
                    message: l10n.cookingPantryUsed(pantryUsage!.count),
                  ),
                  if (onUndoPantry != null)
                    TextButton(
                      key: const ValueKey<String>('finish-undo-pantry'),
                      onPressed: onUndoPantry,
                      child: Text(l10n.cookingPantryUndo),
                    ),
                ],
                const SizedBox(height: 28),
                FilledButton.icon(
                  key: const ValueKey<String>('finish-back'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(200, 56),
                  ),
                  onPressed: onBack,
                  icon: const Icon(Icons.home_outlined),
                  label: Text(l10n.cookingFinishBack),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
