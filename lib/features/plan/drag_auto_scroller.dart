import 'dart:async';

import 'package:flutter/widgets.dart';

/// Scrollt eine Liste automatisch, solange ein Eintrag nahe am oberen oder
/// unteren Rand gezogen wird (Flutter tut das für `Draggable` nicht selbst).
///
/// Es wird ohne Animation gesprungen, damit die Bewegung auch mit
/// "Bewegung reduzieren" unproblematisch bleibt.
class DragAutoScroller {
  DragAutoScroller({required this.controller, required this.areaKey});

  final ScrollController controller;

  /// Schlüssel der scrollenden Fläche (deren Größe bestimmt die Randzonen).
  final GlobalKey areaKey;

  static const double _edge = 80;
  static const double _maxStep = 16;

  Timer? _timer;
  double _velocity = 0;

  /// Mit jeder Zugbewegung aufrufen (globale Fingerposition).
  void update(Offset globalPosition) {
    final box = areaKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) {
      stop();
      return;
    }
    final top = box.localToGlobal(Offset.zero).dy;
    final bottom = top + box.size.height;
    var velocity = 0.0;
    if (globalPosition.dy < top + _edge) {
      velocity =
          -_maxStep *
          ((top + _edge - globalPosition.dy) / _edge).clamp(0.0, 1.0);
    } else if (globalPosition.dy > bottom - _edge) {
      velocity =
          _maxStep *
          ((globalPosition.dy - (bottom - _edge)) / _edge).clamp(0.0, 1.0);
    }
    _velocity = velocity;
    if (velocity == 0) {
      _cancelTimer();
    } else {
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 16),
        (_) => _tick(),
      );
    }
  }

  void _tick() {
    if (!controller.hasClients) return;
    final position = controller.position;
    final next = (position.pixels + _velocity).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next != position.pixels) controller.jumpTo(next.toDouble());
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Beim Loslassen oder Abbrechen des Ziehens.
  void stop() {
    _velocity = 0;
    _cancelTimer();
  }
}
