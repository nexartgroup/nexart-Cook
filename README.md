# neXart cook

Private, vollständig lokale Koch-App für Android (Flutter/Dart, Material 3 im Stil von nexart.de, Deutsch und Englisch).
Rezepte verwalten und importieren, die Woche planen, eine Einkaufsliste mit Vorratsabgleich erzeugen und Schritt für Schritt
im Kochmodus kochen, mit Timern, die nicht verloren gehen.

* **Offline zuerst.** Alle Daten liegen auf dem Gerät (SQLite + Bilddateien). Es gibt keine eigene Cloud, kein App-Konto, keine Telemetrie.
  Das Netz wird nur auf ausdrückliche Benutzeraktion genutzt, und nur für vier Dinge: ein Rezept von einem Weblink laden, ein Produkt über seinen Strichcode
  bei Open Food Facts nachschlagen (nur die Nummer geht hinaus), Produkte nach Namen und Fotos online suchen (nur die Suchwörter gehen an Open Food Facts bzw.
  Wikimedia Commons, ohne Anmeldung) und die Einkaufsliste an das eigene Bring!-Konto senden (ausdrückliche Ausnahmen vom Offline-Prinzip, vom Auftraggeber so festgelegt).
* **Datenintegrität zuerst.** Fachregeln werden in der Domäne und über Fremdschlüssel in der Datenbank erzwungen, nicht nur in der Oberfläche.

## Funktionen

| Bereich | Inhalt |
|---|---|
| Start | Wochenzentrale im Stil von nexart.de: Planen und Einkaufen mit Kennzahlen, "Woche vorschlagen" und "Einkaufen starten", dann nummerierte Abschnitte für heute, die Woche (Balken je Mahlzeit), den Einkauf, zuletzt Gekochtes und Schnellaktionen; Hell/Dunkel mit einem Tipp. Reiter: Start, Plan, Einkauf, Rezepte, Mehr |
| Wochenvorschlag | Rezepte für die freien Mahlzeiten ab heute, passend zu den Ernährungsformen der Personen, mit Vorrang für Vorrat, Favoriten und werktags Schnelles, abwechslungsreich; je Vorschlag tauschen, weglassen, Menge ändern; geplant wird erst beim Übernehmen |
| Rezepte | Liste mit Suche, Tags, Ernährungsformen, Profilfilter, Favoriten, Dauer; Detailansicht mit Skalierung; Editor mit strukturierten Zutaten und Schritten |
| Import | manuell, Text einfügen, PDF, Weblink, Foto (Texterkennung offline), Rezeptdatei, **Produkt** (online nach Namen suchen, mit Foto und Packungsinhalt, oder Strichcode fotografieren oder eintippen und bei Open Food Facts nachschlagen, dazu Fotos von Vorder- und Rückseite der Packung: daraus entsteht ein Rezept mit der Packung als Zutat, den Zutaten, die man laut Packung braucht, und der Zubereitung samt Timern; auf Wunsch kommt die Packung in den Vorrat); das Ergebnis ist immer vor dem Speichern bearbeitbar |
| Online-Suche | Produkte nach Namen (beim Anlegen eines Rezepts, einer Zutat, eines Einkaufs- oder Vorratsartikels) und Fotos fürs Rezept (Produktfotos aus Open Food Facts, freie Fotos aus Wikimedia Commons, mit Namensnennung) |
| Wochenplan | Wochen ab Montag, mehrere Rezepte pro Mahlzeit, beim Einplanen Frage nach der Menge (vorbelegt passend zum Rezept: Portionen und Stück je Person, sonst ein Ansatz; Schnellwahl), Mengen und Personen je Eintrag, Verschieben per Drag & Drop oder Menü, Woche kopieren, Hinweise zu Bestand ("aus Vorrat", "neu einkaufen"); die Rezeptauswahl nennt zuerst Gerichte, die laut Plan und Vorrat noch ganz machbar sind, dann teilweise machbare mit dem Hinweis, was fehlt |
| Haushalt | Haushalt, Personen mit Tags, Ernährungsformen und Einschränkungen, aktiv/inaktiv |
| Einkauf und Vorrat | automatisch aus dem Plan, Vorrat wird abgezogen, Warengruppen in der Reihenfolge des eigenen Ladens, Schnelleingabe ("2 l Milch, Brot"), Einkaufsmodus (große Zeilen, Bildschirm bleibt an), Abgleich mit der Bring!-Liste, eigene Artikel, Abhaken (Gekauftes landet im Vorrat), Teilen (Android-Share), Senden an eine Bring!-Liste über das Bring!-Konto (ein Tipp, Verbindung bleibt bestehen); Vorrat mit Namensvorschlägen aus Rezepten und früheren Einträgen, Kochen zieht die Zutaten ab (zuerst, was zuerst abläuft); Haltbarkeitsdatum mit einem Tipp (auch gleich nach dem Einkauf), "Bald fällig" im Vorrat und auf der Startseite, Rezepte zum Verwerten der Reste, die auch der Wochenvorschlag bevorzugt |
| Kochmodus | Vollbild, dunkel, Schrittnavigation, mehrere unabhängige Timer, visueller Alarm, Haptik, Schnell-Tipp, Fortschritt bleibt erhalten; **Sprachsteuerung** mit Androids Erkennung auf dem Gerät („weiter“, „zurück“, „Timer starten“, „Pause“, „fortsetzen“, „noch eine Minute“, „Alarm aus“) |
| Backup | `nexartcook-backup.json` oder `.json.gz`, optional AES-256-GCM-verschlüsselt, Wiederherstellung mit Erkennung am Inhalt; **automatische Sicherung** täglich oder wöchentlich in einen selbst gewählten Ordner auf dem Handy (die letzten 7 bleiben, mit Zurückholen); Rezept-Export/-Import |
| WLAN-Abgleich | zwei Handys im selben WLAN: eines wartet, das andere verbindet sich (wird gefunden oder per Adresse), beide vergleichen eine sechsstellige Zahl; abgeglichen werden Rezepte mit Fotos, Wochenplan, Einkauf, Vorrat, Personen und eigene Warengruppen, verschlüsselt und ohne Internet |
| Teilen | Rezepte als Datei; die **Woche samt Rezepten und Fotos** als Datei (z. B. über den Messenger), beim Übernehmen Zielwoche wählen, dazulegen oder ersetzen; Rezept- und Wochendateien aus anderen Apps direkt mit neXart cook öffnen |
| Einstellungen | Theme (hell/dunkel/System), Sprache, visueller Alarm, Bewegung reduzieren, Haptik, Bildschirm anlassen |

