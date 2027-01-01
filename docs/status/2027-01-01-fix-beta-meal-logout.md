# Beta · Vor dem Abmelden auf lokale Mahlzeiten hinweisen

Branch `fix/beta-meal-logout` · Basis `235fdfcc`

## Done

- Vor der Korrektur ließ sich die Sitzung ohne Hinweis auf einen lokalen Mahlzeitenentwurf beenden. Auch ein erst nach Öffnen des Dialogs hinzugekommener Entwurf blieb unbemerkt. Beide Fälle wurden im Test reproduziert.
- Der Abmeldeschutz zählt den Entwurf des angemeldeten Kontos, auch bei pausiertem Tagebuch, nach verweigerter Speicherung und im früheren Datenformat. Unlesbare Einträge gelten als ungeklärt. Der Dialog nennt nur die Anzahl. Wenn beim Bestätigen ein Entwurf hinzugekommen ist, fragt die App erneut nach.
- Die Abmeldung verschickt keine Mahlzeit. Auch wenn eine andere Warteschlange erfolgreich gesendet wird, bleibt ein zurückgehaltener Entwurf bis zur Entscheidung erhalten.
- iPhone 17 mit iOS 27.3 im Simulator, 193 Tests in 13 Gruppen bestanden, keine übersprungen. Über „Mein Konto“ den nativen Abmeldedialog mit Testdaten auf Deutsch und Englisch gegen die helle Profilansicht und den bestehenden Systemdialog geprüft. Für diesen Dialog gibt es keinen eigenen Direction-Frame.
- Strikter Build ohne eigene Warnungen, SwiftFormat, `make lint` und Abgleich mit 173 Plattformübungen bestanden. SwiftLint nennt in den geprüften Dateien dieselben 18 Hinweise wie auf der Basis.
- Nach dem Review von PR #404 einen fehlgeschlagenen Speichervorgang nachgestellt. Liegt die einzige Kopie im schreibenden Kontext, wird ein lesbarer Entwurf mitgezählt. Fehler beim Lesen oder Dekodieren erreichen die Warnung für ungeklärte Daten. Der Test für beschädigte Daten schlug vorher fehl. Nach der Korrektur bestanden auf dem simulierten iPhone 17e mit iOS 27.3 alle 342 Tests in 22 Gruppen einschließlich Check-ins, Wasser, Profil und lokaler Löschung.

## Open

- Im nächsten internen Build einen lokalen Testentwurf offline prüfen. Abmeldung abbrechen, Tagebuch erneut öffnen und den erhaltenen Entwurf kontrollieren. Der Build `20270101.124546` enthält diese Korrektur noch nicht.

## Blocked on Apple, Supabase or the owner

- Geräteabnahme steht aus. Keine Änderung an der Freigabe für Mahlzeiten und Wasser, am Backend oder an Einwilligungen.
