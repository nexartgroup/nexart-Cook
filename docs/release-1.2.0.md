# neXart cook 1.2.0 (Build 3): Produkt-Import und Planungsvorschläge

Stand: 6.10.2026. Dateien in `~/Documents/Claude/apk/`:

| Datei | Größe | versionCode | SHA-256 (Anfang) |
|---|---|---|---|
| `neXart-cook-1.2.0+3-arm64-v8a.apk` (für das Galaxy S25 Ultra) | 38,5 MB | 2003 | `413627a8…` |
| `neXart-cook-1.2.0+3-universal.apk` | 99,2 MB | 3 | `edab8d09…` |

Application ID `de.nexart.nexart_cook`, signiert mit dem Debug-Schlüssel dieses Macs (Update über 1.1.0+2 mit gleichen Daten möglich). Die volle Prüfsummenliste steht in `SHA256SUMS.txt`.

## Was neu ist

**1. Produkt-Import** (Rezepte → Rezept hinzufügen → Rezept importieren → „Produkt“)

* **Strichcode:** Kamera-App oder Galerie, die App liest die Nummer aus dem Foto (auf dem Handy), oder du tippst sie ein. Beim Nachschlagen fragt die App einmal um Erlaubnis („Nicht mehr fragen“ geht auch, abschaltbar in den Einstellungen) und schickt **nur die Nummer** an Open Food Facts. Zurück kommen Name, Marke und Füllmenge.
* **Fotos von Vorderseite und Rückseite:** Die Texterkennung (Tesseract, auf dem Handy) liest den Namen von vorn und von hinten die Zubereitung („Zubereitung“, „So wird’s gemacht“, nummerierte Schritte) und die Zutaten, die man laut Packung zusätzlich braucht („Das brauchen Sie: 250 g Spaghetti, 200 g gemischtes Hackfleisch“; Wasser zählt nicht). Beides geht auch ohne Strichcode.
* **Rezept:** Name, Menge 1 Packung, die Packung als erste Zutat (damit Einkauf und Vorrat sie kennen), die Zutaten von der Rückseite, die Schritte mit Timer (aus „ca. 5 Min.“), Quelle „Open Food Facts, Strichcode …“. Nichts wird automatisch gespeichert: Du prüfst alles im Editor.
* **„Packung in den Vorrat legen“:** legt eine Packung in den Vorrat (jedes Mal +1).
* Beispiel „MAGGI Fix für Tomaten-Bolognese“ aus deiner Nachricht: Name, Menge 1, 250 g Spaghetti und 200 g gemischtes Hackfleisch, Schritt 1 „Spaghetti kochen. Hackfleisch in heißem Öl anbraten.“, Schritt 2 „300 ml Wasser zugießen, Beutelinhalt einrühren und ca. 5 Min. … kochen. Gelegentlich umrühren.“ mit 5-Minuten-Timer. So kam es im Test mit nachgestelltem Rückseitentext heraus; bei echten Packungen hängt es von der Lesbarkeit des Fotos ab.

**2. Wochenplanung:** Die Rezeptauswahl sortiert nach Plan und Vorrat: zuerst „Mit deinem Vorrat machbar“ (alles da, grünes Kennzeichen „alles da“), dann „Teilweise machbar“ mit „2 von 3 Zutaten da“ und „Es fehlen: …“, dann die übrigen Rezepte. Der Vorrat zählt abzüglich dem, was die geplanten Mahlzeiten ab heute schon brauchen.

## Entscheidungen und Neues

* **Kein Google-Scanner.** Ich habe den Live-Scanner von Google (ML Kit, braucht keine Kamera-Berechtigung) eingebaut und wieder entfernt: Laut Googles eigener Offenlegung schickt er Gerätemodell, Android- und App-Version, Kennungen und Nutzungsdaten an Google. Das widerspricht „keine Telemetrie, keine Analytics“ aus deiner Aufgabe. Deshalb kommt der Strichcode aus einem Foto der Kamera-App. Willst du den bequemeren Live-Scanner trotzdem, sag Bescheid; dann gilt die Zusage „keine Telemetrie“ für diese Funktion nicht mehr.
* **Berechtigungen:** unverändert nur Internet (keine Kamera, nichts Neues). Geprüft an der fertigen APK.
* **Neue Bibliothek:** `zxing_lib` (Strichcodes aus Fotos lesen, reines Dart, Apache 2.0). Sonst keine neuen Pakete und keine neuen nativen Bibliotheken; die APK wird durch alles Neue insgesamt ca. 1,6 MB größer.
* **Internet:** ab jetzt drei Ausnahmen vom Offline-Prinzip, alle nur auf deinen Tipp: Weblink-Import, Produktsuche (nur die Nummer), Bring!-Übergabe. Datenschutz-Text, Einstellungen und Lizenzseite sind angepasst (Open Food Facts, ODbL).

## Geprüft und nicht geprüft

* **Geprüft:** 1325 Tests grün (126 neue), `flutter analyze` ohne Meldungen. Im Android-16-Emulator mit der Release-APK durchgespielt: Foto vom Strichcode → Einwilligung → **echte** Abfrage bei Open Food Facts (Testprodukt 4006381333931) → Fotos von Vorder- und Rückseite → Texterkennung → Rezept im Editor mit Timer und vollständigem Zutatenverbrauch → Speichern → Vorrat → Rezeptauswahl mit „alles da“ und „2 von 3 Zutaten da“. Die Open-Food-Facts-Antworten (Treffer, „nicht gefunden“) habe ich an der echten Schnittstelle gelesen.
* **Nicht geprüft:** echte Kamera-Fotos von echten Packungen (Schärfe und Licht entscheiden, wie gut Strichcode und Texterkennung klappen; die Packungstexte im Test sind nachgestellt), ein echtes Produkt wie MAGGI Fix oder eine Terrine, das Telefon selbst.
* **Grenzen:** Open Food Facts kennt nicht jedes Produkt und hat kein Feld für die Zubereitung; sie kommt immer aus dem Foto der Rückseite und muss geprüft werden. Bei hoher Last begrenzt Open Food Facts anonyme Abfragen; die App meldet das verständlich und bietet „Erneut versuchen“ an. Klappt der Strichcode nicht, hilft das Eintippen der Nummer.

## Installation

Die APK installiert sich als Update, sobald das Handy per USB angesteckt, entsperrt und für USB-Debugging freigegeben ist (ein Hintergrundjob wartet darauf und prüft vorher die Prüfsumme). Die App wird nicht gestartet, Daten und Anmeldungen bleiben. Nach der Installation steht unter Mehr → Einstellungen → Über neXart cook „Version 1.2.0 (3)“.
