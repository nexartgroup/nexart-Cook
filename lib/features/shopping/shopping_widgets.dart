import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:intl/intl.dart';

import '../../core/week.dart';
import '../../domain/models/shopping.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/panel_card.dart';

/// Text einer Zeile für Anzeige und Teilen: `Tomaten 500 g` (ohne Menge nur
/// der Name).
String shoppingLineText(BuildContext context, ShoppingLine line) {
  final quantity = line.quantity;
  if (quantity == null) return line.name;
  final amount = context.quantityText(quantity);
  return amount.isEmpty ? line.name : '${line.name} $amount';
}

/// `5. Okt. – 11. Okt. 2026` für die Woche ab [weekStart].
String shoppingWeekRangeText(BuildContext context, DateTime weekStart) {
  final lang = context.languageCode;
  return context.l10n.shoppingWeekRange(
    DateFormat.MMMd(lang).format(weekStart),
    DateFormat.yMMMd(lang).format(endOfWeek(weekStart)),
  );
}

/// Kopfkarte mit Wochenwahl (vor/zurück, "wie Wochenplan") und Erklärung.
class ShoppingWeekCard extends StatelessWidget {
  const ShoppingWeekCard({
    super.key,
    required this.weekStart,
    required this.isCurrentWeek,
    required this.followsPlan,
    required this.onPrevious,
    required this.onNext,
    required this.onFollowPlan,
  });

  final DateTime weekStart;
  final bool isCurrentWeek;
  final bool followsPlan;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onFollowPlan;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final weekLabel = l10n.shoppingWeekLabel(isoWeekNumber(weekStart));
    final range = shoppingWeekRangeText(context, weekStart);
    return PanelCard(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                tooltip: l10n.shoppingWeekPrevious,
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Semantics(
                  container: true,
                  header: true,
                  label: '$weekLabel, $range',
                  excludeSemantics: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        weekLabel,
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        range,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (isCurrentWeek)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.today,
                                size: 16,
                                color: scheme.secondary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  l10n.shoppingWeekCurrent,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.secondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.shoppingWeekNext,
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.center,
              child: FilterChip(
                label: Text(l10n.shoppingWeekFollowPlan),
                avatar: const Icon(Icons.sync, size: 18),
                showCheckmark: true,
                selected: followsPlan,
                onSelected: (_) => onFollowPlan(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.shoppingWeekInfo,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Fortschritt "x von y erledigt" mit Balken.
class ShoppingProgress extends StatelessWidget {
  const ShoppingProgress({super.key, required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final allDone = total > 0 && done >= total;
    final text = l10n.shoppingProgress(done, total);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      child: Semantics(
        container: true,
        label: allDone ? '$text, ${l10n.shoppingProgressAllDone}' : text,
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (allDone) ...<Widget>[
                  Icon(Icons.check_circle, size: 20, color: scheme.secondary),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    allDone ? '$text · ${l10n.shoppingProgressAllDone}' : text,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : done / total,
                minHeight: 8,
                backgroundColor: context.nex.line,
                color: scheme.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Karte einer Warengruppe: Überschrift mit Zähler und die Artikelzeilen.
class ShoppingGroupCard extends StatelessWidget {
  const ShoppingGroupCard({
    super.key,
    required this.name,
    required this.openCount,
    required this.children,
  });

  final String name;
  final int openCount;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final nex = context.nex;
    return PanelCard(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Semantics(
              header: true,
              container: true,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (openCount > 0) ...<Widget>[
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.shoppingGroupOpen(openCount),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          for (var i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0)
              Divider(height: 1, indent: 16, endIndent: 16, color: nex.line),
            children[i],
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Aktionen im Menü eines manuellen Artikels.
enum ManualItemAction { edit, delete }

/// Eine Zeile der Einkaufsliste. Tippen auf die Zeile hakt ab; manuelle
/// Artikel bieten zusätzlich ein Menü (Bearbeiten/Löschen) und lassen sich
/// nach links wischen.
class ShoppingLineTile extends StatelessWidget {
  const ShoppingLineTile({
    super.key,
    required this.line,
    required this.onToggle,
    this.onEdit,
    this.onDelete,
  });

  final ShoppingLine line;
  final VoidCallback onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  bool get _manual => line.source == ShoppingSource.manual;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = shoppingLineText(context, line);
    final status = line.checked
        ? l10n.shoppingStatusDone
        : l10n.shoppingStatusOpen;
    final quantity = line.quantity == null
        ? ''
        : context.quantityText(line.quantity!);
    final muted = scheme.onSurfaceVariant;

    final nameStyle = theme.textTheme.bodyLarge?.copyWith(
      color: line.checked ? muted : scheme.onSurface,
      decoration: line.checked ? TextDecoration.lineThrough : null,
      decorationColor: muted,
      decorationThickness: 1.8,
    );
    final amountStyle = theme.textTheme.titleSmall?.copyWith(
      color: line.checked ? muted : scheme.onSurface,
      decoration: line.checked ? TextDecoration.lineThrough : null,
      decorationColor: muted,
      decorationThickness: 1.8,
    );

    final main = Semantics(
      container: true,
      checked: line.checked,
      label: l10n.shoppingLineSemantics(title, status),
      hint: _manual ? l10n.shoppingSourceManual : l10n.shoppingSourceAuto,
      onTap: onToggle,
      customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
        CustomSemanticsAction(label: l10n.actionEdit): ?onEdit,
        CustomSemanticsAction(label: l10n.actionDelete): ?onDelete,
      },
      excludeSemantics: true,
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: EdgeInsets.fromLTRB(8, 4, _manual ? 0 : 16, 4),
            child: Row(
              children: <Widget>[
                IgnorePointer(
                  child: Checkbox(value: line.checked, onChanged: (_) {}),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: Text(line.name, style: nameStyle)),
                          if (quantity.isNotEmpty) ...<Widget>[
                            const SizedBox(width: 12),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 130),
                              child: Text(
                                quantity,
                                style: amountStyle,
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: <Widget>[
                          Icon(
                            _manual
                                ? Icons.edit_note
                                : Icons.event_note_outlined,
                            size: 16,
                            color: muted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _manual
                                  ? l10n.shoppingSourceManual
                                  : l10n.shoppingSourceAuto,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!_manual) return main;
    return Row(
      children: <Widget>[
        Expanded(child: main),
        PopupMenuButton<ManualItemAction>(
          tooltip: l10n.shoppingItemActions(line.name),
          icon: const Icon(Icons.more_vert),
          onSelected: (action) {
            switch (action) {
              case ManualItemAction.edit:
                onEdit?.call();
              case ManualItemAction.delete:
                onDelete?.call();
            }
          },
          itemBuilder: (context) => <PopupMenuEntry<ManualItemAction>>[
            PopupMenuItem<ManualItemAction>(
              value: ManualItemAction.edit,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.edit_outlined),
                title: Text(l10n.actionEdit),
              ),
            ),
            PopupMenuItem<ManualItemAction>(
              value: ManualItemAction.delete,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.actionDelete),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Hintergrund beim Wischen zum Löschen (mit Symbol und Text).
class DeleteSwipeBackground extends StatelessWidget {
  const DeleteSwipeBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.errorContainer,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            context.l10n.actionDelete,
            style: TextStyle(
              color: scheme.onErrorContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.delete_outline, color: scheme.onErrorContainer),
        ],
      ),
    );
  }
}
