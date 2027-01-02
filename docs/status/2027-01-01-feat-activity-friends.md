# Gemeinsame Aktivitäten · Einladung und Vorbereitung

PR [#407](https://github.com/timkrebs/ryft-app/pull/407) · Branch `feat/activity-friends` · 01.01.2027 · Basis [#405](https://github.com/timkrebs/ryft-app/pull/405)

## Done

- Der erste Teil von A läuft ausschließlich in der abgemeldeten Debug-Demo. Training öffnet die Freundesliste. Direkte Zusage, Freundschaftsanfrage und durch den Gastgeber bestätigter Linkbeitritt sind getrennt. Sportauswahl und Timer verwenden die vorhandenen Direction-Ansichten. Testkontakte und Antworten liegen nur im Arbeitsspeicher. Keine echte Einladung, Aktivitätsspeicherung, Standortabfrage oder Änderung der Pilotfreigaben.
- Die lokalen Regeln begrenzen die Live-Runde auf 24 Stunden. Sie prüfen das nachgereichte Ende innerhalb der folgenden sieben Tage getrennt von der siebentägigen Beitragsfrist ab tatsächlichem Ende. Gültige Mitgliedschaften brauchen eine Online-Bestätigung. Die verbindliche Entscheidung bleibt Aufgabe der Plattform.
- [Plattformauftrag G0–G4](../work/2027-01-01-activity-friends/Plattformauftrag.md) und [API-Anforderung](../API_REQUESTS.md) hinterlegt.
- iPhone-17-Simulator mit iOS 27.3. Trainingsansicht, Einladungen und Aufzeichnung geprüft. Kein eigener Figma-Frame für gemeinsame Aktivitäten. Gegen Direction-Palette, Schrift, Abstände und Schaltflächen geprüft. Deutsch mit Standardschrift und Englisch mit vergrößerter Schrift. Ohne Demo-Schalter blieb der Einstieg verborgen. Die Sportwahl „Wandern“ und eine Linkanfrage während der laufenden Aufzeichnung wurden im finalen Build geprüft. Keine Geräteabnahme.
- Nach dem ersten CI-Lauf die Präsentationswurzeln und Namensanzeige korrigiert, die 25 neuen Schlüssel im Katalogtest berücksichtigt und die Isolation der Debug-Demo geprüft. Die geöffnete Gruppenansicht aktualisiert die Frist bei Rückkehr und bei Ablauf. Ein Abschluss exakt nach 24 Stunden bleibt in beiden Reihenfolgen gültig. Grenztests mit synthetischen Zeiten, kein 24-Stunden-Gerätelauf. Im abschließenden Lauf mit acht Suites 142 Tests bestanden, der optionale Echtzeit-Yogatest übersprungen. Swift-Tests der neuen Regeln zusätzlich isoliert ausgeführt. Xcode meldet bei der Navigation in den Trainingstests mehrfache Aktualisierungen pro Frame. Keine Compilerwarnungen im abschließenden Build. `make lint` einschließlich Plattformvergleich sowie SwiftFormat und SwiftLint für die neuen Quellen bestanden.

## Nachstellen

1. Debug mit `-demoMode YES -RyftActivityFriends -RyftTab strain -coachMarks.today.done YES` ohne angemeldetes Konto starten. Unter Training „Gemeinsam aktiv“ öffnen. Ohne den Schalter bleibt der Einstieg verborgen.
2. Lisa einladen und ihren Beitritt simulieren. Max über den Link anfragen lassen und freigeben. Noas Freundschaft annehmen. Sie darf dadurch noch kein Mitglied der Runde sein.
3. Aktivität vorbereiten, Timer starten und erneut „Gemeinsam aktiv“ öffnen. Lisa und Max sind dabei. Bei ausgeschalteter simulierter Verbindung bleiben die Zusagen erhalten, weitere Einladungen sind gesperrt. Der persönliche Timer läuft weiter.

## Open

- Die Demo bildet die Gastgeberseite ab. Reale Einladungen, QR-Code, Links, Gastansicht und kontoübergreifender Abgleich folgen auf G0 und G1. Die Demo speichert keine Runde über das Schließen hinaus.
- B bis D bleiben offen, einschließlich dauerhafter Zuordnung zur Aufzeichnung, Live-Fortschritt, Offline-Abgleich mit P2, Karte, Punkten und Abzeichen. Keine Änderung an der produktiven GPS-Aufzeichnung.

## Blocked on Apple, Supabase or the owner

- Kein Apple- oder Supabase-Schritt für die Demo. Vor dem echten Pilot sind der Plattformvertrag, Zugriffs- und Einwilligungsregeln, Linkzuordnung, Remote-Freigabe und eine gemeinsame Abnahme erforderlich.
