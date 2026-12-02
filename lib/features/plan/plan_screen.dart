import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/week.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/plan_controller.dart';
import '../recipes/recipe_file_import.dart';
import '../recipes/recipe_picker.dart';
import 'drag_auto_scroller.dart';
import 'plan_actions.dart';
import 'plan_day_card.dart';
import 'plan_formatting.dart';
import 'week_picker_sheet.dart';
import 'week_share.dart';
import 'week_suggestion_screen.dart';

/// Wochenplan (Montag bis Sonntag): Wochenwechsel, sieben Tageskarten mit je
/// drei Mahlzeiten, Slot-Editor, Drag & Drop und Kopieren in die Folgewoche.
class PlanScreen extends StatefulWidget {
  /// [recipePicker] ist die Rezeptauswahl für leere Slots; Tests können eine
  /// Attrappe einsetzen.
  const PlanScreen({super.key, this.recipePicker = pickRecipe});

  final RecipePicker recipePicker;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _listKey = GlobalKey();
  final GlobalKey _todayKey = GlobalKey();
  late final DragAutoScroller _scroller = DragAutoScroller(
    controller: _scroll,
    areaKey: _listKey,
  );
  late final PlanController _plan;
  late DateTime _shownWeek;
  bool _scrollToToday = true;

  @override
  void initState() {
    super.initState();
    _plan = context.read<PlanController>();
    _shownWeek = _plan.weekStart;
    _plan.addListener(_onPlanChanged);
  }

  @override
  void dispose() {
    _plan.removeListener(_onPlanChanged);
    _scroller.stop();
    _scroll.dispose();
    super.dispose();
  }

