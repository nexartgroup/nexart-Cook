# Android-Build: Notizen

Stand: neXart cook 1.2.0+3, Android (applicationId/Namespace `de.nexart.nexart_cook`), offline bis auf drei vom Nutzer
ausgelöste Dinge: Web-Rezeptimport, Produktsuche bei Open Food Facts (nur die Nummer) und Übergabe an das Bring!-Konto.

## Toolchain (nicht ändern, passt zusammen)

| Komponente | Version | Quelle |
|---|---|---|
| Flutter | 3.41.6 (stable) | `tool/build_apk.sh` warnt bei Abweichung |
| Android Gradle Plugin | 8.11.1 | `android/settings.gradle.kts` |
| Kotlin (KGP) | 2.2.20 | `android/settings.gradle.kts` |
| Gradle | 8.14 (`-all`-Distribution) | `android/gradle/wrapper/gradle-wrapper.properties` |
| JDK | 17 (21 funktioniert ebenfalls) | CI: Temurin 17 |
| compileSdk / targetSdk / minSdk | 36 / 36 / 24 | Defaults des Flutter-Gradle-Plugins (`flutter.*`) |
| NDK | 28.2.13676358 | `flutter.ndkVersion`; AGP lädt es bei Bedarf nach |
| CMake | 3.10.2 (AGP-Default) | wird vom transitiven Plugin `jni` (`externalNativeBuild`) gebraucht |
| Build-Tools | 36.0.0 | AGP lädt nach |

`flutter.ndkVersion` r28 baut native Bibliotheken standardmäßig 16-KB-seitenausgerichtet.

## Build

```bash
tool/build_apk.sh               # pub get, analyze, test, build apk --release, Pfad/Größe/SHA-256
tool/build_apk.sh --skip-tests  # ohne flutter test
# oder direkt:
flutter build apk --release
```

Ergebnis: `build/app/outputs/flutter-apk/app-release.apk` (Fat-APK mit arm64-v8a, armeabi-v7a, x86_64).
Für kleinere APKs pro ABI: `flutter build apk --release --split-per-abi` (siehe ABI-Hinweis unten).
Die CI-Variante steht in `.github/workflows/build-apk.yml` (Artefakt `nexart-cook-apk`).

Beim allerersten Build lädt Gradle/AGP fehlende SDK-Teile selbst nach (NDK 28.2.13676358, CMake 3.10.2,
Build-Tools, Plattform 36). Das setzt voraus, dass die SDK-Lizenzen akzeptiert sind
(`flutter doctor --android-licenses`; auf GitHub-Runnern bereits der Fall) und dass `dl.google.com`
erreichbar ist. Wer offline/vorab installieren will:
`sdkmanager "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358" "cmake;3.10.2.4988404"`.

## Netzwerkanforderungen beim Bauen

| Host | wofür |
|---|---|
| `dl.google.com` | Google Maven (AGP, androidx, Flutter-Embedding-Abhängigkeiten), SDK-Komponenten |
| `repo1.maven.org` | Maven Central (Kotlin, weitere Bibliotheken) |
| `plugins.gradle.org` | Gradle Plugin Portal |
| `services.gradle.org` | Gradle-Distribution (Wrapper) |
| `pub.dev` | Dart-Pakete (`flutter pub get`) |
| `storage.googleapis.com` | Flutter-Engine-Artefakte (`download.flutter.io`, Wrapper-Dateien) |

Ohne `dl.google.com` (in der Entwicklungsumgebung dieses Threads per Proxy gesperrt, HTTP 403) lässt sich
Gradle/AGP nicht auflösen; der Build muss daher in einer Umgebung mit Zugriff laufen.

## Signierung

`android/app/build.gradle.kts` wählt die Signatur für `release`:

1. `android/key.properties` (nicht eingecheckt, in `.gitignore`) mit
   `storeFile` (absolut, relative Pfade gelten ab `android/`), `storePassword`, `keyAlias`, `keyPassword`; oder
2. Umgebungsvariablen `NEXART_KEYSTORE_FILE`, `NEXART_KEYSTORE_PASSWORD`, `NEXART_KEY_ALIAS`,
   `NEXART_KEY_PASSWORD` (CI: optional über die Secrets `NEXART_KEYSTORE_BASE64`,
   `NEXART_KEYSTORE_PASSWORD`, `NEXART_KEY_ALIAS`, `NEXART_KEY_PASSWORD`).

