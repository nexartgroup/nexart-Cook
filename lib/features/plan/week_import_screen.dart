import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/week.dart';
import '../../domain/backup/backup_data.dart';
import '../../domain/exchange/recipe_exchange.dart';
import '../../domain/exchange/week_exchange.dart';
import '../../domain/exchange/week_import.dart';
import '../../domain/models/meal_plan.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/household_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import 'plan_formatting.dart';

/// Vorschau einer geteilten Woche: Zielwoche wählen, ersetzen oder dazulegen,
/// übernehmen. Liefert über `Navigator.pop` die Zahl der Mahlzeiten.
class WeekImportScreen extends StatefulWidget {
  const WeekImportScreen({super.key, required this.week});

  final SharedWeek week;

  @override
  State<WeekImportScreen> createState() => _WeekImportScreenState();
}

class _WeekImportScreenState extends State<WeekImportScreen> {
  late DateTime _target;
  late final List<DateTime> _targets;
  bool _replace = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final current = context.read<PlanController>().currentWeekStart;
    final shared = widget.week.weekStart;
    final upcoming = !shared.isBefore(current);
    _targets = <DateTime>{
      current,
      addWeeks(current, 1),
      if (upcoming) shared,
    }.toList()..sort();
    _target = upcoming ? shared : current;
  }

  WeekImportPlan _plan(BuildContext context) => const WeekImporter().plan(
    week: widget.week,
    targetWeek: _target,
    library: context.watch<RecipeController>().recipes,
    existing: context.watch<PlanController>().entries,
    persons: context.watch<HouseholdController>().persons,
    slotIds: <String>{
      for (final s in context.read<CatalogController>().slots) s.id,
    },
    replace: _replace,
  );

  Future<void> _apply(WeekImportPlan plan) async {
    final recipes = context.read<RecipeController>();
    final planner = context.read<PlanController>();
    setState(() => _saving = true);
    try {
      if (plan.newRecipes.isNotEmpty) {
        final imageIds = <String?>{
          for (final r in plan.newRecipes) r.recipe.imageId,
        };
        await recipes.importExchange(
          ExchangeParseResult(
            recipes: plan.newRecipes,
            rejected: const <RejectedRecipe>[],
            images: <BackupImage>[
              for (final i in widget.week.images)
                if (imageIds.contains(i.id)) i,
            ],
            variant: ExchangeVariant.complete,
          ),
        );
      }
      await planner.applyShared(
        add: <PlannedMealEntry>[for (final m in plan.meals) m.entry],
        remove: plan.removeEntryIds,
      );
      planner.goToWeekOf(_target);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, errorMessage(context, e));
      return;
    }
    if (mounted) Navigator.pop(context, plan.meals.length);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final format = PlanFormat.of(context);
    final catalog = context.read<CatalogController>();
    final currentWeek = context.read<PlanController>().currentWeekStart;
    final plan = _plan(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.35,
    );
    DateTime? day;
    final meals = <Widget>[];
    for (final m in plan.meals) {
      if (day == null || !isSameDay(day, m.entry.date)) {
        day = m.entry.date;
        meals.add(
          SectionTitle(
            format.dayLong(m.entry.date),
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          ),
        );
      }
      meals.add(
        PanelCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                catalog
                    .slotById(m.entry.slotId)
                    .names
                    .resolve(format.languageCode)
                    .toUpperCase(),
                style: context.metaStyle,
              ),
              const SizedBox(height: 2),
              Text(m.recipe.name, style: theme.textTheme.titleMedium),
              if (m.isNew) ...<Widget>[
                const SizedBox(height: 4),
                TagChip(l10n.weekImportNew, color: context.nex.ki),
              ],
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.weekImportTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: <Widget>[
            Text(
              l10n.weekImportFrom(format.weekLabel(widget.week.weekStart)),
              style: context.metaStyle,
            ),
            const SizedBox(height: 12),
            Text(l10n.weekImportTarget, style: theme.textTheme.labelLarge),
            RadioGroup<DateTime>(
              groupValue: _target,
              onChanged: (value) {
                if (value != null && !_saving) setState(() => _target = value);
              },
              child: Column(
                children: <Widget>[
                  for (final t in _targets)
                    RadioListTile<DateTime>(
                      key: ValueKey<String>('week-target-${dateKey(t)}'),
                      contentPadding: EdgeInsets.zero,
                      value: t,
                      title: Text(
                        format.relativeWeek(weeksBetween(currentWeek, t)),
                      ),
                      subtitle: Text(format.weekLabel(t)),
                    ),
                ],
              ),
            ),
            SwitchListTile(
              key: const ValueKey<String>('week-import-replace'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.weekImportReplace),
              subtitle: Text(l10n.weekImportReplaceHint),
              value: _replace,
              onChanged: _saving ? null : (v) => setState(() => _replace = v),
            ),
            if (plan.alreadyPlanned > 0)
              Text(l10n.weekImportAlready(plan.alreadyPlanned), style: muted),
            if (plan.unreadable > 0)
              Text(l10n.weekImportUnreadable(plan.unreadable), style: muted),
            if (plan.meals.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: NoticeBox(
                  message: l10n.weekImportEmpty,
                  icon: Icons.event_busy_outlined,
                ),
              ),
            ...meals,
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            key: const ValueKey<String>('week-import-apply'),
            onPressed: _saving || plan.meals.isEmpty
                ? null
                : () => unawaited(_apply(plan)),
            icon: const Icon(Icons.event_available_outlined),
            label: Text(l10n.weekImportApply(plan.meals.length)),
          ),
        ),
      ),
    );
  }
}
