import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/week.dart';
import '../../domain/models/shopping.dart';
import '../../domain/planning/expiry.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/plan_controller.dart';
import '../../state/shopping_controller.dart';
import '../plan/plan_actions.dart';

/// Datum für Haltbarkeitsangaben, z. B. "14. Okt. 2026".
String expiryDate(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(context.languageCode).format(date);

/// Kurzer Zustand der Haltbarkeit, z. B. "läuft morgen ab". `null` ohne Datum.
String? expiryStatus(BuildContext context, PantryItem item, DateTime today) {
  final l10n = context.l10n;
  final days = Expiry.daysLeft(item, today);
  if (days == null) return null;
  if (days < 0) {
    return l10n.pantryExpired(expiryDate(context, item.expiresOn!));
  }
  if (days == 0) return l10n.pantryExpiresToday;
  if (days == 1) return l10n.pantryExpiresTomorrow;
  if (days <= Expiry.soonDays) return l10n.pantryDaysLeft(days);
  return l10n.pantryBestBefore(expiryDate(context, item.expiresOn!));
}

/// Farbe passend zur Dringlichkeit.
Color expiryColor(BuildContext context, ExpiryState state) {
  final nex = context.nex;
  return switch (state) {
    ExpiryState.expired => Theme.of(context).colorScheme.error,
    ExpiryState.urgent => nex.sec,
    ExpiryState.soon => nex.warn,
    ExpiryState.fine => nex.gen,
  };
}

/// Haltbarkeit wählen: ein Tipp auf eine übliche Spanne oder ein Datum aus
/// dem Kalender.
class ExpiryPicker extends StatelessWidget {
  const ExpiryPicker({
    super.key,
    required this.today,
    required this.value,
    required this.onChanged,
    this.keyPrefix = 'expiry',
  });

  final DateTime today;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String keyPrefix;

  Future<void> _pick(BuildContext context) async {
    final first = addDays(today, -365);
    final last = addDays(today, 5 * 365);
    var initial = value ?? addDays(today, 7);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) onChanged(dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shortcuts = <(int, String)>[
      (3, l10n.pantryExpiry3Days),
      (7, l10n.pantryExpiry1Week),
      (14, l10n.pantryExpiry2Weeks),
      (30, l10n.pantryExpiry1Month),
    ];
    bool matches(int days) =>
        value != null && isSameDay(value!, addDays(today, days));
    final custom = value != null && !shortcuts.any((s) => matches(s.$1));
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final (days, label) in shortcuts)
          ChoiceChip(
            key: ValueKey<String>('$keyPrefix-$days'),
            label: Text(label),
            selected: matches(days),
            onSelected: (selected) =>
                onChanged(selected ? addDays(today, days) : null),
          ),
        ActionChip(
          key: ValueKey<String>('$keyPrefix-date'),
          avatar: const Icon(Icons.calendar_today_outlined, size: 16),
          label: Text(
            custom ? expiryDate(context, value!) : l10n.pantryExpiryPick,
          ),
          onPressed: () => unawaited(_pick(context)),
        ),
        if (value != null)
          ActionChip(
            key: ValueKey<String>('$keyPrefix-none'),
            avatar: const Icon(Icons.close, size: 16),
            label: Text(l10n.pantryExpiryNone),
            onPressed: () => onChanged(null),
          ),
      ],
    );
  }
}

/// Fragt für gerade Gekauftes nach der Haltbarkeit; jede Wahl wird sofort
/// gespeichert, Überspringen geht immer.
Future<void> showShelfLifeSheet(BuildContext context, List<String> itemIds) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      sheetAnimationStyle: sheetAnimation(context),
      builder: (_) => _ShelfLifeSheet(itemIds: itemIds),
    );

class _ShelfLifeSheet extends StatelessWidget {
  const _ShelfLifeSheet({required this.itemIds});

  final List<String> itemIds;

  Future<void> _save(
    BuildContext context,
    PantryItem item,
    DateTime? date,
  ) async {
    try {
      await context.read<ShoppingController>().savePantryItem(
        id: item.id,
        name: item.name,
        quantity: item.quantity,
        expiresOn: date,
        clearExpiry: date == null,
      );
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pantry = context.watch<ShoppingController>().pantry;
    final today = context.read<PlanController>().today;
    final items = <PantryItem>[
      for (final id in itemIds)
        for (final item in pantry)
          if (item.id == id) item,
    ];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        children: <Widget>[
          Text(l10n.shelfLifeTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            l10n.shelfLifeIntro,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          for (final item in items) ...<Widget>[
            const SizedBox(height: 16),
            Text(
              '${item.name} · ${context.quantityText(item.quantity)}',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            ExpiryPicker(
              today: today,
              value: item.expiresOn,
              keyPrefix: 'shelf-${item.name}',
              onChanged: (date) => unawaited(_save(context, item, date)),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const ValueKey<String>('shelf-done'),
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.actionDone),
          ),
        ],
      ),
    );
  }
}