Sind nicht alle vier Werte vorhanden, wird die lokale Debug-Signatur verwendet. Das ist per Sideload
installierbar, aber: pro Rechner anderer Schlüssel, ein APK von einem anderen Rechner lässt sich nicht als
Update über ein bestehendes installieren (erst deinstallieren, vorher ein Backup exportieren, weil die
Appdaten sonst weg sind). Wer Updates über mehrere Rechner/CI will, sollte einmal einen Release-Keystore
erzeugen (`keytool -genkeypair -v -keystore release.jks -alias nexart -keyalg RSA -keysize 4096 -validity 10000`)
und sicher aufbewahren.

## Wichtige Build-Entscheidungen

- **Kein `ndk.abiFilters` in `defaultConfig`.** Das Flutter-Gradle-Plugin (3.41.6) setzt bei Nicht-Split-Builds
  selbst `abiFilters = arm64-v8a, armeabi-v7a, x86_64` für jeden Build-Typ (`FlutterPlugin.kt`). Ein
  zusätzlicher Filter würde mit `--split-per-abi` kollidieren (AGP-Fehler "Conflicting configuration") und ist
  redundant. Effekt: die x86-32-Bibliotheken der Tesseract-AAR landen nicht im APK.
- **`isMinifyEnabled = false`, `isShrinkResources = false`.** Das Flutter-Plugin schaltet R8 für Release sonst
  an. Die Tesseract-JNI-Bibliothek greift per Name auf Java-Felder zu (`TessBaseAPI.mNativeData`), die AAR bringt
  keine Consumer-Keep-Regeln mit; R8 würde OCR zur Laufzeit brechen. Die expliziten Werte im
  `buildTypes`-Block überschreiben den Flutter-Default.
- **`packaging.jniLibs.useLegacyPackaging = false`**: `.so`-Dateien liegen unkomprimiert und seitenausgerichtet
  im APK (nötig für 16-KB-Geräte; der APK ist dadurch größer, die Installation kleiner/schneller).
- **`lint.checkReleaseBuilds = false`**: der Lint-Vital-Durchlauf gehört nicht zum APK-Bau und könnte den Build
  nur an nicht-funktionalen Befunden scheitern lassen. `./gradlew :app:lintRelease` (in `android/`) bleibt möglich.
- **`kotlinOptions { jvmTarget }`** bleibt wie in der offiziellen Flutter-3.41.6-Vorlage.
- **`gradle.properties`**: `-Xmx8G` ist der Flutter-Vorlagenwert (nur Obergrenze); auf kleinen Rechnern/CI mit
  weniger RAM kann `-Xmx3g`..`-Xmx4g` gesetzt werden, die App ist klein und R8 ist aus.
  `android.useAndroidX=true` gesetzt; Jetifier ist nicht nötig (die AAR enthält keine `android.support`-Referenzen).

## Manifest / Datenschutz

- Nur `INTERNET` (für den ausdrücklich ausgelösten Web-Rezeptimport, das Nachschlagen eines Produkts bei Open Food Facts und die Übergabe an das Bring!-Konto).
  Kein `CAMERA`: `image_picker` startet die Kamera-App per Intent; Strichcodes und Packungstexte liest die App aus diesen Fotos (`zxing_lib`, Tesseract) auf dem Gerät.
  Das gemergte Manifest der Release-APK wurde mit `aapt2 dump permissions` geprüft (1.2.0+3): `INTERNET` und die app-eigene `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`,
  sonst nichts.
- **Kein Google-ML-Kit/Play-Services-Scanner** (`play-services-code-scanner`): Er wurde ausprobiert (baut und bündelt sich sauber, ca. +2 MB, keine Kamera-Berechtigung), aber verworfen. Laut
  Googles Offenlegung ("Auf die Offenlegungspflichten für Daten bei Google Play vorbereiten", ML Kit) sendet ML Kit Geräteinformationen, App-Paketname und -Version, Geräte-/Installationskennungen,
  Leistungswerte und Ereignisse an Google, und der Build zog `ACCESS_NETWORK_STATE` sowie den Transport-Dienst (`datatransport`) für diese Meldungen ins Manifest. Das widerspricht
  "keine Telemetrie, keine Analytics". Wer das später doch will: Abhängigkeit `com.google.android.gms:play-services-code-scanner:16.1.0`, `GmsBarcodeScanning.getClient(...).startScan()`
  in einem MethodChannel, Ergebnis über `Barcode.normalize` prüfen.
