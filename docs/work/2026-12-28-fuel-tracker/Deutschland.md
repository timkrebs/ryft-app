# RYFT Lebensmittelkatalog für Deutschland

Vorschlag für den Plattform-Builder · 28. Dezember 2026

## Was bereits vorhanden ist

RYFT hat einen eigenen Katalog. Migration 0043 in der Plattform definiert im Schema
`nutrition` Lebensmittel, Herkunft, Namen mit deutschen Suchindizes und einen Index auf
`barcodes(gtin, food_id)`. Der App-Client fragt über die bestehende Go-API
`POST /v1/nutrition/foods/search` und `POST /v1/nutrition/foods/barcode` ab.
Die Antwort kann Favoriten, die letzte Portion und private Einträge enthalten.
Die App verwendet für Deutschland den Markthinweis DE, auch bei englischer Oberfläche mit Region DE.

Der lokale Auszug `scripts/etl/data/bls_4_0.csv` in der Plattform enthält 7.140 Zeilen mit
kcal oder kJ. Das ist der Stand vor Qualitätsprüfung und Zusammenführung. Die Zahl der
produktiven Einträge und die tatsächliche Abdeckung im Handel wurden hier nicht gemessen.

### Lokale Vorprüfung

Die Plattformfunktionen `bls_csv_rows`, `load_curation` und `bls_row_food` aus
`scripts/etl/transform.py` direkt auf dem Auszug ausgeführt, ohne Datenbankzugriff.
Bei Eingabedigest `b6aace85911e40ab3272f1946dfc6423f1ab3f9450cab041ff9c0adef79b65a7`
akzeptierte die Transformation 7.104 Datensätze, übersprang 20 kuratierte Dubletten und
verwarf 16 Einträge. Gründe waren 12 Energieabweichungen, drei fehlende oder ungültige
Makronährwerte und eine unplausible Makronährstoffmasse.

Eine einfache Teilstringsuche in den akzeptierten deutschen Namen und Aliasen lieferte
für Skyr 1, Magerquark 3, Haferflocken 17 und Haferdrink 6 Datensätze. Für Broccoli
gab es 25, für Brokkoli 0. Das beschreibt die Quelldaten. Erst eine Suche über die API
zeigt, ob die unscharfe Suche und weitere Quellen die Lücke bereits schließen.

Der App-Branch puffert bis zu 24 eindeutige Barcode-Antworten für 120 Sekunden im
Arbeitsspeicher eines geöffneten Tagebuchs, getrennt nach Markt und Code. Die bestehende
Invalidierung nach Katalog- oder Mahlzeitänderungen leert auch diesen Cache.
Mehrdeutige, gekürzte und leere Ergebnisse werden nicht gespeichert.

## Import und Suche

1. Für unverpackte Ware und Grundnahrungsmittel den vorhandenen BLS-Import weiterverwenden.
   Namensvarianten etwa Brokkoli/Broccoli, Möhre/Karotte und die Schreibweise Muesli testen.
   Roh, gekocht, trocken und zubereitet getrennt halten. Für die Standardsuche einfache Lebensmittel
   vor zusammengesetzten Speisen listen. Keine Rezept- oder Empfehlungsflächen.
2. Für abgepackte Ware den vorhandenen OFF-Parquet-Import mit festgehaltener Revision nutzen.
   Erst den Umfang des deutschen Teilbestands und die Ablehnungsgründe im Trockenlauf messen.
   Deutschland über Verkaufsland bestimmen. Das EAN-Präfix belegt kein deutsches Sortiment.
   Eigenmarken und Varianten wie Fettgehalt, zuckerfrei und Packungsgröße separat prüfen.
   Ein Barcode bleibt Text mit führenden Nullen. Bei mehreren Zuordnungen die Auswahl zeigen.
   Fehlt eine Zuordnung, auf Suche oder private Etiketteingabe verweisen.
3. Pro Quelle Version, ID, Lizenz und Kennzeichnung von Änderungen erhalten. Vor öffentlicher
   Nutzung die ODbL-Pflichten für Attribution und Bereitstellung abgeleiteter Daten klären.
   Keine Produktbilder erforderlich. Bei reproduzierbaren Lücken zuerst Herstellerdaten mit
   geklärten Nutzungsrechten prüfen. Keine privaten Lebensmittel automatisch veröffentlichen.
