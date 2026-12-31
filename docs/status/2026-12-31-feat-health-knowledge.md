# RYFT Wissen · 18 Themen in Direction

Branch `feat/health-knowledge` · Basis `954ad7ab`

## Done

- Deutsch und Englisch, 18 Artikel, 21 mitgelieferte Vektorillustrationen und 14 externe Quellen. Die Inhalte bleiben offline lesbar. Erst ein Tipp auf einen Quellenlink öffnet die feste HTTPS-Adresse ohne Kontoparameter. Keine zusätzlichen Berechtigungen, Analytics, Schreibwege oder Backend-Felder.
- Heute erklärt die Einstufung der Erholung, Training und den Wochenvergleich. Die Frage zum grauen Bogen erscheint nur bei einem vorhandenen Wert ohne Einstufung. Gesundheit reagiert auf die bestehende Auswahl bei HRV, Ruhepuls, Schlaf und SpO₂. Geräte und Sync erklärt den Unterschied zwischen zuletzt synchronisiert, verarbeiteter Lieferung und verwertbarer Nacht.
- Training bietet Ausdauer und Krafttraining als Lesefilter. Ernährung erklärt Protein, Kohlenhydrate, Fette, Mahlzeiten und Trinken. Alle Artikel sind auch über „Alle Themen“ erreichbar. Die Auswahl der Texte ändert weder Training noch Tagebuch.
- Die sechs interaktiven Artikel verwenden fünf lokale Beispiele. HRV und RMSSD teilen sich die Herzschlagabstände. Die anderen zeigen den Erholungsbogen, einen Lauftag, ein Frühstück und eine Beispielwoche mit fehlender Nacht oder Methodenwechsel. Keine Übernahme der Rechenwerte in den persönlichen Verlauf. Die Zuordnung der Farben verwendet die bestehenden Direction-Schwellen. Die Basis folgt dem dokumentierten Modell 2026.12.5.
- Visueller Abgleich mit der freigegebenen Wissensvorschau und Direction (Rahmen 116:494 und 116:1295 für das Umfeld). Die echte Navigation, das Profil und der Sync bleiben unverändert. Lokale Aufnahmen in `build/Knowledge/` aus isolierten Testdaten.
- Simulator „RYFT Werte verstehen“ (iOS 27.2) und SwiftUI-Testfenster. `make lint` bestanden. 109 Tests in zwölf Suites, darunter Artikel, Quellen, Übersetzungen, Bilder, Rechnungen, Wochenansicht und Makros. Die isolierte Tagebuchvorschau enthält Suche, Barcode und alle fünf Karten. Für 320 pt mit großer Schrift wird die vorhandene deutsche Silbentrennung verwendet.
- Vier UI-Wege mit Beispieldaten. Gesundheit → HRV → wechselnde Abstände und über alle Themen zu SpO₂. Heute → Erholungsfarben und Wochenvergleich mit Methodenwechsel. Training → Lauftag → Nüsse → Fette und zurück zum Krafttraining auf Englisch. Profil → Geräte und Sync → Dateneingang und zurück. Die Tests wählen die sichtbare Kartenmitte, nachdem große Wischgesten die Karten übersprungen hatten.
- Die 226 Wissenseinträge werden im Katalog separat und vollständig geprüft, inklusive DE und EN für alle dynamischen Auswahltexte. Für fehlende Werte im Wochenbeispiel wird der vorhandene Platzhalter verwendet. Der UI-Test prüft auch den Einstieg zur Quelle. Alle externen Adressen und die Öffnung auf ausdrückliche Auswahl liegen in DirectionLive. Die Direction-Prüfungen für Isolation, Schlüssel, Zahlentexte und Vorschauen sind unverändert aktiv.
- Beide Diffs lassen sich lokal gemeinsam anwenden. Vor der abschließenden Trennung der Quellenlinks bestanden mit #389 (7e723309) der Release-Build im Simulator, 25 kombinierte Unit-Tests einschließlich aller 3793 Einträge und sechs UI-Tests. Der separate Abgleich der 173 Übungen mit dem Plattformkatalog war erfolgreich. Keine Änderung an der Plattform.

## Open

- Auf dem iPhone mit VoiceOver, großer Schrift und ohne Netz nachprüfen. Die integrierte Ernährung wurde im Testfenster mit Beispieldaten geprüft. Der allgemeine Demo-Modus schaltet das echte Tagebuch nicht frei.
- Die Artikel sind allgemeine Information. Eine redaktionelle Fachprüfung vor öffentlicher Freigabe ist sinnvoll.

## Blocked on Apple, Supabase or the owner

- Merge und TestFlight-Freigabe durch den Eigentümer. Keine zusätzliche Freigabe von Gesundheitsdaten nötig.
