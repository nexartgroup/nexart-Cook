import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../domain/models/household.dart';

/// Rezeptbild aus dem lokalen Bildspeicher; ohne Bild ein Platzhalter.
class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    required this.imageId,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.cacheWidth = 600,
    this.placeholderIcon = Icons.restaurant_menu,
  });

  final String? imageId;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  /// Dekodierbreite; verhindert, dass Listenbilder in voller Größe geladen werden.
  final int cacheWidth;
  final IconData placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final provider = imageId == null
        ? null
        : context.read<AppServices>().images.provider(
            imageId!,
            cacheWidth: cacheWidth,
          );
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: provider == null
            ? ColoredBox(
                color: scheme.surfaceContainerHigh,
                child: Center(
                  child: ExcludeSemantics(
                    child: Icon(
                      placeholderIcon,
                      color: scheme.onSurfaceVariant,
                      size: 32,
                    ),
                  ),
                ),
              )
            : Image(
                image: provider,
                fit: BoxFit.cover,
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
      ),
    );
  }
}

/// Runder Avatar einer Person (Foto oder Initialen).
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.person, this.radius = 22});

  final Person person;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final provider = person.imageId == null
        ? null
        : context.read<AppServices>().images.provider(
            person.imageId!,
            cacheWidth: (radius * 4).round(),
          );
    final initials = _initials(person.name);
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
        backgroundImage: provider,
        child: provider == null
            ? Text(
                initials,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: radius * 0.8,
                ),
              )
            : null,
      ),
    );
  }

  static String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }
}
