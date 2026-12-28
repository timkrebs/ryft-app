# RYFT · Geräteprüfung nach PR #323

**28. Dezember 2026 · Technische Vorprüfung bestanden. Die öffentliche Beta bleibt offen.**

Getestet wurde der App-Code von [ff493a80](https://github.com/timkrebs/ryft-app/commit/ff493a807e6ecb98cbaf415707ce91f9bed4e659) mit den Teständerungen dieses Branches. Das iPhone 16 Pro mit iOS 27.2.1 (24B156) erhielt den Entwicklungsbuild 1.1.0 (20261228.201918) über Xcode 27.2. Der manuelle Start wurde bestätigt. Die Testergebnisse gelten für diesen Stand. Spätere Änderungen, darunter #324 und #325, brauchen eine eigene Abnahme.

| Prüfung | Bestanden | Fehlgeschlagen | Übersprungen |
| --- | ---: | ---: | ---: |
| iPhone, Unit, Deutsch / Deutschland | 318 | 0 | 0 |
| iPhone, Unit, Englisch / USA | 318 | 0 | 0 |
| Simulator iPhone 17e, iOS 27.3, Auswahl aus Full | 1.181 | 0 | 3 |
| Simulator, Nachprüfung von Start und Push-Texten | 37 | 0 | 0 |

Die beiden iPhone-Läufe wiederholen dieselben 29 Testgruppen. Einige Ansichten legen ihre Testsprache selbst fest. Die Simulatorläufe überschneiden sich ebenfalls. Übersprungen wurden drei optionale Screenshot-Aufnahmen für Check-in, Profil und Sportauswahl. Der Testhost startet mit einem leeren Fenster. Die Tests bauen die benötigten Ansichten mit Testdaten separat auf.

## Was auf dem iPhone geprüft wurde

| Bereich | Ergebnis | Ausstehender Praxisnachweis |
| --- | --- | --- |
| Apple Health | HealthKit antwortete, ob eine Berechtigungsabfrage erforderlich wäre. Tests für Ablehnung, Hintergrundverarbeitung und Wasser nutzten simulierte Daten. | Mit Einwilligung erst verweigern, dann ausgewählte Daten freigeben. Nach Unterbrechung und am Folgetag auf Lücken und Duplikate prüfen. |
| Standort | Core Location lieferte einen gültigen Berechtigungsstatus. Streckenfilter, Autopause und Unterbrechungen liefen mit synthetischen Positionen. | Die signierte App hat nur die Hintergrundmodi fetch, processing und remote-notification. Beim Sperren ist daher mit einer Unterbrechung der Standortaufzeichnung zu rechnen. Im freigegebenen Pilot die sichtbare Unterbrechung und den Wiederanlauf im Freien prüfen. |
| Kamera | Die rückseitige Weitwinkelkamera ist verfügbar. | Berechtigung verweigern, freigeben, Barcode scannen und nach App-Wechsel abbrechen. |
| Mitteilungen | Die iOS-Einstellungen ließen sich abfragen. Die App hat die APNs-Entwicklungsberechtigung. Empfängerbindung, geschützte Vorschau und Navigation liefen mit Testnachrichten. | Zustellung über Produktions-APNs im TestFlight-Build kontrollieren. Nach Kontowechsel darf kein Inhalt des vorherigen Kontos sichtbar sein. |
| App-Icon | iOS unterstützt alternative Icons. Beide Varianten sind enthalten. Das aktuelle Icon gehört zur Auswahl. Die Ablehnung wurde simuliert. | Wechsel über die sichtbare App, Systemdialog und Rückkehr zur vorherigen Auswahl prüfen. |
| Widgets und Live Activities | Gemeinsamer App-Container und WidgetKit-Konfigurationsabfrage erreichbar. Schutz bei Gerätesperre und Aktivitätszustände mit Testdaten geprüft. | Widget platzieren und Sperrbildschirm, Abmeldung und Kontowechsel mit einem freigegebenen Testkonto prüfen. |
| Bedienung | 14 UX-Tests zu Eingabeschutz, sichtbaren Fehlern und Wiederholung bestanden. Der Zugänglichkeitsbaum beim Start enthält den Status und die Aktion zum Überspringen. | Gesprochene Ausgabe und Fokuswechsel mit laufendem VoiceOver, reduzierter Bewegung und großer Schrift prüfen. |
| Anmeldung | Berechtigung für Apple-Anmeldung vorhanden. Nonce-Tests am Gerät. Anbieter- und Kontowechselfälle im Simulator. | Echte Apple- und Google-Anmeldung, Abbruch, erneuter Einstieg und widerrufene Sitzung mit freigegebenen Konten prüfen. |

Die sechs neuen [Gerätetests](../../../RyftTests/BetaDeviceTests.swift) lesen weder Messwerte noch Standorte oder Kamerabilder. Sie ändern keine Freigaben und protokollieren keine Berechtigungsentscheidungen.

## Was bei der Prüfung auffiel

Die Installation brach zunächst bei einer instabilen Verbindung ab. Per Kabel wurde der Build installiert. iOS verweigerte den automatisierten Start zunächst mit einem Zertifikatshinweis. Die lokalen Signaturen, Profile und Berechtigungen waren konsistent. Nach dem bestätigten manuellen Start liefen die Tests. Die Ursache des anfänglichen Startfehlers bleibt ungeklärt. Einen frischen Start im TestFlight-Build separat prüfen.

Im ersten breiten Gerätelauf schlugen fünf Tests fehl. Drei suchten auf dem deutschen Gerät nach englischen Starttexten. Zwei erwarteten den Sprachkatalog im Dateisystem des Macs. Die Starttests prüfen jetzt die zur App-Sprache passenden Texte. Die Push-Tests lesen die installierten deutschen und englischen Ressourcen und gleichen sie im Simulator zusätzlich mit der Quelle ab. Der App-Code blieb unverändert.

Alle neun lokalen StoreKit-Szenarien im Simulator bestanden, darunter Kauf, Verlängerung, Ablauf, Erstattung, Wiederherstellung, Unterbrechung, Offline-Verhalten und zwei Kontowechselfälle. Echte Käufe wurden nicht ausgelöst. Die StoreKit-Sandbox bleibt vor der Plus-Freigabe offen. Bezahlfunktionen gehören nicht zum kostenlosen Beta-Umfang.

## Freigabe

Die [Abnahmeliste](Abnahme.csv) ordnet allen 28 Fällen die Teilnachweise und den jeweils fehlenden Schritt zu. Die Spalten ab „TestFlight-Abnahme“ sind für den tatsächlich zu verteilenden Build vorgesehen. Die [bestehende Prüfanleitung](../2026-12-25-beta19-reliability/README.md) und ihre Originalfälle bleiben unverändert.

Für die Freigabe alle 13 P0-Fälle auf dem vorgesehenen signierten Kandidaten belegen, einschließlich Mindest-iOS 18.6 und aktuellem Gerät. Die 15 P1-Fälle und offene Abhängigkeiten ebenfalls bewerten. Dazu gehören die echte Garmin-Lieferung im Pilotkonto, der persistente Wochenfokus und serverbestätigte Begleiterbelohnungen. Keine Kontokennungen, Gesundheitswerte, Standortspuren oder Tokens in die Liste aufnehmen. Es wurde kein TestFlight-Upload ausgelöst und niemand eingeladen.

## Gerätelauf wiederholen

Die [Testauswahl](iPhone.xcargs) enthält ausschließlich Filter für den Unit-Testplan. Sie lässt Prüfungen aus, die Quelldateien des Macs benötigen. Der folgende Aufruf in Bash oder Zsh installiert eine Entwicklungs-App mit derselben Bundle-ID. Dafür ein Entwicklungsgerät verwenden. Die TestFlight-Abnahme auf dem unveränderten Kandidaten separat durchführen.

```bash
make config ensure-fonts
filters=()
while IFS= read -r filter; do
    filters+=("$filter")
done < docs/work/2026-12-28-beta-device-323/iPhone.xcargs
number=$(sh scripts/build-number.sh)
for pair in de-DE en-US; do
    xcodebuild -project Ryft.xcodeproj -scheme Ryft -configuration Debug \
        -destination "platform=iOS,id=${DEVICE_UDID:?}" -testPlan Unit \
        -parallel-testing-enabled NO -testLanguage "${pair%-*}" -testRegion "${pair#*-}" \
        MARKETING_VERSION="$(cat VERSION)" CURRENT_PROJECT_VERSION="$number" \
        "${filters[@]}" test || break
done
```
