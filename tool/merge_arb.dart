// Führt die Übersetzungsfragmente aus `l10n/fragments/` zu den ARB-Dateien
// `lib/l10n/app_de.arb` und `lib/l10n/app_en.arb` zusammen und prüft dabei,
// dass beide Sprachen exakt dieselben Schlüssel und Platzhalter besitzen.
//
// Aufruf:  dart run tool/merge_arb.dart   (danach: flutter gen-l10n)
//
// Pro Funktionsbereich gibt es zwei Dateien: `<bereich>.de.json` und
// `<bereich>.en.json`. Schlüssel müssen über alle Fragmente hinweg eindeutig
// sein (Präfix pro Bereich, z. B. `recipes...`, `plan...`).
import 'dart:convert';
import 'dart:io';

const List<String> languages = <String>['de', 'en'];

void main() {
  final dir = Directory('l10n/fragments');
  if (!dir.existsSync()) {
    stderr.writeln('l10n/fragments fehlt (im Projektstamm ausführen).');
    exit(2);
  }
  final names = <String>{};
  for (final file in dir.listSync().whereType<File>()) {
    final base = file.uri.pathSegments.last;
    for (final lang in languages) {
      if (base.endsWith('.$lang.json')) {
        names.add(base.substring(0, base.length - '.$lang.json'.length));
      }
    }
  }
  final sorted = names.toList()..sort();
  final errors = <String>[];
  final merged = <String, Map<String, Object?>>{
    for (final lang in languages) lang: <String, Object?>{'@@locale': lang},
  };
  final owner = <String, Map<String, String>>{
    for (final lang in languages) lang: <String, String>{},
  };

  for (final name in sorted) {
    for (final lang in languages) {
      final file = File('l10n/fragments/$name.$lang.json');
      if (!file.existsSync()) {
        errors.add('Fragment fehlt: ${file.path}');
        continue;
      }
      final Object? decoded;
      try {
        decoded = jsonDecode(file.readAsStringSync());
      } on FormatException catch (e) {
        errors.add('${file.path}: ungültiges JSON (${e.message})');
        continue;
      }
      if (decoded is! Map) {
        errors.add('${file.path}: Objekt erwartet');
        continue;
      }
      for (final entry in decoded.entries) {
        final key = entry.key as String;
        if (key == '@@locale') continue;
        if (merged[lang]!.containsKey(key)) {
          errors.add(
            'Doppelter Schlüssel "$key" in $name.$lang.json '
            '(bereits in ${owner[lang]![key]})',
          );
          continue;
        }
        merged[lang]![key] = entry.value;
        owner[lang]![key] = '$name.$lang.json';
      }
    }
  }

  // Paritätsprüfung.
  final de = merged['de']!;
  final en = merged['en']!;
  for (final key in de.keys) {
    if (!en.containsKey(key)) errors.add('"$key" fehlt in en');
  }
  for (final key in en.keys) {
    if (!de.containsKey(key)) errors.add('"$key" fehlt in de');
  }
  final placeholder = RegExp(r'\{([A-Za-z_][A-Za-z0-9_]*)(?:,|\})');
  for (final key in de.keys) {
    if (key.startsWith('@')) continue;
    final a = de[key];
    final b = en[key];
    if (a is! String || b is! String) continue;
    final pa = placeholder.allMatches(a).map((m) => m.group(1)).toSet();
    final pb = placeholder.allMatches(b).map((m) => m.group(1)).toSet();
    if (pa.length != pb.length || !pa.containsAll(pb)) {
      errors.add(
        'Platzhalter von "$key" unterscheiden sich zwischen de und en: $pa vs. $pb',
      );
    }
    final meta = de['@$key'];
    final needsMeta = pa.isNotEmpty;
    if (needsMeta && meta == null) {
      errors.add(
        '"$key" hat Platzhalter, aber keine @$key-Beschreibung (in de)',
      );
    }
  }

  if (errors.isNotEmpty) {
    for (final e in errors) {
      stderr.writeln('FEHLER: $e');
    }
    exit(1);
  }

  final out = Directory('lib/l10n')..createSync(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  for (final lang in languages) {
    File(
      '${out.path}/app_$lang.arb',
    ).writeAsStringSync('${encoder.convert(merged[lang])}\n');
  }
  final keyCount = de.keys.where((k) => !k.startsWith('@')).length;
  stdout.writeln(
    '${sorted.length} Fragmente, $keyCount Schlüssel zusammengeführt.',
  );
}