4. Versionierte, komprimierte DE-Importdateien mit Prüfsumme und Manifest bei Bedarf in einem
   privaten Storage-Bucket aufbewahren. Den letzten geprüften Stand für Rollback erhalten.
   Die vorhandene ETL liest bereits externe Daten in Teilen. Ein Storage-Zwischenschritt
   lohnt sich nur für reproduzierbare Wiederholungen und eigene geprüfte Auszüge.
   Keine Mahlzeiten, Fotos, Suchhistorien oder Kontokennungen in diesen Bucket schreiben.
5. Zuerst Postgres mit den vorhandenen Indizes messen. Falls nötig nur öffentliche
   Kandidaten-IDs kurz im API-Dienst puffern, getrennt nach Katalogversion, Markt, Sprache,
   normalisierter Suchanfrage oder GTIN und Seite. Keine Rohabfragen protokollieren.
   Private Treffer, Berechtigungen, aktiven Status, Favoriten und Portionen bei jeder
   Anfrage separat auflösen. Bei Versionswechsel Cache verwerfen. Keine vollständigen
   personalisierten Antworten im CDN oder gemeinsamen Cache ablegen.

## Speicher und Abnahme

Der Pro-Tarif enthält laut [Supabase](https://supabase.com/pricing) 100 GB Dateispeicher
und 8 GB Datenbank-Disk pro Projekt. Der tatsächliche freie Platz ist unbekannt.
[Smart CDN](https://supabase.com/docs/guides/storage/cdn/smart-cdn) betrifft Storage-Objekte.
Vor dem Vollimport die Größe einschließlich Indizes in Staging vor und nach einem
repräsentativen Batch messen. Hochrechnung pro Produkt, bestehende Belegung, temporäre
Importspitzen und Wachstumsreserve zusammen bewerten.

Vorgeschlagene Stichprobe mit 300 aktuellen Packungen aus REWE, EDEKA, Lidl, Aldi Nord,
Aldi Süd und Kaufland, pro Kette je 25 Eigenmarken und 25 Herstellermarken. Gleiche
GTINs zusätzlich dedupliziert ausweisen. Kühlregal, Brot, Getränke, Tiefkühlware,
Snacks und Vorräte einbeziehen. Je Artikel GTIN, Kette, Erhebungsdatum, genaue Variante,
kcal und Bezug je 100 g oder 100 ml vom Etikett gegen den Katalog prüfen.

- Getrennt ausweisen, wie viele Codes korrekt, mehrdeutig, unbekannt oder falsch sind.
  Auch den Anteil korrekter Energiewerte mit identischer Bezugsgröße angeben.
- Für Name plus Marke den Anteil richtiger Varianten unter den ersten fünf Treffern erheben.
  Zusätzlich Grundnahrungsmittel und häufige Schreibvarianten ohne Marke prüfen.
- Als erstes Freigabeziel 95 % korrekte eindeutige Barcodes über alle Packungen,
  mindestens 90 % je Kette und keine unbemerkte Falschzuordnung vorschlagen.
  Dies sind Zielwerte. Die Messung steht aus.
- Testkonten mit und ohne Plus, ohne Altersangabe und mit widerrufener Fotoeinwilligung prüfen.
  Für die gewünschte Abo-Trennung muss die Plattform beim Rollout
  `plus.features["nutrition.photo"] = true` setzen. Ein explizites false gibt Fotos
  laut Vertrag auch ohne Plus frei. Tagebuch und Erkennung haben getrennte Rollout-Schalter.

Quellen für den Import sind der [Bundeslebensmittelschlüssel des Max Rubner-Instituts](https://www.mri.bund.de/de/institute/ernaehrungsverhalten/forschungsbereiche/bundeslebensmittelschluessel-bls/)
unter CC BY 4.0 und der [Open-Food-Facts-Datensatz](https://huggingface.co/datasets/openfoodfacts/product-database)
mit [Lizenzhinweisen](https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/tutorials/license-be-on-the-legal-side/).
