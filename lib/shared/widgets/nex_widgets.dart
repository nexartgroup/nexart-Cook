import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Eingabezeile wie auf nexart.de: `koch@nexart:~$ cat woche.md`. Nur Zierde,
/// Screenreader überspringen sie.
class PromptLine extends StatelessWidget {
  const PromptLine(this.command, {super.key});

  final String command;

  static const String _user = 'koch@nexart';
  static const String _path = r':~$ ';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(
          children: <TextSpan>[
            TextSpan(
              text: _user,
              style: TextStyle(color: scheme.primary),
            ),
            const TextSpan(text: _path),
            TextSpan(
              text: command,
              style: TextStyle(color: scheme.onSurface),
            ),
          ],
        ),
        style: context.metaStyle,
      ),
    );
  }
}

/// Überschrift mit farbig unterstrichenen Wörtern, wie die Startseite von
/// nexart.de ("Posts zu Security, Technik & How-To").
class AccentHeadline extends StatelessWidget {
  const AccentHeadline({super.key, required this.parts, this.style});

  /// Textstücke mit optionaler Farbe der Unterstreichung.
  final List<(String, Color?)> parts;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.headlineSmall;
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          children: <TextSpan>[
            for (final (text, color) in parts)
              TextSpan(
                text: text,
                style: color == null
                    ? null
                    : TextStyle(
                        decoration: TextDecoration.underline,
                        decorationColor: color,
                        decorationThickness: 2.5,
                      ),
              ),
          ],
        ),
        style: base?.copyWith(fontWeight: FontWeight.w600, height: 1.25),
      ),
    );
  }
}

/// Abschnittsüberschrift mit Nummernkästchen `[1]`.
class NumberedTitle extends StatelessWidget {
  const NumberedTitle(this.number, this.text, {super.key, this.trailing});

  final int number;
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nex = context.nex;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: nex.tint(theme.colorScheme.primary),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.5),
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '[$number]',
                style: context.metaStyle.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text, style: theme.textTheme.titleMedium),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Kennzahl: kleine Beschriftung in Monospace über dem Wert.
class StatBlock extends StatelessWidget {
  const StatBlock({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label: $value',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label.toUpperCase(), style: context.metaStyle),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontFamily: AppTheme.monoFamily,
          ),
        ),
      ],
    ),
  );
}
