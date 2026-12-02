import 'dart:async';

import 'package:flutter/foundation.dart';

/// Führt rechenintensive Arbeit außerhalb des UI-Isolates aus.
typedef BackgroundRunner =
    Future<R> Function<Q, R>(
      FutureOr<R> Function(Q message) callback,
      Q message,
    );

/// Standard: eigener Isolate über [compute].
Future<R> isolateRunner<Q, R>(
  FutureOr<R> Function(Q message) callback,
  Q message,
) => compute<Q, R>(callback, message);

/// Für Tests: führt die Arbeit direkt aus (kein Isolate).
Future<R> inlineRunner<Q, R>(
  FutureOr<R> Function(Q message) callback,
  Q message,
) async => callback(message);