- `allowBackup=false`, `usesCleartextTraffic=false` (nur HTTPS).
- `<queries>`: `PROCESS_TEXT` (Flutter), `SEND text/plain`, `VIEW https`.
- Debug-/Profile-Manifeste unverändert (INTERNET dort für Hot Reload).

## OCR (Tesseract, komplett offline)

### Bausteine

- `android/app/libs/tesseract4android-release.aar` (14 082 032 Byte, SHA-256
  `831c363204e3e3cd2405665568bf3e09a30f904a87b3922e50ef852fe53153dd`), unverändert aus dem pub-Paket
  `flutter_tesseract_ocr` 0.4.31 (`android/libs/`). Eingebunden per `implementation(files("libs/..."))`; das
  Flutter-Plugin selbst ist **keine** Abhängigkeit (sein Kotlin/Java-Code nutzt `AsyncTask` und hält eine
  globale Instanz).
- `assets/tessdata/deu.traineddata` (1 525 436 Byte, SHA-256
  `19d219bbb6672c869d20a9636c6816a81eb9a71796cb93ebe0cb1530e2cdb22d`) und `eng.traineddata`
  (4 113 088 Byte, SHA-256 `7d4322bd2a7749724879683fc3912cb542f19906c83bcc1a52132556427170b2`) aus
  `tessdata_fast` (`main`, heruntergeladen von raw.githubusercontent.com). Beide sind echte Binärdaten (keine
  HTML-Fehlerseite), Größen entsprechen den bekannten Fast-Modellen.
- `MainActivity.kt` registriert in `configureFlutterEngine` den `OcrChannel` (`OcrChannel.kt`, gleiches Paket) und
  räumt ihn in `cleanUpFlutterEngine` auf.

### MethodChannel `de.nexart.nexart_cook/ocr`

| Methode | Argumente | Ergebnis |
|---|---|---|
| `isAvailable` | – | `bool`; `true`, wenn `TessBaseAPI` samt nativer Bibliotheken geladen werden kann (jedes `Throwable`, z. B. `UnsatisfiedLinkError`, ergibt `false`) |
| `recognize` | `imagePath: String` (bereits verkleinerte JPEG/PNG-Datei), `language: String` (`deu`, `eng` oder `deu+eng`) | erkannter Text als `String` |

Fehlercodes (`PlatformException.code`): `file_not_found` (Bilddatei fehlt/nicht lesbar), `ocr_failed` (alles
andere inkl. ungültiger Argumente/Sprache, fehlendem Modell, Init-Fehler, OOM). Unbekannte Methoden:
`notImplemented`.

Ablauf in `recognize`: Arbeit auf einem Single-Thread-Executor (kein `AsyncTask`), Antwort über
`Handler(Looper.getMainLooper())`. Pro Aufruf eine neue `TessBaseAPI`-Instanz, immer per `recycle()` freigegeben.
Seitensegmentierung `PSM_AUTO`, Variable `preserve_interword_spaces=1`, Engine-Modus Standard (LSTM, die
Fast-Modelle sind LSTM-only).

Tessdata: beim ersten Aufruf werden die Modelle aus den Flutter-Assets
(`FlutterInjector...getLookupKeyForAsset("assets/tessdata/<lang>.traineddata")`) nach
`<filesDir>/tessdata/` kopiert, aber nur, wenn die Datei fehlt oder ihre Größe vom Asset abweicht; die Kopie läuft
über `<lang>.traineddata.tmp` und einen atomaren `rename`. `TessBaseAPI.init` bekommt `<filesDir>` (das
ELTERNverzeichnis von `tessdata`).

Hinweise für die Dart-Seite: Bild vorher verkleinern (z. B. längste Kante ca. 2000 px) und EXIF-Drehung ins Bild
einrechnen (ob Leptonica über `setImage(File)` das EXIF-Flag auswertet, wurde nicht geprüft; ein neu kodiertes,
schon gedrehtes Bild ist auf der sicheren Seite); mehrere gleichzeitige Aufrufe werden seriell abgearbeitet.

### Ergebnis der AAR-Prüfung (in dieser Umgebung durchgeführt)

