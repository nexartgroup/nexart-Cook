import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _read(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Set<String> _placeholders(String text) =>
    RegExp(r'\{(\w+)(?:,[^{}]*(?:\{[^{}]*\}[^{}]*)*)?\}')
        .allMatches(text)
        .map((m) => m.group(1)!)
        .where((name) => !const <String>{'other', 'one', 'zero'}.contains(name))
        .toSet();

void main() {
  final de = _read('lib/l10n/app_de.arb');
  final en = _read('lib/l10n/app_en.arb');
  final keys = de.keys.where((k) => !k.startsWith('@')).toSet();

  test('Deutsch und Englisch haben dieselben Schlüssel', () {
    final enKeys = en.keys.where((k) => !k.startsWith('@')).toSet();
    expect(keys.difference(enKeys), isEmpty, reason: 'fehlt in en');
    expect(enKeys.difference(keys), isEmpty, reason: 'fehlt in de');
  });

  test('kein Text ist leer', () {
    for (final key in keys) {
      expect((de[key] as String).trim(), isNotEmpty, reason: 'de: $key');
      expect((en[key] as String).trim(), isNotEmpty, reason: 'en: $key');
    }
  });

  test('Platzhalter stimmen in beiden Sprachen überein', () {
    for (final key in keys) {
      expect(
        _placeholders(en[key] as String),
        _placeholders(de[key] as String),
        reason: 'Platzhalter von $key',
      );
    }
  });

  test('jeder Platzhalter ist in der Vorlage (de) beschrieben', () {
    for (final key in keys) {
      final used = _placeholders(de[key] as String);
      if (used.isEmpty) continue;
      final meta = de['@$key'] as Map<String, dynamic>?;
      final declared =
          (meta?['placeholders'] as Map<String, dynamic>?)?.keys.toSet() ??
          <String>{};
      expect(
        declared.containsAll(used),
        isTrue,
        reason: '@$key deklariert $declared, genutzt $used',
      );
    }
  });

  test('Fragmentdateien sind je Bereich paarweise vollständig', () {
    final dir = Directory('l10n/fragments');
    final files = dir
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .toList();
    for (final name in files.where((f) => f.endsWith('.de.json'))) {
      expect(
        files,
        contains(name.replaceFirst('.de.json', '.en.json')),
        reason: name,
      );
    }
  });
}
