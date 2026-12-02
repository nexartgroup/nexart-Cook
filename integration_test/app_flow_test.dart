import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/e2e_flow.dart';

/// Ende-zu-Ende-Test der kompletten App (Rezept erstellen, Woche planen,
/// Personen zuweisen, Einkaufsliste, Kochmodus, Rezept abschließen).
/// Die Plattformdienste sind wie in den Widget-Tests durch Attrappen ersetzt,
/// damit der Ablauf reproduzierbar ist und offline läuft.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Rezept → Wochenplan → Personen → Einkauf → Kochmodus → Abschluss',
    runCriticalFlow,
  );
}
