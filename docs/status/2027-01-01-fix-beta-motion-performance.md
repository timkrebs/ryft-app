# Beta · Start, Synchronisierung und Tabwechsel

Branch `fix/beta-motion-performance` · Basis `235fdfcc`

## Done

- Instruments Time Profiler im iPhone-17-Simulator zeigte wiederholte Arbeit an der Wochenübersicht, den Trainingsdaten und den Tab-Inhalten. Die Wochenübersicht liest die Trainingshistorie einmal pro Auswertung. Konto und Tag werden weiter bei jedem Zugriff geprüft. Die Übersetzungen nutzen die beiden vorhandenen Sprachpakete erneut.
- D3 baut den Inhalt hinter dem Logo unabhängig vom Animationstakt auf. Während der Landung bewegen sich die vier Gruppen über denselben Zeitbezug. Startdauer, Überspringen, bevorzugte Einstiege und reduzierte Bewegung bleiben erhalten. Heute, der aktive Tab und Ziele mit Navigationspfad stehen sofort bereit. Andere Tabs entstehen beim ersten Besuch und behalten danach ihren Zustand.
- Der Sync-Ring bewegt nur den offenen Bogen. Die Welle berechnet gemeinsame Größen einmal pro Bild. Das geschlossene Panel verlässt nach der Animation den Ansichtsbaum. Status, bestätigter Fortschritt, Wiederholungen und HealthKit bleiben unverändert. Die Landschaften verwenden feste Verläufe und Pfade erneut. Beim Scrollen werden nur vorhandene Detailflächen für die Tab-Leiste ausgewertet.
- Der Kontowechseltest prüft die Dauer in der Schlafdetailansicht selbst. Früher konnte ein versteckter Gesundheits-Tab das Suchkriterium erfüllen. Weitere Prüfungen decken den Zustand beim Zurückwechseln, den Wochenwechsel, die Sprachwahl, die Zeitsteuerung und die Welle ab. Der UI-Test mit Demodaten zieht Heute nach unten, wechselt über den Home-Bildschirm zurück und tippt in Geräte & Sync auf die manuelle Synchronisierung.

## Prüfung

- iPhone 17, iOS 27.3, Debug mit Demodaten. `make lint`, SwiftFormat, keine zusätzlichen SwiftLint-Befunde, strikter Build ohne eigene Compilerwarnungen, Übungskatalog separat gegen 173 Einträge geprüft. 713 Tests bestanden, fünf optionale übersprungen. D3 im Simulator aufgenommen und die Bildfolge bis in die Kopfzeile geprüft. Landschaften aller vier Tabs mit der Basis verglichen. Sync aufgeklappt, kompakt, offline, nach Wiederholung und nach Abschluss sowie bei großer Schrift geprüft. Die SwiftUI-Vorschau für den Sync lief über den Debug-Einstieg im Simulator. Die Xcode-Vorschau wurde nicht separat geöffnet.
- Kombinierter lokaler Stand mit #403, #404 und #405 im zweiten Simulator. 18 UI-Tests bestanden. Der Simulator konnte den Unit-Test-Host zunächst nicht starten. Nach Neustart und der präziseren Schlafprüfung bestanden 1.380 Tests, sechs optionale wurden übersprungen.
- Vergleich vor und nach der Änderung mit `-RyftFrameLog YES` auf demselben Simulator. Der Zähler summiert bei Abständen über dem 1,5-Fachen der erwarteten Bilddauer die zusätzliche Wartezeit. Für die ersten fünf Messintervalle nach einem Prozessstart sank der Median aus drei Läufen nach einem Aufwärmlauf von 48 auf 12 verspätete Intervalle und von 2.844 auf 904 ms Zusatzzeit. In den letzten drei Messintervallen sank die Zahl von 39 auf 2. Die erste Sekunde bleibt auffällig.
- Je fünf erfolgreiche Wiederholungen von `SyncReturnUITests/testTodayPullForegroundAndManualSync` auf Basis und Branch. Der Median der Zusatzzeit pro Sekunde ab dem fünften Messintervall sank von 285 auf 138 ms. Nach den Zeitmarken des UI-Tests lagen die ungefähren Werte beim Herunterziehen bei 332 und 133 ms/s, bei der Rückkehr bei 292 und 106 ms/s, nach dem manuellen Sync bei 471 und 205 ms/s. Die Fenster überlappen teils Systemübergänge und Hintergrundzeit. Die Rückkehr hatte trotz kürzerer Wartezeiten noch einzelne Hänger. Die Zahlen beschreiben die Anzeige im Debug-Simulator. Sie messen weder Übertragungsdauer noch die Leistung einer TestFlight-Version auf dem Gerät.

### Review zu #406

- Der UI-Test wartet nach dem Antippen von „Jetzt synchronisieren“ auf die deaktivierte Taste mit geändertem Titel und danach auf die wieder aktive Taste mit dem ursprünglichen Titel. Ausschließlich der explizite Debug-Schalter `-RyftHoldDemoSync` verlängert die simulierte Wartezeit für diese Prüfung. Nach dem Review bestanden alle 50 gezielten Tests und drei weitere Durchläufe. Die Messwerte oben stammen aus der unverzögerten Demo vor der Teständerung.

### Nach dem CI-Lauf 53173818199

- Alle vier Fehler auf demselben Stand lokal nachgestellt. Eine gemeinsame Timeline erzeugte um die oberen Karten von Heute einen eigenen Stapel mit 8 statt 10 pt Abstand. Die einzelnen Karten bleiben jetzt im ursprünglichen Stapel. Den Abstand, das Schließen der Ankündigung und die Landung der Wortmarke auf dem iPhone 17 mit iOS 27.3 erneut geprüft.
- Der Test für den Profilaufruf greift auf genau einen für VoiceOver sichtbaren Avatar zu. Die Sync-Ansage wird sowohl beim ersten Aufruf als auch mit einem bereits besuchten Gesundheitstab geprüft. Nur der besuchte Tab behält eine unsichtbare Statuszeile. Die statische Prüfung für reduzierte Bewegung kontrolliert die drei Uhren des Starts einzeln. Ring und Karten berücksichtigen reduzierte Bewegung direkt.
- 101 Prüfungen für Start, Navigation, Profil, Karten und Sync bestanden, ohne eigene Compilerwarnungen. Die frühere Messreihe oben entstand vor der Korrektur des Kartenabstands.

## Open

- Die ältere lokale Full-Prüfung mit #403, #404 und #405 zeigte 15 Layoutabweichungen in 12 älteren Tests, die auch auf unveränderter Basis auftraten. Die Prüfungen bleiben aktiv. Separater Test für das Überspringen des Startbildschirms unter hoher Last in #405.
- Im internen TestFlight-Build `20270101.124546` ist diese Änderung noch nicht enthalten.

## Blocked on Apple, Supabase or the owner

- Geräteprüfung auf dem iPhone mit dem neuen Build, realen Daten und HealthKit steht aus. Kaltstart, Rückkehr aus dem Hintergrund, manueller Sync, Scrollen und Wechsel zwischen allen vier Tabs mit Instruments prüfen.
