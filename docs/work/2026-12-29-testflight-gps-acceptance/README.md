# Interne Beta · 29. Dezember 2026

**1.1.0 (20261229.062118) · [d5ce4141](https://github.com/timkrebs/ryft-app/commit/d5ce414134a66b043b3ac888763b6e8d982b12ac) · Freigabe offen**

Der [TestFlight-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52463558357) hat das Archiv exportiert, die Signatur und die Berechtigungen geprüft und das Paket hochgeladen. Die Verteilung an die Gruppe `Internal` ist für 06:33 UTC protokolliert. Der Tag `build/20261229.062118` zeigt auf den Merge von [#333](https://github.com/timkrebs/ryft-app/pull/333). Die späteren Ernährungsänderungen #330, #331 und #329 sind darin noch nicht enthalten.

Die [Abnahmeliste](Abnahme.csv) führt die 13 P0- und 15 P1-Fälle aus dem [Beta-Prüfplan](../2026-12-25-beta19-reliability/README.md) mit den [offenen Nachweisen](../2026-12-28-beta-device-323/README.md) zusammen. Die Spalte „Kandidat“ benennt den zu prüfenden Build. Ein Teilnachweis lässt die Abnahme des jeweiligen Falls offen. Testergebnisse älterer Entwicklungsbuilds und Simulatoren wurden nicht übertragen.

## Stand der Geräteprüfung

**Ein UI-Test auf dem iPhone bestanden, sieben der 28 Abnahmefälle teilweise belegt. Kein Fall vollständig abgenommen.** Drei der 13 P0-Fälle und vier der 15 P1-Fälle haben Teilnachweise. Die übrigen 21 Fälle sind offen.

Der Tester bestätigte das Update und öffnete das kostenlose Testkonto auf „Heute“. Vor und nach dem Test meldete das per Kabel verbundene iPhone 16 Pro mit iOS 27.2.1 den Build 20261229.062118. Ein separat signierter UI-Testrunner aktivierte die installierte App ohne Testdaten, Sprachwechsel oder geänderte Funktionsfreigaben. Der Lauf dauerte 35,6 Sekunden. Xcode meldete einen bestandenen Test ohne Fehler oder Auslassungen. Die App-Sprache wurde dabei nicht protokolliert.

| Prüfschritt | Beobachtung | Grenze |
| --- | --- | --- |
| Vier Hauptbereiche | Heute, Training, Ernährung und Gesundheit hatten jeweils eine nicht leere Beschriftung. Die Auswahl wechselte in der Reihenfolge Training, Gesundheit, Ernährung und Heute. | Geprüft wurde die Auswahl des Tabs. Die Inhalte der Seiten und die gesprochene Ausgabe bleiben offen. |
| App-Wechsel | Nach dem Wechsel zum Home-Bildschirm und zurück war „Heute“ weiterhin ausgewählt. | Der Prozess blieb erhalten. Ein Neustart im Flugmodus steht aus. |
| Schnellzugriff | Training starten und Journal waren beschriftet und bedienbar. Die Suche nach manueller Aktivität, Barcode und Wasser fand innerhalb von je zwei Sekunden kein entsprechendes UI-Element. | Die drei Suchen waren Beobachtungen. Ein grüner Test bestätigt ihre Verfügbarkeit nicht. Andere Einstiege, Kamera und Aufzeichnung wurden nicht ausgelöst. |

### Drei Zugänge erneut prüfen

Den Schnellzugriff über das Plus in der Tab-Leiste öffnen. Bei unverändertem Konto nach vollständiger Synchronisierung erneut prüfen und die alternativen Zugänge über Ernährung und Training vergleichen. Im [App-Code des Kandidaten](https://github.com/timkrebs/ryft-app/blob/d5ce414134a66b043b3ac888763b6e8d982b12ac/Ryft/DirectionLive/DirectionLiveRoot.swift#L158-L175) und in der [Auswahl der Kacheln](https://github.com/timkrebs/ryft-app/blob/d5ce414134a66b043b3ac888763b6e8d982b12ac/Ryft/Direction/Screens/QuickAdd/DirectionQuickAdd.swift#L89-L96) gelten unterschiedliche Voraussetzungen.

- Manuelles Nachtragen erfordert den aktivierten Tagesbereich und die Freigabe für manuelle Aktivitäten. Die [Aufzeichnung](https://github.com/timkrebs/ryft-app/blob/d5ce414134a66b043b3ac888763b6e8d982b12ac/Ryft/DirectionLive/DirectionLiveRecording.swift#L110-L143) hat eigene Voraussetzungen. Der sichtbare Trainingsstart bestätigt noch keinen GPS-Zugang.
- Der Barcode-Einstieg hängt am Zugang zur Mahlzeitenerfassung. Für Wasser müssen zusätzlich die Buchung und der aktuelle Tag verfügbar sein.
- Die tatsächlich für das Testkonto ausgewerteten Werte wurden nicht ausgelesen. Es ist offen, ob die fehlenden Zugänge an der Konfiguration, dem Ladezustand oder der Darstellung liegen.

Beim nächsten Lauf meldete die Geräteabfrage eine Sperre und eine WLAN-Verbindung. Der zweite Test startete deshalb nicht. Nach dem Entsperren zuerst den GPS-Auswahldialog, die Ernährungsansicht, die Wochennavigation und das Profil prüfen. Keine Testergebnisse anderer Builds übernehmen.

## Nachweise und Grenzen

- Der [App-Stand](https://github.com/timkrebs/ryft-app/blob/d5ce414134a66b043b3ac888763b6e8d982b12ac/Ryft/Info.plist) enthält den Hintergrundmodus `location`. Eine Aufzeichnung erfordert weiterhin die Freigabe für das konkrete Konto sowie die Wahl von GPS und die Standortberechtigung. Der Zustand ist über den sichtbaren Einstieg zu prüfen. Es wurde kein serverseitiger Schalter geändert.
- [Datenschutz](https://ryftlab.de/privacy), [Nutzungsbedingungen](https://ryftlab.de/terms) und [Support](https://ryftlab.de/support) lieferten über HTTPS jeweils HTTP 200. Die Erreichbarkeit belegt keine inhaltliche Prüfung.
- Für diesen Durchgang steht ein iPhone 16 Pro mit iOS 27.2.1 bereit. Ein zweites Gerät für iOS 18.6 und die kleine Displaygröße fehlt. Die Prüfung mit zwei Konten, eine frische Installation und der Löschablauf verlangen jeweils einen eigenen Nachweis. Das vorhandene Konto bleibt erhalten.
- [Wochenfokus und Begleiter](../../API_REQUESTS.md) brauchen den Nachweis der kontobezogenen Speicherung und der bestätigten Belohnungen. Eine Vorschau genügt dafür nicht. Garmin bleibt auf den vorgesehenen Pilotzugang begrenzt.

## Praxistest

1. Im [GPS-Prüfablauf](../2026-12-28-gps-background/README.md) Zeitmessung, abgelehnte Freigabe und genaue Position getrennt prüfen. Im Freien bei gesperrtem Telefon mindestens zwei Minuten gehen und den App-Wechsel separat wiederholen. Pause, Fortsetzen, Ende, Widerruf und Verlauf kontrollieren.
2. HealthKit nach Unterbrechung, erneutem Öffnen und am Folgetag auf Lücken und Duplikate prüfen. Die Anmeldung über Apple und Google sowie echte Push-Zustellung und gesperrte Vorschauen brauchen jeweils einen eigenen Versuch.
3. Pro Fall nur Modell, System, Sprache, Build und anonymisierten Befund dokumentieren. Keine Kennungen, Orte, Gesundheitswerte, Zugangsdaten oder privaten Screenshots ablegen.