- Inhalt: `classes.jar` (49 342 Byte; `com.googlecode.tesseract.android.*` mit `TessBaseAPI`, `PageIterator`,
  `ResultIterator`, `TessPdfRenderer` sowie `com.googlecode.leptonica.android.*`), `jni/{arm64-v8a,armeabi-v7a,
  x86,x86_64}/{libtesseract,libleptonica,libpngx,libjpeg}.so`, Manifest `package="cz.adaptech.tesseract4android"`
  mit `minSdkVersion 21`, kein `proguard.txt`. Build-Flavor `openmp`. Tesseract 5.5.1, libpng 1.6.48.
- **API-Abweichung gegenüber der Aufgabenbeschreibung:** diese `TessBaseAPI` hat `recycle()` (kein `end()`) und
  `meanConfidence()` (kein `getMeanConfidence()`). Vorhanden: `init(String dataPath, String lang)` (+ Varianten mit
  OEM/Map), `setImage(File|Bitmap|Pix|byte[]...)`, `setPageSegMode(int)`, `setVariable(String,String)`,
  `getUTF8Text()`, `getHOCRText(int)`, `meanConfidence()`, `wordConfidences()`, `clear()`, `stop()`, `getVersion()`.
  `init` verlangt das Elternverzeichnis von `tessdata` (sonst `IllegalArgumentException`). `PSM_AUTO = 3`.
  Der statische Initialisierer lädt `jpeg`, `pngx`, `leptonica`, `tesseract` und ruft `nativeClassInit()`.
- Alle 36 nativen Methoden von `TessBaseAPI` sind in `libtesseract.so` aller vier ABIs als JNI-Symbole exportiert.
  Die `.so`-Dateien hängen nur von System-Bibliotheken ab (`libc`, `libm`, `libdl`, `liblog`, `libz`,
  `libjnigraphics`), kein `libc++_shared.so` nötig.
- **ELF-Alignment** (Skript `check_elf_alignment.sh` aus dem pub-Paket, `objdump -p`): `arm64-v8a` und `x86_64`
  (alle vier Bibliotheken) mit `2**14` = 16 KB ausgerichtet (ALIGNED). `armeabi-v7a` und `x86` mit `2**12`
  (4 KB), das ist für 32-Bit-ABIs unkritisch (die 16-KB-Pflicht gilt nur für 64-Bit). Fazit: 16-KB-Seitengeräte
  werden unterstützt.
- Die Bibliotheken stammen aus einem lokalen Build des Plugin-Autors (Pfade im Binary), nicht aus dem offiziellen
  Tesseract4Android-Release.

### Lizenzen / Attribution

Die App bündelt und verteilt:

- Tesseract4Android (adaptech-cz, `cz.adaptech.tesseract4android`, JNI-/Java-Wrapper): Apache License 2.0
- Tesseract OCR (Google/Community): Apache License 2.0
- Leptonica (Dan Bloomberg): BSD-2-Clause
- libjpeg (IJG-Familie; exakte Variante aus der AAR nicht ermittelbar): IJG-Lizenz / BSD-artig
- libpng 1.6.48: libpng-Lizenz
- `tessdata_fast`-Modelle (`deu`, `eng`): Apache License 2.0 (tesseract-ocr/tessdata_fast)
- Die AAR wird aus dem pub-Paket `flutter_tesseract_ocr` (BSD-3-Clause, Copyright 2019 Ahmet tok) übernommen.

Die Lizenztexte liegen den Upstream-Projekten bei (Quellen: github.com/adaptech-cz/Tesseract4Android,
github.com/tesseract-ocr/tesseract, github.com/DanBloomberg/leptonica, github.com/tesseract-ocr/tessdata_fast).
Falls ein In-App-"Open-Source-Lizenzen"-Dialog existiert, sollten diese Einträge dort aufgenommen werden.

## Icon und Splash

- Motiv (ab 6.10.2026): das neXart-N von nexart.de (Blau `#3fa9f5`, Schiefer `#566b80`, Marine `#203240`) mit Kochmütze
  auf einem Papierzettel mit Klebeband (Korall `#E8604C`), vor dem dunklen Marine-Hintergrund mit Leiterbahnen und blauem
  Schein von nexart.de. Der Zettel stammt aus dem früheren Papier-Stil der Kochapp; die App selbst ist seit dem 6.10.2026 im Stil von nexart.de gestaltet.
