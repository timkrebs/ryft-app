# Beta · Barcodes nach dem Wechsel in den Flugmodus

Branch `fix/beta-barcode-cache` · Basis `235fdfcc`

## Done

- Mit synthetischen Antworten zwei Fehler reproduziert. Ein kürzlich gefundener UPC-A fehlte offline bei einer Eingabe mit zusätzlicher führender Null. Eine Antwort mit fremder Produktnummer gelangte in den Zwischenspeicher.
- Für validierte Codes nutzt das Tagebuch die 14-stellige GTIN und den Markt als Schlüssel. Die ursprüngliche Ziffernfolge bleibt in der Anfrage erhalten. Der Abgleich mit der Antwort erfolgt vor Anzeige und Speicherung. Grundlage sind der Vertrag für `POST /v1/nutrition/foods/barcode` und die GTIN-Regel der Plattform auf `bfbb209c`.
- Die Daten bleiben im Arbeitsspeicher. Nur eindeutige, vollständige Treffer werden weiterverwendet. Geprüft sind 8, 12, 13 und 14 Stellen, falsche Prüfziffern, abweichende Antworten, Marktabgrenzung, Abmeldung, Entzug und neue Einwilligung sowie der Ablauf nach 120 Sekunden. Eine fehlende Portion bleibt unbekannt.
- Simulator iPhone 17, iOS 27.3. 240 Tests in elf Gruppen bestanden, einschließlich Scanner ohne Kamera, Ernährung und Wasser. Strikte Build-Prüfung ohne Warnungen im eigenen Code. `make lint`, SwiftFormat und Abgleich mit allen 173 Übungen bestanden. SwiftLint meldet dieselben sechs Hinweise in den beiden Testdateien wie auf der Basis.

## Open

- [Geräteprüfung](../work/2026-12-30-barcode-device-checks-371/README.md) mit einem bestätigten Katalogtreffer durchführen. Nach dem Scan im selben Tagebuch offline die entsprechende längere Schreibweise eingeben und nach Ablauf erneut prüfen. Der interne Build `20270101.124546` liegt vor dieser Korrektur.

## Blocked on Apple, Supabase or the owner

- Der erste Kamerastart und die Katalogabdeckung des früher untersuchten Produkts bleiben offen. Keine Produktivabfrage, neue Speicherberechtigung oder Plattformänderung.
