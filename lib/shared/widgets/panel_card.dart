import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Hervorhebung einer Karte: farbiger Streifen links und getönte Fläche, wie die
/// Hinweiskästen auf nexart.de.
enum PanelTone { plain, accent, ok, warn, danger }

/// Karte im Stil von nexart.de: Kartenfläche mit Haarlinie und Radius 12, auf
/// Wunsch als Hinweiskasten mit farbigem Streifen.
class PanelCard extends StatelessWidget {
  const PanelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.onLongPress,
    this.tone = PanelTone.plain,
    this.color,
    this.margin,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Hervorhebung; `plain` ist die gewöhnliche Karte.
  final PanelTone tone;

  /// Überschreibt die Füllfarbe (z. B. Kochen läuft, Alarm).
  final Color? color;
  final EdgeInsetsGeometry? margin;
  final String? semanticLabel;

  Color? _signal(BuildContext context) {
    final nex = context.nex;
    final scheme = Theme.of(context).colorScheme;
    return switch (tone) {
      PanelTone.plain => null,
      PanelTone.accent => scheme.primary,
      PanelTone.ok => nex.ok,
      PanelTone.warn => nex.warn,
      PanelTone.danger => scheme.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final nex = context.nex;
    final signal = _signal(context);
    Widget content = Padding(padding: padding, child: child);
    if (signal != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: signal, width: 3)),
        ),
        child: content,
      );
    }
    if (onTap != null || onLongPress != null) {
      content = InkWell(onTap: onTap, onLongPress: onLongPress, child: content);
    }
    Widget card = Material(
      color: color ?? (signal == null ? nex.card : nex.tint(signal)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: signal == null ? nex.line : signal.withValues(alpha: 0.5),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
    if (margin != null) card = Padding(padding: margin!, child: card);
    if (semanticLabel != null) {
      card = Semantics(container: true, label: semanticLabel, child: card);
    }
    return card;
  }
}

/// Feines Raster im Hintergrund, wie auf nexart.de (Linien mit wenigen Prozent
/// Deckkraft). Wird nur einmal gezeichnet und scrollt nicht mit.
class GridBackground extends StatelessWidget {
  const GridBackground({super.key, required this.child, this.spacing = 32});

  final Widget child;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GridPainter(color: context.nex.grid, spacing: spacing),
      child: child,
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.color, required this.spacing});

  final Color color;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = spacing; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = spacing; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.color != color || old.spacing != spacing;
}
