# Daily Decisions für RYFT

Produkt- und Umsetzungsplan · 23. Dezember 2026 · Vorschlag für App und Plattform

## 1. Was ein Nutzer entscheiden kann

**Innerhalb von zehn Sekunden soll ich sagen können, was heute sinnvoll ist, warum und wie ich meinen Tag anpasse.** Im ersten Release geht es um die Intensität des heutigen Trainings. Wer heute pausiert, hat eine genauso gültige Entscheidung getroffen. Nach dem Training wechselt die Karte zum Ergebnis oder zur Abendplanung.

Die folgenden Beispiele sind englische Textentwürfe mit fiktiven Daten. Alle Zeitangaben beziehen sich auf den Tag im Konto.

| Zeitpunkt | Was oben auf Today steht | Was der Tap macht |
| --- | --- | --- |
| 07:10 | **Keep it easy today.** Your recent training load is above your usual range. Your recovery is moderate. | **Choose today’s effort** öffnet die Tageswahl. **Why?** erklärt die beiden Gründe. |
| 07:11 | **You chose an easy day.** Keep some energy in reserve if you train. | **Change** öffnet dieselbe Wahl. Die Entscheidung bleibt beim nächsten App-Start sichtbar. |
| 16:40 | **You’re in today’s range.** Your strain is 8.0. Today’s suggested range is 7.3–11.3. | **Review today’s load** öffnet die Belastungsansicht. Eine bereits bestätigte Wahl bleibt als Kontext sichtbar. |
| 20:30 | **Plan tonight’s sleep.** Choose when you want to wake up tomorrow. | **Set wake time** öffnet die vorhandene Schlafplanung. Bei bestehendem Plan die bestätigte Uhrzeit zeigen und Bearbeiten anbieten. |

Das Beispiel verwendet Recovery 48 und eine erhöhte Trainingslast. D331 liefert dafür 7,3–11,3. Dieser Bereich ist eine Orientierung. Es gibt keine Aufforderung, fehlende Punkte zu sammeln. Ein Ruhetag oder ein abweichender Plan führt zu keiner negativen Bewertung.

### Inhalt der Karte

- Eine kurze Empfehlung, höchstens zwei belegbare Gründe, eine Hauptaktion und ein sekundäres **Why?**. Die vorhandenen Messwerte bleiben darunter erreichbar. Die Karte ersetzt das bisherige Briefing an derselben Stelle.
- **Why?** zeigt die verwendeten Werte, Zeitraum, Quelle und Grenzen. Zum Beispiel Recovery 48/100, gemessene Nacht, Trainingslast der letzten 7 Tage bis gestern im Vergleich zum wöchentlichen Schnitt der letzten 28 Tage. Den Vergleich nur qualitativ beschreiben, wenn keine passenden Zahlen im selben Datenstand vorliegen. Die Fitness-Kachel kann heute schon mitrechnen.
- **Choose today’s effort** bietet **As planned**, **Take it easy** und **Rest today**. Keine Vorauswahl, jederzeit änderbar. Abbrechen behält die frühere Wahl. Keine Änderung an Trainingsplan, Gewichten, Kalendereinträgen oder Scores. Die Auswahl ist eine Absicht, kein absolviertes Workout.
- „As planned“ bedeutet den eigenen Plan des Nutzers. RYFT behauptet keine bestimmte Sportart, Uhrzeit oder Einheit. Bei einer Abweichung bleiben Empfehlung und eigene Wahl unterscheidbar.
- Ziele verändern Beispiele und Zielseiten, niemals die Belastungsgrenzen. Für `strength` etwa „Leave a little in reserve on each set“, für `get_fitter` „Choose a pace that feels easy“. Bei `event` keine Distanz oder Wettkampfnähe unterstellen. Bei `sleep_recovery` die Abendplanung hervorheben. Bei `health`, unbekanntem oder fehlendem Ziel neutrale Sprache. Kein zusätzlicher Onboarding-Schritt.

