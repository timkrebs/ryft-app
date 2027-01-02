# Gemeinsam aktiv · Live-Runde und Wiederherstellung

Branch `feat/activity-friends-live` · Basis [#407](https://github.com/timkrebs/ryft-app/pull/407) · 02.01.2027

## Done

- Teil B in der abgemeldeten Debug-Demo. Die Gastgeberansicht zeigt die gemeinsame Zeit im Training, beim Aufzeichnen und in der Gruppe. Erst ein bestätigter Beitritt mit gleichzeitig laufenden Timern zählt. Mehrere Gäste zählen pro Sekunde zusammen höchstens einmal. Gäste können in der Simulation unabhängig starten, pausieren und aufhören.
- Ohne simulierte Verbindung bleiben die gemeinsame Zeit auf dem letzten Stand und Gaststatus unbekannt. Die eigene Aufzeichnung läuft unabhängig weiter. Beim Wiederverbinden wertet die Demo die simulierten Intervalle bis zum tatsächlichen Ende aus. Die Zehn-Minuten-Anzeige ist vorläufig. Keine Gutschrift.
- Separater lokaler Demo-Entwurf mit synthetischen Kontakten und dem vorhandenen Timer-Zwischenstand. Sicherung bei Änderungen, beim Verlassen des Vordergrunds und im Vordergrund alle 30 Sekunden. Nach einem Prozessabbruch zählt die Lücke ab dem letzten Stand als Pause. Für laufende Timer gelten die bestehenden Wiederaufnahmeregeln am selben Kalendertag, unter sechs Stunden seit dem Zwischenstand und unter 24 Stunden seit Start. Beim Offline-Abschluss bleiben nur Endzeit und zwei Zeitwerte für die simulierte Wiederverbindung innerhalb von sieben Tagen. Ein Online-Abschluss bleibt nur im Speicher.
- Xcode hat den gezielten Lauf mit 163 Tests in zwölf Suites als bestanden gemeldet. Der optionale 18-Minuten-Yogatest wurde übersprungen. Die Zeitfälle umfassen 20/20/8 Minuten, 599 und 600 Sekunden, Pausen, späten Beitritt, Neustart und Fristablauf. Keine Compilerwarnungen. Wie bei #407 melden die Navigationstests mehrfache Aktualisierungen pro Frame. `make lint` inklusive Plattformvergleich bestanden.
- Nach dem ersten CI-Lauf den Animationstakt durch den Sekundentakt des persönlichen Timers ersetzt. Bei Pause, im Hintergrund und ohne aktive Gäste ist kein periodischer Takt nötig. Reduce-Motion-Prüfung und erneute Sichtkontrolle für die laufende und pausierte Gruppenuhr bestanden.
- iPhone-17-Simulator mit iOS 27.3. Kein eigener Figma-Frame. Deutsche Screenshots gegen Direction-Komponenten, Schrift, Abstände und Farben geprüft. Englische Ergebnisansicht mit großer Schrift geprüft. Auch ohne den Schalter gestartet und den ausgeblendeten Einstieg geprüft.

## Nachstellen

1. Debug ohne Anmeldung mit `-demoMode YES -RyftActivityFriends -RyftTab strain -coachMarks.today.done YES` öffnen. Im Training „Gemeinsam aktiv“ wählen, Lisa einladen und ihren Beitritt simulieren.
2. Aktivität vorbereiten, Timer starten und in der Gruppe Lisas Timer starten. Beide unabhängig pausieren und fortsetzen. Beim Minimieren bleibt der eigene Timer erhalten.
3. Verbindung in der Gruppe ausschalten und App neu starten. „Gemeinsam aktiv“ zeigt die pausierte Wiederherstellung und den letzten gemeinsamen Wert. Timer öffnen, fortsetzen und offline beenden. Nach erneutem Start Verbindung einschalten. Im Simulator blieb 00:47 über beide Neustarts stehen und wurde nach dem Abgleich 00:55.

## Open

- Der [Plattformauftrag](../work/2027-01-01-activity-friends/Plattformauftrag.md) bleibt bestehen. Für echte Gruppen fehlen Gastgeräte, kontoabhängige Speicherung, bestätigte Serverereignisse, ausstehende Aktionen, P2 und G0 bis G3. Die Demo nutzt nur den Timer. Keine GPS- oder TestFlight-Änderung und keine Geräteabnahme.
- Karte, Titel, Notiz, externer Export sowie serverbestätigte Punkte und Meilensteine folgen getrennt.

## Blocked on Apple, Supabase or the owner

- Kein externer Schritt für die Demo. Vor dem Pilot bleiben Vertrag, Zugriffsregeln, Einwilligungen, Linkzuordnung, Remote-Freigabe und Mehrgeräteabnahme offen.
