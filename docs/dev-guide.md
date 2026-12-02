# neXart cook – Entwicklerleitfaden (für alle, die an der Oberfläche arbeiten)

Offline-only Flutter/Dart-App (Android), Material 3 im Stil von nexart.de (Marineblau, Haarlinien, Monospace-Beschriftungen), Deutsch + Englisch.
Anforderungen: `/mnt/project-files/neXart Cook-instructions.txt` (56 Abschnitte; relevante Abschnitte stehen im jeweiligen Auftrag).

Umgebung: `source /opt/env.sh && export FLUTTER_ALLOW_ROOT=1`, Projekt `/home/claude/nexart_cook`.
Prüfen: `dart analyze lib test` (muss sauber sein), `flutter test test/<pfad>` (nur eigene Tests laufen lassen).

## Schichten

```
lib/core/      ids, clock (Clock/FakeClock), week (Montag-Wochen), json_utils, background (Isolate-Runner)
lib/domain/    reine Logik ohne Flutter: models/, units/, recipes/ (Validator, Skalierung, Suche), planning/ (Bestand, Einkauf),
               cooking/ (CookingSession, StepTimer), backup/, exchange/, importing/ (Parser)
lib/data/      repositories (Interfaces) + sqlite/ + memory/ (InMemoryStore für Tests), images/ (ImageStore), services/
lib/state/     ChangeNotifier-Controller (Provider): settings, catalog, household, recipes, plan, shopping, cooking
lib/app/       AppServices (Dienste), AppState (Verdrahtung), NexartCookApp (MaterialApp, Provider)
lib/shared/    theme/, widgets/, formatting.dart, error_messages.dart
lib/features/  Oberfläche je Bereich (home, recipes, import, plan, household, shopping, settings, cooking)
```

State-Management: **provider + ChangeNotifier**. Zugriff: `context.watch<RecipeController>()` (Rebuild) bzw.
`context.read<...>()` (Aktionen, Dienste). Dienste: `context.read<AppServices>()` (`images`, `share`, `files`, `importer`, `productImporter`, `productSearch`, `commonsSearch`, `imageFetcher`, `backup`, `clock`, `ocr`, `web`, `bringApi`).
`AppServices.copyWith(...)` tauscht in Tests einzelne Dienste aus.
`context.read<AppState>()` liefert alle Controller (z. B. `reloadAll()` nach Restore).

## Controller (lib/state) – öffentliche API in Kurzform

* `SettingsController`: `themeMode`, `languageCode?`, `visualAlertEnabled`, `reduceMotion`, `hapticsEnabled`, `keepScreenOn`, `webImportConsent`, `productLookupConsent`
  + `setThemeMode/setLanguage/setVisualAlertEnabled/...`, `effectiveReduceMotion(context)`.
* `CatalogController`: `categories` (System + eigene, sortiert), `customCategories`, `categoryById(id)`, `categoryName(id, lang)`, `slots`
  (Frühstück/Mittag/Abendbrot), `slotById`, `addCustomCategory(name, lang)`, `deleteCustomCategory(id)`.
* `HouseholdController`: `household`, `persons`, `activePersons`, `personById`, `newPerson(name:)`,
  `savePerson(person, {newImage, removeImage})`, `setActive(id, active:)`, `deletePerson(id)`, `renameHousehold(name)`.
* `RecipeController`: `recipes`, `visibleRecipes` (Suche+Filter), `byId`, `recipeMap`, `tagCounts`, `setQuery`, `filter`/`setFilter(RecipeFilter)`,
  `setProfileFilter(persons)`, `sort`/`setSort`, `clearFilters()`, `hasActiveFilters`, `newRecipe()`, `validate(recipe)` (RecipeValidationResult:
  `issues`, `errors`, `warnings`, `consumption` je Zutat mit `status` exact/under/over/unused, `remaining`), `save(recipe, {newImage, removeImage})`
  (wirft `RecipeInvalidException` bei Fehlern, z. B. Überverbrauch), `delete(id)`, `toggleFavorite`, `markCooked`, `duplicate(id, copyName:)`,
  `exportRecipes(ids, variant:)` → `ExchangeFile`, `parseExchange(bytes)` → `ExchangeParseResult`, `importExchange(result)`.
