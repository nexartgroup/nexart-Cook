import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../core/week.dart';
import '../../domain/models/household.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/units/quantity.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/image_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/household_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import 'drag_auto_scroller.dart';
import 'plan_actions.dart';
import 'plan_formatting.dart';
import 'plan_view_models.dart';
import 'plan_widgets.dart';
import 'slot_editor_sheet.dart';

/// Tageskarte des Wochenplans: Wochentag, Datum und die drei Mahlzeiten.
///
/// Baut nur neu, wenn sich Inhalt oder Hinweise dieses Tages ändern.
class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.day,
    required this.picker,
    required this.scroller,
  });

  final DateTime day;
  final RecipePicker picker;
  final DragAutoScroller scroller;

  @override
  Widget build(BuildContext context) {
    final recipes = context.read<RecipeController>();
    final catalog = context.read<CatalogController>();
    return Selector<PlanController, DayView>(
      selector: (context, plan) => DayView.build(
        plan: plan,
        recipes: recipes,
        catalog: catalog,
        day: day,
      ),
      builder: (context, view, _) =>
          _DayCardBody(view: view, picker: picker, scroller: scroller),
    );
  }
}

class _DayCardBody extends StatelessWidget {
  const _DayCardBody({
    required this.view,
    required this.picker,
    required this.scroller,
  });

  final DayView view;
  final RecipePicker picker;
  final DragAutoScroller scroller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final format = PlanFormat.of(context);
    final theme = Theme.of(context);
    final nex = context.nex;
    final catalog = context.read<CatalogController>();
    final dayLong = format.dayLong(view.date);
    final headerLabel = view.isToday
        ? '$dayLong, ${l10n.commonToday}'
        : dayLong;
    return PanelCard(
      key: ValueKey<String>('day-card-${dateKey(view.date)}'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 6),
      tone: view.isToday ? PanelTone.accent : PanelTone.plain,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            container: true,
            header: true,
            label: headerLabel,
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4, right: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    format.weekdayName(view.date),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    format.dayShort(view.date),
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (view.isToday) const _TodayBadge(),
                ],
              ),
            ),
          ),
          for (var i = 0; i < view.slots.length; i++) ...<Widget>[
            if (i > 0) Divider(height: 1, color: nex.line),
            _SlotBlock(
              date: view.date,
              slot: catalog.slotById(view.slots[i].slotId),
              view: view.slots[i],
              picker: picker,
              scroller: scroller,
            ),
          ],
        ],
      ),
    );
  }
}

