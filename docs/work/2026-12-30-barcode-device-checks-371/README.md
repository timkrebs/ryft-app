# Barcode-Scanner auf dem iPhone · Nachprüfung von #371

[Scanner-Fix](https://github.com/timkrebs/ryft-app/pull/371) · [Interner TestFlight-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52818461494) · [Ausgangsbefund](../2026-12-30-testflight-pilot-355/Vor-Ort.md) · [Katalogprüfung](../2026-12-30-barcode-scanner-recovery/README.md)

Commit `07a04c7ad3e8f0052503d6ded611410b6d27f252` · Gruppe Internal · Version 1.1.0 (20261230.190102)

Der interne Workflow hat die signierte IPA geprüft, den Build hochgeladen, an die Gruppe Internal verteilt und den Build-Tag am Merge-Commit gesetzt. Der Abgleich vor dem Update ergab 1.1.0 (20261230.141748) auf dem iPhone 16 Pro mit iOS 27.2.1 über WLAN. Dieser Zwischenstand zählt nicht für die Nachprüfung.

## Gerätelauf am 31.12.2026

Auf dem iPhone 16 Pro mit iOS 27.2.1 war beim Versionsabgleich über USB bereits der [spätere interne Build 1.1.0 (20261231.003550)](https://github.com/timkrebs/ryft-app/actions/runs/52871288008) installiert. Dessen Build-Tag verweist auf `97751d1cb92ab0e73977a2e7d12587166220175a`. Die Historie enthält #371. Zwischen beiden Commits blieben die Scannerdateien, die Lebensmittelauswahl, die Barcode-Ergebnisansicht und das Tagebuchmodell unverändert. Die folgenden Beobachtungen gelten für den tatsächlich installierten Build.

Der Owner hat das Testkonto auf Heute bestätigt und das Kabel vor dem Vergleich der Vorschauen abgezogen. Es handelt sich um manuelle Beobachtungen, sofern keine andere Quelle genannt ist.

**Abnahme weiterhin offen.** Der erste Aufruf zeigte auch nach mindestens sechs Sekunden eine komplett schwarze Ansicht. Die anschließenden schnellen Wiederöffnungen schließen diesen Fehler nicht aus. Die Ziffernerkennung gelang. Für die verwendete Packung ergaben beide Online-Wege keinen Treffer.

## Was als Nachweis zählt

Die frühere Angabe von über neun Sekunden war eine Schätzung auf dem Vorgänger-Build 20261230.083434. Die Vergleichszeit beginnt beim Tippen auf „Barcode“ und endet, wenn die Vorschau einer Bewegung folgt. Die Zeit bis zur Oberfläche, eine mögliche Berechtigungsabfrage und die Dauer der Produktsuche getrennt betrachten. Fehlstarts einzeln ausweisen. Die interne Vier-Sekunden-Grenze beginnt erst nach Kamerafreigabe. Sie ist kein Messwert für den gesamten Start.

TestFlight direkt öffnen, damit die richtige RYFT-Variante startet. Nur das freigegebene Pilotkonto verwenden. Keine Mahlzeit speichern. Ausschließlich Zustände und Zeitspannen dokumentieren. Keine Bilder, Barcodes, Produkt- oder Kontodaten übernehmen. Ein sichtbarer Abbruch allein belegt keinen Netzwerkverlauf.

## Prüffolge

| Prüfung | Erwartung | Ergebnis |
| --- | --- | --- |
| Version und Ausgangslage | Richtiger Build, online, Pilotkonto auf Heute, keine Aufnahme | Build per Geräteabfrage bestätigt, Pilotkonto auf Heute laut Owner |
| Rückkamera bei 1× | Bewegung folgt in der iPhone-Kamera, vor RYFT schließen | Bestanden · Livebild ohne Kabel laut Owner |
| Erster Start ohne Kabel | Oberfläche und erstes bewegtes Bild getrennt beobachten | Fehler · auch nach mindestens sechs Sekunden nur schwarze Fläche, keine Bedienelemente, kein Hinweis. Kein bewegtes Bild beobachtet. |
| Fünf direkte Wiederöffnungen | Fünf bewegte Vorschauen, jeden Versuch einzeln bewerten | Bestanden · über „Erneut scannen“ ohne Kabel 5/5 flüssig, laut Owner jeweils unter einer Sekunde. Für den ersten Aufruf über „+“ separat bewerten. |
| Zurück über Heute | „+“ → „Barcode“ ohne Beenden der App erneut prüfen | Bestanden · ohne Kabel bewegtes Livebild und Tasten in unter einer Sekunde |
| Nach Beenden der App | Nach vollständigem Neustart über Heute „+“ → „Barcode“ öffnen | Bestanden · ohne Kabel bewegtes Livebild und Tasten in unter einer Sekunde |
| Vergleich am Kabel | Erster Start und Wiederöffnung bei gleicher Beleuchtung | Offen |
| Home und Rückkehr | Bewegtes Bild oder bedienbare Wiederherstellung | Wiederherstellung gelungen · nach Home und Rückkehr über den App-Umschalter erschienen Livebild und Bedienelemente ohne Beenden der App. |
| Hilfe und erneuter Start | Über „?“ → „Kamera neu starten“ zurück zum Livebild | Funktionsprüfung bestanden · das Livebild kehrte mit Verzögerung zurück. Keine Zeitangabe. |
| Abbruch | Kein verspäteter Wechsel nach Schließen während des Starts oder der Erkennung | Offen |
| Ziffern und Produktsuche | „#“ und Lupe erreichbar, ungültige Prüfziffer von leerem Ergebnis unterscheidbar | Bestanden · Prüfhilfe nach falscher Endziffer und „Fertig“. Über „#“ zum Ziffernfeld und über die Lupe zur Namenssuche, kein nachträglicher Treffer. |
| Bisherige Packung | Scan und manuelle Eingabe online vergleichen | Online nach Rückkehr korrekt gelesen. Scan und manuelle Neueingabe zeigten beide „Kein Produkt zu diesem Barcode gefunden“. Keine Aussage zur Ursache im Katalog. |
| Bestätigtes Produkt | Gleiche eindeutige Zuordnung über Scan und Eingabe | Offen · keine zweite Packung und kein unabhängig bestätigtes Referenzprodukt zur Hand. |
| Ohne Netz | Ohne frischen Treffer lokal erkennen und Verbindungszustand erklären | Offen |
| Wieder online | Gleiche Eingabe ohne weiteren Scan auflösen | Offen |
| Frischer eindeutiger Treffer | Im selben Suchkontext kurzzeitig offline lesbar, keine erfundene Portion | Offen · kein eindeutiger Online-Treffer als Voraussetzung für den 120-Sekunden-Cache. |
| Kamerazugriff aus | Manueller Weg und Suche nutzbar, ursprüngliche Freigabe wiederherstellen | Offen |
| Abdeckungsgrenzen | Moduswechsel nur bei freigeschaltetem Modus, realen Kamerafehler und Mindestversion gesondert bewerten | Offen |

## Technische Einordnung

Beim ersten Aufruf fehlte auch die gesamte Bedienoberfläche. In [DirectionScanControls](https://github.com/timkrebs/ryft-app/blob/97751d1cb92ab0e73977a2e7d12587166220175a/Ryft/Features/Nutrition/MealPhoto/DirectionScanControls.swift#L82-L135) gehört die Kopfzeile bereits zur Startansicht. Die Vier-Sekunden-Grenze greift erst nach Aktivierung und Kamerafreigabe. Die Beobachtung belegt daher weder einen abgelaufenen Timer noch eine hängende Kamera-Session.

Beim nächsten Diagnoselauf zuerst die Präsentation des [Scanner-Hosts](https://github.com/timkrebs/ryft-app/blob/97751d1cb92ab0e73977a2e7d12587166220175a/Ryft/Features/Nutrition/MealPhoto/DirectionNutritionScanner.swift#L95-L118), die Konto-Bindung, den Szenenzustand und die [Sichtschutzebene](https://github.com/timkrebs/ryft-app/blob/97751d1cb92ab0e73977a2e7d12587166220175a/Ryft/Features/Nutrition/MealPhoto/NutritionPhotoFlowView.swift#L126-L145) zeitlich mit Kamerastart und Vorschau abgleichen. Nur technische Zustandswechsel und Zeitabstände erfassen. Den Sichtschutz im Hintergrund beibehalten. Diese Prüfpfade sind Hypothesen.
