# Beta · Interner Build und Gestentests

Branch `test/beta-launch-tap` · Basis `235fdfcc`

## Done

- #387, #394, #386 und #378 wurden nach ihren grünen Prüfungen in dieser Reihenfolge übernommen. [Interner TestFlight-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/53140320724) für 1.1.0, Build `20270101.124546`, Tag auf `235fdfccf461f2593effa52db1327b7a8a678351`. Vor dem Upload auf dem iPhone 16 Pro mit iOS 27.3 im Simulator 464 gezielte Tests bestanden, drei optionale Fälle übersprungen.
- Beim lokalen Full-Lauf dieser Basis konnte der Startbildschirm vor dem Testtipp verschwinden. Der explizite D3-Test hält auf einem Debug-Simulator die fertige Wortmarke bis zum Tipp oder zum vorhandenen Zeitlimit sichtbar. Zeitverlauf, Ende ohne Tipp und normaler Start haben getrennte Tests. Die ersten fünf Wiederholungen und die Kontrolle im nächsten Full-Lauf bestanden. Der Produktstart behält sein Timing.
- Im zweiten Lauf war nur der Rückweg nach dem Scrollen im Training rot. In einem von fünf isolierten Läufen auf dem iPhone 17 blieb nach zwei schnellen Gesten ein Restweg. Der Test prüft mindestens 100 pt Bewegung in beiden Richtungen, ergänzt bei Bedarf einen langsamen Wisch und prüft dieselbe Startposition mit 3 pt Toleranz. Der anschließende echte Tipp auf Erholung bleibt erhalten. Zehn Wiederholungen bestanden, davon fünf mit zusätzlichem Wisch.
- iPhone 16 Pro, iOS 27.3, Debug-Simulator, Full-Testplan mit gezielter Auswahl. 338 Unit- und 13 UI-Tests bestanden. Strikter Build ohne eigene Warnungen, SwiftFormat, SwiftLint auf den fünf Dateien und `make lint` bestanden. Keine Änderung an der Bedienung in TestFlight.

## Open

- Die UI-Tests für die ältere Darstellung auf dem iPhone 17 mit iOS 27.3 separat untersuchen. Von 139 Tests in neun Gruppen schlugen auf der unveränderten Basis im frischen Simulator 12 mit 15 Layoutabweichungen fehl. Dieselben 15 Prüfstellen fielen im kombinierten lokalen Lauf auf. Betroffen sind FocusedPolish, ListSheetsNocturne, MyDayNocturne, NocturneGateAX, NocturneGateSweep, NocturneStructures, NocturneTodaySleepA11y, SheetFrameGlue und TodayTwoUpTile. Die Prüfungen bleiben aktiv. Die Laufzeitwarnung zur Frame-Größe bei der Aktivitätseingabe ist ebenfalls auf der Basis vorhanden.
- Der interne Build enthält die späteren PRs #403 und #404 sowie diesen Testbranch noch nicht. Die Vorbereitung für Aktivitätsübertragungen schaltet keinen Plattformzugriff frei.

## Blocked on Apple, Supabase or the owner

- Abnahme des Builds mit realer Hardware bleibt offen. Keine externe Verteilung und keine Änderung an Plattformschaltern.
