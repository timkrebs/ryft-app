# Beta · Erster Kamerastart und Kontowechsel

Branch `fix/beta-scanner-presentation` · Basis `44d03d79`

## Done

- Der Scanner bindet die Sitzung schon beim Öffnen. Zuvor zeigte er bis zum ersten Erscheinen eine leere dunkle Fläche. Der neue Aufbau zeigt die Bedienelemente direkt und wartet für den Kamerastart weiter auf eine aktive App und die Berechtigung.
- Kamera und Ergebnis haben einen gemeinsamen Container. Die Prüfung des Kontos beim Schließen, die Abdeckung im Hintergrund und die Sperre des Auslösers bis zum ersten Bild bleiben bestehen.
- iPhone 17, iOS 27.3 im Simulator. 237 Tests in 14 Gruppen bestanden. Die neue Prüfung öffnet, schließt und öffnet den Scanner erneut. Eine zweite wechselt das Konto bei offenem Scanner und prüft das Schließen ohne Rückruf an den alten Editor.
- Die helle Direction-Umgebung mit der bestehenden dunklen Kamerafläche in der nativen Vorschau geprüft. Im deutschen und englischen Ausweichbild sind manuelle Eingabe, Suche und erneuter Versuch erreichbar, auch bei großer Schrift und 320 pt Breite. Kein eigener Scanner-Frame im Direction-Index. Keine neue API, kein Kamerazugriff in den Tests.

## Open

- Die Leerstelle beim Aufbau ist beseitigt. Ob sie die Ursache für den schwarzen Bildschirm im früheren Gerätetest war, bleibt offen.
- Ersten Aufruf nach Kaltstart mit und ohne bestehende Kamerafreigabe, Rückkehr aus dem Hintergrund, Abbruch, manuellen Weg und bekannten Katalogtreffer auf einem signierten Kandidaten prüfen.

## Blocked on Apple, Supabase or the owner

- Echte Kamerabilder erfordern ein iPhone. Der interne Build 20270101.205812 enthält diese Änderung noch nicht.
