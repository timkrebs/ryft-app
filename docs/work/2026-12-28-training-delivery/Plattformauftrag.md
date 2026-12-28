# Arbeitsauftrag für den RYFT-Plattform-Agenten · Phase 1

Arbeite im Repository `ryft-platform` nach dessen Vorgaben. Setze zuerst den Vertrag P1 um und stelle den App-Entwicklern die freigegebenen JSON-Beispiele bereit. Implementiere danach P2 und P3 in getrennt prüfbaren Schritten hinter deaktivierten Freigaben. Keine Produktionsaktivierung, keine produktiven Nutzerdaten für Tests und keine Änderungen im App-Repository.

**Erstes gemeinsames Ergebnis** ist [Fall A-03 und A-04](https://github.com/timkrebs/ryft-app/blob/4b1758b1/docs/work/2026-12-28-training-delivery/Abnahme.md#stufe-a). Ein offline erfasstes Padel-Training von 18:00 bis 18:45 mit Anstrengung 6 und Notiz „Doppel“ überlebt verlorene Antworten und ist nach dem Abgleich auf einem zweiten Gerät verfügbar. Eine später eintreffende Aufzeichnung aus HealthKit ergänzt diese Einheit. Im isolierten Test mit gültiger Einwilligung und vollständigem Workout ergeben sich 45 aktive Minuten. Reihenfolge der Quellen umkehren und denselben Endzustand nachweisen.

## P1 · Vertrag und Testdaten zuerst

- Prüfe den aktuellen Hauptzweig und den Changelog von `docs/API.md`. Ausgangspunkt der App-Prüfung war Plattform `f1159d26`. Nutze die bestehenden Dienste für Konto, Einwilligung, Konfiguration, Workouts und Tageswerte. Die [App-Schnittstelle](https://github.com/timkrebs/ryft-app/blob/4b1758b1/Ryft/Activities/ActivitiesAPI.swift) ist ein Entwurf. Die Plattform entscheidet über den verbindlichen Vertrag. HealthKit-Sync und Train-Sessions behalten ihre bisherigen Aufgaben.
- Veröffentliche in `docs/API.md` die Operationen für Anlegen mit stabiler Client-ID, Lesen eines Zeitraums, Detail, Bearbeiten und Löschen. Definiere Eigentümerprüfung, idempotente Wiederholung, Versionskonflikt, Verhalten bei veralteter Änderung nach Löschung, fehlende versus geleerte Felder, lokale Tagesgrenzen, Validierungsgrenzen und Fehler samt Wiederholbarkeit. Prüfe den App-Vorschlag `/v1/activities` ausdrücklich.
- Gib die unterstützten Werte der [Sportartenmatrix](https://github.com/timkrebs/ryft-app/blob/4b1758b1/docs/work/2026-12-28-training-delivery/Sportarten.csv) frei. Für jeden der 23 aktuellen App-Werte und 35 weiteren Begriffe Sport, Variante, Suchalternative oder vorerst nicht unterstützt dokumentieren. Unbekannte Werte bei unveränderten Daten erhalten. Zeit, manuell abgelesene Distanz und gemessene Teildistanz unterscheiden. Keine Routen oder Pulsmessreihen in dieser Ausbaustufe.
- Kläre getrennte Freigaben für Nachtrag, Timer, GPS und manuellen Schlaf. App-Standard ist aus. Welche Daten dürfen bei späterer Freigabe und geänderter Einwilligung gesendet werden? Bis zur Entscheidung bleiben Altdaten lokal. Löschungen und Lesbarkeit bei einem Aufnahmestopp explizit regeln.
- Definiere Notiz und Anstrengung an Importen, halbe RPE-Stufen, Quellenwechsel, Zusammenführen und explizites Getrennthalten. Gib die Quelle für endgültige Tageswerte, die Behandlung fehlender Messungen und die Zwischenzustände bis zur Neuberechnung an. Eine Zeitangabe allein erzeugt keine erfundenen Herzfrequenz-, Kalorien- oder Satzwerte.
- Liefere vollständige maschinenlesbare JSON-Fälle für A-03, A-04, A-07 und B-03, jeweils mit Erfolgsantwort, wiederholtem Senden, Konflikt und resultierendem Tageszustand. Beim Fall über Mitternacht auch die pausierte Variante festlegen. Benenne Abweichungen zur App und offene Produktentscheidungen ausdrücklich. Melde den Vertrags-PR und den exakten Commit für die App-Dekodiertests, bevor P2 abgeschlossen ist.

## P2 · Speichern und Lesen

Erstelle die Migration nach den Plattformkonventionen, setze die Zugriffe im API- und Store-Layer um und schließe Export, Kontolöschung, Widerruf sowie die nötigen Rechte ein. Prüfe insbesondere parallele Schreibvorgänge auf zwei Geräten, abgebrochene Antworten, wiederholte Löschung, einen fremden Account und ausgeschaltete Freigaben. Keine Freitexte, Koordinaten oder Gesundheitswerte in Diagnoseausgaben. Dokumentiere den Rücknahmeweg. Neue Einträge und deren Löschung dürfen keinen manuellen Schlaf-Upload auslösen.

## P3 · Quellen und Auswertung

Verknüpfe eigene Aktivitäten mit passenden Workouts, bewahre die ursprünglichen Quellen und die manuelle Entscheidung über Trennung. Definiere Regeln für mehrdeutige Zuordnungen und den Verlust einer Quelle. Keine pauschale Übernahme der 65-Prozent-Schwelle des Prototyps. Schütze die bestehenden Regeln für Workout-Dubletten und Kraft-Sessions. Teste eine verspätete Uhr, einen Wechsel des primären Workouts, eine parallele Bewertungsänderung und zwei aufeinanderfolgende Einheiten. Eine bearbeitete oder entfernte Aktivität muss alle alten und neuen betroffenen Tage aktualisieren. Überlappende aktive Minuten zählen nur einmal. Nutze insbesondere `backend/internal/scoring/active_time.go`, `workout_dups.go` und die Tages- und Workout-Lesewege als Prüfpunkte.

## Übergabe und Abnahme

Für jeden PR Link, Stand, Vertragsänderungen, betroffene Freigaben mit Standardwert, Migrations- und Rücknahmeweg, ausgeführte Tests und offene Punkte melden. Auf isoliertem Staging mit synthetischen Konten A-03 bis A-10 gemeinsam mit der App abgleichen. Offene Fälle als offen markieren. P1 muss der App die Implementierung erlauben, ohne auf Live-Herzfrequenz, Garmin-Direktverarbeitung, Routenarchiv oder Intervalltraining zu warten.

Referenzen sind der [Umsetzungsplan](https://github.com/timkrebs/ryft-app/blob/4b1758b1/docs/work/2026-12-28-training-delivery/README.md) und die [offenen API-Fragen](https://github.com/timkrebs/ryft-app/blob/4b1758b1/docs/API_REQUESTS.md#training-delivery-open-2026-12-28).
