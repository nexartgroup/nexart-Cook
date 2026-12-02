import 'package:flutter/material.dart';

import '../../../shared/formatting.dart';
import '../../../shared/theme/app_colors.dart';

/// Untere Leiste: Statusübersicht (Fehler/Hinweise) und Speichern.
class EditorSaveBar extends StatelessWidget {
  const EditorSaveBar({
    super.key,
    required this.errors,
    required this.warnings,
    required this.saving,
    required this.onShowPanel,
    required this.onSave,
  });

  final int errors;
  final int warnings;
  final bool saving;
  final VoidCallback onShowPanel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (IconData icon, String text, Color color) = errors > 0
        ? (Icons.error_outline, l10n.editorStatusErrors(errors), scheme.error)
        : warnings > 0
        ? (
            Icons.warning_amber_rounded,
            l10n.editorStatusWarnings(warnings),
            scheme.tertiary,
          )
        : (Icons.check_circle_outline, l10n.editorStatusOk, scheme.secondary);
    return Material(
      color: context.nex.raised,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  button: true,
                  label: '$text. ${l10n.editorStatusShow}',
                  excludeSemantics: true,
                  child: InkWell(
                    key: const ValueKey<String>('editor-status'),
                    onTap: onShowPanel,
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: <Widget>[
                          const SizedBox(width: 4),
                          Icon(icon, color: color),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              text,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                key: const ValueKey<String>('editor-save'),
                onPressed: saving ? null : onSave,
                icon: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(l10n.actionSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hinweise aus dem Import, die vor dem Speichern geprüft werden sollen.
class ImportNotice extends StatelessWidget {
  const ImportNotice({super.key, required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey<String>('import-notice'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.fact_check_outlined, color: scheme.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.editorImportTitle,
                  style: TextStyle(
                    color: scheme.onTertiaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.editorImportIntro,
                  style: TextStyle(
                    color: scheme.onTertiaryContainer,
                    height: 1.3,
                  ),
                ),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '• $line',
                      style: TextStyle(
                        color: scheme.onTertiaryContainer,
                        height: 1.3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
