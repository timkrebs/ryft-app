# Beta · Einstieg und Tagespanorama ohne Begleiter

Branch `feat/beta-no-companions` · Basis `954ad7ab`

## Done

- Auf Wunsch des Eigentümers entfällt der Begleiter in der Beta vollständig. Keine Auswahl, Level-Erklärung oder Verwandlung vor der Anmeldung. Die vorhandene Direction-Begrüßung bietet Ziele und direkten Login. Kein neuer Schalter, kein Schreiben von Figuren, XP oder Profilwerten.
- Heute behält Tageslicht, persönliche Anrede und Briefing. Figur, unsichtbare Tippfläche und See-Auswahl entfallen. Das Abendritual und die manuelle Wochenplanung bleiben ohne Pli nutzbar. Anmeldung, Einwilligung, Erstimport, Rückblick, CSV und gespeicherte Entwürfe behalten ihre bisherigen Wege.
- Die frühere Auswahl und Figurenproben bleiben isoliert in Debug über `-RyftCompanions` verfügbar. Der lokale Journey-Versuch hat weiterhin einen eigenen Debug-Einstieg. Kein Eingriff in die Plattform.
- Simulator „RYFT Werte verstehen“ (iOS 27.2), lokale Beispieldaten. Release-Simulatorbuild, `make lint`, 64 Tests in sieben Suites und vier UI-Tests bestanden. Zwei reguläre Wege bis Konto bzw. Profil sowie die ausdrücklich aktivierten Proben für Level und See. Das UI-Testziel meldet den allgemeinen AppIntents-Metadatenhinweis, keine Warnung aus App-Code.
- Lokale Bilder in `build/Companions/beta-*.png`. Abgleich mit 132:591 v2 und 116:494 für Abstand, Typografie, Aktionen und helle Flächen. Das bestehende animierte Ringmotiv und die neueren freigegebenen Tageskacheln bleiben erhalten. Die persönliche Landschaft füllt die Fläche ohne leere Figurenposition.

- CI-Nachtrag. Der erste Lauf prüfte noch die 3564 Einträge vor den drei neuen Planungstexten. Die festen Erwartungen lauten nun 3567 insgesamt und 3551 ohne die 16 Anleitungstexte. Exakte Schlüssel, DE und EN werden weiterhin geprüft.

## Open

- Geräteprüfung auf dem nächsten internen Build für neue und bestehende Konten. Wiedereinführung erst zusammen mit Level-System und Coaching nach eigener Freigabe.

## Blocked on Apple, Supabase or the owner

- Merge und TestFlight-Freigabe durch den Eigentümer. Keine neue Backend-Abhängigkeit.
