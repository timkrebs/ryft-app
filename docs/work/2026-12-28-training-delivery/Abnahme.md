# Abnahme für App und Plattform

[Zum Umsetzungsplan](README.md) · Alle Fälle sind **offen**. Die Tabelle definiert Erwartungen für die Umsetzung. Sie ist kein Testprotokoll. Für jeden Lauf Build, Serverrevision, Freigaben, Testkonto-Kürzel, Gerät, Sprache, Ergebnis und bereinigten Nachweis ergänzen. Ausschließlich synthetische Testkonten und kontrollierte Testdaten verwenden.

## Stufe A

| Fall | Prüfung | Erwartung |
| --- | --- | --- |
| A-01 · App | Start und Nachtrag bei allen Kombinationen der Freigaben öffnen, auch ohne Konto und mit laufender Session | Kein Start öffnet überraschend ein Formular. Kein zweiter Recorder. Freier Kraftstart bleibt bei aktiver Kraftfreigabe möglich. |
| A-02 · App | Alle 58 Zeilen der Matrix in DE und EN mit Suche und Favoriten testen, anschließend Konto wechseln und unbekannten Sport lesen | Nur freigegebene Wege, keine fremden Favoriten. Unbekannte Werte bleiben beim Bearbeiten anderer Angaben unverändert. |
| A-03 · Beide | Montag 18:00–18:45 Padel, Anstrengung 6, Notiz „Doppel“. Offline sichern, App schließen, erneut öffnen, Antwort des ersten Uploads verlieren, erneut senden und auf Gerät zwei lesen | Eine dauerhafte Einheit, eine ID für die Wiederholung. Lokal, ausstehend und bestätigt unterscheidbar. Anstrengung und Notiz unverändert. Keine Behauptung zur Belastung vor Auswertung. |
| A-04 · Beide | Zum Fall A-03 dieselbe Einheit über HealthKit liefern, dann mit umgekehrter Reihenfolge durchspielen. Testdaten ohne sonstige qualifizierte Minuten und mit gültiger Einwilligung | Nach bestätigter Zuordnung eine sichtbare Einheit mit beiden Quellen. 45 aktive Minuten, sofern der Import das gesamte Zeitfenster abdeckt. Kein doppelter Energie- oder Lastbeitrag. Keine verlorene Bewertung. |
| A-05 · Beide | Zwei ähnliche Zeitfenster mit unklarer Sportart liefern. „Getrennt lassen“ wählen, neu synchronisieren. Anschließend eine Quelle löschen | Keine stille Zusammenführung. Entscheidung bleibt stabil. Entfernte Quelle verschwindet, unabhängige Quelle bleibt. Minutenüberschneidung wird weiterhin nur einmal gewertet. |
| A-06 · Plattform | Zwei Geräte ändern dieselbe Notiz. Ein veraltetes Update trifft nach einer Löschung ein. Tests mit zweitem Konto wiederholen | Festgelegter Konfliktpfad, kein Wiederaufleben, keine kontoübergreifende Sicht oder Änderung. |
| A-07 · Beide | 23:20–00:40 ohne Pause aufzeichnen, anschließend Datum ändern, löschen und Sommerzeitwechsel testen | Ein Verlaufseintrag. Beim durchgehenden Workout je 40 aktive Minuten an beiden lokalen Tagen unter den Bedingungen von A-04. Alte und neue Tage werden korrigiert. Fehlende Tage bleiben unbekannt. |
| A-08 · Beide | Alte lokale Aktivität, manuelle Nacht und Löschauftrag in der Warteschlange. Nur neue Aktivitätsfreigabe aktivieren. Dann Einwilligung widerrufen oder Konto wechseln | Keine unzulässige Übertragung von Altbeständen oder Schlaf. Keine blockierte Löschung allein wegen deaktiviertem Start. Kein verspäteter Rückruf schreibt in das neue Konto. |
| A-09 · Beide | Kraft offline mit 3 × 8 × 60 kg abschließen und passenden HealthKit-Import später zustellen. Alternative ohne Sätze nachtragen | 1.440 kg Satzvolumen im ersten Fall, eine Einheit nach Zuordnung. Zeitnachtrag erzeugt weder Volumen noch Rekord. Halbe Anstrengungsstufe wie 6,5 bleibt bei Wechsel der Workout-ID erhalten. |
| A-10 · Beide | Server vorübergehend offline, Eingabe abgelehnt, Konto gesperrt und Funktion deaktiviert getrennt prüfen. Danach Export und Kontolöschung testen | Wiederholung nur wo sinnvoll. Keine Endlosschleife oder stilles Verwerfen. Export enthält freigegebene Daten. Keine Routen, Messreihen oder Notizen in Logs. Löschumfang gemäß Vertrag prüfen. |

## Stufe B

