import 'package:flutter/material.dart';

import '../../core/week.dart';
import '../../domain/models/household.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/planning/stock_planner.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/image_widgets.dart';
import 'plan_formatting.dart';

/// Wie ein geplanter Eintrag den Vorrat berührt.
enum StockHint { fromStock, partial, buy }

/// Leitet den Hinweis aus der Bestandsfortschreibung ab (`null`, wenn das
/// Rezept unbekannt ist).
StockHint? stockHintFor(EntryConsumption? consumption) {
  if (consumption == null) return null;
  if (!consumption.needsPurchase) return StockHint.fromStock;
  if (consumption.unitsFromStock > 1e-9) return StockHint.partial;
  return StockHint.buy;
}

/// Hinweis "aus Vorrat" / "neu einkaufen" mit Symbol UND Text (nie nur Farbe).
class StockHintLabel extends StatelessWidget {
  const StockHintLabel(this.hint, {super.key});

  final StockHint hint;

  static String textFor(StockHint hint, BuildContext context) {
    final l10n = context.l10n;
    return switch (hint) {
      StockHint.fromStock => l10n.planHintFromStock,
      StockHint.partial => l10n.planHintPartial,
      StockHint.buy => l10n.planHintBuy,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (IconData icon, Color color) = switch (hint) {
      StockHint.fromStock => (Icons.inventory_2_outlined, scheme.secondary),
      StockHint.partial => (Icons.inventory_outlined, scheme.secondary),
      StockHint.buy => (Icons.shopping_cart_outlined, scheme.primary),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(child: Icon(icon, size: 16, color: color)),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            textFor(hint, context),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Personen als Auswahl-Chips (Mehrfachauswahl). Inaktive Personen bleiben
/// wählbar und sind im Text als "inaktiv" gekennzeichnet.
class PersonChips extends StatelessWidget {
  const PersonChips({
    super.key,
    required this.persons,
    required this.selected,
    required this.onToggle,
  });

  final List<Person> persons;
  final Set<String> selected;
  final ValueChanged<Person> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final person in persons)
          FilterChip(
            key: ValueKey<String>('person-chip-${person.id}'),
            avatar: PersonAvatar(person: person, radius: 11),
            label: Text(
              person.active
                  ? person.name
                  : l10n.planPersonInactive(person.name),
            ),
            selected: selected.contains(person.id),
            showCheckmark: true,
            onSelected: (_) => onToggle(person),
          ),
      ],
    );
  }
}

/// Mahlzeit (Frühstück, Mittag, Abendbrot) als Einzelauswahl.
class SlotSelector extends StatelessWidget {
  const SlotSelector({
    super.key,
    required this.slots,
    required this.selectedId,
    required this.onChanged,
  });

  final List<MealSlot> slots;
  final String selectedId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final lang = context.languageCode;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final slot in slots)
          ChoiceChip(
            key: ValueKey<String>('slot-chip-${slot.id}'),
            label: Text(slot.names.resolve(lang)),
            selected: slot.id == selectedId,
            showCheckmark: true,
            onSelected: (_) => onChanged(slot.id),
          ),
      ],
    );
  }
}

/// Tagesauswahl: die sieben Tage der Woche des gewählten Datums (Montag
/// zuerst), Wochenwechsel und beliebiges Datum über den Kalender.
class DaySelector extends StatelessWidget {
  const DaySelector({
    super.key,
    required this.selected,
    required this.today,
    required this.onChanged,
  });

  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onChanged;

  static final DateTime _firstDate = DateTime(2000);
  static final DateTime _lastDate = DateTime(2100, 12, 31);

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: _firstDate,
      lastDate: _lastDate,
      helpText: context.l10n.planDatePickerHelp,
    );
    if (picked != null) onChanged(dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final format = PlanFormat.of(context);
    final weekStart = startOfWeek(selected);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(
              key: const ValueKey<String>('day-selector-previous-week'),
              tooltip: l10n.planPreviousWeekTooltip,
              icon: const Icon(Icons.chevron_left),
              onPressed: () => onChanged(addDays(selected, -7)),
            ),
            Expanded(
              child: Text(
                format.weekLabel(weekStart),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall,
              ),
            ),
            IconButton(
              key: const ValueKey<String>('day-selector-next-week'),
              tooltip: l10n.planNextWeekTooltip,
              icon: const Icon(Icons.chevron_right),
              onPressed: () => onChanged(addDays(selected, 7)),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: <Widget>[
            for (final day in weekDays(weekStart))
              Semantics(
                label: isSameDay(day, today)
                    ? '${format.dayLong(day)}, ${l10n.commonToday}'
                    : format.dayLong(day),
                button: true,
                selected: isSameDay(day, selected),
                excludeSemantics: true,
                onTap: () => onChanged(day),
                child: ChoiceChip(
                  key: ValueKey<String>('day-chip-${dateKey(day)}'),
                  avatar: isSameDay(day, today) && !isSameDay(day, selected)
                      ? const Icon(Icons.today, size: 18)
                      : null,
                  label: Text(format.dayChip(day)),
                  selected: isSameDay(day, selected),
                  showCheckmark: true,
                  onSelected: (_) => onChanged(day),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey<String>('day-selector-other-date'),
            onPressed: () => _pickDate(context),
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(l10n.planOtherDate),
          ),
        ),
      ],
    );
  }
}
