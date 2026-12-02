import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/cooking_controller.dart';
import '../cooking/cooking_screen.dart';
import '../plan/plan_screen.dart';
import '../recipes/recipe_file_import.dart';
import '../recipes/recipes_screen.dart';
import '../shopping/shopping_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'shell_navigation.dart';

/// Hauptgerüst mit Navigationsleiste. Läuft ein Kochvorgang, erscheint darüber
/// eine Leiste zum Fortsetzen; beim Start wird ein unterbrochener Kochvorgang
/// direkt wieder geöffnet.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;
  bool _receiving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.read<CookingController>().isActive) {
        openCookingScreen(context);
      }
      unawaited(_receiveFile());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_receiveFile());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Zeigt eine Datei, die eine andere App mit neXart cook geöffnet hat.
  Future<void> _receiveFile() async {
    if (_receiving) return;
    _receiving = true;
    try {
      final file = await context.read<AppServices>().incoming.take();
      if (file == null || !mounted) return;
      final bytes = file.bytes;
      if (bytes == null) {
        showSnack(context, context.l10n.incomingFailed);
        return;
      }
      await importSharedFile(context, bytes);
    } finally {
      _receiving = false;
    }
  }

  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    PlanScreen(),
    ShoppingScreen(),
    RecipesScreen(),
    MoreScreen(),
  ];

  void _select(ShellTab tab) => setState(() => _index = tab.index);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ShellNavigation(
      select: _select,
      child: Scaffold(
        body: Column(
          children: <Widget>[
            Expanded(
              // Nicht sichtbare Tabs bleiben im Baum; ihre Hero-Widgets (z. B.
              // mehrere FABs mit Standard-Tag) dürfen bei Routenwechseln nicht
              // kollidieren.
              child: IndexedStack(
                index: _index,
                children: <Widget>[
                  for (var i = 0; i < _pages.length; i++)
                    HeroMode(enabled: i == _index, child: _pages[i]),
                ],
              ),
            ),
            const _ResumeCookingBar(),
          ],
        ),
        // Die Beschriftungen der Leiste wachsen höchstens auf 130 %, sonst
        // bricht "Wochenplan" bei sehr großer Systemschrift mitten im Wort um.
        bottomNavigationBar: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.nex.line)),
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              destinations: <NavigationDestination>[
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
                  label: l10n.navHome,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.calendar_month_outlined),
                  selectedIcon: const Icon(Icons.calendar_month),
                  label: l10n.navPlan,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.shopping_basket_outlined),
                  selectedIcon: const Icon(Icons.shopping_basket),
                  label: l10n.navShopping,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.menu_book_outlined),
                  selectedIcon: const Icon(Icons.menu_book),
                  label: l10n.navRecipes,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.more_horiz),
                  selectedIcon: const Icon(Icons.more_horiz),
                  label: l10n.navMore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResumeCookingBar extends StatelessWidget {
  const _ResumeCookingBar();

  @override
  Widget build(BuildContext context) {
    final cooking = context.watch<CookingController>();
    final recipe = cooking.recipe;
    if (!cooking.isActive || recipe == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final alerts = cooking.pendingAlerts.length;
    return Material(
      color: alerts > 0 ? scheme.errorContainer : scheme.secondaryContainer,
      child: SafeArea(
        top: false,
        bottom: false,
        child: ListTile(
          key: const ValueKey<String>('resume-cooking'),
          leading: Icon(
            alerts > 0 ? Icons.alarm_on : Icons.restaurant,
            color: alerts > 0
                ? scheme.onErrorContainer
                : scheme.onSecondaryContainer,
          ),
          title: Text(
            l10n.shellResumeCooking,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: alerts > 0
                  ? scheme.onErrorContainer
                  : scheme.onSecondaryContainer,
            ),
          ),
          subtitle: Text(
            l10n.shellResumeCookingSubtitle(
              recipe.name,
              cooking.stepIndex + 1,
              cooking.stepCount,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: alerts > 0
                  ? scheme.onErrorContainer
                  : scheme.onSecondaryContainer,
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openCookingScreen(context),
        ),
      ),
    );
  }
}
