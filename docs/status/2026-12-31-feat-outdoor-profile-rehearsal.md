# B4, C1 und C2 · Stopps und Ortswechsel

Branch `feat/outdoor-profile-rehearsal` · 31.12.2026 · Basis [#381](https://github.com/timkrebs/ryft-app/pull/381)

## Done

- [C2](../work/2026-12-28-training-delivery/C2.md) · Bei bestätigtem Stillstand aktuelle Geschwindigkeit und aktuelles Tempo einschließlich Live Activity zurücksetzen. Erst neue Messungen liefern wieder einen Wert. Timer und Gesamtwerte bleiben erhalten. Keine Änderung der Freigaben, der Datenübertragung oder der Höhenmessung.
- Die neuen Tests reproduzierten den alten Wert beim Stopp und nach dem Anfahren für alle sieben Profile. Nach der Korrektur bestanden alle Fälle. Auf dem iPhone 16 Pro mit separater Test-App und synthetischen Daten bestanden 225 Tests und zusätzlich die Wiederherstellung nach erzwungenem Prozessende. Testhost entfernt. TestFlight 20261231.003550 blieb installiert.
- Simulator mit iOS 27.2 · 220 Tests bestanden. Der separat gestartete 18-Minuten-Test ergab 900 Sekunden Aktivzeit und 1.080 Sekunden Gesamtzeit. Sieben Pausentests mit Ortswechsel und zwei Tests mit Entzug der iOS-Berechtigung bestanden. Simulatoransichten für Radfahren, Wandern und GPS-Teilstrecke geprüft. `make lint` bestanden.

## Open

- [Geräteabnahme](../work/2026-12-28-training-delivery/B4-C1.md) · Physische Displaysperre im langen Yogatest, reale Live Activity und Änderung der Standortgenauigkeit, TestFlight nach Speichern neu öffnen, Signalverlust sowie je drei Referenzmessungen für Gehen und Laufen. Im Gerätelauf wurden der Yogalangtest und die Symbolprüfung für iOS 18.6 übersprungen.
- C2 bleibt eine Debug-Vorschau. Echte Profilfahrten, Wanderungen und Höhenvergleich stehen aus.

## Blocked on Apple, Supabase or the owner

- Für Sperren und Entsperren sowie die Außenmessungen ist Bedienung am iPhone nötig. Dem Gerätetest fehlt die Systemtabelle für die Symbolprüfung. Keine Änderung an Apple- oder Supabase-Konfigurationen erforderlich.
- P1 steht für Übertragung, Varianten und Duplikatabgleich aus. Diese Änderungen benötigen keine neuen API-Felder.
