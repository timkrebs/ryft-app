# Beta · Tagesentscheidung und Abendritual im Gesamttest

Branch `test/beta-today-isolation` · Basis `0b2a0d55`

## Done

- Zwei Timeouts aus dem vollständigen Testplan auf die Reihenfolge `LargeTextHostedTests` vor `TodayChoiceTests` eingegrenzt. Der erste Test öffnet die gemeinsame Trainingsvorschau. Deren aktive Sitzung blendet die Tagesentscheidung bestimmungsgemäß aus. Die betroffenen Tests liefen einzeln erfolgreich.
- Beide Szenarien starten mit dem vorhandenen isolierten Trainingsspeicher und prüfen vorab, dass keine Einheit läuft. Alle bisherigen Erwartungen einschließlich Trainingsbeginn, Offline-Entscheidung und Zeitfenster des Abendrituals bleiben bestehen. Keine Änderung an der App oder am Timing.
- Die reproduzierende Reihenfolge auf iOS 27.2 ergab zunächst zwei Fehler. Nach der Änderung bestanden 13 Tests in beiden Gruppen. Auf iOS 27.3 mit der aktuellen Symbolbibliothek bestanden 39 Tests in vier Gruppen und elf UI-Tests für Heute, RYFT Wissen und Aktivität. Lokaler Test-Build mit Ad-hoc-Signatur und strikter Warnungsprüfung, `make lint` und Abgleich der 173 Übungen bestanden.

## Open

- Die zusätzlichen drei Tastaturprüfungen zeigen beim Fokus auf `addActivity.notes` weiterhin je eine Laufzeitwarnung zur Frame-Größe. Alle drei nutzen den alten Debug-Einstieg. Sie bestanden mit und ohne die neue Symbolbibliothek. Die Warnung separat vom Live-Pfad beurteilen.
- Vollständigen Testplan mit isolierter Trainingsvorschau und die GitHub-Prüfungen abschließen.

## Blocked on Apple, Supabase or the owner

- Keine neue Abhängigkeit. Die Geräteabnahme bleibt separat.
