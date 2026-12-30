# Barcode-Scanner auf dem iPhone · Nachprüfung von #371

[Scanner-Fix](https://github.com/timkrebs/ryft-app/pull/371) · [Interner TestFlight-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52818461494) · [Ausgangsbefund](../2026-12-30-testflight-pilot-355/Vor-Ort.md) · [Katalogprüfung](../2026-12-30-barcode-scanner-recovery/README.md)

Commit `07a04c7ad3e8f0052503d6ded611410b6d27f252` · Gruppe Internal · Version 1.1.0 (20261230.190102)

Der interne Workflow hat die signierte IPA geprüft, den Build hochgeladen, an die Gruppe Internal verteilt und den Build-Tag am Merge-Commit gesetzt. Der Abgleich vor dem Update ergab 1.1.0 (20261230.141748) auf dem iPhone 16 Pro mit iOS 27.2.1 über WLAN. Dieser Zwischenstand zählt nicht für die Nachprüfung.

## Was als Nachweis zählt

Die frühere Messung über neun Sekunden war eine Schätzung auf dem Vorgänger-Build 20261230.083434. Die Vergleichszeit beginnt beim Tippen auf „Barcode“ und endet, wenn die Vorschau einer Bewegung folgt. Die Zeit bis zur Oberfläche, eine mögliche Berechtigungsabfrage und die Dauer der Produktsuche getrennt betrachten. Fehlstarts einzeln ausweisen. Die interne Vier-Sekunden-Grenze beginnt erst nach Kamerafreigabe. Sie ist kein Messwert für den gesamten Start.

TestFlight direkt öffnen, damit die richtige RYFT-Variante startet. Nur das freigegebene Pilotkonto verwenden. Keine Mahlzeit speichern. Ausschließlich Zustände und Zeitspannen dokumentieren. Keine Bilder, Barcodes, Produkt- oder Kontodaten übernehmen. Ein sichtbarer Abbruch allein belegt keinen Netzwerkverlauf.

## Prüffolge

| Prüfung | Erwartung | Ergebnis |
| --- | --- | --- |
| Version und Ausgangslage | Richtiger Build, online, Pilotkonto auf Heute, keine Aufnahme | Update ausstehend |
| Rückkamera bei 1× | Bewegung folgt in der iPhone-Kamera, vor RYFT schließen | Offen |
| Erster Start ohne Kabel | Oberfläche und erstes bewegtes Bild getrennt beobachten | Offen |
| Fünf direkte Wiederöffnungen | Fünf bewegte Vorschauen, jeden Versuch einzeln bewerten | Offen |
| Vergleich am Kabel | Erster Start und Wiederöffnung bei gleicher Beleuchtung | Offen |
| Home und Rückkehr | Bewegtes Bild oder bedienbare Wiederherstellung | Offen |
| Hilfe und erneuter Start | Über „?“ → „Kamera neu starten“ zurück zum Livebild | Offen |
| Abbruch | Kein verspäteter Wechsel nach Schließen während des Starts oder der Erkennung | Offen |
| Ziffern und Produktsuche | „#“ und Lupe erreichbar, ungültige Prüfziffer von leerem Ergebnis unterscheidbar | Offen |
| Bisherige Packung | Scan und manuelle Eingabe online vergleichen | Offen |
| Bestätigtes Produkt | Gleiche eindeutige Zuordnung über Scan und Eingabe | Offen |
| Ohne Netz | Ohne frischen Treffer lokal erkennen und Verbindungszustand erklären | Offen |
| Wieder online | Gleiche Eingabe ohne weiteren Scan auflösen | Offen |
| Frischer eindeutiger Treffer | Im selben Suchkontext kurzzeitig offline lesbar, keine erfundene Portion | Offen |
| Kamerazugriff aus | Manueller Weg und Suche nutzbar, ursprüngliche Freigabe wiederherstellen | Offen |
| Abdeckungsgrenzen | Moduswechsel nur bei freigeschaltetem Modus, realen Kamerafehler und Mindestversion gesondert bewerten | Offen |