- Alles entsteht aus **einer** Szenenbeschreibung in `tool/icon/gen_icon.py` (Python 3, keine Zusatzpakete; für die PNGs
  Google Chrome oder Chromium, Pfad notfalls über `CHROME=...`):
  - `assets/branding/icon.svg`: SVG-Vorlage (nicht in `pubspec.yaml` registriert),
  - `res/drawable/ic_launcher_background.xml`, `ic_launcher_foreground.xml`, `ic_launcher_monochrome.xml`: Vektor-Drawables
    für das adaptive Icon (108-dp-Fläche, Motiv in der 66-dp-Sicherheitszone),
  - `res/mipmap-anydpi-v26/ic_launcher.xml` und `ic_launcher_round.xml`: adaptives Icon mit Monochrom-Ebene für
    Themed Icons (Android 13+, einfarbige Silhouette aus N und Mütze, innerhalb der Sicherheitszone zentriert),
  - mit `--png` zusätzlich die PNG-Rückfälle `ic_launcher.png` (eckig mit abgerundeten Ecken) und `ic_launcher_round.png`
    in `mipmap-mdpi/hdpi/xhdpi/xxhdpi/xxxhdpi` (48/72/96/144/192 px, nur für Android 7) sowie `assets/branding/logo.png`
    (256 px, das Logo in der App: Startseite, Willkommenskarte, Über-Dialoge; in `pubspec.yaml` als Asset eingetragen).
- Neu erzeugen im Projektstamm: `python3 tool/icon/gen_icon.py --png`. Die Android-Dateien sind generiert und werden
  nicht von Hand geändert; Anpassungen (Farben, Maße) gehören in das Skript.
- Splash/Launch-Hintergrund: Farbe `splash_background` = `#FBF6EC` (hell, `values/colors.xml`) bzw. `#1E1B16`
  (dunkel, `values-night/colors.xml`), genutzt von `drawable/launch_background.xml`,
  `drawable-v21/launch_background.xml` und den Themes `LaunchTheme`/`NormalTheme`. Ab Android 12
  (`values-v31`, `values-night-v31`) setzt `windowSplashScreenBackground` dieselbe Farbe für den System-Splash; in
  dessen Mitte zeigt das System das Launcher-Icon.

## Erster echter Build und Lauf (Mac, 6.10.2026)

Toolchain: Flutter 3.41.6 (Git-Tag), Homebrew `openjdk@17`, Android SDK 36 mit Build-Tools 36.0.0 (AGP lädt zusätzlich Build-Tools 35.0.0, Plattform 35 und
CMake 3.22.1 nach), NDK 28.2.13676358, CMake 3.10.2.

* `flutter pub get`, `flutter analyze` (keine Meldungen), `flutter test` (alle grün) und `flutter build apk --release` liefen ohne Änderung an `build.gradle.kts`,
  `settings.gradle.kts` oder Manifest durch. Der Gradle-Block, die Tesseract-AAR und das 16-KB-Alignment (`zipalign -c -P 16`) sind damit bestätigt.