## Fachliche Regeln (höchste Priorität)

1. Schritte dürfen nur Zutaten des eigenen Rezepts verbrauchen (Domänenvalidierung und zusammengesetzter Fremdschlüssel in SQLite).
2. Alle Zutaten müssen über die Schritte vollständig verbraucht werden. Überverbrauch blockiert das Speichern, Unter- und
   Nichtverbrauch wird als Warnung mit Restmenge angezeigt.
3. Bestände werden über mehrere geplante Mahlzeiten fortgeschrieben (`StockPlanner`): Beispiel TK-Pizza, eine Packung enthält 2 Pizzen;
   zwei Mahlzeiten mit je einer Pizza verbrauchen eine Packung, die zweite Pizza kommt aus dem Rest.
4. Die Einkaufsliste berücksichtigt vorhandene Bestände (Vorrat). Der Vorrat folgt dem Einkauf: Was abgehakt wird, landet als "gekauft" im
   Vorrat (`PantryItem.isPurchase`, die Herkunft steckt in der ID `buy:...`). Solange die Zeile abgehakt in
   der Liste steht, zählt ihr Eintrag nicht gegen den Bedarf (sonst verschwände sie sofort); nach "Abgehakte entfernen" ist es gewöhnlicher Vorrat und
   deckt den Bedarf, auch in Folgewochen. "Alle Haken zurücksetzen" nimmt die Einträge zurück. Beim Abschluss des Kochmodus und bei "Als gekocht
   markieren" im Rezept zieht `PantryConsumer` die Zutaten der gekochten Menge ab (Zutatenschlüssel gleich, Einheiten umrechenbar, nie negativ,
   zuerst das mit der nächsten Haltbarkeit, mit Rückgängig). "Abgehakte entfernen" gibt den gekauften Einträgen eine neue ID, damit ein späteres
   Abhaken derselben Zeile sie nicht überschreibt.
4a. Haltbarkeit (`PantryItem.expiresOn`, letzter guter Tag, freiwillig): Was bis zum ersten Tag der Einkaufswoche (frühestens heute) abgelaufen ist,
   deckt weder Bedarf noch "alles da". "Bald fällig" sind abgelaufene und innerhalb von 7 Tagen fällige Einträge (`Expiry`); `LeftoverPlanner` nennt,
   was die bis dahin geplanten Mahlzeiten nicht verbrauchen, und Rezepte dafür.
5. Wochen beginnen am Montag (`lib/core/week.dart`, ISO-Kalenderwochen).
6. Eine Mahlzeit kann mehrere Rezepte enthalten; 7. einzelnen Personen können unterschiedliche Rezepte zugewiesen werden.
8. Timer gehen beim Schrittwechsel nicht verloren: Restzeiten werden aus Zeitstempeln rekonstruiert, nicht aus Widget-Zuständen.
9. Alles funktioniert offline, außer Weblink-Import, Produkt- und Fotosuche und Bring!-Übergabe. 10. Es werden nie Daten ohne ausdrückliche Benutzeraktion übertragen
   (Nachschlagen und Online-Suche fragen vorher um Erlaubnis; gesendet werden nur die Strichcode-Nummer bzw. die Suchwörter).
11. Die Rezeptauswahl für den Wochenplan ordnet nach Verfügbarkeit (`AvailabilityPlanner`): freier Vorrat = Vorrat minus Bedarf der ab heute geplanten Mahlzeiten
    (`StockPlanner.simulate`); zuerst Rezepte, deren Zutaten noch vollständig da sind, dann teilweise machbare mit "x von y Zutaten da" und "Es fehlen: ...", dann der Rest.

## Architektur

```
lib/
  core/       ids, Clock, Montag-Wochen, JSON-Hilfen, Hintergrund-Runner (Isolates)
  domain/     reine Dart-Logik ohne Flutter
    models/     Rezept, Zutat, Schritt, Person, Haushalt, Plan, Einkauf, Kataloge
    units/      Einheiten, Mengen, Umrechnung nur zwischen kompatiblen Einheiten, Formatierung/Parser
    recipes/    Validator (Verbrauchsprüfung), Skalierung, Suche/Filter
    planning/   StockPlanner, ShoppingCalculator, NextMealFinder
    cooking/    CookingSession, StepTimer (zeitstempelbasiert)
    backup/     BackupData, Codec, Kryptografie, Migrationen, Validator
    sync/       Abgleich zweier Bestände (Zusammenführen gegen den letzten gemeinsamen Stand)
    exchange/   Austauschformate für Rezepte und geteilte Wochen
    importing/  Zutatenzeilen-, Text-, HTML/JSON-LD- und PDF-Parser, RecipeDraft
  data/       Persistenz und Plattformdienste
    database/   Schema-Migrationen, AppDatabase
    sqlite/     Repositories auf SQLite;  memory/  InMemoryStore für Tests
    images/     Bilder als Dateien (JPEG, EXIF-korrigiert, max. 1600 px)
    sync/       Verbindung im WLAN (TCP, Auffinden per UDP), Verschlüsselung, Ablauf des Abgleichs
    services/   Backup, Teilen, Dateien, OCR, Ordnerzugriff und geöffnete Dateien (Kotlin-Kanäle), Web-Abruf, Bildschirm-Wachhalten, Import
  state/      ChangeNotifier-Controller (settings, catalog, household, recipes, plan, shopping, cooking, bring, auto backup)
  app/        AppServices (Dienste), AppState (Verdrahtung/Composition Root), NexartCookApp
  shared/     Theme (nexart.de: Marineblau, Haarlinien, Monospace), gemeinsame Widgets, Formatierung, Fehlertexte
  features/   Oberfläche je Bereich (home, recipes, import, plan, household, shopping, settings, cooking)
l10n/fragments/  Übersetzungstexte je Bereich (de/en), werden zu lib/l10n/app_{de,en}.arb zusammengeführt
```