* `PlanController`: `weekStart` (Montag), `daysOfWeek`, `isCurrentWeek`, `weekOffset`, `isoWeek`, `isoYear`, `goToWeekOf(day)`, `nextWeek()`, `previousWeek()`,
  `goToToday()`, `entries`, `entriesFor(day, slotId)`, `entriesOnDay(day)`, `weekEntries`, `plannedSlotCount`, `entryById`, `consumptionFor(entryId)`
  (`unitsFromStock`, `batches`, `needsPurchase`), `suggestQuantity(recipe, personCount)`, `addEntry(...)`, `updateEntry(entry)`, `removeEntry(id)`,
  `moveEntry(id, date:, slotId:)`, `clearSlot(date, slotId)`, `copyWeekToNext()`, `today`.
* `ShoppingController`: `targetWeek`, `weekKey`, `result` (`ShoppingListResult`: `lines`, `byCategory`, `openCount`), `setTargetWeek`, `nextWeek/previousWeek/followPlanWeek`,
  `toggle(line)`, `setChecked`, `clearChecked()`, `uncheckAll()`, `addManual(name:, categoryId:, quantity:)`, `updateManual`, `deleteManual`, `pantry`,
  `savePantryItem(id:, name:, quantity:)`, `deletePantryItem`, `consumeRecipe(cooked)` (zieht die Zutaten eines gekochten Gerichts vom Vorrat ab, liefert
  `PantryUsage`), `undoUsage(usage)`, `lastUsage`/`clearLastUsage()`, `suggestions` (Namensvorschläge aus Rezepten, Vorrat, manuellen Artikeln und Rezeptnamen),
  `buildShareText(categoryName:, formatLine:, header:)`. Abhaken legt über `PantryItem.purchaseIdForAuto/ForManual` einen Vorratseintrag an (Herkunft in der ID
  `buy:...`); `setChecked`, `uncheckAll` und `clearChecked` halten ihn nach (siehe README, Fachliche Regel 4).
* `BringController`: `isConnected`, `hasList`, `email`, `listName`, `connect(email, password)`, `fetchLists()`, `selectList(list)`, `send(entries)`, `forgetPassword()`, `disconnect()`, `hasStoredPassword`
  (Konto, Schlüsselerneuerung und Fehler `BringException`; UI in `lib/features/bring/`, Dienst `lib/data/services/bring_api.dart`).
* `CookingController`: `session`, `isActive`, `recipe`, `scaledRecipe`, `stepIndex`, `stepCount`, `isFirstStep/isLastStep`, `isPaused`, `progress`, `timerFor(i)`,
  `activeTimers`, `pendingAlerts`, `ticks` (ValueNotifier<int> für Countdown-Anzeigen), `timerFinished` (Stream<int> je abgelaufenem Timer), `start(recipe, servings:)`,
  `goToStep/nextStep/previousStep`, `setServings`, `startTimer/pauseTimer/resumeTimer/resetTimer/extendTimer/acknowledgeTimer(i)`, `pauseSession/resumeSession`,
  `attachView()/detachView()` (Kochmodus sichtbar → Sekundentakt), `finish()` (vermerkt das Rezept und ruft `onCooked(scaledRecipe)` auf; dort zieht der
  Vorrat ab), `cancel()`, `nowMs`.

Fachregeln, die die Oberfläche NIE umgehen darf: Schritte dürfen nur Zutaten des eigenen Rezepts verbrauchen; Überverbrauch blockiert das Speichern
(`RecipeInvalidException`), Unter-/Nichtverbrauch ist nur eine Warnung; nur kompatible Einheiten werden umgerechnet (`UnitConverter`); Wochen beginnen am Montag
(`lib/core/week.dart`); Bilder liegen als Dateien (`AppServices.images`), nie als Blob.

