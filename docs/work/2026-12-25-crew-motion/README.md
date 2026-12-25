# Begleiter in Direction

Die isolierte SwiftUI-Preview heißt `CrewMotionStudio`. Im Debug-Simulator öffnet `-RyftDirection 1 -DirectionCrewStudio -demoMode YES` dieselbe Ansicht. Die Auswahl wechselt Figur, Szene und Level. Der Regler steuert die Phase. Unter den Stufen stehen Gesten und Schalter für Automatik, halbes Tempo und Ruhebild. Das Studio hat keinen Schreibweg. Mit `TEST_RUNNER_RYFT_RECORD_STUDIO=1` lässt der UI-Test bei jeder Figur fünf Sekunden für die Aufnahme.

## Sichtprüfung

- [Übersicht](overview.jpg) mit sechs Szenen je Figur. Je Paar links die rekonstruierten Canvas-Zeichenbefehle der übergebenen HTML-Datei und rechts der native SwiftUI-Renderer.
- Alle fünf Formen für [Zip](zip.jpg), [Pli](pli.jpg), [Loop](loop.jpg), [Bloc](bloc.jpg), [Moa](moa.jpg) und [Pip](pip.jpg). Jede Zeile stellt eine Aktivität dar. Die Spalten entsprechen Level 1, 5, 10, 20 und 30.
- [Gesten](gestures.jpg) bei der Form für Level 12 und [Plis Hampelmann](jack.jpg) bei 0, ¼, ½ und ¾ eines Öffnungszyklus.
- [Abnahme](Abnahme.csv) und [Messwerte](samples.csv). Der Index beginnt bei null. Die Phase ist in Sekunden des sechssekündigen Grundzyklus angegeben. Bei leeren Gestenschlüsseln hat das Gestenalter keine Bedeutung.

Der unveränderte Referenzprüfer check.cjs zählte 47.045 Aufrufe für 180 Kombinationen. Für den Bildvergleich erfasste eine lokale Variante die Zeichenbefehle von illustrate. Pro Kombination wurden elf Phasen des Grundzyklus sowie vier Zeitpunkte je zulässiger Geste ausgewertet. Das Stirnband entfällt bei Pli unter Level 10. Das ergibt 3.192 Paare. Beide Seiten wurden mit SwiftUI auf weißem Grund bei 160 × 144 gerastert. Kein RGB-Kanal wich um mehr als 8 von 255 ab. Die Prüfung erfolgte vor JPEG-Kompression. Gemeinsame Rasterung und Pfadinterpretation können übereinstimmende Fehler verdecken. Eine unabhängige Browseraufnahme und ein manueller Vergleich über drei vollständige Schleifen pro Tempo stehen aus.

## Integration und Grenzen

Die Darstellung nutzt ausschließlich lokale Zeichnung und Bewegung. Ein fehlender Begleiter bleibt leer. Heute, Details und Trinkpause erhalten sichtbarkeitsgebundene Gesten. Die Landschaft liefert ihren eigenen Schatten und Mond. Training, Gesundheitsrückblick und Profil verwenden ihre vorhandenen Zeitgeber. Spezielle Timer-Posen bleiben erhalten. Die bestehende Demo für den Formwechsel zeigt die alte Form, blendet zur neuen Form über und spielt die Reaktion in insgesamt 1,9 Sekunden ab. Es gibt keine automatische Vergabe oder Synchronisation von XP.

Der Stand auf main bei Beginn enthielt die Begleiterwahl und den Fortschritt im Debug-Pfad. Der reine Zeichenbereich liegt wie im parallelen Onboarding in CompanionDrawing. Reale Profile, bestätigte Freischaltungen, Plus-Chat und Benachrichtigungen brauchen eigene Freigaben und Datenquellen. Nach dem Merge von #290 nutzen auch Willkommen, Zielauswahl und Level-Erklärung die Szenengeschwindigkeit. Der Plus-Abgleich bleibt offen. Keine Änderungen an der Plattform.

Die iOS-Matrizen prüfen Rand und Schleifenschluss, die Scheduler-Tests prüfen Zeitfenster, Tempo, Warteschlange und Unterbrechungen. Die Aufnahme auf dem iPhone 18 Pro Max im Simulator zeigt die sechs Trainingsszenen sowie die Stufenwahl. Die kleinere Ansicht wurde auf einem iPhone 17e geprüft. Auf echter Hardware bleiben Bildrate, Energieverbrauch, Bedienung mit VoiceOver, Stromsparmodus und reduzierte Bewegung zu prüfen.
