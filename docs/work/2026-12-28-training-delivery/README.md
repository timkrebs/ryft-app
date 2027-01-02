# Training in RYFT umsetzen

**Plan vom 28.12.2026** · [App 40284815](https://github.com/timkrebs/ryft-app/tree/402848159a62e4a26fcdb7166ea31305b467a9bd) · [Plattform f1159d26](https://github.com/timkrebs/ryft-platform/tree/f1159d26c2640ff48ec096e1dad6fde186a0c366) · [58 Sportarten](Sportarten.csv) · [Abnahme pro Stufe](Abnahme.md)

**Erstes Lieferziel.** Eine Person trägt 45 Minuten Padel offline nach. Nach dem Neustart sieht sie dieselbe Einheit. Nach der Synchronisierung ist sie auch auf einem zweiten Gerät sichtbar. Trifft die Uhr später ein, bleiben Anstrengung und Notiz erhalten. Heute, Training und Belastung berücksichtigen das Training genau einmal. Das ist der erste gemeinsame Test für beide Teams.

Der Plan vergleicht den deutschen, interaktiven Trainingsprototyp mit den Hauptzweigen. Alle Stufen sind Vorschläge. Der Stand in TestFlight, kontospezifische Freigaben, Messqualität und Produktionsdaten wurden nicht geprüft. [App #319](https://github.com/timkrebs/ryft-app/pull/319) dokumentiert den Vorabcheck. [App #318](https://github.com/timkrebs/ryft-app/pull/318) nennt Nachträge und Aufnahmen als kostenlose Beta-Prüffälle. Beide PRs waren beim Abgleich offen.

## Bestand und Lücken

| Bereich | Bereits vorhanden | Überarbeiten | Fehlt für den Prototyp |
| --- | --- | --- | --- |
| Einstieg | [Plan, freie und letzte Einheit](../../../Ryft/Direction/Screens/Workout/DirectionWorkoutSheets.swift), Suche, Synonyme, letzte Sportarten | [Start und Nachtrag](../../../Ryft/DirectionLive/DirectionLiveRoot.swift) eindeutig trennen. Keine Weiterleitung von „Starten“ zu einem Formular ohne Hinweis | Favoriten pro Konto, gruppierte Auswahl, je Sport sichtbarer Aufnahmemodus |
| Katalog | [23 App-Werte](../../../Ryft/Networking/Models.swift#L3517-L3541), davon ein Kraftablauf, neun GPS-Profile, 13 Timer bei Freischaltung | [Sportprofile](../../../Ryft/Activities/Sport.swift), [Health-Mapping](../../../Ryft/Health/HealthKitManager.swift#L303-L351) und [Anzeige](../../../Ryft/Features/Strain/StrainComponents.swift) abgleichen | 35 zusätzliche Auswahlbegriffe und abgestimmte Regeln zu Varianten und unbekannten Werten |
| Kraft | [Satz-Logger](../../../Ryft/DirectionLive/DirectionLiveWorkout.swift), Pausentimer, lokale Session, [Synchronisierung](../../../Ryft/Train/TrainSyncService.swift), [Serverabschluss](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L6505-L6620) und optionaler Health-Export | Gemeinsamer Einstieg, Abschluss und Rückkehr. Bestehende Session behalten | Echte Pause der gesamten Einheit samt Zeit-, Last- und Exportregeln. Eine Satzpause lässt die Session weiterlaufen |
| Nachtrag | [Formular und Validierung](../../../Ryft/Features/Activities/AddActivityModel.swift), lokales Bearbeiten und Löschen, [Store](../../../Ryft/Activities/ActivityStore.swift) und [Upload-Warteschlange](../../../Ryft/Activities/ActivityUploader.swift) | Gerätedistanz nach einem Timer erlauben, Messwerte schützen, lokalen Status und Konflikte erklären | Veröffentlichter Vertrag, dauerhafte Serverspeicherung und echter Client. [ActivitiesAPI](../../../Ryft/Activities/ActivitiesAPI.swift) liefert aktuell `publishesActivities = false` |
| Live | [Start, Minimieren, Sperrbildschirmanzeige](../../../Ryft/DirectionLive/DirectionLiveRecording.swift), Pause, Fortsetzen und lokale Abschlusssumme | [Recorder](../../../Ryft/Activities/Recording/ActivityRouteRecorder.swift) nutzt den Zwischenstand beim Fortsetzen im Speicher. [Lokale Felder](../../../Ryft/Activities/LocalActivity.swift) und [Pipeline](../../../Ryft/Activities/Recording/TrackPipeline.swift) für Wiederherstellung verbinden | Dauerhafte Wiederaufnahme nach Prozessende, Ziele, Intervallsteuerung, manuelle Runden und Abschlussprüfung vor dem Speichern |
| GPS | Standortquelle, Filter, Tempo, Geschwindigkeit, Live-Spur und Unterbrechungen | [Standortquelle](../../../Ryft/Activities/Recording/ActivityCoreLocationSource.swift) setzt für Hintergrundmessung einen Modus voraus, der in der [App-Konfiguration](../../../Ryft/Info.plist) fehlt. Auto-Pause, Barometer und Schrittzähler sind beim Start aus | Hintergrundfähigkeit in Xcode, Geräteabnahme, sportabhängige Freigabe und Regeln für Teildistanzen |
| Uhr | HealthKit-Import über [Sync](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L1866), Workout-Details, Herzfrequenz nach Import und [Anstrengung](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L7255-L7292) | Quelle, doppelte Einträge, nachträglich eingehende Daten und Zuordnung im Verlauf | Notizen an reinen Importen, Zuordnung eigener Aktivitäten, bestätigter Live-Pulspfad. [Direkte Garmin-Aktivitäten](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/backend/cmd/ingest/garmin.go#L20-L31) werden zurückgehalten |
| Auswertung | [Tagesliste](../../../Ryft/Features/MyDay/MyDayAssembler.swift), [Trainingsverlauf](../../../Ryft/DirectionLive/DirectionLiveTrainEntries.swift), [Wochenwerte](../../../Ryft/DirectionLive/DirectionLiveTrain.swift) und Workout-Auswertung | Einheitliche Quelle für Zahlen und Status in Heute, Training und Detail | Bestätigte, quellenübergreifende Tagesauswertung für eigene Aktivitäten und nachvollziehbare Intervallbilanz |

## Was die Demo vereinfacht

- **58 auswählbare Begriffe** ergeben im Prototyp 1 Satz-Logger, 11 GPS-Optionen, 5 Intervalloptionen, 7 Indoor-Timer, 9 weitere Timer und 25 Einträge mit Uhr oder Nachtrag als erstem Weg. Das sind keine 58 neuen Servertypen. Sport, Variante, Eingabeart und Trainingsformat getrennt behandeln. Ein Intervalllauf bleibt ein Lauf.
- **Katalog in Wellen.** Zuerst 23 bestehende Werte vertraglich prüfen. Als erste Ergänzungen Crosstrainer, Treppensteiger, Core, Cool-down, Langlauf und Snowboard einordnen. Der Health-Import unterscheidet sie schon. Danach die übrigen 29 Begriffe als eigene Sportart, Variante oder ausdrücklich benannte Suchalternative abstimmen. Ohne verlustfreie Abbildung keine stillschweigende Speicherung als „Sonstiges“. [Sportarten.csv](Sportarten.csv) nennt den Zielweg je Zeile. Die Stufe beschreibt die technische Fähigkeit, keine automatische Freigabe jedes Begriffs.
- **Der Server entscheidet über die Wochenwerte.** Die Demo addiert alle Eintragsdauern. [Aktive Zeit](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L4183) vereint überlappende Workout- und qualifizierte Pulsminuten pro lokalem Tag. Einträge können schon sichtbar sein, während der Ring noch auf eine Neuberechnung wartet. Fehlende Werte bleiben unbekannt. Die App hat feste Ziele von 150 Minuten und 10.000 Schritten.
- **Keine Zuordnung allein nach Demo-Schwelle.** Die 65 % aus dem Prototyp entfallen. Für [Workouts verschiedener Quellen](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L4831-L4834) gilt unter bestimmten Voraussetzungen 80 % der kürzeren Zeitspanne, für [passende Kraft-Workouts](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L6614-L6620) mindestens die Hälfte der Session. Für eigene Aktivitäten muss die Plattform eine eigene Regel veröffentlichen. Die App darf keine Quelldaten überschreiben.
- **Simulierte Funktionen bleiben im Test.** Zeit vorspulen, GPS-Ausfall auslösen, Puls generieren, Uhrendaten erzeugen und neu importieren sind ausschließlich Testhilfen. Live-Puls, direkte Garmin-Verarbeitung, dauerhafte Routen, eine eigene Watch-App und automatische Sporterkennung sind keine Voraussetzungen für die ersten Stufen.

## Schnittstelle zwischen App und Plattform

| Objekt | Verantwortlich für den Datenbestand | Schreibweg und Grenze |
| --- | --- | --- |
| Kraft-Session | Bestehender Train-Dienst | `PUT /v1/sessions/{id}` und `POST /v1/sessions/{id}/complete`. Kein zusätzlicher Aktivitäts-Upload für denselben Abschluss. |
| HealthKit-Workout | Externe Quelle, importiert über den bestehenden Sync | `POST /v1/sync` behält seinen bisherigen Zweck. Für die Anstrengung des sichtbaren Workouts den bestehenden RPE-Weg nutzen. Für eine Notiz einen separaten RYFT-Bezug klären. |
| Nachtrag oder iPhone-Aufnahme | App bis zur Bestätigung, danach Plattform mit lokaler Warteschlange | Der geprüfte P1-Entwurf beschreibt `/v1/activities` als Zusammenfassung mit Revision, Änderungen und Löschmarken. Speicherung und Verknüpfung folgen in P2 und P3. Kein künstliches HealthKit-Workout zur Umgehung dieses Vertrags. |
| Heute, Training und Wochenring | Plattform für bestätigte Auswertung, App für lokale Ergänzungen | Vorhandene Tagesabfragen weiterverwenden. Den lokalen Eintrag bei Bestätigung anhand der stabilen Identität ersetzen. Keine eigene Lastformel, keine Addition lokaler Minuten auf den Serverwert. |

**[A2 · Vertragsabgleich, Pilotrisiken und nächste Implementierungsschritte](A2.md)** · Stand 31.12.2026. Plattform-PR #526 ist offen. Die lokale Vorbereitung von Zusammenfassungen und Wiederholungen ist in A2 beschrieben. Die Modelle sind in [#384](https://github.com/timkrebs/ryft-app/pull/384) integriert. Die App speichert jetzt auch die Startzeitzone und die Pausen und verwaltet Serverrevisionen separat. Die Aktivitäts- und Schlafübertragung bleiben aus.

**[Aktualisierter Arbeitsauftrag für die Plattform · P1 abschließen und P2 umsetzen](Plattformauftrag.md)** · [Geräteabnahme B4 und C1](B4-C1.md) · [C2 und Feldprotokoll](C2.md)

**Lieferumfang P1 für beide Teams.** Pro Beispiel müssen Anfrage, Antwort, erneuter Versand, Fehlerfall und erwarteter Tageszustand feststehen. Mindestens A-03, A-04, A-07 und B-03 als gemeinsame Testdaten anlegen. Konflikt bei veralteter Änderung, fehlende Berechtigung und bereits gelöschter Datensatz benötigen unterscheidbare Reaktionen. Der Plattform-PR liefert die verbindlichen Beispiele, der App-PR übernimmt dieselben Werte für Tests.

## Umsetzung nach Arbeitspaketen

Jede Zeile ist ein abgrenzbares Arbeitspaket. App und Plattform können die mit „parallel“ markierten Aufgaben sofort beginnen. Die IDs sind Planungsreferenzen, keine bestehenden Tickets. Neue Routen, Datenfelder und Schalter werden erst nach Veröffentlichung in der Plattform-API implementiert.

### A · Nachtragen, synchronisieren und auswerten

| Paket | Zuständig und Voraussetzung | Änderung und erwartetes Ergebnis |
| --- | --- | --- |
| P1 | Plattform mit App, sofort | Minimalvertrag in `docs/API.md` samt Beispielen für Nachtrag, Timer, GPS-Summe, nachträgliche Uhr und fehlenden Score. Die [offenen Fragen](../../API_REQUESTS.md#training-delivery-open-2026-12-28) entscheiden. Annahmen im App-Entwurf ausdrücklich abgleichen. |
| A1 | App, parallel zu P1 | In `DirectionWorkoutSheets`, `DirectionSelectActivity`, `DirectionLiveTrainCatalog` und `ActivityPreferences` Plan, freie Einheit, Wiederholen, Suche, Favoriten und „Nachtragen“ verbinden. Unverfügbare Startarten ausblenden. Bei laufender Einheit immer Fortsetzen anbieten. Lokale Favoriten beim Kontowechsel trennen. |
| P2 | Plattform nach P1 | Versionierte Migration und Zugriff im bestehenden API-/Store-Layer. Kontogebundene Aktivität anlegen, laden, ändern und löschen. Wiederholte Sends, verlorene Antworten, gleichzeitige Änderungen und verspätete Löschungen beherrschen. Einwilligung, Datenexport, Widerruf, Kontolöschung und Rollback mit synthetischen Konten testen. |
| A2 | App nach P1, parallel zu P2 | Vertrag in `Networking/Models.swift` spiegeln, für jedes Beispiel Dekodiertest. `ActivitiesAPI` mit bestehendem APIClient verbinden. Uploader, Repository, Datenexport und Abmeldeprüfung auf getrennte Fähigkeiten für Aktivität und manuellen Schlaf prüfen. Alte lokale Bestände bis zur geklärten Freigabe zurückhalten. |
| P3 | Plattform nach P2 | Eigene Aktivität mit sichtbarem Workout verknüpfen, Reihenfolge der Quellen austauschbar machen. Zeit, Notizen, Anstrengung und Messwerte mit Herkunft erhalten. Bei Unsicherheit Zuordnung offenlassen. Bestätigtes Trennen respektieren. Bei Änderung alle betroffenen alten und neuen Tage neu berechnen. |
| A3 | App nach A1 und A2 | Nachtrag mit Datum, Start, Dauer, sportabhängiger Distanz, optionaler Anstrengung und Notiz. Vorhandenes Workout zum Ergänzen anbieten. Abschluss, Bearbeitung, Löschen, Wiederholen und Status in `DirectionLiveActivity`, `DirectionLiveActivityDetail`, `MyDayAssembler` und Verlauf angleichen. |
| A4 | Beide nach P3 und A3 | Mit den gleichen Testdaten auf Staging lesen, offline erfassen, erneut senden, Uhr nachliefern, zuordnen oder getrennt lassen, löschen und erneut anmelden. Erst nach bestandener [Abnahme A](Abnahme.md#stufe-a) für Pilotkonten freigeben. |

**Abhängigkeit.** P1 blockiert die endgültigen Datenmodelle. A1 und die Wiederanlauf-Tests aus B1 können mit den existierenden Testdaten laufen. Für Kraft bis dahin den vorhandenen Session-Pfad erhalten. Einen reinen Zeitnachtrag niemals in Satzvolumen umwandeln.

### B · Timer und Indoor-Training

| Paket | Zuständig und Voraussetzung | Änderung und erwartetes Ergebnis |
| --- | --- | --- |
| B1 | App, parallel zu A | `ActivityRouteRecorder`, `LocalActivity`, `ActivityStore` und `DirectionLiveRecording` verbinden. Beim Start, bei Zustandswechseln und regelmäßig einen kontogebundenen Zwischenstand schreiben. Nach Abbruch pausiert wiederherstellen, offene Lücke anzeigen und Fortsetzen, Teilstand speichern oder Verwerfen anbieten. Keine Position in den Zwischenstand schreiben. |
| B2 | App nach B1 und A2 | Ein gemeinsamer Ablauf für Vorbereitung, laufend, pausiert, minimiert, Abschlussprüfung und gespeichert. Zeit ohne Sensoren, optionales Ziel, manuelle Runde und sichere Rückkehr aus dem Sperrbildschirm. Nur ein erfolgreicher Abschluss erzeugt eine versandfähige Revision. |
| B3 | Plattform nach P1, App nach B2 | Für Timer zwischen verstrichener Zeit, aktiver Zeit und Pausen unterscheiden. Eine abgelesene Laufbanddistanz als Eingabe zulassen, gemessene GPS-Distanz schützen. Einheiten, Rundung, Nullwerte und spätere Korrektur testen. Ohne Vertrag für Runden deren dauerhafte Anzeige zurückstellen. |
| B4 | Beide nach A4 und B3 | Yoga und Laufband auf einem signierten iPhone abnehmen. Kein Standortdialog. Nach erzwungenem Prozessende bleibt die bereits erfasste Zeit erhalten. Freigabe des Timers darf keinen GPS-Start ermöglichen. |

### C · GPS auf dem iPhone

| Paket | Zuständig und Voraussetzung | Änderung und erwartetes Ergebnis |
| --- | --- | --- |
| C1 | App nach B1, Pilot nach B4 | Gehen und Laufen. Standort nur nach bewusster Wahl. Hintergrundmodus über Xcode konfigurieren, `ActivityCoreLocationSource` und Live Activity getrennt prüfen. „Nur Zeit“ ohne Standort anbieten. Bei Lücken keine Linie ergänzen oder Durchschnittspace aus unpassenden Zeit- und Streckenanteilen bilden. |
| C1-Auswertung | Plattform und App nach P3 | Zunächst nur freigegebene Summen speichern. Teilmessung als solche erhalten. Zeit, gemessene Distanz und belastbare Mittelwerte anzeigen. Spur nur während der Aufnahme im Speicher. Die vorhandenen Archiv- und Zuschnittstests belegen keine Routenspeicherung. |
| C2 | App nach bestandenem C1-Feldtest | Je Profil separat freigeben. Rad, Rennrad, MTB, Gravel und E-Bike mit Geschwindigkeit. Trail, Wandern, Nordic Walking und Rucking mit passenden Grenzwerten. Höhenmeter erst nach Messvergleich. Ski und Skitour trotz existierender Profile zunächst über Import oder Nachtrag. |

### D · Intervalle, Kraftpausen und weitere Quellen

| Paket | Zuständig und Voraussetzung | Änderung und erwartetes Ergebnis |
| --- | --- | --- |
| D1 | App nach B2, Plattform vor geräteübergreifender Anzeige | Arbeit, Erholung und Rundenzahl konfigurieren. Wechsel aus der Zeitbasis ableiten. Vorzeitig beendete Runden und bewusst übersprungene Zeit korrekt bilanzieren. Ziel und tatsächlich absolvierte Intervalle getrennt auswerten. Kein Vorwärtssprung um eine volle Phase bei „Überspringen“. |
| D2 | Plattform vor App, unabhängig von D1 | Für Kraft T-30 und T-38 aus [Direction training](../../API_REQUESTS.md#direction-training-open-2026-12-24) klären. Erst dann echte Session-Pause mit Abschluss, Apple-Health-Export und Abgleich nach einem ID-Wechsel anbieten. |
| D3 | App und Plattform separat | Zuerst nachgelieferte Pulskurven nutzen. Für Live-Puls eine Quelle auf Gerät nachweisen, Ausfälle und Berechtigungen prüfen und erst dann einen Schalter anzeigen. Direkte Garmin-Aktivitäten benötigen eigene geprüfte Beispieldaten, Freigabe der Verarbeitung und Tests gegen denselben Import aus HealthKit. |

## Freigabe und Rücknahme

1. **Plattform zuerst.** Beispiele und Migration rückwärtsverträglich liefern. Vorhandene Clients müssen weiterarbeiten. Auf Staging mit synthetischen Daten testen. Keine Positionspunkte, Rohpulswerte, Freitexte oder Kontokennungen in Diagnose- und Analyseereignisse schreiben.
2. **App kontrolliert öffnen.** Die App kennt `activities.manual` und `activities.recording` mit Standardwert aus. Seit #363 erlaubt der zweite Schalter allein nur den Timer. Für Gehen und Laufen verwendet der [interne Pilot](B4-C1.md#gps-im-internen-testflight-pilot) zusätzliche Freigaben. Vor einer Ausweitung die Trennung für Altbuilds und aktuelle Clients vertraglich klären. Neue Einträge nur mit erfüllten Zugriffsbedingungen. Bei deaktivierter Funktion keine neuen Starts, bereits gespeicherte Daten lesbar halten, Löschungen weiter ermöglichen. Bei Widerruf Aufnahme und Datenversand beenden.
3. **Pro Stufe prüfen.** Erst internes Konto, dann kleiner Beta-Kreis, danach breiter. Bei Datenverlust, falscher Zuordnung, doppelter Belastung oder unzulässigem Upload stoppen. Nur betroffene Funktion schließen, offene Daten weder pauschal löschen noch ungeprüft erneut versenden. Korrektur und erneute Abnahme vor Öffnung.
4. **Technische Abnahme.** Direction-Ansichten bekommen reine Eingaben und Aktionen, `DirectionLive` übernimmt Zustand und Schreibwege. EN/DE, 44-pt-Ziele, VoiceOver, Dynamic Type und reduzierte Bewegung prüfen. Preview und Simulator gegen die Direction-Vorlagen vergleichen, Build ohne eigene Warnungen, `make lint`, Vertragstests und CI. HealthKit, Sperre und Hintergrund-GPS separat auf Geräten abnehmen.

**Empfohlener Start für die nächste Arbeitsrunde** ist P1 zusammen mit A1 und dem Wiederanlauf-Test B1. Der erste Freigabepunkt ist A4. Die vollständige Demo bleibt das Zielbild für die weiteren Stufen.
