import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/core/app_info.dart';

void main() {
  test('AppInfo stimmt mit der Version in pubspec.yaml überein', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'version: x.y.z+n fehlt in pubspec.yaml');
    expect(AppInfo.version, match!.group(1));
    expect(AppInfo.build, int.parse(match.group(2)!));
  });

  test('Anzeige nennt Version und Build-Nummer', () {
    expect(AppInfo.versionLabel, '${AppInfo.version} (${AppInfo.build})');
  });

  test('Die Build-Nummer ist größer als bei der ersten Auslieferung (1)', () {
    expect(AppInfo.build, greaterThan(1));
  });
}
