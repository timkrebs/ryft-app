# RYFT 1.1.0 · Interne Geräteabnahme vom 30. Dezember 2026

[28 Prüffälle](Abnahme.csv) · [Prüfplan für den Pilotbetrieb](../2026-12-29-beta-pilot-readiness/README.md) · [Plattformauftrag](../2026-12-29-platform-pilot-handoff/README.md) · [Vorheriger Build](../2026-12-29-testflight-gps-acceptance/README.md)

## Welcher Build wurde verteilt?

TestFlight **1.1.0 (20261230.083434)** gehört zu [cb2a3d89](https://github.com/timkrebs/ryft-app/commit/cb2a3d892db274ee671ec8e08472373544e084a1). Der Build enthält [#355](https://github.com/timkrebs/ryft-app/pull/355) sowie #349, #351, #352 und #356. Für die Abnahme sind daher auch die Änderungen an Lebensmittelauswahl, Portionen, Barcode und Synchronisierung relevant.

- Der [manuell gestartete Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52701673556) auf e7ceeb9a scheiterte zuerst bei der Prüfung der Anmeldekonfiguration. Ein erneuter Versuch gelangte bis zum Archivieren. Die abgebrochenen Versuche lieferten keinen Upload.
- Der [reguläre Nightly-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52705270796) bestätigte das signierte App-Paket, den Upload, die Verteilung an **Internal** und den Build-Tag. Keine externe Verteilung.
- Der [separate CI-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52704234663) auf demselben Commit wurde während der Unit- und UI-Tests abgebrochen. Für diesen Lauf fehlt ein vollständiges Testergebnis.

## Bewertungsmaßstab

Jeder Fall startet für diesen Build neu. Ein Teilnachweis belegt nur die in der Zeile genannte Beobachtung. Bei blockierten Fällen fehlt eine notwendige Voraussetzung. Die Matrix enthält weder Kontokennungen noch Gesundheitswerte oder Ortsdaten. Ein sichtbarer Sperrhinweis allein belegt kein Serververhalten. Ein erfolgreicher Timer ohne Ortung belegt keinen GPS-Hintergrundbetrieb.

## Übergang zur Geräteprüfung

**Die öffentliche Beta bleibt zurückgestellt.** Zum Zeitpunkt der Verteilung war das iPhone 16 Pro für Xcode nicht erreichbar. Die Zuordnung zum neuen Build und die Gerätefälle sind damit noch offen. Das Ergebnis des vorherigen TestFlight-Builds wird nicht übertragen.

1. Update über TestFlight ohne Löschen der App. Installierte Version und Buildnummer vor und nach jedem Lauf prüfen. Nur mit dem freigegebenen Testkonto ohne Plus auf „Heute“ beginnen.
2. In DE und EN die sechs Schnellzugriffe und die tatsächlich verfügbaren Aktionen erfassen. Suche, manuelle Barcode-Eingabe, Wasseransicht, Tabwechsel und Rückkehr aus dem Hintergrund prüfen. Keine Lebensmittel oder Getränke buchen.
3. Je eine eindeutig gekennzeichnete lokale Testaktivität und einen Timer ohne GPS prüfen. Nur bei eindeutig zuordenbarem Eintrag bearbeiten. Nach Neustart die Markierung kontrollieren. Ausschließlich die eigenen Testeinträge nach lokaler Löschbestätigung entfernen und die Abwesenheit nach einem weiteren Neustart prüfen.
4. Mit dem Owner Flugmodus ohne WLAN, Wiederverbindung, Barcode-Kamera und eine kurze GPS-Aufzeichnung im Freien bei gesperrtem Display prüfen. Keine Koordinaten, Produktbilder oder persönlichen Messwerte protokollieren.
5. Die Tests für ein zweites Konto, iOS 18.6, HealthKit über den Tageswechsel, Push und Provider-Anmeldung getrennt organisieren. Schutz der Pilotlisten, Schreibfreigaben je Zweck und der Abgleich lokaler Aktivitäten bleiben Gegenstand des Plattformauftrags.