## Gemeinsame Bausteine

* `lib/shared/theme`: `AppTheme.light()/dark()/cooking()` (Farbschemata nach den Design-Variablen von nexart.de), `AppColors` (nur die Alert-Farben
  `alertCoral/alertTeal`), `context.nex` (`NexColors`: card, raised, line, lineStrong, muted, grid, Signalfarben ok/sec/dsn/ki/gen/warn, `tint(farbe)`),
  `context.metaStyle` (Monospace-Beschriftung). Farben nie fest in Widgets schreiben, sondern aus `ColorScheme` oder `context.nex` nehmen; der Kontrast
  beider Themes ist in `test/shared/theme_contrast_test.dart` abgesichert.
* `lib/shared/widgets`: `PanelCard` (Karte, `tone: PanelTone.plain/accent/ok/warn/danger` für Hinweiskästen mit Streifen links), `GridBackground`
  (feines Raster), `TagChip` (Monospace-Kennzeichen), `BrandLogo`, `EmptyState`, `SectionTitle`, `NoticeBox` (`NoticeTone.info/warning/error`),
  `showSnack`, `confirmDialog`, `RecipeImage(imageId, ...)`, `PersonAvatar(person)`. Namensfelder für Vorrat und Einkaufsartikel: `showItemDialog(..., suggestions:)`
  mit `NameSuggestions.build/match` (`lib/domain/recipes/name_suggestions.dart`).
* `lib/shared/formatting.dart`: `context.l10n`, `context.languageCode`, `context.quantityText(Quantity)`, `context.unitLabel(id)`, `context.unitPickerLabel(id)`,
  `context.dietName(id)`, `formatMinutes(l10n, minutes)`, `formatCountdown(ms)`. Mengen immer über `AmountFormatter` (lokale Dezimaltrennzeichen, ½ ¼).
* `lib/shared/error_messages.dart`: `errorMessage(context, error)` – übersetzt jede Ausnahme in einen verständlichen Text. Rohe `e.toString()`-Texte NIE anzeigen.
* Eingaben von Mengen: `AmountParser.parse(text)` (`lib/domain/units/amount_parser.dart`: `1,5`, `1.5`, `1/2`, `1 1/2`, `½`).
* Kataloge: `UnitCatalog.pickerOrder`, `UnitCatalog.yieldUnits`, `UnitCatalog.find(id)`, `DietCatalog.all`, `FoodCategory.defaults`, `MealSlot.defaults`.

## Produkt-Import (Strichcode, Open Food Facts, Fotos)

* Domäne (`lib/domain/products`): `Barcode` (GS1-Prüfziffer, `normalize`, `findAll(text)` für Ziffern aus der Texterkennung), `ProductInfo.fromOpenFoodFacts(json)`,
  `ProductTextAnalyzer.analyze(text)` (Überschriften "Das brauchen Sie"/"Zubereitung"/"So wird's gemacht", nummerierte Schritte, Kochverben, Silbentrennung am Zeilenende;
  liefert `needLines`, `stepLines`, `servings`) und `ProductRecipeBuilder` (`analyze(front, back)` → `ProductAnalysis`, `build(...)` → `RecipeDraft`: die Packung als
  erste Zutat mit 1 Packung, die Zutaten laut Packung mit Schrittzuordnung, Schritte mit Timern, Menge 1 Packung, Quelle und Notizen aus `ProductDraftTexts`).
* Dienste (`lib/data/services`): `ProductLookup`/`OpenFoodFactsLookup` (nur die Nummer, eigener User-Agent, Zeitlimits, `ProductLookupException`), `ProductImportService`
  (`readBarcode(bytes)`: Strichcode aus einem Foto; `readPhoto(bytes)`: Text + Strichcode einer Packungsseite; `lookup`). `BarcodeImageDecoder` (`lib/data/images`) liest
  EAN-13/EAN-8/UPC-A mit `zxing_lib` im Isolate.
