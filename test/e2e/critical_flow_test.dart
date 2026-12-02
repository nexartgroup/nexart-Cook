import 'package:flutter_test/flutter_test.dart';

import '../support/e2e_flow.dart';

void main() {
  testWidgets(
    'Kritischer Ablauf: Rezept → Wochenplan → Personen → Einkauf → Kochmodus → Abschluss',
    runCriticalFlow,
  );
}
