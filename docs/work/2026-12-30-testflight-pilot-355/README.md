# RYFT 1.1.0 · Interne Geräteabnahme vom 30. Dezember 2026

[28 Prüffälle](Abnahme.csv) · [Flugmodus, Kamera und GPS vor Ort](Vor-Ort.md) · [Prüfplan für den Pilotbetrieb](../2026-12-29-beta-pilot-readiness/README.md) · [Plattformauftrag](../2026-12-29-platform-pilot-handoff/README.md) · [Vorheriger Build](../2026-12-29-testflight-gps-acceptance/README.md)

## Welcher Build wurde verteilt?

TestFlight **1.1.0 (20261230.083434)** gehört zu [cb2a3d89](https://github.com/timkrebs/ryft-app/commit/cb2a3d892db274ee671ec8e08472373544e084a1). Der Build enthält [#355](https://github.com/timkrebs/ryft-app/pull/355) sowie #349, #351, #352 und #356. Für die Abnahme sind daher auch die Änderungen an Lebensmittelauswahl, Portionen, Barcode und Synchronisierung relevant.

- Der [manuell gestartete Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52701673556) auf e7ceeb9a scheiterte zuerst bei der Prüfung der Anmeldekonfiguration. Ein erneuter Versuch gelangte bis zum Archivieren. Die abgebrochenen Versuche lieferten keinen Upload.
- Der [reguläre Nightly-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52705270796) bestätigte das signierte App-Paket, den Upload, die Verteilung an **Internal** und den Build-Tag. Keine externe Verteilung.
- Der [separate CI-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52704234663) auf demselben Commit wurde während der Unit- und UI-Tests abgebrochen. Für diesen Lauf fehlt ein vollständiges Testergebnis.

## Bewertungsmaßstab

Jeder Fall startet für diesen Build neu. Ein Teilnachweis belegt nur die in der Zeile genannte Beobachtung. Bei blockierten Fällen fehlt eine notwendige Voraussetzung. Die Matrix enthält weder Kontokennungen noch Gesundheitswerte oder Ortsdaten. Ein sichtbarer Sperrhinweis allein belegt kein Serververhalten. Ein erfolgreicher Timer ohne Ortung belegt keinen GPS-Hintergrundbetrieb.

## Geräteprüfung im Pilotkonto

**Die öffentliche Beta bleibt zurückgestellt.** Von den 28 Szenarien haben 14 einen Teilnachweis, 10 sind offen und 3 blockiert. Ein Szenario ist fehlgeschlagen (Barcode-Kamera). Noch kein Szenario ist über alle geforderten Varianten abgenommen.

Prüfumgebung war ein iPhone 16 Pro mit iOS 27.2.1, per USB verbunden und mit dem freigegebenen Testkonto ohne Plus. Die installierte Version wurde mit dem Build-Tag abgeglichen. Der getrennt signierte UI-Test-Runner startete die bereits installierte TestFlight-App über ihre Bundle-ID. Keine Entwicklungsfassung wurde über die TestFlight-App installiert.

| Fall aus dem Prüfplan | Beobachtung auf dem Gerät | Ausstehender Nachweis |
| --- | --- | --- |
| 01 · Zugang | Alle sechs Schnellaktionen einschließlich Barcode, Lebensmittelsuche und Wasser waren auf Deutsch und Englisch bedienbar. Die Beschriftungen entsprachen dem Lesemodus. Bei angeforderter großer Schrift erreichte ein Wischen die Wasserkachel in beiden Sprachen. | Gegenprobe nach gezielter Rücknahme und ohne Freigabe. |
| 02 · Tagebuch | Suche lieferte Treffer. Die manuelle Eingabe eines ungültigen Barcodes ersetzte die Treffer durch einen Fehlerhinweis. Nach Rückkehr war der Suchbegriff erhalten. Keine Speicheraktion im geprüften Suchformular. | Produktdetail, bestehende Einträge und Löschbestätigung separat prüfen. |
| 03 · Wasser | Wasser über den Schnellzugriff geöffnet. Lesehinweis sichtbar, kein Eingabefeld. | Zweiter Einstieg über Heute, veraltete Schnellaktion und HealthKit-Abgleich. |
| 04 · Entwurf | Kein ausstehender Entwurf erzeugt. | Mit synthetischem Entwurf und gezieltem Wechsel der Schreibberechtigung auf Staging wiederholen. |
| 05 · Manuell | Genau ein neuer lokaler Gehen-Eintrag. Lokaler Hinweis, Markierung nach Neustart, Änderung, zweiter Neustart, Löschdialog und Abwesenheit nach weiterem Neustart bestätigt. | Ausbleibenden Sendeauftrag separat in einer kontrollierten Umgebung belegen. |
| 06 · Aufzeichnung | Ohne GPS gestartet, pausiert, fortgesetzt und in der Abschlussansicht mit dem lokalen Hinweis gespeichert. Genau eine passende Zeile. Markierte Notiz nach Neustart bestätigt und nur diesen Eintrag über den lokalen Dialog gelöscht. Der separate Neustart zeigte wie vor beiden Speichertests keine lokale Gehen-Zeile mehr. | Wiederaufnahme aus einem unterbrochenen Zwischenstand getrennt prüfen. |
| 07 · Kontowechsel | Auf das freigegebene Pilotkonto beschränkt. | Kontrollkonto und Rücknahme mit isolierten Daten. |
| 08 · Plattform | Keine Änderung an Freigaben oder Zustimmungen. | Schreibrechte je Zweck und Abgleich mit dem Server in Staging bestätigen. |

## Hinweise zur Reproduktion

- „Training starten“ öffnet eine Auswahl über dem Sportkatalog. Erst „Weitere Aktivitäten“ öffnen und anschließend „Gehen“ suchen. Xcode kann die dahinterliegende Zeile bereits vorher finden. Bei einigen sichtbaren Bedienelementen meldete Xcode fehlende Antippbarkeit. Nach Prüfung des Elements und seiner Position öffnete ein Tipp auf dessen Mitte die erwartete Ansicht. Eine manuelle VoiceOver-Prüfung bleibt offen.
- Einmal lief das Auslesen der Oberfläche vor dem Öffnen von Wasser nach 60 Sekunden in ein Zeitlimit. Der erneute Aufruf gelang. Bei der Nachkontrolle des Timers und in weiteren Läufen meldete Xcode zeitweise `kAXErrorServerNotFound`. Auf dem Gerät liefen zeitweise zwei RYFT-Varianten. Der Prozess der TestFlight-App war nach einem Fehler noch vorhanden. Die abgefragten Berichtsdateinamen ergaben keinen passenden RYFT-Absturzbericht. Ursache offen.
- Die Ergebnisse beruhen auf den einzelnen beobachteten Schritten. Die UI-Proben zählen als Teilnachweise, auch wenn der Runner einen Lauf ohne Fehler beendet hat. Es wurden weder Kamerabilder noch GPS-Daten durch den Runner erfasst.

## Weitere Ergebnisse

- Heute, Gesundheit, Training und Ernährung ließen sich öffnen. Die Rückkehr vom Home-Bildschirm führte wieder zu Heute. Die Atempause ließ sich pausieren, fortsetzen und schließen. Die Geräteübersicht enthielt Einträge für Apple Health und die Synchronisierung. Es wurde keine Kopplung gestartet.
- Trainingsminuten und Kalender führten zur Woche. Die Auswahl eines Wochentags, das Schließen der Woche sowie der Rückweg aus der Tagesbelastung gelangen. Eine laufende Krafteinheit war dabei nicht aktiv.
- Die Einstellungssuche fand „Datenschutz“. Nach Leeren der Suche verschwand das Ergebnis. Kein Profilwert wurde geändert.
- Die vier Tabs und der Schnellzugriff hatten im Test beschriftete Bedienflächen von jeweils mindestens 44 × 44 pt. Die großen Schriftläufe verwendeten die Startoption `UICTContentSizeCategoryAccessibilityXXXL`. Die Geräteinstellungen blieben unverändert. Damit sind weder visuelle Textumbrüche noch VoiceOver geprüft.
- Nach den automatischen Tests wurde die App mit der Systemsprache auf „Heute“ geöffnet. Die Tests haben weder Standort- noch Kamerafreigaben geändert.

## Verbleibende Grenzen

Der [Vor-Ort-Bericht](Vor-Ort.md) dokumentiert den Offline-Neustart, die Kameraversuche und die GPS-Prüfung mit dem Owner. Beim echten Offline-Neustart waren alle vier Tabs, Datenstand und Tagewechsel erreichbar. Nach der Wiederverbindung aktualisierte sich die App. Der Fall ohne gespeicherten Tag bleibt offen.

**Der Barcode-Scanner ist ein Freigabeproblem.** Das Livebild fiel wiederholt aus. Ein Code wurde offline korrekt gelesen. Dieselbe Packung ergab weder offline noch online ein Produkt. Beim erneuten Scan war die Vorschau wieder schwarz. Auch ohne Kabel zeigte sie bereits beim ersten Öffnen kein bewegtes Bild. Laut Owner dauerte das Öffnen des Scanners über neun Sekunden. Die Ursache ist noch ungeklärt.

Der GPS-Kernablauf im Freien gelang unter Displaysperre mit Pause und Fortsetzen. Der Owner verwarf die Testaufnahme nach Kontrolle der Zusammenfassung. Die Wiederöffnung eines gespeicherten GPS-Ergebnisses bleibt ungeprüft.

Ausstehend sind auch der Abgleich über den Tageswechsel, echte Push-Zustellung, Provider-Anmeldung, Kontrollkonto, iOS 18.6 und die Nachweise des Plattform-Builders.
