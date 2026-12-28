# GPS während einer aktiven Aufzeichnung

Der in der [Geräteprüfung zu #323](../2026-12-28-beta-device-323/README.md) fehlende Hintergrundmodus ist im App-Target für Debug und Release aktiviert. Die damaligen Ergebnisse beziehen sich auf den früheren Build. Der neue Stand ergänzt die [Abnahmeliste](../2026-12-28-beta-device-323/Abnahme.csv) für GPS und Bedienbarkeit. Für eine TestFlight-Freigabe bleiben die Nachweise am verteilten Kandidaten erforderlich.

## Grenzen der Aufzeichnung

- Der [Standortdienst](../../../Ryft/Activities/Recording/ActivityCoreLocationSource.swift) startet nur im Vordergrund nach ausdrücklicher GPS-Wahl. Für die Messung braucht er die genaue Position. Die Berechtigung bleibt „Beim Verwenden“. RYFT fordert keinen dauerhaften Zugriff an.
- Die vorhandene Core-Location-Sitzung kann bei Sperre und App-Wechsel aktiv bleiben. Bei Pause, Ende, Verwerfen oder Entzug der Freigabe endet die Ortung. Fortsetzen startet eine neue Sitzung. „Nur Zeit“ darf keine Sitzung eröffnen.
- Start und Darstellung von Live Activities bleiben separat. Die bestehende Freigabe über `activities.recording`, die Einwilligung und die Kontobindung bleiben erforderlich. Kein Standort-Upload, keine neue Plattformfreigabe und keine Wiederaufnahme nach erzwungenem Prozessende wurden ergänzt.

## Nachweise

Die App wurde über Xcode unter „Signing & Capabilities → Background Modes → Location Updates“ für alle Konfigurationen eingestellt. Der lokale Garmin-Debugschalter wurde mit beiden Werten geprüft. Im signierten Debug- und Release-Build 1.1.0 (20261228.215312) waren die Standorttexte in beiden Sprachen und alle vier Modi vorhanden. Der Test für das App-Bundle erwartet die vier Modi fetch, processing, remote-notification und location.

148 ausgewählte Tests auf dem iPhone-17e-Simulator mit iOS 27.3 bestanden ohne Auslassungen. Geprüft wurden unter anderem Freigabe, fehlerhafte Eingaben, Widerruf, Hintergrundwechsel, spätere Positionsereignisse, Pause, Start ohne GPS und Beenden. Die deutschen und englischen Hinweise sind auch bei kleinem Bildschirm und mit vergrößerter Schrift erreichbar.

Der zusätzliche Test mit dem echten iOS-Standortdienst im Simulator lief dreimal erfolgreich. Er sieht zunächst mindestens zwei Streckenpunkte, wechselt zu den Einstellungen und verlangt dort drei weitere Punkte während RYFT im Hintergrund ist. Dann prüft er Pause, Fortsetzung und Ende. Alle Positionen sind künstlich. Es werden keine Koordinaten ausgegeben.

### Test wiederholen

Nach einem Simulator-Build des Unit-Testplans mit `build-for-testing` den Pfad zur erzeugten Datei und die passende installierte iOS-Laufzeit angeben. Der Aufruf legt einen eigenen Simulator an und entfernt ihn nach dem Lauf. Nur der temporäre Simulator erhält „Beim Verwenden“.

```bash
bash scripts/check-gps-background.sh \
  build/Simulator/Build/Products/Ryft_Unit_iphonesimulator*.xctestrun \
  com.apple.CoreSimulator.SimRuntime.iOS-27-3
```

## Offener TestFlight-Fall

1. Buildnummer und Commit prüfen. Nur den intern verteilten Kandidaten mit freigegebenem Testkonto und aktivierter Aufzeichnung verwenden. Fehlt der Einstieg, den Blocker protokollieren. Kein Debug-Schalter.
2. Gehen ohne GPS starten. Es darf keine neue Standortabfrage erfolgen. Beenden und anschließend Gehen mit GPS im Vordergrund starten. Einmal mit abgelehntem und einmal mit genauem Standort testen.
3. Draußen auf einer sicheren Strecke bei Empfang zunächst gehen, stehen bleiben, das Gerät sperren und dann mindestens zwei Minuten weitergehen. Im Stand entsperren. Prüfen, ob Distanz und Zeit fortgeschritten sind. Dasselbe mit einer anderen App im Vordergrund wiederholen.
4. Pausieren und weitergehen. Während der Pause darf die Strecke nicht wachsen. Im Stand fortsetzen und auf einen neuen Punkt warten. Die Pause darf nicht mit einer Geraden überbrückt werden. Danach beenden und prüfen, dass die Standortnutzung endet.
5. In einer zweiten Aufzeichnung die Freigabe entziehen. Unterbrechung bzw. Wegfall der Position muss erkennbar sein. Keine heimliche Wiederaufnahme. Ergebnis im Verlauf auf Duplikate prüfen.
6. Nur Build, Commit, Systemversion, Modell, Sprache und anonymisierten Befund dokumentieren. Keine Karten, Rohdaten oder privaten Orte speichern. Die übrigen 27 Abnahmefälle bleiben getrennt zu prüfen.