| Fall | Prüfung | Erwartung |
| --- | --- | --- |
| B-01 · Gerät | Yoga mit 10 Minuten Laufzeit, 3 Minuten manueller Pause und 5 weiteren Minuten aufnehmen. Sperren, minimieren und wieder öffnen | 15 Minuten Timer, 18 Minuten verstrichen. Keine Standortanfrage. Ein aktiver Vorgang. |
| B-02 · Gerät | Laufenden und pausierten Timer jeweils nach einem gespeicherten Zwischenstand beenden lassen. Neustart, Teilstand sichern oder verwerfen, zweifach auf Speichern tippen | Keine erfundene Dauer während der Lücke. Genau eine bestätigte Einheit oder bei Verwerfen keine. |
| B-03 · Beide | Nach 30 Minuten Laufband 5 km vom Display ergänzen. Mit reiner Zeit und einer gemessenen Strecke vergleichen | 6:00 min/km aus bestätigten Eingaben möglich. Fehlende Distanz bleibt unbekannt. Herkunft der Eingabe sichtbar, GPS-Messwert geschützt. |
| B-04 · App | Timer freigegeben, GPS gesperrt. Berechtigung und Freigabe während einer laufenden Aufnahme ändern | Keine Standortaufnahme. Sichere Beendigung oder klarer Abbruch entsprechend Vertrag. Weder ein aktiver Sperrbildschirm noch Daten eines anderen Kontos bleiben zurück. |

## Stufe C

| Fall | Prüfung | Erwartung |
| --- | --- | --- |
| C-01 · Gerät | Standort verweigert, ungenau, später verfügbar. Mit und ohne GPS starten | Kein Standortzugriff vor der Wahl. Timer ohne Standort möglich. Kein Nullwert als Distanzersatz. |
| C-02 · Gerät | Gehen und Laufen je dreimal auf bekannter 3-km-Strecke mit 20 Minuten Displaysperre und App-Wechsel prüfen. Für kurze Läufe Sperrtest auf längerer Strecke ergänzen | Keine unerklärte Pause. Als vorgeschlagenes Pilotkriterium bei freier Sicht je Lauf höchstens 5 % Distanzabweichung. Akku, Gerät, OS und Referenz protokollieren. |
| C-03 · Gerät | Signalverlust, Ortswechsel während Pause, Rückkehr und Neustart kontrolliert auslösen | Keine künstliche Strecke über Lücken. Teilmessung als solche sichtbar. Keine unvollständige Durchschnittspace. Keine Koordinaten in Upload, Verlauf oder Diagnose. |
| C-04 · Gerät | Radfahrt mit Stopps und Wanderung mit Höhenvergleich separat prüfen | km/h für Rad. Höhenwerte nur bei belegbarer Messqualität. Jede Profilfreigabe einzeln dokumentieren. |

## Stufe D

| Fall | Prüfung | Erwartung |
| --- | --- | --- |
| D-01 · App | 8 Runden mit 40 Sekunden Arbeit und 20 Sekunden Erholung inklusive letzter Erholung. App sperren und während einer zweiten Einheit früh beenden | Vollständig 8:00 Minuten, davon 5:20 Arbeit und 2:40 Erholung. Teilrunde nur mit geleisteter Zeit. Kein doppelter Wechsel. |
| D-02 · Beide | Satzpause, Session-Pause, Minimieren und späteren Wechsel der Workout-ID getrennt prüfen | Dauer und Bewertung entsprechen der Entscheidung zu T-30 und T-38. Bis dahin keine echte Session-Pause anbieten. |
| D-03 · Gerät und Plattform | Live-Quelle unterbrechen, danach Uhrdaten liefern. Dasselbe Workout bei freigegebenem direktem Garmin-Weg zusätzlich über HealthKit einspielen | Kein fortgeschriebener alter Puls. Quelle erkennbar. Ein plausibler Trainingsbeitrag nach Abgleich. Diese Prüfung setzt die jeweilige Integration voraus. |

## Tests und Zuständigkeiten

- **App** erweitert die vorhandenen [Tests für Aktivitäten](../../../RyftTests/Activities), [Direction-Aufnahmetests](../../../RyftTests/Direction/DirectionLiveRecordingTests.swift) und [Train-Sync-Tests](../../../RyftTests/TrainSyncTests.swift). Gerätefälle ergänzen die [bestehende Trainingsabnahme](../2026-12-24-direction-training/ABNAHME.csv).
- **Plattform** prüft Migration, Rechte und Konflikte in PostgreSQL. Die bestehenden Bereiche sind [Config](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/backend/cmd/api/config.go), [Workouts](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/backend/cmd/api/workouts.go), [Train](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/backend/internal/store/train.go), [Tageswerte](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/backend/cmd/api/days.go), [aktive Zeit](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/backend/internal/scoring/active_time.go) und [Dubletten](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/backend/internal/scoring/workout_dups.go).
- **Gemeinsam** dieselben synthetischen Einträge und erwarteten Ergebniswerte verwenden. Vor einem Pilot alle Pflichtfälle der jeweiligen Stufe nachweisen. Die vorgeschlagene GPS-Toleranz ist kein gemessener Istwert.
