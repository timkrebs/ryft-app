# A2 · Aktivitätsvertrag und Testbeispiele

Branch `feat/activity-contract-a2` · 31.12.2026 · Basis [#382](https://github.com/timkrebs/ryft-app/pull/382)

## Done

- [Abgleich](../work/2026-12-28-training-delivery/A2.md) mit [Plattform #526](https://github.com/timkrebs/ryft-platform/pull/526) am Stand `a5ba0b78`. Zehn Vertragsmodelle, explizite leere Felder, lokale Prüfung der Zusammenfassung und Erkennung der geplanten Fehlercodes. Keine neue Anfrage, Migration oder Änderung der Pilotfreigaben.
- 15 unveränderte synthetische Dateien mit 150 Schritten und fünf Konfigurationen. Zwei Änderungsseiten und ein Cursorfehler aus API.md. Das Vertragswerkzeug dekodierte 116 Beispiele aus #526 und 70 aus dem Plattform-Hauptzweig bei `6b47f4f4`.
- Simulator mit 26 Testsuiten und 216 bestandenen Tests ohne Compilerwarnungen. `make lint` bestanden. Der optionale Yogalangtest wurde übersprungen. Keine neue Geräteabnahme oder Prüfung gegen laufende Aktivitätsendpunkte.

## Open

- Beim nächsten Vertragsstand erneut vergleichen. Lokalen Speicher für Zeitzone, Pausen, Variante, halbe Anstrengungsstufen und getrennte Serverrevision vorbereiten. Nachträge und Upload getrennt freigeben. Vor der Anbindung Fehlerbehandlung, Wiederholungen, Löschungen, Cursor und Export umstellen. Manuelle Nächte bleiben unabhängig gesperrt.

## Blocked on Apple, Supabase or the owner

- Owner und Plattform müssen den Übergang für den bestehenden GPS-Piloten klären. Der erste intern verteilte Build mit #363 war [20261230.141748](https://github.com/timkrebs/ryft-app/actions/runs/52760556358). Keine Mindestversion gesetzt. P2, passende Einwilligung, P3 und die gemeinsame Abnahme stehen für die Synchronisation aus. Keine Änderungen bei Apple oder Supabase.