  /// Wechselt die Woche, beginnt die Liste sofort oben (noch vor dem Neuaufbau,
  /// damit kein Bild mit altem Scrollstand entsteht). Die aktuelle Woche mit
  /// Einträgen springt anschließend zum heutigen Tag.
  void _onPlanChanged() {
    if (isSameDay(_shownWeek, _plan.weekStart)) return;
    _shownWeek = _plan.weekStart;
    _scrollToToday = true;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _positionAtToday() {
    if (!_scrollToToday) return;
    _scrollToToday = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final todayContext = _todayKey.currentContext;
      if (_plan.isCurrentWeek &&
          _plan.weekEntries.isNotEmpty &&
          todayContext != null) {
        Scrollable.ensureVisible(todayContext, duration: Duration.zero);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final weekStart = context.select<PlanController, DateTime>(
      (p) => p.weekStart,
    );
    final today = context.select<PlanController, DateTime>((p) => p.today);
    _positionAtToday();
    final days = weekDays(weekStart);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navPlan),
        actions: <Widget>[
          const _TodayAction(),
          _PlanMenu(
            onCopy: () => _copyWeek(context),
            onShare: () => unawaited(shareWeek(context)),
            onImport: () => unawaited(importRecipeFile(context)),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          const _WeekHeader(),
          Expanded(
            child: ListView.builder(
              key: _listKey,
              controller: _scroll,
              // Nur sieben Karten: alle bleiben gebaut, damit Ziehen über weite
              // Strecken und der Sprung zu "heute" nie ein Element verlieren.
              cacheExtent: 4000,
              padding: const EdgeInsets.only(top: 4, bottom: 24),
              itemCount: days.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) return const _PlanNotices();
                final day = days[index - 1];
                return DayCard(
                  key: isSameDay(day, today)
                      ? _todayKey
                      : ValueKey<String>('day-${dateKey(day)}'),
                  day: day,
                  picker: widget.recipePicker,
                  scroller: _scroller,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// "Woche in nächste Woche kopieren" mit Bestätigung und SnackBar.
  Future<void> _copyWeek(BuildContext context) async {
    final plan = context.read<PlanController>();
    final format = PlanFormat.of(context);
    final l10n = format.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final count = plan.weekEntries.length;
    if (count == 0) {
      showSnack(context, l10n.planCopyNothing);
      return;
    }
    final nextStart = addWeeks(plan.weekStart, 1);
    final confirmed = await confirmDialog(
      context,
      title: l10n.planCopyConfirmTitle,
      message: l10n.planCopyConfirmMessage(
        count,
        format.weekRange(plan.weekStart),
        format.weekRange(nextStart),
      ),
      confirmLabel: l10n.actionCopy,
    );
    if (!confirmed || !context.mounted) return;
    try {
      final copied = await plan.copyWeekToNext();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            persist: false,
            duration: const Duration(seconds: 8),
            content: Text(l10n.planCopiedSnack(copied)),
            action: SnackBarAction(
              label: l10n.planCopiedShow,
              onPressed: () => plan.goToWeekOf(nextStart),
            ),
          ),
        );
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }
}

/// "Heute"-Knopf in der Titelleiste; nur sichtbar, wenn eine andere Woche
/// angezeigt wird.
class _TodayAction extends StatelessWidget {
  const _TodayAction();

  @override
  Widget build(BuildContext context) {
    final isCurrent = context.select<PlanController, bool>(
      (p) => p.isCurrentWeek,
    );
    if (isCurrent) return const SizedBox.shrink();
    return TextButton.icon(
      key: const ValueKey<String>('plan-today'),
      onPressed: context.read<PlanController>().goToToday,
      icon: const Icon(Icons.today),
      label: Text(context.l10n.commonToday),
    );
  }
}

class _PlanMenu extends StatelessWidget {
  const _PlanMenu({
    required this.onCopy,
    required this.onShare,
    required this.onImport,
  });

  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onImport;

  static PopupMenuItem<VoidCallback> _item(
    String key,
    IconData icon,
    VoidCallback value,
    String Function(AppLocalizations) label,
    BuildContext context,
  ) => PopupMenuItem<VoidCallback>(
    key: ValueKey<String>(key),
    value: value,
    child: Row(
      children: <Widget>[
        Icon(icon),
        const SizedBox(width: 12),
        Flexible(child: Text(label(context.l10n))),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      key: const ValueKey<String>('plan-menu'),
      tooltip: context.l10n.actionMore,
      onSelected: (action) => action(),
      itemBuilder: (context) => <PopupMenuEntry<VoidCallback>>[
        _item('plan-menu-copy', Icons.copy_all_outlined, onCopy, (l) {
          return l.planMenuCopyWeek;
        }, context),
        _item('plan-menu-share', Icons.ios_share, onShare, (l) {
          return l.planMenuShareWeek;
        }, context),
        _item('plan-menu-import', Icons.file_open_outlined, onImport, (l) {
          return l.planMenuImportWeek;
        }, context),
      ],
    );
  }
}

/// Wochenkopf: zurück/vor, Wochenwahl per Tippen auf den Titel und die
/// Übersicht "x von 21 Mahlzeiten geplant".
class _WeekHeader extends StatelessWidget {
  const _WeekHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final format = PlanFormat.of(context);
    final plan = context.read<PlanController>();
    final weekStart = context.select<PlanController, DateTime>(
      (p) => p.weekStart,
    );
    final offset = context.select<PlanController, int>((p) => p.weekOffset);
    final planned = context.select<PlanController, int>(
      (p) => p.plannedSlotCount,
    );
    final total = 7 * context.read<CatalogController>().slots.length;
    final label = format.weekLabel(weekStart);
    final relative = format.relativeWeek(offset);
    final summary = l10n.planSummary(planned, total);
    return Material(
      color: theme.colorScheme.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: theme.dividerTheme.color ?? theme.dividerColor,
            ),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  key: const ValueKey<String>('plan-previous-week'),
                  tooltip: l10n.planPreviousWeekTooltip,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: plan.previousWeek,
                ),
                Expanded(
                  child: Semantics(
                    container: true,
                    button: true,
                    label: '$label, $relative',
                    hint: l10n.planPickWeekHint,
                    excludeSemantics: true,
                    onTap: () => showWeekPicker(context),
                    child: InkWell(
                      key: const ValueKey<String>('plan-week-title'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => showWeekPicker(context),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(
                                label,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium,
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Icon(
                                    Icons.expand_more,
                                    size: 18,
                                    color: theme.colorScheme.secondary,
                                  ),
                                  const SizedBox(width: 2),
                                  Flexible(
                                    child: Text(
                                      relative,
                                      textAlign: TextAlign.center,
                                      key: const ValueKey<String>(
                                        'plan-week-relative',
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme.colorScheme.secondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('plan-next-week'),
                  tooltip: l10n.planNextWeekTooltip,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: plan.nextWeek,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Semantics(
                container: true,
                label: summary,
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      summary,
                      key: const ValueKey<String>('plan-summary'),
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: total == 0 ? 0 : planned / total,
                        minHeight: 4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hinweise am Listenanfang: andere als die aktuelle Woche, leere Woche.
class _PlanNotices extends StatelessWidget {
  const _PlanNotices();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final format = PlanFormat.of(context);
    final isCurrent = context.select<PlanController, bool>(
      (p) => p.isCurrentWeek,
    );
    final offset = context.select<PlanController, int>((p) => p.weekOffset);
    final weekEmpty = context.select<PlanController, bool>(
      (p) => p.weekEntries.isEmpty,
    );
    final planEmpty = context.select<PlanController, bool>(
      (p) => p.entries.isEmpty,
    );
    final past = context.select<PlanController, bool>(
      (p) => p.weekEnd.isBefore(p.today),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (!isCurrent)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.info_outline,
                          size: 22,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.planNotCurrentHint(
                              format.relativeWeek(offset),
                            ),
                            key: const ValueKey<String>(
                              'plan-not-current-hint',
                            ),
                            style: TextStyle(
                              color: theme.colorScheme.onSecondaryContainer,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        key: const ValueKey<String>('plan-go-current'),
                        onPressed: context.read<PlanController>().goToToday,
                        icon: const Icon(Icons.today),
                        label: Text(l10n.planGoToCurrentWeek),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (weekEmpty)
          PanelCard(
            key: const ValueKey<String>('plan-empty'),
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(
                    Icons.edit_calendar_outlined,
                    size: 40,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  planEmpty ? l10n.planEmptyPlanTitle : l10n.planEmptyWeekTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  planEmpty
                      ? l10n.planEmptyPlanMessage
                      : l10n.planEmptyWeekMessage,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        if (!past)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
            child: FilledButton.tonalIcon(
              key: const ValueKey<String>('plan-suggest'),
              onPressed: () => openWeekSuggestion(context),
              icon: const Icon(Icons.auto_awesome_outlined),
              label: Text(l10n.planSuggestButton),
            ),
          ),
      ],
    );
  }
}
