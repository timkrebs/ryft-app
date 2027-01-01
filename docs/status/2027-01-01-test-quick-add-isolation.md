# Beta · Quick Add ohne laufendes Training im Gesamttest

Branch `test/quick-add-isolation` · Basis `a2796778`

## Done

- Der [vollständige iOS-Testplan 53106627041](https://github.com/timkrebs/ryft-app/actions/runs/53106627041/job/164451229826) auf `2dc91d8c` meldete einen unerwarteten Unit-Test-Fehler: `DirectionLiveHostedTests.manualOnlyQuickAddOffersLoggingWithoutAnEmptyWorkoutPicker` (Zeile 357). Trotz abgeschalteter Trainings- und Aufzeichnungsflags war „Start workout“ sichtbar. Das Ergebnis enthält 15.413 erfolgreiche, vier erwartete Fehler, 25 übersprungene und einen fehlgeschlagenen Testfall; der UI-Lauf wurde abgebrochen.
- Das Szenario verwendete `TrainPreview` mit gemeinsamem Speicher. Eine vorhandene aktive Vorschau-Einheit kann die Fortsetzung auch bei ausgeschaltetem Start-Flag absichtlich anbieten. #396 isolierte bereits zwei andere Tests mit der gleichen Abhängigkeit. Jetzt nutzt auch dieser Test den vorhandenen isolierten Trainingsspeicher und verlangt vorab, dass keine Einheit läuft; die bisherigen UI-Erwartungen bleiben unverändert.
- Keine Änderung am App-Code, an Berechtigungen oder Freigaben. `git diff --check` und Quellcode-Abgleich bestanden.

## Open

- iOS-CI und vollständigen Testplan auf dem korrigierten Stand bestätigen. Die alte Reihenfolge wurde hier nicht auf einem Simulator reproduziert.

## Blocked on Apple, Supabase or the owner

- Kein lokales Xcode/iOS-Simulator verfügbar; keine Aussage über einen Produktionsfehler.
