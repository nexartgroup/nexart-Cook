import 'package:flutter/material.dart';

import '../../shared/formatting.dart';

/// Untere Leiste: große Buttons „Zurück“ und „Weiter“ bzw. „Fertig“ (≥ 56 dp).
class CookingBottomBar extends StatelessWidget {
  const CookingBottomBar({
    super.key,
    required this.isFirst,
    required this.isLast,
    required this.onBack,
    required this.onNext,
    required this.onDone,
  });

  final bool isFirst;
  final bool isLast;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    const size = Size(88, 56);
    final labelStyle = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    final compact = MediaQuery.sizeOf(context).height < 480;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, compact ? 4 : 8, 16, compact ? 8 : 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton.icon(
              key: const ValueKey<String>('cooking-back'),
              style: OutlinedButton.styleFrom(
                minimumSize: size,
                textStyle: labelStyle,
              ),
              onPressed: isFirst ? null : onBack,
              icon: const Icon(Icons.arrow_back),
              label: Text(
                l10n.actionBack,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: isLast
                ? FilledButton.icon(
                    key: const ValueKey<String>('cooking-done'),
                    style: FilledButton.styleFrom(
                      minimumSize: size,
                      textStyle: labelStyle,
                      backgroundColor: scheme.secondary,
                      foregroundColor: scheme.onSecondary,
                    ),
                    onPressed: onDone,
                    icon: const Icon(Icons.check),
                    label: Text(
                      l10n.actionDone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                : FilledButton.icon(
                    key: const ValueKey<String>('cooking-next'),
                    style: FilledButton.styleFrom(
                      minimumSize: size,
                      textStyle: labelStyle,
                    ),
                    onPressed: onNext,
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(
                      l10n.actionNext,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
