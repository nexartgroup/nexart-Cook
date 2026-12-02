import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/shopping/quick_add.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/shopping_controller.dart';

/// Eine Zeile zum schnellen Ergänzen der Einkaufsliste: "2 l Milch", auch
/// mehrere Artikel mit Komma. Nach dem Hinzufügen bleibt das Feld bereit für
/// den nächsten.
class QuickAddField extends StatefulWidget {
  const QuickAddField({super.key});

  @override
  State<QuickAddField> createState() => _QuickAddFieldState();
}

class _QuickAddFieldState extends State<QuickAddField> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final shopping = context.read<ShoppingController>();
    final l10n = context.l10n;
    final items = QuickAdd.parse(_text.text, known: shopping.suggestions);
    if (items.isEmpty || _busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final added = <String>[];
    try {
      for (final item in items) {
        final saved = await shopping.addManual(
          name: item.name,
          categoryId: item.categoryId,
          quantity: item.quantity,
        );
        added.add(saved.id);
      }
      _text.clear();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _focus.requestFocus();
    if (added.isEmpty) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 4),
          content: Text(
            added.length == 1
                ? l10n.shoppingQuickAddedOne(items.first.name)
                : l10n.shoppingQuickAddedMany(added.length),
          ),
          action: SnackBarAction(
            label: l10n.actionUndo,
            onPressed: () async {
              try {
                for (final id in added) {
                  await shopping.deleteManual(id);
                }
              } on Object {
                // Rückgängig ist ein Komfort.
              }
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextField(
      key: const ValueKey<String>('shopping-quick-add'),
      controller: _text,
      focusNode: _focus,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.sentences,
      maxLength: 120,
      decoration: InputDecoration(
        hintText: l10n.shoppingQuickAddHint,
        counterText: '',
        prefixIcon: const Icon(Icons.add_shopping_cart),
        suffixIcon: IconButton(
          key: const ValueKey<String>('shopping-quick-add-submit'),
          tooltip: l10n.shoppingQuickAdd,
          onPressed: _busy ? null : () => unawaited(_add()),
          icon: const Icon(Icons.check_circle_outline),
        ),
      ),
      // Die Tastatur bleibt für den nächsten Artikel offen.
      onEditingComplete: () {},
      onSubmitted: (_) => unawaited(_add()),
    );
  }
}