Abhängigkeitsrichtung: `features → state → data/domain`, `domain` kennt weder Flutter noch Plattform. Plattformzugriffe laufen über
Schnittstellen (`ShareService`, `FileService`, `FolderService`, `IncomingFiles`, `OcrEngine`, `WebFetcher`, `ImageStore`, `ScreenAwake`), die in Tests durch Attrappen ersetzt werden.

### State Management

**provider + ChangeNotifier.** Gründe: kleine, etablierte Abhängigkeit, kein Code-Generator, gut testbar (Controller sind reine
Dart-Objekte mit Repository-Schnittstellen). `AppState` erzeugt alle Controller einmal und stellt sie über `MultiProvider` bereit;
Widgets lesen mit `context.watch<…>()` (Rebuild) und lösen Aktionen mit `context.read<…>()` aus. Der `CookingController` läuft
unabhängig von Widgets: Timer sind Zeitpunkte (`endsAtMs`), ein Sekundentakt läuft nur, solange der Kochmodus sichtbar ist.

### Lokalisierung

Alle Texte stehen in `l10n/fragments/<bereich>.{de,en}.json`. `tool/l10n.sh` führt sie zusammen, prüft die Parität beider Sprachen
und erzeugt `AppLocalizations` (`flutter gen-l10n`). Ein Test (`test/l10n_parity_test.dart`) sichert gleiche Schlüssel und Platzhalter.
Katalogtexte (Einheiten, Warengruppen, Ernährungsformen) tragen eigene Übersetzungen (`LocalizedText`).

### Design

Die Oberfläche folgt dem Stil von nexart.de, bewusst schlicht: dunkles Marineblau (`#0e1720`) als Standard der Website bzw. kühles Hellgrau
(`#eef2f6`), ein blauer Akzent (`#3fa9f5` dunkel, `#1570b0` hell), Haarlinien statt Schatten, Radien 12 (Karten) und 8 (Bedienelemente),
Datum und Kennzeichen (Tags) in Monospace und ein kaum sichtbares Raster im Hintergrund der Startseite. Petrol steht für Hilfsfarbe und
erledigte Zustände, Bernstein für Warnungen, Korall für Fehler. Es gibt keine Bilder, Animationen oder eingebundenen Schriften: Text nutzt
die Systemschrift, Monospace die Systemschrift des Geräts. Die Farben liegen zentral in `lib/shared/theme` (`AppTheme`, `NexColors`);
`test/shared/theme_contrast_test.dart` prüft für beide Themes den Kontrast (Text 4,5:1, Rahmen von Eingabefeldern 3:1).

## Verwendete Dependencies

| Paket | Zweck |
|---|---|
| `provider` | State Management |
| `sqflite` (+ `path`, `path_provider`) | SQLite-Persistenz |
| `intl`, `flutter_localizations` | Lokalisierung, Datums- und Zahlenformate |
| `cryptography` | AES-256-GCM und PBKDF2 (reines Dart, plattformunabhängig, in Tests lauffähig) |
| `image` | Bilder skalieren, EXIF-Ausrichtung, JPEG-Kodierung |
| `zxing_lib` | Strichcodes (EAN-13, EAN-8, UPC-A) aus Fotos lesen, reines Dart (Apache 2.0), läuft im Hintergrund-Isolate |
| `image_picker`, `file_picker` | Kamera/Galerie bzw. Dateiauswahl über Systemdialoge (keine eigenen Kamera- oder Speicherberechtigungen) |
| `share_plus` | Share-Sheet für Backups, Rezepte und die Einkaufsliste |
| `wakelock_plus` | Bildschirm im Kochmodus anlassen |
| `flutter_secure_storage` | Bring!-Konto (Schlüssel, optional Passwort) im Android-Schlüsselspeicher (Keystore) |
| `flutter_lints`, `sqflite_common_ffi`, `integration_test` | Entwicklung und Tests |

Texterkennung (OCR) für Fotoimport: Tesseract 5.5.1 über die mitgelieferte Android-Bibliothek `android/app/libs/tesseract4android-release.aar`
(aus dem Paket `flutter_tesseract_ocr` 0.4.31) mit den Sprachdaten `deu` und `eng` aus `assets/tessdata/` (`tessdata_fast`). Die Kotlin-Brücke
heißt `OcrChannel`; alles läuft auf dem Gerät.

Strichcodes (Produkt-Import) liest `zxing_lib` aus einem **Foto**, das der Benutzer mit der Kamera-App des Telefons macht (`image_picker`, kein Kamerazugriff der App,
keine Kamera-Berechtigung), vollständig auf dem Gerät: `BarcodeImageDecoder` probiert mehrere Auflösungen und beide Ausrichtungen, danach liest die Texterkennung die
Ziffern unter dem Strichcode (`Barcode.findAll`, mit Prüfziffer). **Bewusst kein Google-ML-Kit- oder Play-Services-Scanner:** dessen Bibliotheken senden laut
Googles Datenschutz-Offenlegung Diagnose- und Nutzungsdaten (Gerätemodell, Android- und App-Version, Kennungen, Leistungswerte) an Google; das widerspricht der Vorgabe
"keine Telemetrie, keine Analytics" und würde eine zusätzliche Berechtigung (`ACCESS_NETWORK_STATE`) mitbringen. Ein Live-Scanner wäre damit bequemer, kostet aber diese
Zusage (oder die Kamera-Berechtigung für eine eigene Vorschau); die Entscheidung dafür liegt beim Auftraggeber.
Das Nachschlagen nutzt die Open-Food-Facts-API v2 (`GET https://world.openfoodfacts.org/api/v2/product/<Nummer>.json?fields=...`) mit eigenem User-Agent
(`neXart-cook/<Version> (Android; https://nexart.de)`); es geht nur die Nummer hinaus, nach ausdrücklicher Zustimmung (dauerhaft abschaltbar in den Einstellungen).

