import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';

/// Foto aus einer offenen Quelle, geladen über den Fotodienst der App (nur
/// erlaubte Server, eigener User-Agent). Solange es lädt oder wenn es fehlt,
/// steht ein Platzhalter da.
class OnlineImage extends StatefulWidget {
  const OnlineImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.cacheWidth = 330,
  });

  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius borderRadius;
  final int cacheWidth;

  @override
  State<OnlineImage> createState() => _OnlineImageState();
}

class _OnlineImageState extends State<OnlineImage> {
  Future<Uint8List>? _bytes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bytes ??= _load();
  }

  @override
  void didUpdateWidget(OnlineImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _bytes = _load();
  }

  Future<Uint8List>? _load() {
    final url = widget.url;
    if (url == null) return null;
    final bytes = context.read<AppServices>().imageFetcher.fetch(url);
    // Ein Fehler zeigt den Platzhalter; er soll nicht unbehandelt bleiben.
    bytes.ignore();
    return bytes;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget placeholder(IconData icon) => ColoredBox(
      color: scheme.surfaceContainerHigh,
      child: Center(
        child: ExcludeSemantics(
          child: Icon(icon, color: scheme.onSurfaceVariant),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: _bytes == null
            ? placeholder(Icons.image_not_supported_outlined)
            : FutureBuilder<Uint8List>(
                future: _bytes,
                builder: (context, snapshot) {
                  final data = snapshot.data;
                  if (data != null) {
                    return Image.memory(
                      data,
                      fit: widget.fit,
                      cacheWidth: widget.cacheWidth,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stack) =>
                          placeholder(Icons.broken_image_outlined),
                    );
                  }
                  return placeholder(
                    snapshot.hasError
                        ? Icons.broken_image_outlined
                        : Icons.image_outlined,
                  );
                },
              ),
      ),
    );
  }
}
