import 'package:flutter/widgets.dart';

/// Reiter der Hauptnavigation.
enum ShellTab { home, recipes, plan, shopping, more }

/// Erlaubt Unterseiten (z. B. der Startseite), den Reiter der Hauptnavigation zu
/// wechseln, ohne die Shell zu kennen.
class ShellNavigation extends InheritedWidget {
  const ShellNavigation({
    super.key,
    required this.select,
    required super.child,
  });

  final void Function(ShellTab tab) select;

  /// Wechselt den Reiter; tut nichts, wenn keine Shell darüber liegt (z. B. in Tests).
  static void go(BuildContext context, ShellTab tab) {
    context.dependOnInheritedWidgetOfExactType<ShellNavigation>()?.select(tab);
  }

  @override
  bool updateShouldNotify(ShellNavigation oldWidget) => false;
}
