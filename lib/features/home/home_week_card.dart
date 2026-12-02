import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/week.dart';
import '../../domain/models/meal_plan.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/plan_controller.dart';
import 'shell_navigation.dart';

/// Wochenübersicht der laufenden Woche (Montag bis Sonntag) mit Mahlzeiten je Tag.
class HomeWeekCard extends StatelessWidget {
  const HomeWeekCard({super.key, required this.plan, required this.catalog});

  final PlanController plan;
  final CatalogController catalog;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.languageCode;
    final today = plan.today;
    final start = startOfWeek(today);
    final days = weekDays(start);
    final weekEntries = <PlannedMealEntry>[
      for (final e in plan.entries)
        if (!e.date.isBefore(start) && !e.date.isAfter(endOfWeek(start))) e,
    ];
    final planned = <String>{
      for (final e in weekEntries) '${dateKey(e.date)}|${e.slotId}',
    }.length;
    final total = days.length * catalog.slots.length;
    return Padding(
      padding: EdgeInsets.zero,
      child: PanelCard(
        key: const ValueKey<String>('home-week'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.homeWeekTitle(isoWeekNumber(start)),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              l10n.homeWeekProgress(planned, total),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final day in days)
                  Expanded(
                    child: _DayCell(
                      day: day,
                      isToday: isSameDay(day, today),
                      count: weekEntries
                          .where((e) => isSameDay(e.date, day))
                          .length,
                      slots: <bool>[
                        for (final slot in catalog.slots)
                          weekEntries.any(
                            (e) =>
                                isSameDay(e.date, day) && e.slotId == slot.id,
                          ),
                      ],
                      label: DateFormat.E(lang).format(day),
                      semantic: l10n.homeDaySemantics(
                        DateFormat.EEEE(lang).format(day),
                        weekEntries.where((e) => isSameDay(e.date, day)).length,
                      ),
                      onTap: () {
                        plan.goToWeekOf(day);
                        ShellNavigation.go(context, ShellTab.plan);
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.homeSlotsLegend, style: context.metaStyle),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.count,
    required this.slots,
    required this.label,
    required this.semantic,
    required this.onTap,
  });

  final DateTime day;
  final bool isToday;
  final int count;

  /// Je Mahlzeit, ob etwas geplant ist.
  final List<bool> slots;
  final String label;
  final String semantic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      label: semantic,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: isToday ? scheme.primaryContainer : null,
              border: Border.all(
                color: isToday ? scheme.primary : context.nex.line,
                width: isToday ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(label, style: theme.textTheme.labelSmall),
                Text(
                  '${day.day}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                // Balken je Mahlzeit: gefüllt heißt geplant.
                for (var i = 0; i < slots.length; i++)
                  Container(
                    height: 4,
                    margin: const EdgeInsets.fromLTRB(8, 2, 8, 0),
                    decoration: BoxDecoration(
                      color: slots[i]
                          ? <Color>[
                              context.nex.warn,
                              context.nex.ki,
                              context.nex.dsn,
                            ][i % 3]
                          : context.nex.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
