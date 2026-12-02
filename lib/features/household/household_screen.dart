import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/models/household.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/image_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/household_controller.dart';
import '../../state/settings_controller.dart';
import 'person_editor_screen.dart';

/// Haushalt und Personen: Haushaltsname, Liste der Personen mit aktiv/inaktiv,
/// Person hinzufügen und bearbeiten.
class HouseholdScreen extends StatelessWidget {
  const HouseholdScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final persons = context.select<HouseholdController, List<Person>>(
      (h) => h.persons,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navHousehold)),
      floatingActionButton: persons.isEmpty
          ? null
          : FloatingActionButton.extended(
              key: const ValueKey<String>('household-add-person'),
              onPressed: () => _openEditor(context),
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(l10n.householdAddPerson),
            ),
      body: Column(
        children: <Widget>[
          const _HouseholdNameCard(),
          Expanded(
            child: persons.isEmpty
                ? EmptyState(
                    icon: Icons.group_add_outlined,
                    title: l10n.householdEmptyTitle,
                    message: l10n.householdEmptyMessage,
                    action: FilledButton.icon(
                      key: const ValueKey<String>('household-empty-add'),
                      onPressed: () => _openEditor(context),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: Text(l10n.householdAddPerson),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 96),
                    itemCount: persons.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return SectionTitle(
                          l10n.householdPersonsTitle,
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        );
                      }
                      final person = persons[index - 1];
                      return _PersonTile(
                        key: ValueKey<String>('person-${person.id}'),
                        person: person,
                        onEdit: () => _openEditor(context, person),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  static Future<void> _openEditor(BuildContext context, [Person? person]) {
    final reduce = context.read<SettingsController>().effectiveReduceMotion(
      context,
    );
    final Route<bool> route = reduce
        ? PageRouteBuilder<bool>(
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (context, _, _) => PersonEditorScreen(person: person),
          )
        : MaterialPageRoute<bool>(
            builder: (context) => PersonEditorScreen(person: person),
          );
    return Navigator.of(context).push<bool>(route);
  }
}

/// Haushaltsname mit Umbenennen.
class _HouseholdNameCard extends StatelessWidget {
  const _HouseholdNameCard();

  Future<void> _rename(BuildContext context) async {
    final household = context.read<HouseholdController>();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(initial: household.household.name),
    );
    if (name == null || !context.mounted) return;
    try {
      await household.renameHousehold(name);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = context.select<HouseholdController, String>(
      (h) => h.household.name,
    );
    return PanelCard(
      key: const ValueKey<String>('household-name-card'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      child: Row(
        children: <Widget>[
          const ExcludeSemantics(child: Icon(Icons.home_outlined)),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              container: true,
              label: '${l10n.householdNameLabel}: $name',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.householdNameLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    name,
                    key: const ValueKey<String>('household-name'),
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: const ValueKey<String>('household-rename'),
            tooltip: l10n.householdRenameTooltip,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _rename(context),
          ),
        ],
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  bool _missing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _missing = true);
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.householdRenameTitle),
      content: TextField(
        key: const ValueKey<String>('household-name-field'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: l10n.householdNameLabel,
          errorText: _missing ? l10n.householdNameRequired : null,
        ),
        onChanged: (_) {
          if (_missing) setState(() => _missing = false);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('household-rename-confirm'),
          onPressed: _submit,
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({super.key, required this.person, required this.onEdit});

  final Person person;
  final VoidCallback onEdit;

  Future<void> _setActive(BuildContext context, bool value) async {
    try {
      await context.read<HouseholdController>().setActive(
        person.id,
        active: value,
      );
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = person.active
        ? l10n.householdStatusActive
        : l10n.householdStatusInactive;
    final diets = <String>[
      for (final id in person.dietIds) context.dietName(id),
    ];
    final details = <String>[
      ...diets,
      if (person.restrictions.isNotEmpty)
        '${l10n.householdRestrictionsTitle}: ${person.restrictions.join(', ')}',
      ...person.tags,
    ];
    final label = details.isEmpty
        ? l10n.householdPersonSemantics(person.name, status)
        : '${l10n.householdPersonSemantics(person.name, status)}, ${details.join(', ')}';
    return PanelCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              label: label,
              hint: l10n.householdPersonEditHint,
              excludeSemantics: true,
              onTap: onEdit,
              child: InkWell(
                key: ValueKey<String>('person-edit-${person.id}'),
                onTap: onEdit,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      PersonAvatar(person: person, radius: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                person.name,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            if (diets.isNotEmpty ||
                                person.restrictions.isNotEmpty ||
                                person.tags.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: <Widget>[
                                    for (final diet in diets)
                                      _MiniChip(label: diet),
                                    for (final r in person.restrictions)
                                      _MiniChip(
                                        label: r,
                                        icon: Icons.block,
                                        warning: true,
                                      ),
                                    for (final t in person.tags)
                                      _MiniChip(label: t, outlined: true),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Semantics(
            container: true,
            label: l10n.householdActiveSwitchLabel(person.name),
            toggled: person.active,
            excludeSemantics: true,
            onTap: () => _setActive(context, !person.active),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Switch(
                  key: ValueKey<String>('person-active-${person.id}'),
                  value: person.active,
                  onChanged: (value) => _setActive(context, value),
                ),
                Text(
                  status,
                  key: ValueKey<String>('person-status-${person.id}'),
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kleines Etikett (Ernährungsform, Einschränkung, Tag).
class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    this.icon,
    this.warning = false,
    this.outlined = false,
  });

  final String label;
  final IconData? icon;
  final bool warning;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = outlined
        ? null
        : (warning ? scheme.tertiaryContainer : scheme.secondaryContainer);
    final foreground = outlined
        ? scheme.onSurface
        : (warning ? scheme.onTertiaryContainer : scheme.onSecondaryContainer);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: outlined ? Border.all(color: scheme.outline) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