## 2. Bestehende Basis und Grenzen

Geprüft an App `6c06bf8d` und Plattform `c7d795fd`. Der API-Vertrag im Plattform-Repository bleibt maßgeblich. Alle neuen Bezeichner in diesem Plan sind Vorschläge im [API-Request](../../API_REQUESTS.md#daily-decisions).

| Vorhanden | Konsequenz für die Umsetzung |
| --- | --- |
| `DirectionToday.morningBriefing` öffnet Recovery. `DirectionLiveMeasurements` zeigt einen Coach-Satz oder Text zum Recovery-Bereich. | Dieselbe Stelle für die Entscheidung nutzen. Auch die Recovery-Detailseite prüfen, damit sie bei hoher Recovery und hoher Last kein härteres Training empfiehlt. |
| D331, D433. `DailyScore.strain_target` liefert Recovery, Quelle, Bereich, `form_state` und Gründe. Das Ziel basiert auf der Last bis gestern. | Diese Auswertung wiederverwenden. Heutiges Strain ist der Fortschritt. Der feste Ersatzbereich 10–14 liefert niemals eine persönliche Empfehlung. |
| D358–D361. `GET /v1/coach/brief` hat `build/hold/ease/recover/paused`, optionale Nutrition-Regeln und teils den Vortag. | D433 trennt die Beta vom Coach. D440 und `backend/internal/model/account.go` zeigen, dass `2026-12-17` keinen Coach-Brief freigibt. `NamesCoachDecisions` hat keine zugelassene Version. Keine Freischaltung über einen anderen Namen. |
| `GET /v1/plans/today` liefert den aktuellen Tag eines Kraftplan-Abos oder 204. `PUT /v1/coaching/feedback/{date}` ersetzt auch die geplante Einheit des Nutrition-Piloten. | Keinen Intervalllauf ableiten, keinen der beiden Wege für die Tageswahl verwenden. `GET /v1/coach/decisions` ist ein Export erzeugter Briefings, kein Speicher für Nutzerentscheidungen. |

**Freigabe vor echten Konten.** Produkt und Datenschutz prüfen separat die Ableitung aus Tagesdaten, die lokale Speicherung der Wahl und den dafür gültigen Einwilligungsumfang. Falls die Beta-Freigabe das nicht deckt, bleibt der Test auf Mock-Daten beschränkt, bis eine passende Version veröffentlicht und akzeptiert ist. Die vorhandenen Prüfungen bleiben in Kraft. Keine Ernährungsdaten, Diagnosen, neuen HealthKit-Typen, KI-Anfragen oder serverseitigen Entscheidungshistorien in V1.

## 3. Entscheidungslogik der Plattform

Die Plattform liefert einen Zustand für die aktuelle Datenlage. Die App verantwortet Navigation, laufende lokale Aktionen, die eigene Wahl und den Zeitpunkt der Anzeige. Sie berechnet weder Scores noch Belastungsgrenzen.

### Prioritäten für eine eindeutige Antwort

Erste passende Zeile gewinnt. Die Bezeichner sind offene Antwortcodes. Alle Vergleiche verwenden die Zahlen aus derselben Tagesantwort in derselben Einheit auf der Skala 0–21.

| Prio | Bedingung | Ergebnis und Bedeutung |
| --- | --- | --- |
| 0 | Kein gültiger Zugriff, Rollout aus, fremder Tag, paralleler Coach-Rollout oder fehlende Freigabe | Bestehende Zugriffsfehler respektieren, sonst Feld weglassen. Keine zusätzlichen Reads. |
| 1 | Ein wirksamer, sichtbarer Status pausiert das Ziel | Nur bei bereits sichtbarem Status `paused`. Bei verdecktem Status das Ziel wie bisher unterdrücken und dieselben neutralen Zeilen 2–3 wie bei anderen fehlenden Zielen anwenden. Keine Art des Status verraten. |
| 2 | Score pending, stale oder vorläufige Nacht | `waiting`. Auf abgeschlossene Auswertung warten. Kein Trainingstipp, auch wenn gestern hohe Recovery vorlag. |
| 3 | Nacht fehlt, Kalibrierung blockiert das Ziel oder es gibt kein persönliches Ziel | `unavailable`. Fehlende Nacht, Import und Kalibrierung nur anhand expliziter Daten unterscheiden. Keine Rückschlüsse aus einem fehlenden Ziel. |
| 4 | Strain größer als das persönliche Maximum | `above_range`. Heutige Belastung einordnen, keine weitere Belastung vorschlagen. |
| 5 | Strain zwischen Minimum und Maximum einschließlich | `in_range`. Bereich erreicht. Keine Aufforderung, bis zur Obergrenze weiterzumachen. |
| 6 | Mindestens ein heute zugeordnetes, beendetes Workout unterhalb des Bereichs oder mit unbekanntem Strain | `workout_logged`. Aufnahme bestätigen. Auch ein kurzes Workout löst keinen zweiten Trainingsauftrag aus. |
| 7 | D331 liefert `recovery_low` oder `form_state=fatigued` | `easy`. Hohe Last hat Vorrang vor hoher Recovery. Bei zwei Gründen beide zeigen. |
| 8 | Recovery aus Check-in, Lastvergleich fehlt, Kalibrierung noch aktiv oder Strain unbekannt | `steady` mit Einschränkung. Keine Erhöhung empfehlen. Fehlende Werte nie als null Punkte interpretieren. |
| 9 | Gemessene hohe Recovery, `form_state=fresh`, vollständige Daten | `room`. Spielraum für die ohnehin geplante Einheit, sofern sie sich passend anfühlt. Kein Auftrag, härter zu trainieren. |
| 10 | Alle übrigen gültigen Fälle | `steady`. Beim geplanten Umfang bleiben oder ruhen. |

Für Zeile 3 zählt das schon durch `coach.TargetRecovery` ausgewählte Ziel. Ein aktueller Check-in mit gültigem Ziel bleibt Schätzung, auch wenn keine Wearable-Nacht vorliegt. Ein fehlender Score-Datensatz darf keine Trainingsanweisung erzeugen. Bei unbekannter Datenqualität immer neutral bleiben. Falls das Statusmerkmal verborgen ist, für eine neutrale Antwort denselben Pfad wie bei fehlendem Ziel nutzen. Bei fehlender oder unbekannter Antwort niemals die bestehende generische Aufforderung zum intensiveren Training einblenden, solange Daily Decisions für diese Ansicht zuständig ist. Bei kombinierten Zuständen weder einen Status noch dessen Existenz indirekt benennen.

**Keine zweite Scoring-Formel.** Die bestehenden Grenzen sind niedrig unter 34, mittel 34–66, hoch ab 67. D331 vergleicht die letzten 7 Tage mit der wöchentlichen Norm aus 28 Tagen, nur für Komponenten mit ausreichender Historie. D331 liefert bereits die Lage relativ zum üblichen Bereich. Diese Codes auswerten, keine Quotienten im Client nachbilden. Die stärkere Zurückhaltung bei hoher Last in Zeile 7 ist eine neue Produktregel für die Empfehlung. Der bestehende Coach und seine Formeln bleiben unverändert.

### Welche Gründe angezeigt werden

| Antwort | Belege in der Reihenfolge der Anzeige |
| --- | --- |
| `easy` | Zuerst `load_above_usual`, wenn vorhanden, danach `recovery_low` oder `recovery_medium`, soweit zutreffend. Sonst nur `recovery_low`. Hohe Recovery ist kein Grund für eine Reduktion. |
| `room` | `recovery_high` und `load_below_usual`. |
| `steady` | Zuerst die wichtigste Einschränkung (Schätzung, kalibrierende oder fehlende Last, fehlendes Strain), dann der verfügbare Recovery-Bereich. Ohne Einschränkung reicht ein Grund. |
| `in_range`, `above_range` | Aktuelles Strain und die Grenzwerte im selben Detail. Keine Vermutung, welche Aktivität den Wert verursacht hat. |
| `workout_logged` | Abgeschlossene Aktivität im selben Detail. Bei mehreren nur eine Tageszusammenfassung. |
| `waiting`, `unavailable`, `paused` | Nur explizit freigegebene Tatsachen. Sonst keine Gründe. |

Für `easy` und `steady` aus einem Check-in erscheint „Based on your check-in“ zusätzlich als Quellenhinweis. Können Aussage und Beleg nicht gemeinsam dargestellt werden, bleibt die Karte neutral. Ein Nutzer, der eine einzelne Zahl genauer verstehen will, gelangt über **Why?** direkt zum passenden Messwert.

### Wie sich der Tag in der App verändert

1. **Vor jeder Anzeige und jedem Tap** Konto, Einwilligung, Flag, Kontodatum und Aktualität prüfen. Bei laufendem Workout nur zur laufenden Einheit zurückführen. Bei ausstehender Synchronisation vorhandenen Zustand zeigen. Offline keine alte Empfehlung als aktuell ausgeben.
2. **Ohne aktuelle Empfehlung** genau eine hilfreiche Aktion anbieten. Bei bestätigtem Check-in-Bedarf und aktivem Feature den vorhandenen Check-in öffnen, ein „Skip today“ respektieren. Sonst bei fehlender Nacht die vorhandene Schlaf-Erfassung, bei Kalibrierung den Fortschritt mit Schlafplanung, bei veralteten Daten die Synchronisation. Keine konkurrierenden Banner. Niemals aus einem fehlenden Ziel auf Krankheit schließen.
3. **Nach der Wahl** die Bestätigung statt einer erneuten Aufforderung zeigen. Eine unveränderte Aktualisierung öffnet keine neue Frage. Bei Wechsel von `room/steady` zu `easy` einmal die neue Empfehlung und **Review choice** zeigen. Eine gewählte Pause bleibt stehen. Verbesserte Werte lösen keinen neuen Trainingsimpuls aus. Wartestatus und Sperren verdrängen die Wahl, ohne sie als Erledigung zu zählen.
4. **Nach Aktivität** haben die Ergebnisse aus Zeilen 4–6 Vorrang vor der morgendlichen Auswahl. Ein unbewertetes Workout ohne Herzfrequenz darf über den vorhandenen, freigegebenen Effort-Dialog bewertet werden. Nur bei eindeutig zugeordnetem Workout und sichtbarem Editor. Bereits bewertet, übersprungen oder nicht freigegeben → Belastung ansehen. Keine zweite RPE-Skala einführen.
5. **Abends** als erste Testregel ab 17 Uhr im Konto die Schlafplanung anbieten, wenn eine Wahl getroffen wurde, das Workout beendet ist oder der Bereich erreicht wurde. Ein offener Trainingstag behält seine Entscheidung. Laufende Einheit, Sperren, Aktualisierung und eine noch offene Änderung zu `easy` haben Vorrang. Bei bestehendem Schlafplan dessen aktuelle Zeit zeigen. Keine zweite, widersprüchliche Bettzeit berechnen.
6. **Neuer Kontotag** entfernt die alte Wahl und startet mit einem neuen Read. Zeitzonenwechsel, erneuter Vordergrund, neue finale Tagesdaten, Check-in, Workout-Abschluss, Korrektur und Statuswechsel invalidieren die alte Darstellung. Existierende Abrufe zusammenfassen. Kein Polling im Minutentakt.

## 4. Umsetzung als getrennte Arbeitspakete

| Ticket | Zuständig und abhängig von | Änderung | Abnahme |
| --- | --- | --- | --- |
| DD-0 | Produkt + Plattform + App | Zielgruppe, Zurückhaltung bei hoher Last, 17-Uhr-Regel, lokale Speicherung und Freigabe prüfen. Entwurf mit Testdaten für `easy`, `in_range`, keine Nacht und Pause testen. | Fünf Testpersonen sehen dieselben Aufgaben. Mindestens vier können ohne Hilfe die Empfehlung erklären und die passende Aktion finden. Vorschlag für eine erste qualitative Hürde. |
| DD-P1 | Plattform, nach Abstimmung zu DD-0 | [Anfrage](../../API_REQUESTS.md#daily-decisions) in `docs/API.md` und `docs/SCORING.md` spezifizieren. Flag, Rückfall, Antwortcodes, Priorität und JSON-Beispiele für alle Zustände festlegen. | Vertrag inkl. Changelog, Beispieltests und kompatiblen Beispielen für alte Clients liegt vor. Erst danach Swift-Felder anlegen. |
| DD-P2 | Plattform, nach P1 | In `backend/internal/scoring/` eine reine Funktion über das aktuelle Tagesergebnis, Ziel, Qualität und abgeschlossene Aktivitäten ergänzen. Expliziter Zeitpunkt als Eingabe. In `backend/cmd/api/days.go` erst nach `withScoringStates` aufrufen. Schutz für Status aus `today.go` beibehalten. | Fallmatrix als Go-Tabellentest. Keine Änderung der Score-Version, kein Rescore, keine Schreiboperation, keine zweite Berechnung der Last. |
| DD-P3 | Plattform, nach P1 und P2 | `backend/internal/model/days.go`, Tagesroute und Kontoflag ergänzen. Standard aus, keine Überschneidung mit dem Coach. Bei fehlender Zulässigkeit keine Ableitung. Fehler der optionalen Erweiterung dürfen den Tag nicht unbrauchbar machen. | API-Tests für Konto, Einwilligung, alte und neue Clients, veränderte Flags, Historie und leere Tage. Query-Anzahl und Latenz gegen Kontrollaufruf prüfen. |
| DD-A1 | App, parallel zu P2 nach P1 | `Networking/Models.swift` und Fixtures über den gemeinsamen Decoder erweitern. `Preview/MockData.swift` mit festen Szenarien. `Repository.day` liefert gespeichertes Detail, `newestScore` kann bereits neuer sein. Abweichungen sperren die alte Empfehlung bis zum aktuellen Detail. | Jeder Vertragsfall decodiert. Fehlendes Feld, unbekannte Codes oder fehlerhafte optionale Daten lassen die übrige Tagesansicht nutzbar. Tests für Lesen, Neuladen und Kontoänderung. |
| DD-A2 | App, nach A1 | In `DirectionLive/DirectionLiveMeasurements.swift` die passenden Daten aus demselben aktuellen Detail auswählen. Reine Darstellungslogik für Karte, Gründe und Aktionen. `DirectionTodayData`, `DirectionToday` und Recovery-Detail konsistent machen. Prüfen, dass ein beibehaltenes altes Seitenmodell keine alte Aktion reaktiviert. | Eine Empfehlung pro Tagessituation. Stimmen Briefing, angezeigter Bereich und Quelle nicht überein, bleibt die Ansicht neutral. Kein neuer Netzwerk-Client. |
| DD-A3 | App, nach A1 und DD-0 | Kleines Sheet für die Tageswahl und ein Why-Sheet. `DirectionRoute` und bestehende Wege für `.morningCheckIn`, `.effort`, `.trainLoad`, `.bedtime` wiederverwenden. Vor jeder Aktion Kontext erneut prüfen. | Ändern, Abbrechen, Schließen und Wiederöffnen einschließlich Neustart, Mitternacht und Abmeldung funktionieren. Gewählte Ruhe wird niemals überschrieben. |
| DD-A4 | App, nach A2 und A3 | Mit den bestehenden Sync- und Foreground-Ereignissen verbinden. Bisherige pauschale Trainingstipps bei aktivem Feature auf der Recovery-Seite durch reine Einordnung ersetzen. Texte über den String-Katalog, Vorschauen mit Mock-Daten, VoiceOver und große Schrift. | Simulator-Aufnahmen, Vorschauvergleich, Unit- und UI-Tests. Auf einem Gerät verspätete Nacht, reale Workout-Synchronisation und Rückkehr aus dem Hintergrund prüfen. |
| DD-Q | Beide, nach P3 und A4 | Gleiche Vertragsbeispiele und Übergänge auf beiden Seiten prüfen. Flag aus → Testkonto → kleine freigegebene Kohorte. Bei Konflikten abschalten. | Keine veralteten oder doppelten Tipps. Rollback und Widerruf auf dem Gerät getestet. Erst danach Ausweitung entscheiden. |

**Erste parallele Arbeit.** Plattform schreibt P1. Die App testet DD-0 und die Darstellung mit reinen Vorschauwerten. Nach dem Vertrag laufen P2/P3 und A1–A3 unabhängig. Die Integration beginnt mit einem vollständigen Weg von hoher Last über Tageswahl bis zum abgeschlossenen Workout.

**Lokaler Zustand.** Nur die letzte Wahl, der zugehörige Kontotag, ein kontogebundener Schlüssel und der zuletzt bestätigte Empfehlungstyp sind nötig. In geschütztem lokalem Speicher des Kontos ablegen, ohne Cloud-Sync, Backups oder allgemeine App-Group-Freigabe. Keine Messwerte oder Freitexte kopieren. Spätestens beim nächsten Start nach Tageswechsel verwerfen, bei Abmeldung, Kontowechsel, Widerruf und Löschung sofort entfernen. Flag aus blendet die Funktion aus und löscht die Wahl. Bei Speicherfehler keinen Erfolg vortäuschen. Die Wahl ist nur auf diesem Gerät verfügbar. Eine später gewünschte Synchronisierung braucht einen eigenen Vertrag.

## 5. Gemeinsame Testmatrix

Voreinstellung ist ein aktueller, finaler Tag mit persönlichem Ziel, gemessener Recovery, bekannter Last und geringem Strain. Grenzwerte stammen aus D331.

| Fall | Eingabe oder Übergang | Erwartung |
| --- | --- | --- |
| T01 | Recovery 33 / 34, Last neutral | `easy` / `steady` |
| T02 | Recovery 66 / 67, Last `fresh` | `steady` / `room` |
| T03 | Recovery 82, Last `fatigued` | `easy`, Grund ist Last. Recovery bleibt als hoch sichtbar. |
| T04 | Recovery 82, neutral / fehlende Last / Schätzung mit geringer Last | Jeweils `steady`. Schätzung oder fehlende Historie kenntlich machen. |
| T05 | Recovery 48, Last `fatigued`, Bereich 7,3–11,3, Strain 7,2 / 7,3 / 11,3 / 11,4 | `easy` / `in_range` / `in_range` / `above_range` |
| T06 | Beendetes Workout unter Mindestwert oder Strain fehlt | `workout_logged`. Keine Aufforderung zum Nachholen. Ein zweiter Import desselben Workouts öffnet keine zweite Bewertung. |
| T07 | Strain unbekannt, hohe Recovery, Last `fresh`, keine Aktivität belegt | `steady` mit fehlender Last des Tages, kein Fortschritt von 0 behauptet. |
| T08 | Ziel fehlt, Status verborgen, Kalibrierung, leere Daten | `unavailable` oder keine Erweiterung. Keine Statusangabe, kein personalisierter Ersatzbereich. |
| T09 | Vortag sichtbar → fehlende Nacht → gültiger Check-in → finale Wearable-Nacht | Keine alte Aktion. Angebot nur bei Bedarf. Schätzung sichtbar, danach genau eine aktuelle Empfehlung. |
| T10 | Erst `room`, dann Pause bzw. `easy` nach Korrektur | Keine alte Aufforderung. Pause hat Vorrang. Bei `easy` einmal neu prüfen, eine eigene Ruheentscheidung bleibt gültig. |
| T11 | Bestätigung → Neustart → Workout → 17 Uhr → Mitternacht, auch bei Sommerzeitwechsel | Wahl bleibt, Ergebnis ersetzt Tipp, Abendplanung, dann neue Tagesdaten. Maßgeblich ist die Kontozone. |
| T12 | Zwei Reads in falscher Reihenfolge, neuerer Bereichs-Read, offline, Widerruf, Konto B | Keine alte Empfehlung oder Auswahl auf neuem Datenstand oder in Konto B. |
| T13 | Unbekannter Code, alte API, Flag aus, bisheriger Coach aktiv | Unbekannt oder fehlend bei aktivem Feature → neutral. Flag aus bzw. Coach hat Vorrang → bestehende Darstellung. Keine Doppelkarte. |
| T14 | 401, 403, 429 oder 503 auf der Tagesroute | Bestehende Fehlerbehandlung mit einmaliger Erneuerung bei 401, passendem Zugangsschritt bei 403 und Retry-After bei 429/503. Keine alte Handlungsaufforderung. |

## 6. Woran wir Erfolg erkennen

- **Verständnis zuerst.** Ohne Hilfestellung nach zehn Sekunden fragen, was heute sinnvoll wäre, worauf RYFT das stützt und wo man die Wahl ändern kann. Mit der bisherigen Today-Ansicht vergleichen. Auch einen Ruhetag und fehlende Daten testen.
- **Nützlichkeit.** Im Pilot am Folgetag fragen, ob die Empfehlung eine Entscheidung erleichtert hat. Antwortoptionen „Yes“, „No“, „I had already decided“. Zuerst moderiert erheben. Keine Schlussfolgerung aus bloßen Taps oder aus einem später geloggten Training.
- **Verhalten.** Wenn freigegeben, nur eingewilligte, zulässige Interaktionen zählen. Anteil der Installationen mit erster bestätigter Wahl unter den Installationen, die eine Wahl gesehen haben. Zusätzlich Wiederverwendung an mindestens zwei verschiedenen Tagen der ersten Woche und D7-Rückkehr gegenüber einer vergleichbaren Kontrollgruppe beobachten. Vorab gleiche Beobachtungsfenster und Mindeststichprobe festlegen. Kleine Pilotgruppen liefern Hinweise.
- **Ausschlüsse.** Keine Entscheidungscodes, Gründe, Gesundheitswerte, gewählten Intensitäten, Datumsangaben, Workout-IDs oder personenbezogenen Verknüpfungen in Telemetrie, Crash-Berichten oder Push. Falls schon die Ereigniswahl sensible Daten verrät, nur moderiert testen.
- **Sofort abschalten** bei einer fremden, veralteten oder trotz Sperre aktiven Empfehlung, widersprüchlichem Zielbereich oder erneutem Trainingsimpuls nach Abschluss. Prüfen, wie schnell das vorhandene Config-Caching das Abschalten auf dem Gerät wirksam macht. Server unterdrückt die Erweiterung beim nächsten Read.

## 7. Spätere Ausbaustufen

1. **Echte Trainingseinheiten.** Erst eine belastbare Quelle für den Kalendertermin, die beabsichtigte Intensität, Sportart und Erledigung vereinbaren. Dann „Review planned intervals“ mit bestätigter Alternative, Vorschau der Änderung und Rückgängig-Funktion. Kein automatischer Eingriff in den Wochenplan.
2. **Widget und Erinnerungen.** Dieselbe Entscheidung nach Freigabe nutzen. Vor Versand Aktualität und Erledigung prüfen. Für geräteübergreifende Unterdrückung zuerst klären, wie die lokale Wahl mit dem Server geteilt werden darf.
3. **Persönliche Muster.** Journal-Vergleiche als freiwillige Experimente anbieten. Eine Korrelation wie spätes Abendessen und niedrige Recovery liefert keine Begründung für eine heutige Belastungsgrenze.