* Oberfläche: `ImportProductScreen` (Hub-Karte `importCardProduct`); Zustimmung vor dem Nachschlagen über `showConsentDialog` (gemeinsam mit dem Weblink-Import) und
  `SettingsController.productLookupConsent`. Texte: `l10n/fragments/product.*.json`.
* Tests: `test/support/barcode_images.dart` erzeugt Strichcode-Fotos, `FakeProductLookup` in `test/support/fakes.dart`; die Abfrage wird gegen einen lokalen `HttpServer`
  geprüft (`test/data/product_lookup_test.dart`).

## Lokalisierung (Pflicht: keine festen UI-Texte)

* Texte stehen in Fragmenten **`l10n/fragments/<bereich>.de.json`** und **`<bereich>.en.json`** (beide Dateien, identische Schlüssel + Platzhalter).
  Schlüssel-Präfix = Bereichsname (`recipes…`, `editor…`, `import…`, `plan…`, `household…`, `shopping…`, `settings…`, `backup…`, `cooking…`, `home…`).
  Parametrisierte Texte brauchen in der de-Datei einen `@schlüssel`-Eintrag mit `placeholders` (siehe `common.de.json`); Plural per ICU (`{n, plural, =1{…} other{…}}`).
* Danach `tool/l10n.sh` (führt Fragmente zu `lib/l10n/app_de.arb`/`app_en.arb` zusammen, prüft Parität und erzeugt `AppLocalizations`). Fragmentdateien immer
  vollständig und gültig in einem Rutsch schreiben (andere Arbeiter lassen die Zusammenführung parallel laufen; schlägt sie wegen eines fremden Fragments fehl: kurz warten, erneut).
* Zugriff im Code: `context.l10n.recipesTitle`. Wochentage/Datum: `intl` `DateFormat(..., languageCode)`.
* Bereits vorhanden (`common`): navigation, `action*`, `common*`, `duration*`, `error*` (Fehlertexte), `shell*`.

## Tests

* `test/support/test_app.dart`: `TestEnv.create()` / `TestEnv.withSampleData()` (InMemoryStore, MemoryImageStore, FakeClock = Mittwoch 7.10.2026 10:00, Attrappen
  `share`, `files`, `ocr`, `web`), `pumpScreen(tester, env, Widget, {locale, size})` (einzelner Screen mit allen Providern; liefert `AppState`),
  `pumpApp(tester, env)` (komplette App). `test/support/builders.dart` (Rezepte/Einträge), `test/support/fakes.dart`.
* Widget-Tests: deutsche Testnamen, keine echten Isolates/Timer offen lassen (Controller werden per `addTearDown` entsorgt), Overflow-Prüfung bei 360×640 und
  Textskalierung 1,3 (`tester.platformDispatcher.textScaleFactorTestValue`), Semantik-Labels prüfen.
* Kein echtes Netz, keine echten Plattform-Plugins in Tests: alles über `AppServices`-Attrappen.

## Konventionen

Deutsche Doc-Kommentare, Single Quotes, `prefer_final_locals`, Dateien < ~600 Zeilen (Widgets in Dateien aufteilen), Texte nur aus l10n, Touch-Ziele ≥ 48 dp,
Information nie nur über Farbe (zusätzlich Icon/Text), Listen mit `ListView.builder`, `const` wo möglich, keine `print`. Fehler abfangen und mit
`errorMessage()` anzeigen. Keine neuen pub-Abhängigkeiten (pubspec.yaml gehört dem Haupt-Thread). Controller/Domain/Daten: nur minimale, additive
Änderungen, wenn wirklich nötig (vorher Datei frisch lesen; andere arbeiten parallel) – und im Abschlussbericht benennen.
