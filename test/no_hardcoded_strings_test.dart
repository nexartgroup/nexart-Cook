import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Stellt sicher, dass in der Oberfläche keine festen Texte stehen: alle
/// sichtbaren Texte kommen aus der Lokalisierung (`context.l10n`).
void main() {
  final textLiteral = RegExp(
    r'''\b(?:Text|SelectableText)\(\s*(['"])([^'"$\n]*[A-Za-zÄÖÜäöüß]{2,}[^'"$\n]*)\1''',
  );
  final propertyLiteral = RegExp(
    r'''\b(?:tooltip|label|hintText|labelText|helperText|errorText|semanticLabel|semanticsLabel|title|subtitle|child: Text): (['"])([^'"$\n]*[A-Za-zÄÖÜäöüß]{2,}[^'"$\n]*)\1''',
  );

  test('lib/features und lib/shared enthalten keine festen UI-Texte', () {
    final findings = <String>[];
    for (final dir in <String>['lib/features', 'lib/shared']) {
      for (final file in Directory(
        dir,
      ).listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) {
          continue;
        }
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trimLeft().startsWith('//')) {
            continue;
          }
          if (textLiteral.hasMatch(line) || propertyLiteral.hasMatch(line)) {
            findings.add('${file.path}:${i + 1}: ${line.trim()}');
          }
        }
      }
    }
    expect(
      findings,
      isEmpty,
      reason: 'Feste Texte gefunden:\n${findings.join('\n')}',
    );
  });
}
