import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/platform_services.dart';
import '../../data/services/recipe_import_service.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/panel_card.dart';
import 'import_flow.dart';
import 'import_photo_screen.dart';
import 'import_text_screen.dart';
import 'import_widgets.dart';

/// Importweg "PDF": liest den Text einer PDF-Datei auf dem Gerät. Gescannte
/// PDFs ohne Textebene führen mit einem klaren Hinweis zum Foto-Import.
class ImportPdfScreen extends StatefulWidget {
  const ImportPdfScreen({super.key});

  @override
  State<ImportPdfScreen> createState() => _ImportPdfScreenState();
}

class _ImportPdfScreenState extends State<ImportPdfScreen> {
  late final ImportRunner _runner;
  bool? _ocrAvailable;

  @override
  void initState() {
    super.initState();
    final services = context.read<AppServices>();
    _runner = ImportRunner(now: services.clock.now);
    unawaited(_checkOcr(services));
  }

  @override
  void dispose() {
    _runner.dispose();
    super.dispose();
  }

  Future<void> _checkOcr(AppServices services) async {
    bool available;
    try {
      available = await services.importer.ocrAvailable;
    } catch (_) {
      available = false;
    }
    if (!mounted) return;
    setState(() => _ocrAvailable = available);
  }

  Future<void> _pick() async {
    final services = context.read<AppServices>();
    final PickedFile? file;
    try {
      file = await services.files.pickFile(extensions: const <String>['pdf']);
    } catch (e) {
      if (mounted) _runner.fail(e);
      return;
    }
    if (file == null || !mounted) return;
    final picked = file;
    final outcome = await _runner.run(
      () => services.importer.fromPdf(picked.bytes, fileName: picked.name),
    );
    if (outcome == null || !mounted) return;
    await openImportedRecipe(context, outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.importPdfScreenTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                ImportIntro(
                  text: l10n.importPdfIntro,
                  icon: Icons.picture_as_pdf_outlined,
                ),
                const SizedBox(height: 16),
                ListenableBuilder(
                  listenable: _runner,
                  builder: (context, _) => FilledButton.icon(
                    key: const ValueKey<String>('importPickPdf'),
                    onPressed: _runner.busy ? null : _pick,
                    icon: const Icon(Icons.folder_open),
                    label: Text(l10n.importPdfPick),
                  ),
                ),
                const SizedBox(height: 16),
                ImportStatus(
                  runner: _runner,
                  progressMessage: l10n.importProgressPdf,
                  errorActions: _errorActions,
                ),
                const SizedBox(height: 16),
                PanelCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ExcludeSemantics(
                        child: Icon(
                          Icons.info_outline,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.importPdfScanHint,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.4,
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
      ),
    );
  }

  /// Zu einem PDF ohne Text: Foto-Import (wenn die Texterkennung verfügbar ist),
  /// sonst der Text-Weg.
  List<Widget> _errorActions(BuildContext context, Object error) {
    final l10n = context.l10n;
    if (error is! ImportException || error.code != ImportErrorCode.pdfNoText) {
      return const <Widget>[];
    }
    return <Widget>[
      if (_ocrAvailable ?? true)
        FilledButton.tonalIcon(
          key: const ValueKey<String>('importPdfToPhoto'),
          onPressed: () =>
              unawaited(pushImportStep(context, const ImportPhotoScreen())),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(l10n.importPdfToPhoto),
        )
      else
        FilledButton.tonalIcon(
          key: const ValueKey<String>('importPdfAsText'),
          onPressed: () =>
              unawaited(pushImportStep(context, const ImportTextScreen())),
          icon: const Icon(Icons.notes),
          label: Text(l10n.importAsText),
        ),
    ];
  }
}