/// "Heute" mit Symbol und Text (nicht nur über Farbe hervorgehoben).
class _TodayBadge extends StatelessWidget {
  const _TodayBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.today, size: 14, color: scheme.onPrimary),
            const SizedBox(width: 4),
            Text(
              context.l10n.commonToday,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zieh-Nutzlast: nur die ID des Eintrags.
class _EntryDrag {
  const _EntryDrag(this.entryId);

  final String entryId;
}

class _SlotBlock extends StatelessWidget {
  const _SlotBlock({
    required this.date,
    required this.slot,
    required this.view,
    required this.picker,
    required this.scroller,
  });

  final DateTime date;
  final MealSlot slot;
  final SlotView view;
  final RecipePicker picker;
  final DragAutoScroller scroller;

  Future<void> _drop(BuildContext context, String entryId) async {
    final plan = context.read<PlanController>();
    final format = PlanFormat.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final slotName = slot.names.resolve(format.languageCode);
    try {
      await plan.moveEntry(entryId, date: date, slotId: slot.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              format.l10n.planEntryMovedSnack(format.dayLong(date), slotName),
            ),
          ),
        );
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final format = PlanFormat.of(context);
    final scheme = Theme.of(context).colorScheme;
    final plan = context.read<PlanController>();
    final slotName = slot.names.resolve(format.languageCode);
    final dayLong = format.dayLong(date);
    return DragTarget<_EntryDrag>(
      onWillAcceptWithDetails: (details) {
        final entry = plan.entryById(details.data.entryId);
        return entry != null &&
            !(isSameDay(entry.date, date) && entry.slotId == slot.id);
      },
      onAcceptWithDetails: (details) => _drop(context, details.data.entryId),
      builder: (context, candidates, rejected) {
        final hovering = candidates.isNotEmpty;
        final Widget content = view.entries.isEmpty
            ? _EmptySlotRow(
                date: date,
                slotId: slot.id,
                slotName: slotName,
                semanticsLabel: l10n.planSlotEmptySemantics(dayLong, slotName),
                onAdd: () => addRecipeToSlot(
                  context,
                  date: date,
                  slotId: slot.id,
                  picker: picker,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _OccupiedSlotHeader(
                    slotName: slotName,
                    onAdd: () => addRecipeToSlot(
                      context,
                      date: date,
                      slotId: slot.id,
                      picker: picker,
                    ),
                  ),
                  for (final entryView in view.entries)
                    _EntryTile(
                      key: ValueKey<String>('entry-${entryView.entry.id}'),
                      view: entryView,
                      slotName: slotName,
                      dayLabel: dayLong,
                      picker: picker,
                      scroller: scroller,
                    ),
                ],
              );
        if (!hovering) return content;
        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: scheme.primary, width: 2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              content,
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.move_down, size: 18, color: scheme.primary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.planDropHere,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Leerer Slot: Mahlzeitenname und "+ hinzufügen" als große Tippfläche.
class _EmptySlotRow extends StatelessWidget {
  const _EmptySlotRow({
    required this.date,
    required this.slotId,
    required this.slotName,
    required this.semanticsLabel,
    required this.onAdd,
  });

  final DateTime date;
  final String slotId;
  final String slotName;
  final String semanticsLabel;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      button: true,
      label: semanticsLabel,
      hint: l10n.planSlotEmptyHint,
      excludeSemantics: true,
      onTap: onAdd,
      child: InkWell(
        key: ValueKey<String>('slot-add-${dateKey(date)}-$slotId'),
        onTap: onAdd,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    slotName,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.add, size: 20, color: theme.colorScheme.secondary),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    l10n.planSlotAdd,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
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

class _OccupiedSlotHeader extends StatelessWidget {
  const _OccupiedSlotHeader({required this.slotName, required this.onAdd});

  final String slotName;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              slotName,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: context.l10n.planSlotAddAnotherTooltip(slotName),
          icon: Icon(Icons.add, color: theme.colorScheme.secondary),
          onPressed: onAdd,
        ),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    super.key,
    required this.view,
    required this.slotName,
    required this.dayLabel,
    required this.picker,
    required this.scroller,
  });

  final EntryView view;
  final String slotName;
  final String dayLabel;
  final RecipePicker picker;
  final DragAutoScroller scroller;

  void _edit(BuildContext context) => showSlotEditor(
    context,
    date: view.entry.date,
    slotId: view.entry.slotId,
    picker: picker,
  );

  @override
  Widget build(BuildContext context) {
    final entry = view.entry;
    final l10n = context.l10n;
    final format = PlanFormat.of(context);
    final theme = Theme.of(context);
    final persons = context.select<HouseholdController, List<Person>>(
      (h) => h.persons,
    );
    final people = <Person>[
      for (final id in entry.personIds)
        for (final p in persons)
          if (p.id == id) p,
    ];
    final name = view.recipeName ?? l10n.planRecipeMissing;
    final quantity = context.quantityText(
      Quantity(entry.quantity, view.unitId),
    );
    final hint = view.hint;

    final label = StringBuffer(
      l10n.planEntrySemantics(dayLabel, slotName, name, quantity),
    );
    if (people.isNotEmpty) {
      label.write(
        ' ${l10n.planEntryForPersons(format.names(<String>[for (final p in people) p.name]))}',
      );
    }
    if (hint != null) label.write(', ${StockHintLabel.textFor(hint, context)}');

    final tile = InkWell(
      onTap: () => _edit(context),
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                name,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Wrap(
                spacing: 10,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(quantity, style: theme.textTheme.bodyMedium),
                  if (people.isNotEmpty) _AvatarRow(people: people),
                  if (hint != null) StockHintLabel(hint),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      button: true,
      label: label.toString(),
      hint: l10n.planEntryEditHint,
      excludeSemantics: true,
      onTap: () => _edit(context),
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        CustomSemanticsAction(label: l10n.planActionMove): () =>
            moveEntryWithDialog(context, entry),
        CustomSemanticsAction(label: l10n.actionDelete): () =>
            deleteEntryWithUndo(context, entry),
      },
      child: LongPressDraggable<_EntryDrag>(
        data: _EntryDrag(entry.id),
        maxSimultaneousDrags: 1,
        onDragUpdate: (details) => scroller.update(details.globalPosition),
        onDragEnd: (_) => scroller.stop(),
        feedback: _DragFeedback(name: name, quantity: quantity),
        childWhenDragging: Opacity(opacity: 0.35, child: tile),
        child: tile,
      ),
    );
  }
}

/// Karte, die beim Ziehen unter dem Finger bleibt (ohne Animation).
class _DragFeedback extends StatelessWidget {
  const _DragFeedback({required this.name, required this.quantity});

  final String name;
  final String quantity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(12),
      color: context.nex.raised,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                  decoration: TextDecoration.none,
                ),
              ),
              Text(
                quantity,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kleine Avatare der Personen (höchstens vier, dann "+N").
class _AvatarRow extends StatelessWidget {
  const _AvatarRow({required this.people});

  final List<Person> people;

  static const int _maxShown = 4;

  @override
  Widget build(BuildContext context) {
    final shown = people.take(_maxShown).toList();
    final extra = people.length - shown.length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final person in shown)
          Padding(
            padding: const EdgeInsets.only(right: 3),
            child: PersonAvatar(person: person, radius: 11),
          ),
        if (extra > 0)
          Text('+$extra', style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}
