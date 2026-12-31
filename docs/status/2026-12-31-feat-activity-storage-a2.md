# A2 · Lokaler Aktivitätsspeicher

PR #385 · Branch `feat/activity-storage-a2` · 31.12.2026 · [#384](https://github.com/timkrebs/ryft-app/pull/384) integriert, Basis `4192b2ae`

## Done

- [Speicher und Wiederherstellung](../work/2026-12-28-training-delivery/A2.md) um Startzeitzone, Eingabeart, Variante, Format, halbe Anstrengungsstufen und exakte Pausen erweitert. Zwischenstände behalten die Startzeitzone. Der erste erfolgreiche Abschluss legt den Erstellungszeitpunkt fest. Alte Daten bekommen keine erfundene Zeitzone oder Serverbestätigung.
- Lokale und serverseitige Revisionen getrennt. Antwort für einen älteren Versand lässt eine neuere lokale Änderung offen. Manuelle Einträge, Bearbeitungen und Bestätigungen werden bei einem Speicherfehler zurückgerollt. Keine Übertragung, keine Änderungen an den TestFlight-Freigaben.
- Simulator mit eigener Testdatenbank auf der Festplatte. Upgrade von A1 und #384, erneutes Öffnen, Zeitstempel, Pausen, Wiederherstellung, Kontowechsel, Revisionen, Wiederholungen und Schreibfehler geprüft. Der Regressionstest zum Löschen einer geänderten Anstrengung schlug vor der Korrektur fehl und bestand danach. Eine reine Notizänderung behält den halben Wert. Nach dem Review bestanden 485 Tests aus 41 Suites ohne Compilerwarnungen, der optionale 18-Minuten-Yogatest wurde übersprungen. `make lint` bestanden.

## Open

- Nächste Schritte sind das Festschreiben der Zusammenfassung in ganzen Sekunden, die Zuordnung von Antworten zum gesendeten Stand, Konflikte, Löschungen, Cursor und Export. Der aktuelle Picker bietet weiterhin ganze Anstrengungsstufen. Tagesanteile im Verlauf und die physische B4/C1-Abnahme bleiben separat offen.
- [P1 #526](https://github.com/timkrebs/ryft-platform/pull/526) am Stand `a5ba0b78` mit offenem Review zur Swift-Dokumentation. P2 war noch nicht als PR sichtbar. Keine Anfrage an einen produktiven Aktivitätsendpunkt und kein neuer Gerätetest.

## Blocked on Apple, Supabase or the owner

- Für die spätere Synchronisation fehlen die Plattformendpunkte, die passende Einwilligung und die bestätigte Mindestversion mit Pilotregel. Keine Änderung an Apple oder Supabase nötig.
