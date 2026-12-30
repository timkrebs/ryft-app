# Drei Prüfungen auf dem iPhone 16 Pro

[Abnahmematrix](Abnahme.csv) · [Gerätebericht](README.md) · TestFlight 1.1.0 (20261230.083434) · iOS 27.2.1

Das Pilotkonto ohne Plus verwenden. Am Gerät ist zusätzlich eine weitere RYFT-Variante installiert. Deshalb den Test über TestFlight beginnen und nach jedem Neustart dieselbe App verwenden. Vor jedem Schritt prüfen, dass keine andere Aufnahme läuft. Nur Beobachtungen festhalten. Keine Produktbilder, persönlichen Messwerte, Screenshots oder Ortsdaten anfordern.

## Gerätebefunde vom 30. Dezember

**Flugmodus und Rückkehr ins Netz · Kernablauf bestanden.** Nach bestätigtem Flugmodus ohne WLAN startete der Testleiter den installierten Build über USB mit beendetem App-Prozess neu. Der Owner bestätigte, dass sich Heute, Gesundheit, Training und Ernährung mit Offline-Hinweis und Datenstand öffnen ließen. Der Tagewechsel in Ernährung gelang. Nach Wiederverbindung verschwand der Hinweis und die App aktualisierte sich. Die Buildnummer war vor und nach dem Test identisch. Der Fall ohne gespeicherten Tag, die Vollständigkeit einzelner Tage und ein Widerruf sind damit nicht geprüft.

**Kamera · Erkennung und Produktsuche getrennt bewerten.** Zuerst blieb die Vorschau bei wiederholtem Öffnen und einem Wechsel zum Home-Bildschirm schwarz oder eingefroren. Die übrigen Tasten reagierten. Die manuelle Eingabe über „#“ öffnete sich. Nach dem Schließen erschien kein ungewollter Treffer. Auch die iPhone-Kamera bei 1× zeigte kein Livebild. Beim nächsten Versuch funktionierten beide Vorschauen vorübergehend. Das iPhone war laut Owner weiterhin am Computer angeschlossen. RYFT erkannte offline den richtigen Code, zeigte aber kein Produkt. Auch online erschien bei derselben Packung kein Produkt. Beim erneuten Scan blieb die Vorschau wieder schwarz. Der Owner meldete über neun Sekunden bis zum Öffnen des Scanners. Es liegt keine instrumentierte Zeitmessung vor. Nach dem GPS-Test öffnete der Owner den Scanner ohne Kabel erneut. Schon beim ersten Öffnen blieb die Vorschau schwarz oder eingefroren. Der Fehler setzt somit keine Kabelverbindung voraus.

