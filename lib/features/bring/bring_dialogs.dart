import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/services/bring_api.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/bring_controller.dart';

/// Anmeldedialog für das Bring!-Konto. Liefert `true`, wenn angemeldet wurde.
/// [notice] erscheint oben, z. B. wenn die Anmeldung abgelaufen ist.
Future<bool> showBringConnectDialog(
  BuildContext context, {
  String? notice,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _BringConnectDialog(notice: notice),
  );
  return result ?? false;
}

class _BringConnectDialog extends StatefulWidget {
  const _BringConnectDialog({this.notice});

  final String? notice;

  @override
  State<_BringConnectDialog> createState() => _BringConnectDialogState();
}

class _BringConnectDialogState extends State<_BringConnectDialog> {
  late final TextEditingController _email;
  final TextEditingController _password = TextEditingController();
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  bool _busy = false;
  bool _showPassword = false;
  bool _remember = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(
      text: context.read<BringController>().lastEmail ?? '',
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    final bring = context.read<BringController>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await bring.connect(_email.text, _password.text, remember: _remember);
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorMessage(context, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    String? required(String? value) => (value == null || value.trim().isEmpty)
        ? l10n.bringFieldRequired
        : null;
    return AlertDialog(
      icon: const Icon(Icons.shopping_bag_outlined),
      title: Text(l10n.bringConnectTitle),
      scrollable: true,
      content: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (widget.notice != null) ...<Widget>[
                NoticeBox(
                  message: widget.notice!,
                  icon: Icons.lock_clock_outlined,
                  tone: NoticeTone.warning,
                ),
                const SizedBox(height: 12),
              ],
              Text(l10n.bringConnectIntro, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Text(
                l10n.bringConnectGoogleHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey<String>('bring-email'),
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(labelText: l10n.bringEmailLabel),
                validator: required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey<String>('bring-password'),
                controller: _password,
                enabled: !_busy,
                obscureText: !_showPassword,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                autocorrect: false,
                enableSuggestions: false,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: l10n.bringPasswordLabel,
                  suffixIcon: IconButton(
                    tooltip: _showPassword
                        ? l10n.bringHidePassword
                        : l10n.bringShowPassword,
                    icon: Icon(
                      _showPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
                validator: required,
              ),
              const SizedBox(height: 4),
              CheckboxListTile(
                key: const ValueKey<String>('bring-remember'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _remember,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _remember = value ?? true),
                title: Text(l10n.bringRememberLabel),
                subtitle: Text(l10n.bringRememberHint),
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                NoticeBox(
                  key: const ValueKey<String>('bring-error'),
                  message: _error!,
                  icon: Icons.error_outline,
                  tone: NoticeTone.error,
                ),
              ],
              if (_busy) ...<Widget>[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
                const SizedBox(height: 4),
                Text(l10n.bringConnecting, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('bring-connect'),
          onPressed: _busy ? null : _submit,
          child: Text(l10n.bringConnectAction),
        ),
      ],
    );
  }
}

/// Lässt die Bring!-Liste wählen (lädt die Listen des Kontos). Hat das Konto
/// nur eine Liste und ist [autoSelectSingle] gesetzt, wird sie ohne Rückfrage
/// übernommen. Liefert die gewählte Liste oder `null` (abgebrochen).
Future<BringList?> showBringListPicker(
  BuildContext context, {
  bool autoSelectSingle = false,
}) {
  return showDialog<BringList>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _BringListDialog(autoSelectSingle: autoSelectSingle),
  );
}

class _BringListDialog extends StatefulWidget {
  const _BringListDialog({required this.autoSelectSingle});

  final bool autoSelectSingle;

  @override
  State<_BringListDialog> createState() => _BringListDialogState();
}

class _BringListDialogState extends State<_BringListDialog> {
  List<BringList>? _lists;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Erst nach dem ersten Bauen laden: der Controller meldet Änderungen
    // sofort, das dürfte sonst während des Bauens andere Widgets treffen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final bring = context.read<BringController>();
    setState(() {
      _lists = null;
      _error = null;
    });
    try {
      final lists = await bring.fetchLists();
      if (!mounted) return;
      if (widget.autoSelectSingle && lists.length == 1) {
        await _choose(lists.single);
        return;
      }
      setState(() => _lists = lists);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _error = errorMessage(context, e));
    }
  }

  Future<void> _choose(BringList list) async {
    await context.read<BringController>().selectList(list);
    if (mounted) Navigator.pop(context, list);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final lists = _lists;
    final current = context.watch<BringController>().listUuid;
    final Widget body;
    if (_error != null) {
      body = NoticeBox(
        key: const ValueKey<String>('bring-error'),
        message: _error!,
        icon: Icons.error_outline,
        tone: NoticeTone.error,
        action: TextButton(onPressed: _load, child: Text(l10n.actionRetry)),
      );
    } else if (lists == null) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(l10n.bringListsLoading, style: theme.textTheme.bodySmall),
        ],
      );
    } else if (lists.isEmpty) {
      body = NoticeBox(
        message: l10n.bringListsEmpty,
        icon: Icons.playlist_remove,
        tone: NoticeTone.warning,
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l10n.bringListsHint, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          for (final list in lists)
            ListTile(
              key: ValueKey<String>('bring-list-${list.uuid}'),
              contentPadding: EdgeInsets.zero,
              minVerticalPadding: 12,
              leading: Icon(
                list.uuid == current
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(list.name),
              selected: list.uuid == current,
              onTap: () => _choose(list),
            ),
        ],
      );
    }
    return AlertDialog(
      icon: const Icon(Icons.shopping_bag_outlined),
      title: Text(l10n.bringListsTitle),
      scrollable: true,
      content: SizedBox(width: double.maxFinite, child: body),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
      ],
    );
  }
}
