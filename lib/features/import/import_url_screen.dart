import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/web_fetcher.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../state/settings_controller.dart';
import 'import_flow.dart';
import 'import_text_screen.dart';
import 'import_widgets.dart';

/// Importweg "Weblink". Er braucht das Internet (wie das Nachschlagen im
/// Produkt-Import): die Seite wird nur nach ausdrücklicher Bestätigung geladen
/// (es geht nur die Anfrage an die Webseite hinaus), und ohne Verbindung wird
/// nichts erfunden, sondern der Text-Weg angeboten.
class ImportUrlScreen extends StatefulWidget {
  const ImportUrlScreen({super.key});

  @override
  State<ImportUrlScreen> createState() => _ImportUrlScreenState();
}

class _ImportUrlScreenState extends State<ImportUrlScreen> {
  final TextEditingController _controller = TextEditingController();
  late final ImportRunner _runner;

  /// Adresse, für die in diesem Bildschirm schon zugestimmt wurde (ein
  /// "Erneut versuchen" fragt nicht noch einmal).
  String? _consentedFor;
  String? _fieldError;

  @override
  void initState() {
    super.initState();
    _runner = ImportRunner(now: context.read<AppServices>().clock.now);
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _runner.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    _runner.clearMessages();
    if (_fieldError != null) setState(() => _fieldError = null);
  }

  Future<void> _paste() async {
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {
      text = null;
    }
    if (!mounted) return;
    final trimmed = text?.trim() ?? '';
    if (trimmed.isEmpty) {
      showSnack(context, context.l10n.importClipboardEmpty);
      return;
    }
    _controller.value = TextEditingValue(
      text: trimmed,
      selection: TextSelection.collapsed(offset: trimmed.length),
    );
  }

  Future<void> _load() async {
    final url = _controller.text.trim();
    final uri = HttpWebFetcher.parseUrl(url);
    if (uri == null) {
      setState(() {
        _fieldError = errorMessage(
          context,
          const WebFetchException(WebFetchError.invalidUrl),
        );
      });
      return;
    }
    FocusScope.of(context).unfocus();
    if (!await _ensureConsent(url, uri)) return;
    if (!mounted) return;
    final importer = context.read<AppServices>().importer;
    final outcome = await _runner.run(() => importer.fromUrl(url));
    if (outcome == null || !mounted) return;
    await openImportedRecipe(context, outcome);
  }

  /// Fragt vor dem Laden nach (außer die Einwilligung ist dauerhaft gesetzt).
  Future<bool> _ensureConsent(String url, Uri uri) async {
    final settings = context.read<SettingsController>();
    if (settings.webImportConsent || _consentedFor == url) return true;
    final result = await showConsentDialog(
      context,
      title: context.l10n.importConsentTitle,
      message: context.l10n.importConsentMessage(uri.host),
      rememberLabel: context.l10n.importConsentRemember,
      confirmLabel: context.l10n.importConsentConfirm,
      rememberKey: const ValueKey<String>('importConsentRemember'),
      confirmKey: const ValueKey<String>('importConsentConfirm'),
    );
    if (!mounted || result == null) return false;
    _consentedFor = url;
    if (result.remember) {
      try {
        await settings.setWebImportConsent(true);
      } catch (e) {
        if (mounted) showSnack(context, errorMessage(context, e));
      }
    }
    return mounted;
  }

  void _asText() {
    final uri = HttpWebFetcher.parseUrl(_controller.text.trim());
    final source = uri?.toString() ?? _controller.text.trim();
    unawaited(
      pushImportStep(
        context,
        ImportTextScreen(source: source.isEmpty ? null : source),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.importWebScreenTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                ImportIntro(text: l10n.importWebIntro, icon: Icons.link),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey<String>('importUrlField'),
                  controller: _controller,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.go,
                  autocorrect: false,
                  enableSuggestions: false,
                  onSubmitted: (_) {
                    if (!_runner.busy && _controller.text.trim().isNotEmpty) {
                      unawaited(_load());
                    }
                  },
                  decoration: InputDecoration(
                    labelText: l10n.importWebFieldLabel,
                    hintText: l10n.importWebFieldHint,
                    errorText: _fieldError,
                    errorMaxLines: 3,
                    prefixIcon: const Icon(Icons.link),
                    suffixIcon: IconButton(
                      key: const ValueKey<String>('importUrlPaste'),
                      tooltip: l10n.actionPaste,
                      icon: const Icon(Icons.content_paste),
                      onPressed: _paste,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: Listenable.merge(<Listenable>[
                    _controller,
                    _runner,
                  ]),
                  builder: (context, _) {
                    final canLoad =
                        !_runner.busy && _controller.text.trim().isNotEmpty;
                    return FilledButton.icon(
                      key: const ValueKey<String>('importLoadUrl'),
                      onPressed: canLoad ? _load : null,
                      icon: const Icon(Icons.cloud_download_outlined),
                      label: Text(l10n.importWebLoad),
                    );
                  },
                ),
                const SizedBox(height: 16),
                ImportStatus(
                  runner: _runner,
                  progressMessage: l10n.importProgressWeb,
                  errorActions: (context, error) {
                    final invalid =
                        error is WebFetchException &&
                        error.error == WebFetchError.invalidUrl;
                    return <Widget>[
                      if (!invalid)
                        OutlinedButton.icon(
                          key: const ValueKey<String>('importRetry'),
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: Text(l10n.actionRetry),
                        ),
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('importAsText'),
                        onPressed: _asText,
                        icon: const Icon(Icons.notes),
                        label: Text(l10n.importAsText),
                      ),
                    ];
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: Icon(
                        Icons.wifi_off_outlined,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.importWebOfflineNote,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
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
    );
  }
}