Der geprüfte Build führt die [Codeerkennung](https://github.com/timkrebs/ryft-app/blob/cb2a3d892db274ee671ec8e08472373544e084a1/Ryft/Features/Nutrition/MealPhoto/DirectionScanCamera.swift#L56-L73) nach dem Antippen lokal aus. Für den [Offline-Katalog](https://github.com/timkrebs/ryft-app/blob/cb2a3d892db274ee671ec8e08472373544e084a1/Ryft/Features/Nutrition/NutritionDiaryModel.swift#L315-L325) kommt nur ein noch gültiger, eindeutiger, vollständiger und konfliktfreier Treffer aus dem passenden Zwischenspeicher infrage. Ein fehlender Offline-Treffer allein erlaubt keine Aussage über den Produktionskatalog.

**GPS im Freien · Kernablauf bestanden.** Der Owner bestätigte den Standorthinweis, „Mit GPS starten“ und „GPS aktiv“. Nach der ersten Displaysperre waren Zeit und Distanz plausibel. In der Pause blieben die Anzeigen stabil. Nach dem Fortsetzen bestätigte der Owner einen Abschnitt mit mindestens einer Minute Displaysperre und eine plausible Zusammenfassung. Die Aufnahme wurde über „Training verwerfen“ verworfen. Danach lief keine Aufzeichnung mehr. Die Dauer ist eine Angabe des Owners. Es wurden weder Strecken noch Messwerte übermittelt. Ein gezielter Signalverlust und die Wiederöffnung eines gespeicherten GPS-Ergebnisses wurden nicht geprüft.

### Fehler beim Öffnen und erneuten Scannen

**Abnahme nicht bestanden.** Der Zugriff auf den Scanner und die manuelle Eingabe funktionierten. Die Vorschau war unzuverlässig. Das Gerät zeigte zeitweise auch in Apples Kamera kein Livebild. Ob das Problem in der App, im Kamera-Dienst oder im Zusammenspiel beider liegt, ist offen. Ebenso ist offen, ob die Online-Suche keinen passenden Datensatz, einen Fehler oder überhaupt eine Antwort lieferte.

1. Im gleichen Build mit einem bestätigten Testprodukt zuerst Apples Kamera bei 1× prüfen. Dann über „+“ den Scanner öffnen, scannen, schließen und unmittelbar erneut öffnen. Den Ablauf mit und ohne Kabel wiederholen. Keine parallelen Kamerasitzungen. Start und erneuten Aufruf getrennt protokollieren.
2. In einem Diagnose-Build nur Zeitabstände und technische Zustände erfassen. Vom Tippen bis zur sichtbaren Oberfläche, bis zum Start der Kamerasitzung und bis zum ersten bewegten Vorschaubild getrennt messen. Nach Unterbrechung müssen Livebild oder ein verständlicher Fehler mit erneutem Versuch und manueller Eingabe erscheinen.
3. Das Referenzprodukt online über Kamera und Zifferneingabe vergleichen. Erfolgreich erkannte Ziffern, kein Katalogtreffer, Netzwerkfehler und Offline-Zustand getrennt ausweisen. Keine Produktcodes, Bilddaten, Kontokennungen oder Standortdaten ins Protokoll aufnehmen.

## 1 · Flugmodus und Rückkehr ins Netz

1. Online „Heute“ laden. In „Ernährung“ einen bereits geladenen Tag öffnen. Zurück zu „Heute“.
2. Am iPhone Flugmodus einschalten und WLAN ausschalten. RYFT vollständig beenden und offline neu öffnen. Bei einem betreuten Test übernimmt der Testleiter den Neustart nach Bestätigung.
3. „Heute“, „Gesundheit“, „Training“ und „Ernährung“ öffnen. Auf „Du bist offline“ oder „Offline · Daten von …“ achten. Prüfen, ob ein gespeicherter Stand erkennbar ist. Einen nicht geladenen Tag nur ansehen. Fehlende Werte dürfen nicht als Null erscheinen.
4. Flugmodus ausschalten und den ursprünglichen WLAN-Zustand wiederherstellen. Auf Aktualisierung und Verschwinden der Offline-Meldung achten. Keine Buchung auslösen.

Zuordnung zu den Matrixzeilen „Flugmodus und Neustart“, „Tagebuch im Flugmodus“ und „Release und Freischaltung“. Ein erfolgreicher Tabwechsel belegt weder die Vollständigkeit des Zwischenspeichers noch den Entzug einer Berechtigung.

## 2 · Barcode-Kamera

1. Online über „+“ den Barcode-Scanner öffnen. Bei gesperrter Kamera den manuellen Weg prüfen. Berechtigungen bleiben unter Kontrolle des Owners.
2. Einen einzelnen Strichcode im Rahmen ausrichten und im Barcode-Modus den runden Barcode-Knopf antippen. Der Build liest den Code erst nach dem Tippen. Ein unbekanntes Produkt getrennt von einem nicht erkannten Code dokumentieren. Keine Mahlzeit speichern.
3. Scanner erneut öffnen, ohne einen Code im Bild kurz die App wechseln, zurückkehren und abbrechen. Beobachten, ob anschließend unerwartet ein Treffer erscheint. Die manuelle Eingabe über das Nummernzeichen „#“ prüfen.

Der sichtbare Ablauf belegt keinen unterbliebenen Netzwerktransfer. Der Negativtest bei verweigerter Berechtigung braucht einen eigenen Ausgangszustand.

## 3 · GPS bei gesperrtem Display

1. Nach den Kabeltests das iPhone mitnehmen. An einem sicheren Ort im Freien im Stand „+“ → „Training starten“ → „Weitere Aktivitäten“ → „Gehen“ → „Mit GPS starten“ wählen.
2. Auf das GPS-Signal warten. Den Bildschirm sperren und eine kurze Strecke gehen. Erst im Stand wieder entsperren. Prüfen, ob Zeit und Distanz plausibel weitergelaufen sind und ob die App Unterbrechungen meldet.
3. „Pause“ und „Fortsetzen“ testen. Nach einem weiteren kurzen Abschnitt im Stand „Beenden“ wählen. Zusammenfassung prüfen. Ausschließlich die eigene Testaufnahme über „Training verwerfen“ verwerfen und den Dialog bestätigen.

Ein verworfener GPS-Test belegt keine Wiederöffnung einer gespeicherten GPS-Aktivität. Der frühere Timer-Test ohne GPS deckt diesen Fall ebenfalls nicht ab.
