import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/week.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/nex_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/shopping_controller.dart';
import '../plan/week_suggestion_screen.dart';
import '../shopping/shopping_mode_screen.dart';

/// Kopf der Startseite: worum es hier vor allem geht, die Woche planen und
/// danach einkaufen, mit Kennzahlen und je einem Knopf.
class HomeHero extends StatelessWidget {
  const HomeHero({super.key});

  /// Am Wochenende wird die nächste Woche geplant.
  static DateTime weekToPlan(DateTime today) =>
      today.weekday >= DateTime.saturday ? addDays(today, 7) : today;

  Future<void> _suggest(BuildContext context) {
    final plan = context.read<PlanController>();
    plan.goToWeekOf(weekToPlan(plan.today));
    return openWeekSuggestion(context);
  }

  void _shop(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ShoppingModeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nex = context.nex;
    final plan = context.watch<PlanController>();
    final shopping = context.watch<ShoppingController>();
    final slots = context.read<CatalogController>().slots.length;
    final start = startOfWeek(plan.today);
    final planned = <String>{
      for (final e in plan.entries)
        if (!e.date.isBefore(start) && !e.date.isAfter(endOfWeek(start)))
          '${dateKey(e.date)}|${e.slotId}',
    }.length;
    return PanelCard(
      key: const ValueKey<String>('home-hero'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PromptLine(l10n.homeHeroCommand),
          const SizedBox(height: 10),
          AccentHeadline(
            parts: <(String, Color?)>[
              (l10n.homeHeroPlan, nex.ki),
              (' & ', null),
              (l10n.homeHeroShop, nex.sec),
              ('.', null),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: <Widget>[
              StatBlock(
                label: l10n.homeStatMeals,
                value: '$planned/${7 * slots}',
              ),
              StatBlock(
                label: l10n.homeStatShopping,
                value: l10n.homeStatOpen(shopping.result.openCount),
              ),
              StatBlock(
                label: l10n.homeStatPantry,
                value: '${shopping.pantry.length}',
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const ValueKey<String>('home-suggest'),
            onPressed: () => _suggest(context),
            icon: const Icon(Icons.auto_awesome_outlined),
            label: Text(l10n.planSuggestButton),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const ValueKey<String>('home-shop'),
            onPressed: () => _shop(context),
            icon: const Icon(Icons.shopping_cart_checkout),
            label: Text(l10n.shoppingStartMode),
          ),
        ],
      ),
    );
  }
}