## Online-Quellen (ohne Anmeldung)

| Quelle | Wofür | Aufruf | Lizenz | Grenzen |
|---|---|---|---|---|
| Open Food Facts, Namenssuche | Produkte nach Namen, Packungsinhalt, Produktfotos | `GET https://search.openfoodfacts.org/search?q=...` | Datenbank ODbL, Inhalte DbCL, Fotos CC BY-SA | Angaben von Freiwilligen (Tippfehler, Lücken), wenige Suchen pro Minute, keine Zubereitung |
| Open Food Facts, API v2 | Details zu einem Produkt (Strichcode) | `GET https://world.openfoodfacts.org/api/v2/product/<Nummer>.json` | wie oben | 15 Abfragen pro Minute und Anschluss |
| Wikimedia Commons | freie Fotos zu Zutaten und Gerichten | MediaWiki-API `w/api.php` (Suche im Dateinamensraum) | je Foto, mit Urheber | 200 Abfragen pro Minute mit User-Agent |

* Gesucht wird nur auf Knopfdruck (nie beim Tippen). Weil die Namenssuche sonst jedes Wort verlangt, fragt die App zuerst nach mindestens zwei Wörtern
  ("La Mia Familia Vier Käse" findet so auch "La Famila 4 Käse"), bei Bedarf fehlertolerant, und sortiert selbst (`ProductQuery`).
* Mengenangaben wie "2 x 340 g" oder "6 Stück" liest `PackInfo`: Mehrere Stück ergeben ein Rezept mit so vielen Stück (eine einzelne Pizza "1 Stück"), sonst "1 Packung".
* Fotos werden nur von `images.openfoodfacts.org`, `upload.wikimedia.org` und `thumb.wikimedia.org` geladen (verschlüsselt, begrenzte Größe, `HttpImageFetcher`).
  Die Namensnennung wird mit dem Rezept gespeichert (`Recipe.imageCredit`) und unter dem Foto angezeigt.
* Rezeptdatenbanken (Wikibooks-Kochbuch, TheMealDB) sind nicht eingebunden.

## Persistenz

SQLite (`sqflite`), normalisiertes Schema mit Fremdschlüsseln (`PRAGMA foreign_keys = ON`):

| Tabelle | Inhalt |
|---|---|
| `households`, `persons` | Haushalt und Personen (Tags, Ernährungsformen, Einschränkungen, aktiv, Reihenfolge) |
| `recipes`, `recipe_ingredients`, `recipe_steps`, `step_ingredient_uses` | Rezepte; `step_ingredient_uses` verweist per zusammengesetztem Fremdschlüssel `(recipe_id, ingredient_id)` nur auf Zutaten desselben Rezepts |
| `meal_entries`, `meal_entry_persons` | Wochenplan (Datum, Slot, Rezept, Menge, Personen) |
| `manual_shopping_items`, `shopping_checks`, `pantry_items` | Einkauf (eigene Artikel, abgehakte Zeilen je Woche) und Vorrat (Haltbarkeit in `expires_on` seit Schemaversion 3) |
| `custom_categories`, `settings` | eigene Warengruppen, Einstellungen als Schlüssel/JSON |
| `cooking_session` | der laufende Kochvorgang inklusive Timern |

* **Migrationen:** `AppMigrations.all` ist eine nur anhängende Liste, die Datenbankversion ist die Anzahl der Schritte. Jede Migration läuft
  in einer Transaktion und wird bei einem Fehler zurückgerollt. Eine neuere Datenbank als die App wird nicht geöffnet
  (`StorageException.databaseTooNew`), statt Daten zu beschädigen.
* **Speichern** von Rezepten nutzt Einfügen + Aktualisieren (nie `REPLACE`), damit keine Kaskaden Daten löschen. `replaceAll` (Restore) ist atomar.
* **Bilder** liegen als JPEG-Dateien im App-Verzeichnis, die Datenbank enthält nur die Bild-ID (und bei Fotos aus offenen Quellen die Namensnennung,
  Spalte `image_credit` seit Schemaversion 2).
* Der Kochfortschritt wird nach jeder Änderung gespeichert und beim Start wiederhergestellt.

## Datenmodell (Auszug)

* `Recipe`: `id`, `name`, `yieldQuantity` (z. B. 4 Portionen, 2 Stück), `scalingMode` (`batch` rundet Packungen auf, `linear`), `ingredients`, `steps`, `tags`, `dietIds`, `imageId`, `imageCredit`, `favorite`, `lastCookedAt`
* `Ingredient`: `id`, `name`, `amount`, `unitId`, `categoryId`, `conversion` (z. B. 1 Zehe = 5 g, nur für diese Zutat), `note`
* `RecipeStep`: `text`, optional `timerSeconds`, `uses` (Liste von `StepIngredientUse`: Zutat, Menge, Einheit)
* `PlannedMealEntry`: `date`, `slotId` (Frühstück/Mittag/Abendbrot), `recipeId`, `quantity`, `personIds`, `position`
* `CookingSession`: Rezept, Portionen, Schritt, Pause, Timer je Schritt (`StepTimer`: Zustand, Dauer, `endsAtMs`, Restzeit bei Pause)