* Gemergtes Manifest (`aapt2 dump permissions`): nur `INTERNET` plus die androidx-interne `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; `debuggable` ist nicht gesetzt,
  `allowBackup=false`, `usesCleartextTraffic=false`. minSdk 24, targetSdk 36, native Bibliotheken `arm64-v8a`, `armeabi-v7a`, `x86_64`.
* Signatur: Debug-Schlüssel (APK Signature Scheme v2, einziger Signer `CN=Android Debug`).
* APK-Größen: Universal 92,1 MB (versionCode 1), arm64-v8a 35,2 MB (2001), armeabi-v7a 31,2 MB (1001), x86_64 37,1 MB (4001). Die Größe kommt von den
  unkomprimiert abgelegten `.so`-Dateien (`useLegacyPackaging = false`, nötig für 16 KB) und den beiden tessdata-Modellen (5,6 MB).
* **Falle 2:** Nach `flutter test integration_test -d <gerät>` (Debug-Build) bleibt `build/native_assets/` liegen (dort lädt der Build-Hook des nur für Tests nötigen
  Pakets `sqlite3` eine `libsqlite3.so` herunter). Ein danach gebauter Release-APK nimmt sie mit auf (+1,7 MB pro ABI, ungenutzt). Vor dem Release-Build
  `rm -rf build/native_assets` oder `flutter clean` ausführen; im APK darf keine `libsqlite3.so` stehen (`unzip -l app-release.apk | grep sqlite3`).
* **Falle:** `flutter build apk --release --no-pub` scheitert nach `pub get`/`analyze`/`test` mit "package dev.flutter.plugins.integration_test does not exist",
  weil `GeneratedPluginRegistrant.java` dann noch das Dev-Plugin `integration_test` enthält. Ohne `--no-pub` wird die Datei für den Release neu erzeugt.
* Emulator-Lauf (Android 16, API 36, Google APIs arm64, 4-KB-Seiten): Die Tesseract-Brücke lädt ihre nativen Bibliotheken, kopiert die Modelle aus den Assets und
  erkennt deutschen Text samt Umlauten (Foto aus der Galerie → Rezeptentwurf mit Name, Zutaten, Schritten, Timer). SQLite, Dateiauswahl (Systemdialog), Teilen
  (Share-Sheet), Kamera-Intent und der HTTPS-Abruf funktionieren. Kochfortschritt und Timer überstehen `am force-stop`.
* `sdkmanager` aus den Command-line Tools 23 ruft intern das Google-Programm "Android CLI" (`~/.android/bin/android-cli`) auf, das standardmäßig Nutzungsdaten
  (Befehls- und Optionsnamen, anonymisierte Fehlermeldungen) an Google sendet. Abschalten: `--no-metrics` oder eine Datei `~/.androidrc` mit der Zeile `--no-metrics`.
  Die App selbst hat keine Telemetrie.

## Was in der Cloud-Entwicklungsumgebung geprüft wurde und was nicht (Stand vor dem ersten echten Build)

Geprüft (statisch):

- `OcrChannel.kt` + `MainActivity.kt` kompilieren mit dem Kotlin-Compiler 2.2.20 (Standalone-Distribution),
  `-Werror` ohne Befund, gegen `android.jar` (API 36), die Flutter-Engine-`flutter.jar` (Embedding-Klassen) und die
  `classes.jar` der AAR. Einzige Lücke: `androidx.lifecycle.LifecycleOwner` (Supertyp von `FlutterActivity`) liegt
  nur auf Google Maven; für die Probe wurde ein leerer Java-Stub verwendet. `d8 --min-api 24` dext die Klassen
  fehlerfrei.
- `aapt2 compile` + `aapt2 link` (Build-Tools 36.0.0) über das komplette `res/`-Verzeichnis und das Manifest
  (mit ersetztem `${applicationName}` und ergänztem `package`): alle Ressourcen und Referenzen lösen auf;
  `aapt2 dump permissions` zeigt nur `INTERNET`, Label "neXart cook", Adaptive Icon wird als App-Icon erkannt.
- XML-Wohlgeformtheit aller Manifeste/Ressourcen, `bash -n` für `tool/build_apk.sh`, YAML-Parse für den
  Workflow, `git check-ignore` für die Ignore-Regeln (AAR und `.traineddata` bleiben getrackt),
  `zipalign -c -P 16` (Aufruf in `build_apk.sh`) an einem Test-APK.
- `build.gradle.kts`: nur Syntax (Kotlin-Parser) geprüft.

**Nicht geprüft** (kein Zugriff auf `dl.google.com`):

- Kein einziger Gradle-/AGP-Lauf: `flutter build apk --release` wurde hier nie ausgeführt. Die Kotlin-DSL-Typen
  (`signingConfigs`, `packaging.jniLibs`, `lint`) stammen aus dem AGP-8.11-API-Wissen, nicht aus einem Lauf.
- Das gemergte Manifest (Berechtigungen aus Plugins/androidx), der tatsächliche Aufbau und die Größe des APK, das
  16-KB-Alignment im fertigen APK (dafür `tool/build_apk.sh` ausführen, es ruft `zipalign -c -P 16` auf).
- Tesseract zur Laufzeit auf einem Gerät/Emulator (Laden der nativen Bibliotheken, Modell-Kopie aus den Assets,
  Erkennungsqualität/-dauer, Speicherbedarf).
- Die Release-Signierung mit eigenem Keystore und die GitHub-Actions-Ausführung.
- `flutter analyze`/`flutter test` (gehören zu `lib/`/`test/` anderer Threads).
