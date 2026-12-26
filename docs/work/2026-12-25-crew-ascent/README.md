# RYFT · Aufstieg und Verwandlung

Die Referenz ist das übergebene `ryft-aufstieg.html`. Die HTML-Datei läuft ausschließlich im lokalen Vergleich. Die App rendert mit SwiftUI Canvas. Die vorhandenen Zeichenpfade für Körper, Hände, Schuhe und Zubehör werden mit eigenen Gelenkbewegungen kombiniert. Die Alltagsanimationen verwenden weiter ihren bisherigen Takt. Eine Szene zeichnet entweder die Alltagsfigur oder die Verwandlung.

## Reproduktion

Debug im Simulator mit `-RyftDirection 1 -DirectionAscentStudio -demoMode YES` öffnen. Alle sechs Figuren stehen mit 12 → 13 und den vier Formwechseln zur Auswahl. Die Wiedergabe erlaubt Pause, freie Position, Vorher, Nachher, Wiederholung, halbes Tempo und Ruhebild. Der Zeitregler verändert ausschließlich die Darstellung.

Im Onboarding über eine Figur zur Zielwahl und zum XP-Beispiel gehen. Die Aufgabe zeigt 9 → 10. Das Beispiel schreibt keine Daten. Beim Öffnen der Entwicklungsstufen eine Form auswählen. Im separaten Debug-Demokonto mit `-RyftCompanions` über Profil und Begleiter einen Aufstieg simulieren. Wiederholen und Schließen verändern den Demo-Fortschritt nicht. Reale Konten bekommen keine simulierten Erfolge.

## Nachweise

- `Level-ups.json` ist die lokale Testvorgabe. `CrewAscentTests` prüft alle 174 Nachbarpaare, Schwellen, Dauer, Partikelanzahl, deutsche Formnamen, englische Verfügbarkeit und den Wechsel bei 0,445. Zusätzlich werden ungültige Änderungen, Mehrfachsprünge und Zeitsteuerung geprüft.
- `native174.csv` protokolliert je 201 native SwiftUI-Renderings pro Übergang auf macOS. Für jedes Bild wurden Abmessungen, gezeichneter Inhalt und die erwartete Levelnummer geprüft. Das sind 34.974 Bilder. Der mitgelieferte Node-Test prüft die HTML-Zeichenaufrufe separat.
- `pairs.csv` vergleicht 300 Bilder der 30 direkt wählbaren Fälle. WebKit lud die lokale HTML-Referenz und gab die Canvas-Pixel aus. SwiftUI ImageRenderer zeichnete die native Figur bei 1.050 × 800. Vergleich auf weißem Grund in sRGB. Die mittlere absolute Abweichung pro Kanal betrug 0,23 von 255. Der höchste Bildmittelwert betrug 0,44. Im ungünstigsten Bild wichen 4.439 von 840.000 Pixeln in mindestens einem Kanal um mehr als 32 ab. Kein Beleg für Pixelidentität.
- Figurenindex 0–5 entspricht Zip, Pli, Loop, Bloc, Moa, Pip. Fall 0–4 entspricht 4 → 5, 9 → 10, 19 → 20, 29 → 30, 12 → 13. Die Zeitwerte in Tausendsteln sind 0, 170, 195, 320, 444, 445, 530, 740, 940 und 1.000. Lokale Bildtafeln enthalten pro Fall oben WebKit und unten SwiftUI. Der stumme Vergleichsfilm zeigt beide Geschwindigkeiten mit 30 Bildern pro Sekunde. Er ist eine gerenderte Gegenüberstellung und misst keine Gerätebildrate.
- `Abnahme.csv` kennzeichnet die 30 Referenzfälle und die 144 abgeleiteten Fälle getrennt. Weder die Freigabe am Gerät noch eine XP-Kurve, ein synchronisiertes Ereignis oder ein Backend-Vertrag ergeben sich aus diesen Prüfungen.
