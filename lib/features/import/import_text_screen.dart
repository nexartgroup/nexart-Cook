import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import 'import_flow.dart';
import 'import_widgets.dart';

/// Importweg "Text": Rezepttext eintippen oder einfügen. Auch kopierter
/// HTML-Text wird erkannt (macht der Import-Dienst).
///
/// [source] ist die Herkunft des Textes (z. B. die Webadresse, wenn der Text
/// einer Seite stattdessen eingefügt wird) und landet im Rezept.
class ImportTextScreen extends StatefulWidget {
  const ImportTextScreen({super.key, this.source});

  final String? source;

  @override
  State<ImportTextScreen> createState() => _ImportTextScreenState();
}

class _ImportTextScreenState extends State<ImportTextScreen> {
  final TextEditingController _controller = TextEditingController();
  late final ImportRunner _runner;

  @override
  void initState() {
    super.initState();
    final clock = context.read<AppServices>().clock;
    _runner = ImportRunner(now: clock.now);
    _controller.addListener(_runner.clearMessages);
  }

  @override
  void dispose() {
    _controller.removeListener(_runner.clearMessages);
    _controller.dispose();
    _runner.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {
      text = null;
    }
    if (!mounted) return;
    if (text == null || text.trim().isEmpty) {
      showSnack(context, context.l10n.importClipboardEmpty);
      return;
    }
    _setText(text);
  }

  void _setText(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _analyze() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    final importer = context.read<AppServices>().importer;
    final outcome = await _runner.run(
      () => importer.fromText(text, source: widget.source),
    );
    if (outcome == null || !mounted) return;
    await openImportedRecipe(context, outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.importTextScreenTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                ImportIntro(text: l10n.importTextIntro, icon: Icons.notes),
                if (widget.source != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ExcludeSemantics(
                        child: Icon(
                          Icons.link,
                          size: 20,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.importSourceLine(widget.source!),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey<String>('importTextField'),
                  controller: _controller,
                  minLines: 8,
                  maxLines: 14,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.importTextFieldLabel,
                    hintText: l10n.importTextFieldHint,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: Listenable.merge(<Listenable>[
                    _controller,
                    _runner,
                  ]),
                  builder: (context, _) {
                    final canAnalyze =
                        !_runner.busy && _controller.text.trim().isNotEmpty;
                    return ImportActionRow(
                      children: <Widget>[
                        FilledButton.icon(
                          key: const ValueKey<String>('importAnalyze'),
                          onPressed: canAnalyze ? _analyze : null,
                          icon: const Icon(Icons.auto_awesome_outlined),
                          label: Text(l10n.importTextAnalyze),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey<String>('importPaste'),
                          onPressed: _paste,
                          icon: const Icon(Icons.content_paste),
                          label: Text(l10n.importPasteClipboard),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                ImportStatus(
                  runner: _runner,
                  progressMessage: l10n.importProgressText,
                ),
                const SizedBox(height: 24),
                _FormatHint(
                  onUseExample: () => _setText(l10n.importFormatExample),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hinweis zum erwarteten Format samt Beispiel, das auf Wunsch eingesetzt wird.
class _FormatHint extends StatelessWidget {
  const _FormatHint({required this.onUseExample});

  final VoidCallback onUseExample;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              l10n.importFormatTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.importFormatBody,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              l10n.importFormatExample,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: AppTheme.monoFamily,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey<String>('importUseExample'),
              onPressed: onUseExample,
              icon: const Icon(Icons.edit_note),
              label: Text(l10n.importFormatUseExample),
            ),
          ),
        ],
      ),
    );
  }
}
