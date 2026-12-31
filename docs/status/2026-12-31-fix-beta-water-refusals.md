# Beta · Ablehnung eines Wassereintrags bei Speicherfehler

Branch `fix/beta-water-refusals` · Basis `f0fd06ef`

## Done

- Der Server lehnt einen Eintrag ab, während SwiftData noch die alte Sendewarteschlange enthält. Nach Neustart und erneuter Verbindung wurde der Eintrag ohne Bestätigung erneut gesendet. Der Test reproduzierte dies für 403 mit consent_required und für den gesperrten Schreibweg mit 404 bei getrennter Zweckfreigabe. Alle vier Fälle mit anschließendem Speichern oder Verwerfen schlugen vor der Korrektur fehl.
- Kontogebundene Sperre bis zur bestätigten lokalen Speicherung. Die Sperre enthält nur interne Vorgangs-IDs und den Widerrufsstatus. Zeiten, Mengen, Einwilligungstexte und Getränke bleiben außerhalb der Sperre. Nur eine ausdrückliche Auswahl erzeugt einen neuen Sendeauftrag. Löschaufträge bleiben erhalten. Bei erfolgreicher lokaler Kontobereinigung wird die Sperre entfernt.
- Auch zwei gleichzeitig abgelehnte Einträge, ein weiterer Speicherfehler beim Verwerfen und der Widerruf vor einem Neustart sind abgedeckt. Der Fehler beim Schreiben der Ablehnung lässt sich unabhängig von einem Fehler beim späteren Bearbeiten des Entwurfs (#391) reproduzieren.
- Mit isolierten Testdaten im Simulator RYFT Werte verstehen (iOS 27.2) sind 331 Tests in 21 Gruppen bestanden, einschließlich aller sechs neuen Testvarianten. Release-Build für den Simulator ohne Warnungen, `make lint`, separater Abgleich der 173 Übungen und `git diff --check` bestanden. Keine Änderungen an UI, API oder Freischaltungen.

## Open

- GitHub-Prüfungen und gemeinsame Prüfung mit #391. Abnahme im signierten Build bei freigegebenem Testzugang. Das simulierte Versagen des Dokumentenspeichers deckt keinen gleichzeitigen Ausfall aller lokalen Speicher ab.

## Blocked on Apple, Supabase or the owner

- Echter Berechtigungswechsel, HealthKit und erneute Verbindung auf dem iPhone bleiben Teil der Geräteabnahme.