Mengen sind `Quantity(amount, unitId)`. Umrechnung findet nur zwischen kompatiblen Einheiten statt (g/kg, ml/l/EL/TL, Stück/Packung nur mit
Zutaten-Umrechnung); sonst bleiben Bedarfe getrennt.

## Backupformat

Datei `nexartcook-backup.json` (UTF-8, lesbar) oder `nexartcook-backup.json.gz` (GZip), Verschlüsselung optional (`.json.gz.enc`):

```json
{
  "format": "nexartcook-backup",
  "version": 1,
  "createdAt": "2026-10-07T10:00:00Z",
  "app": { "name": "neXart cook", "version": "1.0.0" },
  "includesImages": true,
  "summary": { "persons": 3, "recipes": 12, "mealPlanEntries": 14, "manualShoppingItems": 2, "pantryItems": 5, "images": 9 },
  "data": {
    "household": {}, "persons": [], "categories": [], "recipes": [], "mealPlan": [],
    "shopping": { "manualItems": [], "checks": [] }, "pantry": [], "settings": {}, "cookingSession": null
  },
  "images": { "<id>": { "mime": "image/jpeg", "data": "<base64>" } }
}
```

* Beim Wiederherstellen wird am **Inhalt** erkannt (Magic Bytes `ENC`, GZip `1f 8b`, JSON `{`), nicht an der Endung.
* Das Backup wird vollständig geprüft (Struktur, Verweise, Verbrauchsregeln), bevor die Datenbank angefasst wird. Danach werden zuerst die Bilder
  geschrieben, dann die Datenbank atomar ersetzt, zuletzt nicht mehr referenzierte Bilder entfernt. Schlägt etwas fehl, bleibt der alte Bestand unverändert.
* `version` wird über `BackupMigrator` schrittweise auf die aktuelle Version gehoben; neuere Versionen werden abgelehnt.
* Rezept-Export/-Import (`nexartcook-recipes.json`, Format `nexartcook-recipes`) kennt die Varianten *minimal* (Zutaten, Schritte, Tags) und *vollständig* (mit Bildern und Metadaten).
  Beim Import erhalten Rezepte, Zutaten und Schritte neue IDs.
* Geteilte Woche (`nexartcook-woche-<Jahr>-KW<nn>.json`, Format `nexartcook-week`): Mahlzeiten (Wochentag, Mahlzeit, Menge, Namen der Mitessenden), Rezepte und Fotos.
  Beim Übernehmen wird ein vorhandenes Rezept mit gleichem Namen, gleicher Ergiebigkeit und gleichen Zutaten genutzt (`WeekImporter`), Personen werden über den Namen zugeordnet.
  Andere Apps öffnen solche Dateien über `ShareReceiverActivity` (nur `content://`, `application/json`); es wird immer erst eine Vorschau gezeigt.
* Automatische Sicherung (`AutoBackupController`): ohne Hintergrunddienst und ohne Speicherberechtigung. Beim Öffnen und Verlassen der App wird, wenn der Zeitraum erreicht ist
  und sich der Bestand geändert hat, `nexartcook-auto-<Datum>_<Zeit>.json.gz` in den per Storage Access Framework gewählten Ordner geschrieben (`FolderChannel.kt`).
  Die Einstellungen dazu liegen in `auto_backup.json` außerhalb der Datenbank, also weder in Backups noch beim Wiederherstellen überschrieben.

## Sprachsteuerung

* Nur `SpeechRecognizer.createOnDeviceSpeechRecognizer` (ab Android 12); gibt es keine Erkennung auf dem Gerät, bleibt die Funktion aus. Der Cloud-Erkenner
  wird nie benutzt, kein Ton verlässt das Handy.
* Das Mikrofon (`RECORD_AUDIO`) wird erst beim Einschalten erfragt und nur genutzt, solange der Kochmodus offen und die App im Vordergrund ist.
* Nur kurze Zurufe zählen (höchstens fünf Wörter); beendet oder verworfen wird per Zuruf nichts. Klingelt ein Timer, macht „weiter“ zuerst den Alarm aus.

## WLAN-Abgleich

* **Verbindung:** Das wartende Handy öffnet TCP-Port 47632 (sonst einen freien) und antwortet auf Suchanfragen per UDP (Port 47631). Nur während die
  Abgleich-Seite wartet oder verbindet; kein Hintergrunddienst.
* **Verschlüsselung:** X25519-Schlüsselaustausch, bei dem das verbindende Handy sich zuerst per SHA-256 auf seinen Schlüssel festlegt; aus dem Geheimnis
  (HKDF) entstehen je Richtung ein AES-256-GCM-Schlüssel und eine sechsstellige Zahl, die beide vergleichen. Ohne Bestätigung auf beiden Seiten wird nichts übertragen.
* **Zusammenführen** (`SyncMerger`): gegen den beim letzten Abgleich mit diesem Handy gespeicherten Stand; Änderungen und Löschungen einer Seite wandern mit,
  Ändern geht vor Löschen, beim Rezept gewinnt die neuere Fassung, beim Vorrat addieren sich die Mengenänderungen, sonst Feld für Feld (im Zweifel das wartende Handy).
  Beim ersten Mal wird alles vereinigt und Gleiches (Rezept, Person, Mahlzeit, Vorrat) zu einem Eintrag. Jeder neue Stand wird vollständig geprüft, bevor er den alten ersetzt.
  Einstellungen, Haushaltsname und laufender Kochvorgang bleiben je Handy.

## Verschlüsselung

AES-256-GCM mit einem per PBKDF2-HMAC-SHA256 (200 000 Iterationen) aus dem Passwort abgeleiteten Schlüssel. Aufbau der Datei (Big-Endian):

