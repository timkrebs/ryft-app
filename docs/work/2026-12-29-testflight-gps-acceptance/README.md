# Interne Beta · 29. Dezember 2026

**1.1.0 (20261229.062118) · [d5ce4141](https://github.com/timkrebs/ryft-app/commit/d5ce414134a66b043b3ac888763b6e8d982b12ac) · Freigabe offen**

Der [TestFlight-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52463558357) hat das Archiv exportiert, die Signatur und die Berechtigungen geprüft und das Paket hochgeladen. Die Verteilung an die Gruppe `Internal` ist für 06:33 UTC protokolliert. Der Tag `build/20261229.062118` zeigt auf den Merge von [#333](https://github.com/timkrebs/ryft-app/pull/333). Die späteren Ernährungsänderungen #330, #331 und #329 sind darin noch nicht enthalten.

Die [Abnahmeliste](Abnahme.csv) führt die 13 P0- und 15 P1-Fälle aus dem [Beta-Prüfplan](../2026-12-25-beta19-reliability/README.md) mit den [offenen Nachweisen](../2026-12-28-beta-device-323/README.md) zusammen. Die Spalte „Kandidat“ benennt den zu prüfenden Build. Ein Teilnachweis lässt die Abnahme des jeweiligen Falls offen. Testergebnisse älterer Entwicklungsbuilds und Simulatoren wurden nicht übertragen.

## Stand der Geräteprüfung

Beim Abgleich nach der internen Verteilung meldete das iPhone wiederholt den Vorgänger 1.1.0 (20261228.222148). TestFlight war installiert. Die Versionsprüfung stoppte den vorbereiteten UI-Lauf vor der ersten Aktion. Das Gerät erhielt keine Entwicklungs-App. Kein Test des Vorgängers wird dem Kandidaten zugerechnet.

Damit ist die interne Bereitstellung als Teil von „Release und Freischaltung“ belegt. **0 von 28 Fällen vollständig abgenommen.** Es gibt bislang keinen Befund zu einem Funktionsfehler auf diesem Kandidaten. Als Nächstes in TestFlight aktualisieren, die Buildnummer am Gerät erneut vergleichen und den Start mit dem freigegebenen kostenlosen Testkonto prüfen.

## Nachweise und Grenzen

- Der [App-Stand](https://github.com/timkrebs/ryft-app/blob/d5ce414134a66b043b3ac888763b6e8d982b12ac/Ryft/Info.plist) enthält den Hintergrundmodus `location`. Eine Aufzeichnung erfordert weiterhin die Freigabe für das konkrete Konto sowie die Wahl von GPS und die Standortberechtigung. Der Zustand ist über den sichtbaren Einstieg zu prüfen. Es wurde kein serverseitiger Schalter geändert.
- [Datenschutz](https://ryftlab.de/privacy), [Nutzungsbedingungen](https://ryftlab.de/terms) und [Support](https://ryftlab.de/support) lieferten über HTTPS jeweils HTTP 200. Die Erreichbarkeit belegt keine inhaltliche Prüfung.
- Für diesen Durchgang steht ein iPhone 16 Pro mit iOS 27.2.1 bereit. Ein zweites Gerät für iOS 18.6 und die kleine Displaygröße fehlt. Die Prüfung mit zwei Konten, eine frische Installation und der Löschablauf verlangen jeweils einen eigenen Nachweis. Das vorhandene Konto bleibt erhalten.
- [Wochenfokus und Begleiter](../../API_REQUESTS.md) brauchen den Nachweis der kontobezogenen Speicherung und der bestätigten Belohnungen. Eine Vorschau genügt dafür nicht. Garmin bleibt auf den vorgesehenen Pilotzugang begrenzt.

## Praxistest

1. Im [GPS-Prüfablauf](../2026-12-28-gps-background/README.md) Zeitmessung, abgelehnte Freigabe und genaue Position getrennt prüfen. Im Freien bei gesperrtem Telefon mindestens zwei Minuten gehen und den App-Wechsel separat wiederholen. Pause, Fortsetzen, Ende, Widerruf und Verlauf kontrollieren.
2. HealthKit nach Unterbrechung, erneutem Öffnen und am Folgetag auf Lücken und Duplikate prüfen. Die Anmeldung über Apple und Google sowie echte Push-Zustellung und gesperrte Vorschauen brauchen jeweils einen eigenen Versuch.
3. Pro Fall nur Modell, System, Sprache, Build und anonymisierten Befund dokumentieren. Keine Kennungen, Orte, Gesundheitswerte, Zugangsdaten oder privaten Screenshots ablegen.
