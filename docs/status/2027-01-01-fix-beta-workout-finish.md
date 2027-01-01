# Beta · Trainingsabschluss bei lokalem Speicherfehler

Branch `fix/beta-workout-finish` · Basis `b91dede8`

## Done

- Zwei erzwungene Fehler in einer isolierten SwiftData-Datei reproduzierten den vorzeitigen Abschluss. Die lokale Datenbank verweigerte entweder den Auftrag zum Synchronisieren oder das Entfernen einer leeren Satzzeile. In beiden Fällen erschien vorher eine Zusammenfassung und das simulierte Apple Health erhielt eine Einheit.
- Letzte Eingabe, Satzbereinigung, Abschluss und ausstehende Aufträge landen in einer Transaktion. Bei Fehlschlag bleibt die Einheit mit dem bisherigen Timer und den Eingaben offen. Die fehlgeschlagene Änderung kann bei einem späteren Speichern nicht versehentlich den Abschluss auslösen. Eine bestätigte lokale Speicherung darf wie bisher auf die Verbindung warten.
- Die Ansicht erklärt den fehlgeschlagenen Abschluss auf Deutsch und Englisch und kündigt ihn für VoiceOver an. Keine Änderung am Plattformvertrag, an Berechtigungen oder am Freigabestatus.

- iPhone 16 Pro im Simulator mit iOS 27.2, strikter Debug-Build ohne Warnungen im eigenen Code, 649 Tests in 25 Gruppen und zehn UI-Tests bestanden. Vier Varianten des lokalen Fehlers mit oder ohne letzte Satzänderung. Abschluss mit einer einzigen Speicherung, Verbindungswechsel und Wiederholung eingeschlossen. Lint und gesonderter Katalogabgleich für alle 173 Übungen bestanden.
- Sechs Aufnahmen der SwiftUI-Preview mit Beispieldaten, DE und EN bei normaler sowie zwei vergrößerten Schriften bis AX5 auf 375 × 667 pt. Kein eigener Figma-Frame für den Fehler. Gegen Direction und die bestehende Abschlussansicht geprüft. Der Umbruch in „Weitertrainieren“ bei AX5 wurde korrigiert.

- Release-Build im Simulator ohne Warnungen im eigenen Code. Der erste Gesamtlauf zeigte eine veraltete Schlüsselanzahl im Katalogtest. Den neuen Schlüssel explizit geprüft und beide Sollzahlen um eins erhöht. Der Abgleich aller Schlüssel mit dem Generator bleibt aktiv. 40 Katalog- und Starttests und zwei UI-Wiederholungen bestanden auf iOS 27.3. Im früheren Debug-Pfad für manuelle Aktivitäten erschien eine Laufzeitwarnung zur Rahmengröße.

## Open

- Auf einem signierten Kandidaten die P0-Prüfung für Offline-Training aus der [Geräteliste](../work/2026-12-25-beta19-reliability/Geraetecheck.csv) mit mindestens einem bestätigten Satz und einer Leerzeile durchführen. Nach Neustart und erneuter Verbindung eine einzelne Einheit in Verlauf und bei eingeschaltetem Export in Apple Health prüfen.
- Fehler ausschließlich mit synthetischen Testdaten in der isolierten Datenbank auslösen. Der Versuch bildet einen fehlgeschlagenen Schreibvorgang ab. Eine bereits beim Start unzugängliche Datenbank ist ein anderer Fall.

## Blocked on Apple, Supabase or the owner

- Geräteabnahme mit realem HealthKit, VoiceOver und Mindest-iOS steht aus.
