import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/panel_card.dart';
import '../online/product_search_screen.dart';
import '../recipes/recipe_file_import.dart';
import 'import_flow.dart';
import 'import_pdf_screen.dart';
import 'import_photo_screen.dart';
import 'import_product_screen.dart';
import 'import_text_screen.dart';
import 'import_url_screen.dart';

/// Einstieg in alle Importwege (Text, PDF, Weblink, Foto, Produkt) und die manuelle
/// Erfassung. Liefert über `Navigator.pop` das gespeicherte [Recipe], wenn auf
/// einem der Wege ein Rezept gespeichert wurde.
class ImportHubScreen extends StatefulWidget {
  const ImportHubScreen({super.key});

  @override
  State<ImportHubScreen> createState() => _ImportHubScreenState();
}

class _ImportHubScreenState extends State<ImportHubScreen> {
  /// `null` solange die Prüfung läuft (die Karte bleibt dann bedienbar; der
  /// Foto-Weg prüft selbst noch einmal).
  bool? _ocrAvailable;

  @override
  void initState() {
    super.initState();
    unawaited(_checkOcr());
  }

  Future<void> _checkOcr() async {
    bool available;
    try {
      available = await context.read<AppServices>().importer.ocrAvailable;
    } catch (_) {
      available = false;
    }
    if (!mounted) return;
    setState(() => _ocrAvailable = available);
  }

  /// Produkt online suchen und mit dem Treffer in den Produkt-Import gehen.
  Future<void> _searchProduct() async {
    final product = await openProductSearch(context);
    if (product == null || !mounted) return;
    await pushImportStep(context, ImportProductScreen(initialProduct: product));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final photoEnabled = _ocrAvailable ?? true;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.importTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: <Widget>[
                Text(
                  l10n.importHubIntro,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                _ImportOptionCard(
                  key: const ValueKey<String>('importCardText'),
                  icon: Icons.notes,
                  title: l10n.importTextTitle,
                  subtitle: l10n.importTextSubtitle,
                  onTap: () =>
                      pushImportStep(context, const ImportTextScreen()),
                ),
                const SizedBox(height: 12),
                _ImportOptionCard(
                  key: const ValueKey<String>('importCardPdf'),
                  icon: Icons.picture_as_pdf_outlined,
                  title: l10n.importPdfTitle,
                  subtitle: l10n.importPdfSubtitle,
                  onTap: () => pushImportStep(context, const ImportPdfScreen()),
                ),
                const SizedBox(height: 12),
                _ImportOptionCard(
                  key: const ValueKey<String>('importCardWeb'),
                  icon: Icons.link,
                  title: l10n.importWebTitle,
                  subtitle: l10n.importWebSubtitle,
                  onTap: () => pushImportStep(context, const ImportUrlScreen()),
                ),
                const SizedBox(height: 12),
                _ImportOptionCard(
                  key: const ValueKey<String>('importCardPhoto'),
                  icon: Icons.photo_camera_outlined,
                  title: l10n.importPhotoTitle,
                  subtitle: photoEnabled
                      ? l10n.importPhotoSubtitle
                      : l10n.importPhotoUnavailableShort,
                  enabled: photoEnabled,
                  onTap: () =>
                      pushImportStep(context, const ImportPhotoScreen()),
                ),
                const SizedBox(height: 12),
                _ImportOptionCard(
                  key: const ValueKey<String>('importCardSearch'),
                  icon: Icons.travel_explore,
                  title: l10n.onlineHubTitle,
                  subtitle: l10n.onlineHubSubtitle,
                  onTap: () => unawaited(_searchProduct()),
                ),
                const SizedBox(height: 12),
                _ImportOptionCard(
                  key: const ValueKey<String>('importCardProduct'),
                  icon: Icons.qr_code_scanner,
                  title: l10n.productHubTitle,
                  subtitle: l10n.productHubSubtitle,
                  onTap: () =>
                      pushImportStep(context, const ImportProductScreen()),
                ),
                const SizedBox(height: 12),
                _ImportOptionCard(
                  key: const ValueKey<String>('importCardFile'),
                  icon: Icons.upload_file_outlined,
                  title: l10n.importFileTitle,
                  subtitle: l10n.importFileSubtitle,
                  onTap: () => importRecipeFile(context),
                ),
                const SizedBox(height: 24),
                PanelCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.importManualTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.importManualMessage,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('importManual'),
                        onPressed: () => openManualEditor(context),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.importManualButton),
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
}

/// Karte für einen Importweg. Nicht verfügbare Wege bleiben sichtbar, sind
/// deaktiviert und erklären, warum (Icon + Text, nicht nur Farbe).
class _ImportOptionCard extends StatelessWidget {
  const _ImportOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dimmed = scheme.onSurface.withValues(alpha: 0.5);
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title. $subtitle',
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: PanelCard(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: enabled
                      ? scheme.secondaryContainer
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  enabled ? icon : Icons.block,
                  color: enabled ? scheme.onSecondaryContainer : dimmed,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: enabled ? null : dimmed,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (enabled) ...<Widget>[
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
