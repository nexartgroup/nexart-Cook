#!/bin/bash
# Fragmente zusammenführen und Lokalisierungscode erzeugen.
set -euo pipefail
cd "$(dirname "$0")/.."
dart run tool/merge_arb.dart
flutter gen-l10n
