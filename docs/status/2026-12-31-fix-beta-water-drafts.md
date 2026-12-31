# Beta · Wasserentwurf bei einem Speicherfehler behalten

Branch `fix/beta-water-drafts` · Basis `6c4f7a5e`

## Done

- Zwei Fälle nach einer abgelehnten Wasserbuchung mit einem lokalen SwiftData-Test reproduziert. Ein gescheiterter Speicherversuch hinterließ einen vorgemerkten Versand im gemeinsamen Kontext. Nach gescheitertem Verwerfen ging der Entwurf verloren, sobald ein anderer Bereich speicherte.
- Bei einem Fehler stellt die App das bisherige Wasserdokument für das betroffene Konto wieder her. Andere ausstehende Änderungen im gemeinsamen Kontext bleiben erhalten. Keine Änderung an der API, den Einwilligungsregeln, der HealthKit-Freigabe oder dem Layout.
- Der Test simuliert den Fehler nach der Änderung des Dokuments, prüft den noch unveränderten persistenten Stand und speichert danach einen unabhängigen Eintrag. Nach erneutem Öffnen und Netzwechsel bleibt der Entwurf bis zur ausdrücklichen Entscheidung verfügbar. Speichern wirkt einmal, Verwerfen sendet kein DELETE.
- Vor der Korrektur scheiterten beide Varianten. Danach bestanden 121 Tests in fünf Suites zu Wasser, HealthKit-Anbindung, Scan, Abmeldung und Direction. Release-Build und `make lint` bestanden. Auf der neuen Basis mit #389 bestanden erneut 140 Tests in sechs Suites einschließlich Sprachkatalog. iOS 27.2 im Simulator, ausschließlich lokale Testdaten. Abgleich der 173 Übungen mit dem Plattformstand bestanden.

## Open

- Auf einem Gerät im freigegebenen Pilotumfang nachprüfen. Die Plattformfreigabe für echte Schreibvorgänge ist davon unabhängig.

## Blocked on Apple, Supabase or the owner

- Kein neuer Plattformvertrag nötig. Kein Geräte- oder Produktionszugriff und keine Änderung der Pilotfreigabe.
