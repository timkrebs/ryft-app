# A2 · Zusammenfassungen und Wiederholungen

Branch `feat/activity-summary-a2` · 31.12.2026 · Basis [#385](https://github.com/timkrebs/ryft-app/pull/385)

## Done

- [A2](../work/2026-12-28-training-delivery/A2.md) um die lokale Vorbereitung der 16 Schreibfelder, ganze Sekunden, Pausen und die persistente Wiederholung erweitert. Versuche werden Konto, Sitzung und Revision zugeordnet. Die Bestätigung prüft den zurückgegebenen Inhalt. Eine neue Bearbeitung bleibt offen.
- Lokale Auswertung von Konflikten, fehlenden Routen, gelöschten Aktivitäten und gesperrten Aufträgen. Fehlende Aktivitätsendpunkte pausieren weitere Anfragen in diesem Start. Manuelle Nächte haben eine unabhängige Freigabe. Kein produktiver Aufruf oder Wechsel der Pilotfreigaben.
- [Plattformauftrag](../work/2026-12-28-training-delivery/Plattformauftrag.md) auf P1-Abschluss und P2 aktualisiert. Der geprüfte P1-Stand `a5ba0b78` kollidiert mit `bfbb209c` in zwei Dokumenten. Swift-Spiegelung im Plattform-Review offen.
- Simulator mit 505 bestandenen Tests in 43 Suites ohne Compilerwarnungen, darunter bytegleiche Wiederholung nach erneutem Öffnen einer isolierten Datenbank. Der optionale 18-Minuten-Yogatest wurde übersprungen. `make lint` bestanden.

## Open

- P2-Transport und Verfügbarkeitsprüfung über den gemeinsamen APIClient, Zugriffsmatrix und zeitgesteuerte Wiederholungen anbinden. Konfliktkopien laden, Entscheidungen in der Oberfläche anbieten, Änderungsseiten und Export integrieren. Gemeinsame Staging-Abnahme mit P2 und P3. Keine erneute Geräteabnahme in diesem Paket.

## Blocked on Apple, Supabase or the owner

- Datenschutzversion, Mindestbuild und Pilotübergang brauchen vor Freischaltung eine Entscheidung. Keine Änderungen an Apple oder Supabase.
