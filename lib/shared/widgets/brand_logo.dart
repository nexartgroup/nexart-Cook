import 'package:flutter/material.dart';

/// Das App-Logo: derselbe Zettel mit neXart-N und Kochmütze wie das Launcher-Icon
/// (erzeugt von `tool/icon/gen_icon.py`). Rein dekorativ, daher ohne Semantik.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 56});

  /// Pfad der Bilddatei; muss in `pubspec.yaml` unter `assets` eingetragen sein.
  static const String asset = 'assets/branding/logo.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
