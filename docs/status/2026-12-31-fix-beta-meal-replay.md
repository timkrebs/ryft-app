# Beta · Erneuter Versand abgelehnter Mahlzeiten

Branch `fix/beta-meal-replay` · Basis `6c4f7a5e`

## Done

- Mit lokalen Antworten für eine fehlende Einwilligung (403), einen gesperrten Zugang (404) und einen Konflikt (409) reproduziert. Wenn SwiftData die Ablehnung nicht speichern konnte, blieb die alte Freigabe am Entwurf. Nach dem Neustart folgte eine unerwünschte zweite Anfrage.
- Die App sperrt diese Anfrage bis zur erneuten ausdrücklichen Entscheidung. Dafür bleibt bei einem fehlgeschlagenen Schreibvorgang die Anfragenummer getrennt pro Konto in den lokalen Einstellungen. Keine Lebensmittel, Notizen oder Messwerte in den Einstellungen. Der reguläre Entwurf bleibt im bisherigen lokalen Speicher.
- Beim ausdrücklichen Speichern prüft die App in einem separaten SwiftData-Kontext, ob der Entwurf dauerhaft angekommen ist. Eine lediglich vorgemerkte Änderung reicht nicht. Eine erfolgreiche Freigabe oder das abgeschlossene Verwerfen entfernt die zugehörige Sperre. Keine Änderungen an der Einwilligung selbst, der API, den Funktionen der Plus-Version oder den Pilotfreigaben.
- Vor der Korrektur scheiterten alle drei Ablehnungsfälle. Danach bestanden 244 Tests in 13 Suites, inklusive erneutem Öffnen im Testkontext, Netzwechsel, Widerruf, Abbruch, Konflikt und abgelehntem Speichervorgang bei erneuter Bestätigung. Simulator mit iOS 27.2, synthetische Daten und simulierte HTTP-Antworten. Release-Build und `make lint` bestanden. Die 173 Übungen stimmen mit der Plattform überein.

## Open

- Auf dem signierten Kandidaten mit freigegebenen Testkonten und kontrollierten Antworten nachprüfen. Serverzugang und Geräteabnahme bleiben getrennt.

## Blocked on Apple, Supabase or the owner

- Kein neuer API-Vertrag erforderlich. Weder produktive Schreibvorgänge noch ein Rollout wurden ausgelöst.
