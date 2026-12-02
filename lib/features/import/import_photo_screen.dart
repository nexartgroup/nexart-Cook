import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/platform_services.dart';
import '../../data/services/recipe_import_service.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import 'import_flow.dart';
import 'import_text_screen.dart';
import 'import_widgets.dart';

/// Importweg "Foto": Kamera oder Galerie, lokale Texterkennung (läuft
/// vollständig auf dem Gerät). Das Foto wird nicht als Rezeptbild übernommen.
class ImportPhotoScreen extends StatefulWidget {
  const ImportPhotoScreen({super.key});

  @override
  State<ImportPhotoScreen> createState() => _ImportPhotoScreenState();
}

class _ImportPhotoScreenState extends State<ImportPhotoScreen> {
  late final ImportRunner _runner;

  /// `null` solange die Prüfung läuft.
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

  Future<void> _pick(ImageSourceKind kind) async {
    final services = context.read<AppServices>();
    final PickedFile? photo;
    try {
      photo = await services.files.pickImage(kind);
    } catch (e) {
      if (mounted) _runner.fail(e);
      return;
    }
    if (photo == null || !mounted) return;
    final picked = photo;
    final outcome = await _runner.run(
      () => services.importer.fromPhoto(picked.bytes),
    );
    if (outcome == null || !mounted) return;
    await openImportedRecipe(context, outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final unavailable = _ocrAvailable == false;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.importPhotoScreenTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                ImportIntro(
                  text: l10n.importPhotoIntro,
                  icon: Icons.photo_camera_outlined,
                ),
                const SizedBox(height: 16),
                if (unavailable) ...<Widget>[
                  ImportNotice(
                    message: l10n.importPhotoUnavailableBody,
                    tone: NoticeTone.warning,
                    icon: Icons.block,
                    actions: <Widget>[
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('importPhotoAsText'),
                        onPressed: () => unawaited(
                          pushImportStep(context, const ImportTextScreen()),
                        ),
                        icon: const Icon(Icons.notes),
                        label: Text(l10n.importAsText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                ListenableBuilder(
                  listenable: _runner,
                  builder: (context, _) {
                    final enabled = !unavailable && !_runner.busy;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        FilledButton.icon(
                          key: const ValueKey<String>('importPhotoCamera'),
                          onPressed: enabled
                              ? () => _pick(ImageSourceKind.camera)
                              : null,
                          icon: const Icon(Icons.photo_camera),
                          label: Text(l10n.importPhotoCamera),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const ValueKey<String>('importPhotoGallery'),
                          onPressed: enabled
                              ? () => _pick(ImageSourceKind.gallery)
                              : null,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(l10n.importPhotoGallery),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                ImportStatus(
                  runner: _runner,
                  progressMessage: l10n.importProgressPhoto,
                  errorTip: (error) =>
                      error is ImportException &&
                          (error.code == ImportErrorCode.ocrNoText ||
                              error.code == ImportErrorCode.ocrFailed)
                      ? l10n.importPhotoErrorTip
                      : null,
                  errorActions: (context, error) => <Widget>[
                    if (error is ImportException &&
                        error.code == ImportErrorCode.ocrUnavailable)
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('importPhotoErrorAsText'),
                        onPressed: () => unawaited(
                          pushImportStep(context, const ImportTextScreen()),
                        ),
                        icon: const Icon(Icons.notes),
                        label: Text(l10n.importAsText),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _PrivacyLine(text: l10n.importPhotoPrivacy),
                const SizedBox(height: 16),
                PanelCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.importPhotoTipsTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final tip in <String>[
                        l10n.importPhotoTip1,
                        l10n.importPhotoTip2,
                        l10n.importPhotoTip3,
                        l10n.importPhotoTip4,
                      ])
                        _TipLine(text: tip),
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
}

/// Hinweis zum Datenschutz (Texterkennung nur auf dem Gerät).
class _PrivacyLine extends StatelessWidget {
  const _PrivacyLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ExcludeSemantics(
          child: Icon(
            Icons.lock_outline,
            size: 20,
            color: theme.colorScheme.secondary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _TipLine extends StatelessWidget {
  const _TipLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Icon(
                Icons.check,
                size: 18,
                color: theme.colorScheme.secondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
