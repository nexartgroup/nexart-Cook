import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../data/services/platform_services.dart';
import '../../../shared/formatting.dart';
import '../../../shared/widgets/image_widgets.dart';

/// Bildauswahl des Editors: Vorschau plus Kamera, Galerie, Datei und Entfernen.
class ImageSection extends StatelessWidget {
  const ImageSection({
    super.key,
    required this.existingImageId,
    required this.newImage,
    required this.removed,
    required this.onPick,
    required this.onPickFile,
    required this.onSearchOnline,
    required this.onRemove,
    this.credit,
  });

  /// Bild, das bereits am Rezept hängt.
  final String? existingImageId;

  /// Neu gewähltes Bild (noch nicht gespeichert).
  final Uint8List? newImage;

  /// Das vorhandene Bild soll beim Speichern entfernt werden.
  final bool removed;
  final ValueChanged<ImageSourceKind> onPick;
  final VoidCallback onPickFile;
  final VoidCallback onSearchOnline;
  final VoidCallback onRemove;

  /// Namensnennung zum gezeigten Foto (nur bei Fotos aus offenen Quellen).
  final String? credit;

  bool get _hasImage =>
      newImage != null || (existingImageId != null && !removed);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    const radius = BorderRadius.all(Radius.circular(12));
    final Widget preview;
    if (newImage != null) {
      preview = ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          newImage!,
          fit: BoxFit.cover,
          cacheWidth: 900,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stack) => ColoredBox(
            color: scheme.surfaceContainerHigh,
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    } else if (existingImageId != null && !removed) {
      preview = RecipeImage(imageId: existingImageId, cacheWidth: 900);
    } else {
      preview = DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: radius,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(
                child: Icon(
                  Icons.image_outlined,
                  size: 40,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.editorImageNone,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          image: true,
          label: _hasImage ? l10n.editorImagePreview : l10n.editorImageNone,
          child: AspectRatio(aspectRatio: 16 / 9, child: preview),
        ),
        if (_hasImage && credit != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            l10n.onlinePhotoCredit(credit!),
            key: const ValueKey<String>('image-credit'),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              key: const ValueKey<String>('image-camera'),
              onPressed: () => onPick(ImageSourceKind.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(l10n.editorImageCamera),
            ),
            OutlinedButton.icon(
              key: const ValueKey<String>('image-gallery'),
              onPressed: () => onPick(ImageSourceKind.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(l10n.editorImageGallery),
            ),
            OutlinedButton.icon(
              key: const ValueKey<String>('image-file'),
              onPressed: onPickFile,
              icon: const Icon(Icons.folder_open_outlined),
              label: Text(l10n.editorImageFile),
            ),
            OutlinedButton.icon(
              key: const ValueKey<String>('image-online'),
              onPressed: onSearchOnline,
              icon: const Icon(Icons.image_search),
              label: Text(l10n.onlineEditorPhotoButton),
            ),
            if (_hasImage)
              TextButton.icon(
                key: const ValueKey<String>('image-remove'),
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.editorImageRemove),
              ),
          ],
        ),
      ],
    );
  }
}
