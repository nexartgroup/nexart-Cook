import 'package:flutter/material.dart';

import '../../../shared/formatting.dart';
import 'recipe_form.dart';

/// Name, Beschreibung und Quelle des Rezepts im Editor.
class BasicsSection extends StatelessWidget {
  const BasicsSection({
    super.key,
    required this.form,
    required this.name,
    required this.description,
    required this.source,
    required this.autofocusName,
    required this.showErrors,
    required this.onChanged,
  });

  final RecipeForm form;
  final TextEditingController name;
  final TextEditingController description;
  final TextEditingController source;
  final bool autofocusName;
  final bool showErrors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      children: <Widget>[
        TextField(
          key: const ValueKey<String>('editor-name'),
          controller: name,
          autofocus: autofocusName,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.editorName,
            errorText: showErrors && form.name.trim().isEmpty
                ? l10n.editorNameRequired
                : null,
          ),
          onChanged: (v) {
            form.name = v;
            onChanged();
          },
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('editor-description'),
          controller: description,
          minLines: 2,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.editorDescription,
            alignLabelWithHint: true,
          ),
          onChanged: (v) {
            form.description = v;
            onChanged();
          },
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey<String>('editor-source'),
          controller: source,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: l10n.editorSource,
            hintText: l10n.editorSourceHint,
          ),
          onChanged: (v) {
            form.source = v;
            onChanged();
          },
        ),
      ],
    );
  }
}
