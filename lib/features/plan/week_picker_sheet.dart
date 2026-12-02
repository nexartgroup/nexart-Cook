import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/week.dart';
import '../../shared/formatting.dart';
import '../../state/catalog_controller.dart';
import '../../state/plan_controller.dart';
import 'plan_actions.dart';
import 'plan_formatting.dart';

/// Direkte Wochenwahl: Liste der Wochen (vergangene, aktuelle, künftige) und
/// ein Kalender für ein beliebiges Datum. Wechselt die angezeigte Woche des
/// Wochenplans.
Future<void> showWeekPicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    sheetAnimationStyle: sheetAnimation(context),
    builder: (context) => const _WeekPickerSheet(),
  );
}

class _WeekPickerSheet extends StatefulWidget {
  const _WeekPickerSheet();

  @override
  State<_WeekPickerSheet> createState() => _WeekPickerSheetState();
}

class _WeekPickerSheetState extends State<_WeekPickerSheet> {
  /// Wochen vor und nach der aktuellen Woche, die in der Liste stehen.
  static const int _weeksBefore = 8;
  static const int _weeksAfter = 52;
  static const double _baseExtent = 80;

  ScrollController? _scroll;

  /// Zeilenhöhe; wächst mit der Textgröße, damit nichts abgeschnitten wird.
  double _itemExtent(BuildContext context) =>
      _baseExtent * MediaQuery.textScalerOf(context).scale(16) / 16;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final plan = context.read<PlanController>();
    final picked = await showDatePicker(
      context: context,
      initialDate: plan.weekStart,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: context.l10n.planDatePickerHelp,
    );
    if (picked == null || !mounted) return;
    plan.goToWeekOf(picked);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final format = PlanFormat.of(context);
    final plan = context.read<PlanController>();
    final slotsPerWeek = 7 * context.read<CatalogController>().slots.length;
    final currentStart = plan.currentWeekStart;
    final selectedStart = plan.weekStart;
    final extent = _itemExtent(context);
    final selectedIndex = (plan.weekOffset + _weeksBefore).clamp(
      0,
      _weeksBefore + _weeksAfter,
    );
    _scroll ??= ScrollController(
      initialScrollOffset: (selectedIndex - 1).clamp(0, 1 << 20) * extent,
    );

    // Geplante Mahlzeiten je Woche in einem Durchlauf zählen.
    final planned = <String, Set<String>>{};
    for (final e in plan.entries) {
      planned
          .putIfAbsent(dateKey(startOfWeek(e.date)), () => <String>{})
          .add('${dateKey(e.date)}|${e.slotId}');
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Semantics(
            header: true,
            child: Text(
              l10n.planWeekPickerTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey<String>('week-picker-calendar'),
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(l10n.planWeekPickerCalendar),
            ),
          ),
        ),
        const Divider(),
        Flexible(
          child: ListView.builder(
            controller: _scroll,
            itemExtent: extent,
            itemCount: _weeksBefore + _weeksAfter + 1,
            itemBuilder: (context, index) {
              final start = addWeeks(currentStart, index - _weeksBefore);
              final isSelected = isSameDay(start, selectedStart);
              final count = planned[dateKey(start)]?.length ?? 0;
              final relative = format.relativeWeek(index - _weeksBefore);
              final label = format.weekLabel(start);
              final summary = l10n.planWeekPickerSummary(count, slotsPerWeek);
              return Semantics(
                button: true,
                selected: isSelected,
                label: '$label, $relative, $summary',
                excludeSemantics: true,
                onTap: () => _select(start),
                child: ListTile(
                  key: ValueKey<String>('week-item-${dateKey(start)}'),
                  selected: isSelected,
                  selectedTileColor: theme.colorScheme.secondaryContainer,
                  selectedColor: theme.colorScheme.onSecondaryContainer,
                  title: Text(label),
                  subtitle: Text('$relative · $summary', maxLines: 2),
                  trailing: isSelected ? const Icon(Icons.check) : null,
                  onTap: () => _select(start),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _select(DateTime weekStart) {
    context.read<PlanController>().goToWeekOf(weekStart);
    Navigator.pop(context);
  }
}
