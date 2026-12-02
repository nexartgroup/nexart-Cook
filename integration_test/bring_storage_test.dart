import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nexart_cook/data/services/bring_account_store.dart';
import 'package:nexart_cook/data/services/bring_api.dart';

/// Läuft auf einem echten Gerät oder Emulator: prüft, dass das Bring!-Konto im
/// Android-Schlüsselspeicher abgelegt, von einer neuen Instanz gelesen und
/// wieder gelöscht werden kann (Hauptfall: App-Neustart).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Bring!-Konto übersteht Speichern, Neuinstanz und Löschen', (
    tester,
  ) async {
    await SecureBringAccountStore().clear();
    expect(await SecureBringAccountStore().read(), isNull);

    final account = BringAccount(
      session: BringSession(
        userUuid: 'user-1',
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        expiresAt: DateTime.utc(2030, 1, 2, 3, 4, 5),
        email: 'anna@example.com',
        name: 'Anna',
      ),
      listUuid: 'list-1',
      listName: 'Zuhause',
      password: 'geheim-123',
    );
    await SecureBringAccountStore().write(account);

    // Wie nach einem Neustart: neue Instanz, gleiche Daten.
    final read = await SecureBringAccountStore().read();
    expect(read, isNotNull);
    expect(read!.session.accessToken, 'access-token');
    expect(read.session.refreshToken, 'refresh-token');
    expect(read.session.expiresAt, DateTime.utc(2030, 1, 2, 3, 4, 5));
    expect(read.session.email, 'anna@example.com');
    expect(read.listUuid, 'list-1');
    expect(read.listName, 'Zuhause');
    expect(read.password, 'geheim-123');

    await SecureBringAccountStore().clear();
    expect(await SecureBringAccountStore().read(), isNull);
  });
}