```
0   3 Byte   Magic "ENC"
3   1 Byte   Formatversion (1)
4   4 Byte   PBKDF2-Iterationen
8  16 Byte   Salt (zufällig)
24 12 Byte   Nonce (zufällig)
36  n Byte   Ciphertext (GZip-komprimiertes Backup-JSON)
..  16 Byte  GCM-Tag
```

Header und Nonce gehen als zusätzliche authentifizierte Daten (AAD) in GCM ein. Das Passwort wird nie gespeichert; ein falsches Passwort oder eine
veränderte Datei führt zu einer verständlichen Fehlermeldung, nie zu halb wiederhergestellten Daten. **Wer das Passwort vergisst, kann das Backup nicht wiederherstellen.**

## Build-Anleitung

Voraussetzungen: Flutter 3.41.6 (Dart 3.11.4), Android SDK 36 mit Build-Tools 36.0.0, JDK 17 oder 21. Gradle 8.14, Android Gradle Plugin 8.11.1 und
Kotlin 2.2.20 sind im Projekt festgelegt. Beim ersten Android-Build muss `dl.google.com` erreichbar sein (Google Maven), außerdem
`repo1.maven.org`, `plugins.gradle.org`, `services.gradle.org`, `storage.googleapis.com` und `pub.dev`.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
# oder alles in einem Schritt, mit Prüfsumme und Größe:
tool/build_apk.sh
```

Nicht `flutter build apk --release --no-pub` verwenden, wenn zuvor `pub get`, `analyze` oder `test` lief: Die dabei erzeugte `GeneratedPluginRegistrant.java` kennt
das nur für Tests nötige Plugin `integration_test`, das in Release-Builds fehlt, und der Build bricht mit "package dev.flutter.plugins.integration_test does not exist" ab.
Ohne `--no-pub` erzeugt Flutter die Datei für den Release neu.

**APK-Pfad:** `build/app/outputs/flutter-apk/app-release.apk` (Application ID `de.nexart.nexart_cook`, Version 1.2.0+3, Build Variant `release`, minSdk 24, targetSdk 36). Bei jeder Änderung, die aufs Handy kommt, steigen Version und Build-Nummer (`pubspec.yaml` und `lib/core/app_info.dart`, ein Test prüft die Übereinstimmung).
Kleiner für 64-Bit-Handys: `flutter build apk --release --split-per-abi` erzeugt `app-arm64-v8a-release.apk` (ca. 37 MB, versionCode 2003 bei Build 3: Abi-Kennung mal 1000 plus Build-Nummer). Die Universal-APK hat die Build-Nummer als versionCode (3);
wer eine Variante installiert hat, sollte bei ihr bleiben, sonst lässt sich nicht darüber aktualisieren.
Ohne `android/key.properties` bzw. die Umgebungsvariablen `NEXART_KEYSTORE_*` wird mit dem lokalen Debug-Schlüssel signiert (per Sideload installierbar).
Details zu Signierung, Toolchain und Netzwerk: [`docs/android-build-notes.md`](docs/android-build-notes.md). Ein GitHub-Actions-Workflow
(`.github/workflows/build-apk.yml`) baut die APK ebenfalls.

App-Icon und Logo (neXart-N mit Kochmütze) ändern: `tool/icon/gen_icon.py` bearbeiten und `python3 tool/icon/gen_icon.py --png` ausführen; es erzeugt das adaptive Icon samt Themed-Icon-Ebene, die PNG-Rückfälle und `assets/branding/logo.png` (siehe [`docs/android-build-notes.md`](docs/android-build-notes.md), Abschnitt "Icon und Splash").

Übersetzungen ändern: Fragmente in `l10n/fragments/` bearbeiten, dann `tool/l10n.sh`. Weitere Entwicklerhinweise (Controller-API, Konventionen, Test-Harness): [`docs/dev-guide.md`](docs/dev-guide.md).

## Test-Anleitung

```bash
flutter test                    # alle Unit- und Widget-Tests (headless, ohne Gerät)
flutter test test/domain        # nur Fachlogik
flutter test test/features      # Oberfläche je Bereich
flutter test test/e2e           # Ende-zu-Ende-Ablauf über die echte App-Oberfläche (headless)
flutter test integration_test -d <gerät>   # derselbe Ablauf als Integrationstest auf Emulator/Gerät
```

* `test/domain`: Einheiten und Umrechnung, Skalierung, Verbrauchsvalidierung, Bestandsfortschreibung (TK-Pizza), Einkaufsberechnung, Wochenlogik
  (Montag), Timer und Kochsitzung, Backup (Roundtrip, GZip, Verschlüsselung, falsches Passwort, Manipulation, Migration), Rezept-Austausch, Import-Parser
  (Text, HTML/JSON-LD, PDF mit echten Fixtures), nächste Mahlzeit.
* `test/data`: Repository-Verträge gegen SQLite (FFI) und InMemory, Schema-Migrationen (inkl. Rollback), Fremdschlüssel, Backup-Service inklusive Restore-Rollback.
* `test/features`: Widget-Tests je Bereich (Rezeptliste, Editor, Wochenplan, Einkaufsliste, Kochmodus, Timer, Startseite, Import, Haushalt, Einstellungen, Backup).
  Sie prüfen auch Überläufe bei 360×640 und Textskalierung 1,3, Touch-Ziele und Semantik-Labels.
* `test/e2e` und `integration_test`: der kritische Ablauf aus der Anforderung (Personen anlegen → Rezept "TK-Pizza" mit 2 Pizzen je Packung erstellen →
  Wochenplan, Anna und Ben essen je eine Pizza, Bestand danach 0 → Einkaufsliste mit Pizza, bei einer weiteren Pizza 2 Packungen → Kochmodus, Timer starten,
  Schritt wechseln, zurück, Timer läuft korrekt weiter → Rezept abschließen). Beide teilen `test/support/e2e_flow.dart`.
* `test/l10n_parity_test.dart` und `test/no_hardcoded_strings_test.dart`: gleiche Schlüssel/Platzhalter in Deutsch und Englisch, keine festen Texte in der Oberfläche.
* `test/support`: Testumgebung (`TestEnv`, feste Uhr Mittwoch 7.10.2026 10:00, Attrappen), keine echten Netz- oder Plugin-Zugriffe.

## Bekannte Einschränkungen

* **Geprüft am 6.10.2026 auf einem Mac (Apple Silicon):** `flutter analyze` ohne Meldungen, alle Tests grün, `flutter build apk --release` erfolgreich (Universal-APK
  92 MB und Einzel-APKs je ABI). Danach lief die APK in einem Android-16-Emulator (Pixel 8, arm64, Google APIs): App-Start, Foto-Import mit Tesseract-Texterkennung auf
  dem Gerät, PDF-Import, Weblink-Import (online und offline), Kamera-Aufruf, Rezept speichern/löschen, Haushalt, Wochenplan, Einkaufsliste, Teilen,
  Kochmodus mit Timer (Schrittwechsel, Hintergrund, Beenden der App, Alarm beim Ablauf, Portionsskalierung), Backup (JSON, GZip-Verschlüsselung, falsches Passwort,
  defekte und zu neue Dateien) und Wiederherstellen, Sprach- und Themenwechsel samt Persistenz nach dem Beenden, Hoch- und Querformat, Systemschrift 150 %.
* **Geprüft am 6.10.2026 mit Version 1.2.0+3 (Release-APK, Emulator Android 16, arm64):** Produkt-Import mit Fotos aus der Galerie: Strichcode aus einem erzeugten Foto gelesen,
  Abfrage gegen die **echte** Open-Food-Facts-Schnittstelle (Testprodukt 4006381333931), Einwilligung und "Nicht mehr fragen", Texterkennung (Tesseract) auf nachgestellten Fotos von Vorder- und Rückseite,
  daraus ein Rezept im Editor (Packung, 250 g Spaghetti, 200 g gemischtes Hackfleisch, zwei Schritte, Timer 5 Min., "Alle Zutaten werden vollständig verbraucht"), Speichern, "Packung in den Vorrat legen",
  Rezeptauswahl im Plan mit "alles da" und "2 von 3 Zutaten da / Es fehlen: ...", Einstellungen. Die gemergte Manifest-Berechtigungsliste der Release-APK enthält nur `INTERNET`.
* **Geprüft am 2.12.2026 mit Version 1.3.0+4 (Release-APK, Emulator Android 16, arm64, als Update über 1.2.0+3 mit vorhandenen Daten):** Datenbankmigration auf
  Schemaversion 2, **echte** Namenssuche ("La Mia Familia 4" findet "La Famila 4 Käse" mit Foto und 480 g), Rezept daraus mit Produktfoto und Namensnennung,
  Fotosuche in Open Food Facts und Wikimedia Commons samt Übernahme, Mengenfrage beim Einplanen. `flutter analyze` ohne Meldungen, 1388 Tests grün.
* **Nicht geprüft:** ein echtes Telefon (Haptik, Kamera-Qualität, Texterkennung und Strichcode-Lesen mit echten Fotos von Packungen, TalkBack), die 32-Bit-Variante `armeabi-v7a` zur Laufzeit,
  Geräte mit 16-KB-Speicherseiten (die Bibliotheken sind ausgerichtet, ein Lauf auf einem solchen Abbild steht aus), das Rezeptdatei-Format
  (`nexartcook-recipes.json`) über die Dateiauswahl.
* Texterkennung (Foto-Import) und PDF-Import: Scans und Fotos liefern je nach Qualität unvollständige Texte; deshalb ist das Ergebnis immer im Editor prüfbar.
  Verschlüsselte PDFs und reine Bild-PDFs werden erkannt, aber nicht gelesen (für Bild-PDFs hilft der Foto-Import); sehr ungewöhnliche PDF-Layouts können die
  Lesereihenfolge verändern.
* Läuft ein Timer ab, während die App geschlossen ist, gibt es keine Benachrichtigung (keine Hintergrunddienste/Benachrichtigungsrechte, bewusst offline und
  rechtefrei). Beim nächsten Öffnen erscheint der abgelaufene Timer sofort mit Alarm.
* **Wochenvorschlag.** Zum Frühstück werden nur Rezepte mit dem Tag "frühstück" vorgeschlagen; Nachtisch, Kuchen und Snacks nicht als Hauptmahlzeit.
* **Automatische Sicherung** läuft nur, wenn die App geöffnet oder verlassen wird, und ist unverschlüsselt. Nach einer Neuinstallation muss der Ordner neu gewählt werden.
* **Teilen** geht über Dateien; Links bräuchten einen Server, den die App bewusst nicht hat. Manche Apps reichen `.json`-Dateien mit anderem Typ weiter; dann über
  "Plan" › Menü › "Geteilte Woche übernehmen" die Datei wählen.
* **Sprachsteuerung** ist noch nicht mit echter Sprache geprüft (der Emulator hat kein Mikrofon); je nach Gerät gibt es beim erneuten Zuhören einen Ton.
* **WLAN-Abgleich** braucht ein Netz, in dem Geräte einander erreichen (Gast-Netze trennen sie oft). Geprüft zwischen Android-Emulator und Mac, noch nicht
  zwischen zwei echten Handys.
* **Haltbarkeit.** Die App schätzt keine Daten, man tippt sie an. Ablaufendes wird in der App angezeigt (Vorrat, Startseite), eine Benachrichtigung
  gibt es nicht. Vorrat und Zutat finden sich über den Namen ("Milch"), ein langer Produktname wie "Frische Vollmilch 3,5 %" passt nicht dazu.
* **Bring!-Abgleich** liest die Liste über dieselbe inoffizielle Schnittstelle wie das Senden und lädt Bring!s öffentliche Artikelnamen (Katalogartikel heißen
  dort in Schweizer Schreibweise). Er ist bisher nur gegen Testserver und Attrappen geprüft, nicht mit einem echten Konto.
* **Online-Suche.** Die Namenssuche (search.openfoodfacts.org) ist ein neuerer Dienst von Open Food Facts; ändert er sich, meldet die App einen Fehler, und
  Strichcode und Fotos funktionieren weiter. Produkte stehen dort teils unter anderer Schreibweise oder ohne Mengenangabe und Foto; alles wird vor dem
  Speichern im Editor geprüft. Eine Zubereitung liefert die Datenbank nicht. Allgemeine Fotos aus Wikimedia Commons passen nicht immer zum Gericht.
* **Produkt-Import.** Open Food Facts kennt nicht jedes Produkt und hat kein Feld für die Zubereitung; sie und die Zutaten, die man zusätzlich braucht
  ("Das brauchen Sie: 250 g Spaghetti ..."), stammen aus der Texterkennung eines Fotos der Rückseite (`ProductTextAnalyzer`: Überschriften wie "Zubereitung" oder "So wird's gemacht",
  nummerierte Schritte, Sätze mit Kochverben; Wasser wird nicht als Zutat gezählt). Das ist heuristisch und hängt von der Fotoqualität ab; das Ergebnis wird im Editor geprüft.
  Das Rezept hat die Menge 1 Packung und die Packung als erste Zutat (damit Einkauf und Vorrat sie kennen); steht "Für 3 Portionen" auf der Packung, kommt das als Notiz
  ins Rezept. Das Lesen des Strichcodes aus einem Foto klappt bei scharfen, gut beleuchteten Aufnahmen aus etwa 15 cm; sonst die Nummer unter dem Strichcode eintippen.
  Open Food Facts begrenzt anonyme Abfragen (bei hoher Last kommt eine Meldung "überlastet"); die App meldet das verständlich und bietet "Erneut versuchen" an.
  **Geprüft ist bisher** die Abfrage gegen einen lokalen Testserver und die Antwortformate der echten Schnittstelle (Treffer und "nicht gefunden"), das Lesen erzeugter
  Strichcode-Fotos und die Textanalyse mit nachgestellten Packungstexten, nicht die Texterkennung mit echten Packungsfotos auf einem Telefon.
* Der Weblink-Import funktioniert nur online und nur nach Bestätigung (dauerhaft abschaltbar in den Einstellungen); ohne Netz erscheint eine verständliche Meldung und
  das Rezept kann manuell oder über "Als Text einfügen" angelegt werden. Seiten ohne maschinenlesbare Rezeptdaten werden best-effort aus dem Text gelesen und müssen
  geprüft werden. Das Bild der Webseite wird nicht geladen (ein zweiter Netzzugriff), JavaScript wird nicht ausgeführt.
* **Bring!-Übergabe über das Konto.** Bring! nimmt von anderen Apps keine Listen an (geprüft am 6.10.2026 mit Bring! 4.93.0 auf einem Galaxy S25 Ultra: das Teilen-Ziel
  `BringOpenRecipeFromActionSendActivity` liest nur Rezept-Links, der ältere Link-Weg `deeplink.getbring.com/import` bleibt ohne Wirkung, das Eingabefeld legt aus „A, B“
  nur einen Artikel an; Bring!s offizielle Schnittstelle erwartet eine öffentliche Webseite). Deshalb meldet sich der Benutzer mit E-Mail und Passwort bei Bring! an
  (Einstellungen oder Knopf „An Bring! senden“); die App spricht dann Bring!s **inoffizielle** REST-Schnittstelle (`api.getbring.com`, gleiche Aufrufe wie die
  Bring!-Clients von Home Assistant und Node) an: Anmelden (`v2/bringauth`), Schlüssel erneuern (`v2/bringauth/token`), Listen laden, Artikel hinzufügen
  (Sammelanfrage `v2/bringlists/<id>/items`, bei Ablehnung einzeln per `v2/bringlists/<id>`). Das Passwort geht nur an Bring!. Gespeichert werden Zugriffs- und Erneuerungsschlüssel
  sowie die gewählte Liste, und mit "Verbunden bleiben" (voreingestellt, abwählbar, in den Einstellungen entfernbar) auch das Passwort, damit sich die App bei einem
  abgelehnten Erneuerungsschlüssel still neu anmeldet und die Verbindung nie abreißt. Alles liegt verschlüsselt im Android-Schlüsselspeicher und nicht in Backups; Abmelden
  entfernt alles. Gesendet wird mit einem Tipp, ohne Rückfrage; die Meldung nennt die Liste und bietet "Liste ändern" an. Bring!
  kann die Schnittstelle jederzeit ändern; dann meldet die App einen verständlichen Fehler und bietet das Teilen-Menü an. Konten, die nur über Google oder Apple
  angelegt wurden, brauchen zuerst ein Bring!-Passwort. **Die echte Übergabe mit einem Bring!-Konto wurde bisher nur gegen einen lokalen Testserver und mit
  Fantasie-Zugangsdaten gegen die echte Schnittstelle geprüft** (Fehlerfälle), nicht mit einem echten Konto.
* Die Beschriftungen der unteren Navigationsleiste wachsen höchstens auf 130 % der Systemschrift, sonst brechen sie auf schmalen Handys mitten im Wort um; aus
  demselben Grund heißt der deutsche Reiter "Plan" statt "Wochenplan" (der Bildschirm selbst heißt weiter "Wochenplan"). Der übrige Inhalt skaliert voll mit.
* Die Backup-Vorschau beim Wiederherstellen zeigt kein Erstellungsdatum der Datei.
* Signatur: ohne eigenen Release-Schlüssel wird mit dem Debug-Schlüssel signiert. Ein Update über eine APK von einem anderen Rechner erfordert dann Deinstallation
  (vorher Backup exportieren).
