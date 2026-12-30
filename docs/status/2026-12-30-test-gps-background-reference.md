# B4 und C1 · Standortentzug, Wiederherstellung und Langstrecken

Branch `test/gps-background-reference` auf [#375](https://github.com/timkrebs/ryft-app/pull/375) · 30.12.2026

## Done

- Zwei weitere GPS-Abläufe auf einem eigenen Simulator mit iOS 27.2 geprüft. Die neuen Aufrufe von `scripts/check-gps-background.sh` sind optional. `--revoke` entzieht beim App-Wechsel die Standortberechtigung. `--reference` misst Gehen und Laufen jeweils über eine simulierte Sollstrecke von 3 km mit mehr als 20 Minuten im Hintergrund.
- Gehen mit 3.009,38 m und Laufen mit 3.014,10 m ohne Pausen oder Lücken bestanden. Entzug für beide, Kurztest Radfahren und Wiederherstellung nach Prozessende bestanden. Lokal zusätzlich 96 Tests und Lint grün.
- Separater Testhost auf dem iPhone 16 Pro mit synthetischen Daten. 168 Tests bestanden, ein Langtest übersprungen. Zusätzlicher Durchlauf nach erzwungenem Prozessende bestanden. Testhost entfernt. [Ablauf, Buildstände und Grenzen](../work/2026-12-28-training-delivery/B4-C1.md).
- Keine Änderung am App-Code, an Pilotfreigaben, Uploads oder der Plattform.

## Open

- Echte Displaysperre im langen Yoga-Ablauf, Standortwechsel zwischen präziser und ungefährer Freigabe und Ende der Live Activity auf dem Gerät. Feldtest mit Empfangslücke sowie Speichern und Wiederöffnen in TestFlight.
- Sechs echte [Referenzmessungen](../work/2026-12-28-training-delivery/Feldtest.csv) bleiben ausstehend. Die simulierten Strecken fließen nicht in die Feldabnahme ein.

## Blocked on Apple, Supabase or the owner

- Für die physischen Schritte sind Bedienung am iPhone und Außenmessungen nötig. Keine offene Apple- oder Supabase-Anfrage aus diesen Tests.
- Der [P1-Auftrag](../work/2026-12-28-training-delivery/Plattformauftrag.md) bleibt für App-A2 offen. Im [geprüften API-Vertrag](https://github.com/timkrebs/ryft-platform/blob/2cdc026592616afd45f34e3c3c1420339652e96b/docs/API.md) fehlen die Operationen für selbst erfasste Aktivitäten. Die lokale Aufzeichnung kann unabhängig geprüft werden.
