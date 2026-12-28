# Welche Sportarten sollte RYFT selbst aufzeichnen?

**Empfehlung vom 28. Dezember 2026** · [App 40284815](https://github.com/timkrebs/ryft-app/tree/402848159a62e4a26fcdb7166ea31305b467a9bd) · [Plattform f1159d26](https://github.com/timkrebs/ryft-platform/tree/f1159d26c2640ff48ec096e1dad6fde186a0c366)

RYFT sollte jedes Training im Verlauf abbilden können. Eine eigene Live-Aufnahme lohnt sich vor allem, wenn das iPhone während der Einheit etwas Nützliches tut. Im Gym führt es durch die Sätze, beim Lauf misst es die Strecke, bei einem Intervall sagt es den Wechsel an. Beim Fußball liegt es dagegen oft in der Kabine.

**Als Erstes würde ich einen vollständigen Nachtrag und einen zuverlässigen Timer ausliefern.** Der erste GPS-Test folgt mit Gehen und Laufen. Wer schon mit einer Uhr trainiert, soll eine vorhandene Einheit ergänzen können, ohne sie ein zweites Mal anzulegen.

## Was heute funktioniert und wo der Ablauf endet

Quellcode- und Vertragsprüfung der beiden Hauptzweige. Die Freischaltung einzelner Konten, ein verteilter TestFlight-Build und Messungen im Freien wurden nicht geprüft. [PR #318](https://github.com/timkrebs/ryft-app/pull/318) führt Nachtragen und Aufzeichnen im geplanten kostenlosen Beta-Umfang. Die Prüfliste belegt keine Freigabe.

| Weg | Befund | Konsequenz für die Beta |
| --- | --- | --- |
| [Krafttraining](../../../Ryft/DirectionLive/DirectionLiveWorkout.swift) | Plan, letzte Einheit oder freier Start, Sätze, Wiederholungen, Gewicht oder Zeit, Satzpausen und lokaler Speicher. Die Plattform dokumentiert das [Speichern und Abschließen](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L6505-L6620). | Als eigenen Ablauf behalten. Ein nachgetragener Zeitraum liefert keine Sätze und kein Volumen. Satzpause und Unterbrechung der ganzen Einheit getrennt testen. |
| [Nachtragen](../../../Ryft/Features/Activities/AddActivityModel.swift) | Sport, Zeitraum, je nach Sport Distanz, Anstrengung und Notiz. Das Formular erlaubt bis zu 14 Tage rückwirkend. | Erst mit geklärter Speicherung und sichtbarem Status freigeben. Die 14 Tage sind eine App-Regel. |
| [Aufzeichnen](../../../Ryft/DirectionLive/DirectionLiveRecording.swift) | Timer, Pause, Fortsetzen, Minimieren, optional GPS und Sperrbildschirmanzeige. Nur nach Freischaltung, mit passendem Konto und gültiger Einwilligung. | Eine laufende Anzeige sagt nichts über fortlaufende GPS-Messung aus. Nach einem Prozessabbruch ist die aktive Aufnahme auf diesem Weg nicht verlässlich wiederherstellbar. |
| [Speichern](../../../Ryft/Activities/ActivityStore.swift) | Der Recorder sichert beim Abschluss lokal Zeit und ggf. Messsummen. Die Positionsspur bleibt flüchtig. [ActivitiesAPI](../../../Ryft/Activities/ActivitiesAPI.swift) meldet im echten Client `publishesActivities = false`. Der [Uploader](../../../Ryft/Activities/ActivityUploader.swift) sendet daher keine solchen Einträge. | Für Nachträge und Aufnahmen fehlen Serverabgleich, garantierte Wiederherstellung auf einem anderen Gerät und eine bestätigte Belastung. Beide [Schalter](../../../Ryft/Environment/Seams.swift) sind standardmäßig aus. Einschalten allein reicht nicht. |
| [Apple Health](../../../Ryft/Health/HealthKitManager.swift) | Liest vorhandene Workouts mit Quelle und verfügbaren Messwerten. Laufen drinnen und draußen werden beim Import beide zu Laufen. Klettern und Flexibilität fallen im aktuellen Mapping unter Sonstiges. | Vor dem Nachtragen vorhandene Einheiten zeigen. Genauere Bezeichnungen erhalten, wenn die Quelle sie eindeutig liefert. Keine Unterart erraten. |
| [Garmin direkt](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/backend/cmd/ingest/garmin.go#L20-L31) | Die Plattform hält direkte Aktivitätslieferungen zurück. Der Schalter zur Verarbeitung gilt für Schlaf und HRV. | Garmin-Workouts über Apple Health sind ein eigener Weg, sofern sie dort vorliegen. Eine direkte Verbindung allein garantiert keinen Trainingseintrag. |

### Was „Starten“ bei den 23 Einträgen bedeutet

Der [Katalog](../../../Ryft/Activities/Sport.swift) enthält **1 Kraftablauf, 9 optionale GPS-Profile und 13 reine Timer** einschließlich Sonstiges. Das beschreibt die im Code vorgesehenen Wege bei Freischaltung. Der [Recorder](../../../Ryft/Activities/Recording/ActivityRouteRecorder.swift) schaltet Auto-Pause, Barometer und Schrittzähler ausdrücklich aus. Der [Live-Bildschirm](../../../Ryft/DirectionLive/DirectionRecordingPage+Recorder.swift) erhält keine Live-Herzfrequenz.

| Sportarten im Katalog | Heute im Aufnahmeweg | Empfohlener Standard |
| --- | --- | --- |
| Krafttraining | Eigener Satz-Logger | **In RYFT starten.** Uhr darf parallel Puls liefern. |
| Gehen, Laufen | GPS oder Zeit | **Erster GPS-Pilot.** Dauer, Distanz und Durchschnittstempo, ohne Standort wahlweise nur Zeit. |
| Wandern, Trailrunning | GPS oder Zeit | Danach freigeben, wenn lange Strecken, Höhenwerte, Akku und Signalverlust getestet sind. |
| Radfahren, MTB, Gravel | GPS oder Zeit | Geschwindigkeit in km/h. Für Leistung und Trittfrequenz Messgerät bevorzugen. Keine Schätzung aus Handytempo. |
| Ski alpin, Skitour | GPS oder Zeit | **Import oder Nachtrag.** Lift, Abfahrt und Aufstieg haben unterschiedliche Bedeutung. Gesamtdistanz allein ist missverständlich. |
| Yoga, Pilates, Mobility | Zeit | **Einfacher Timer.** Dauer und optionale Anstrengung, keine Standortabfrage. |
| HIIT | Zeit | Timer anbieten. Ein späterer Intervallmodus mit Arbeitszeit, Pause und Runden schafft eigenen Nutzen. |
| Laufband, Indoor-Rad, Rudern | Zeit | Gerät oder Uhr bevorzugen. Alternativ Timer und danach Gerätedistanz ergänzen. Indoor-Rudern und Rudern auf dem Wasser getrennt anbieten. |
| Schwimmen | Zeit | Uhr oder Nachtrag mit Dauer und optionalen Metern. Becken und Freiwasser unterscheiden. Keine Bahnen aus einem Timer ableiten. |
| Fußball, Tennis, Padel, Klettern | Zeit | Import oder schneller Nachtrag. Timer als zweite Wahl. Kein GPS-Versprechen für Spielfeld oder Halle. |
| Sonstiges | Zeit | Nachtrag mit optionaler Bezeichnung. Keine sportartspezifischen Werte erfinden. |

**Wichtigster GPS-Blocker.** Beim Sperren oder App-Wechsel fehlt der Hintergrundmodus für Standort in der [Info.plist](../../../Ryft/Info.plist). Die [Standortquelle](../../../Ryft/Activities/Recording/ActivityCoreLocationSource.swift) meldet dann eine Unterbrechung, der Recorder pausiert. Das Minimieren innerhalb von RYFT ist ein anderer Fall. Eine dauerhafte Route würde ich separat entscheiden. Für den ersten Pilot reichen Messsummen.

## So würde ich den Einstieg umbauen

1. **Jetzt starten** zeigt zuerst eine laufende Einheit zum Fortsetzen, sonst den Tagesplan und zuletzt verwendete Sportarten. Jede Zeile benennt die Leistung vor dem Tippen, etwa „Kraft · Sätze“, „Laufen · GPS oder Zeit“ oder „Yoga · Timer“. Die [heutigen Schnellstarts](../../../Ryft/Direction/Screens/Workout/DirectionWorkoutSheets.swift) neben Kraft sind fest auf Laufen, Gehen und Mobility gesetzt.
2. **Nachtragen** beginnt am gewählten Tag. Liegt dort ein passendes Workout, kann man es öffnen und die Anstrengung ergänzen. Bei einem neuen Eintrag reichen Sport, Start und Dauer. Distanz ist optional und nur bei passenden Sportarten sichtbar. Auch nach einem Laufband-Timer sollte die Distanz vom Display ergänzbar sein. Der aktuelle Editor sperrt Messfelder bei aufgezeichneten Einheiten.
3. **Von der Uhr übernommen** erscheint im selben Verlauf mit Quelle. Bei einer verspäteten Lieferung bleiben Notizen und Anstrengung erhalten. Bei unklarer Zuordnung darf der Nutzer die Einträge getrennt lassen. Niemand muss zum Import einen zweiten Timer starten.

Heute kann die [Auswahl](../../../Ryft/DirectionLive/DirectionLiveRoot.swift) bei erlaubtem Nachtrag und gesperrter Aufnahme auch aus dem Startkontext ein Formular öffnen. Für reine Nachträge sollte der Button schon vorher „Nachtragen“ heißen. Auf der Abschlussseite „Auf diesem iPhone“, „Wartet auf Synchronisierung“ und „Synchronisiert“ getrennt anzeigen. Die Belastung erst nach bestätigter Auswertung zeigen. Der [aktuelle Hilfetext](../../../Ryft/DirectionLive/DirectionLiveActivity.swift) zur Anstrengung greift dem Vertrag für Aktivitäten voraus.

## Welche Sportarten zuerst ergänzen?

Die [fünf Filter](../../../Ryft/DirectionLive/DirectionLiveTrainCatalog.swift) erfassen 11 der 23 Einträge. Zwölf landen zusammen unter weiteren Aktivitäten. Suche, Synonyme und zuletzt verwendete Sportarten gibt es bereits. Ich würde die restlichen Treffer nach Indoor-Cardio, Beweglichkeit und Kursen, Ball- und Rückschlagsport, Wasser, Berg- und Wintersport gruppieren. Die folgenden Prioritäten beruhen auf vorhandenem Datenfluss und Nutzen, nicht auf Nutzungszahlen.

| Reihenfolge | Erweiterung | Kleinster sinnvoller Umfang |
| --- | --- | --- |
| 1 | Crosstrainer, Treppensteiger, Core, Cool-down, Langlauf und Snowboard | [Der Health-Import kennt diese Typen](../../../Ryft/Features/Strain/StrainComponents.swift). Einheitliche deutsche und englische Namen in Auswahl, Import und Verlauf. Erste vier mit Timer, Wintersport vorrangig als Nachtrag. |
| 2 | Funktionelles Training, Zirkel, Spinning, Bouldern, Beckenschwimmen und Freiwasser | Suchbegriffe und passende Varianten anbieten. Spinning kann auf Indoor-Rad verweisen. Varianten nur getrennt speichern, wenn App und Plattform sie erhalten können. |
| 3 | Badminton, Squash, Basketball, Volleyball, Handball, Tanz, Boxen und Kampfsport | Zunächst Nachtrag und Import. Die Reihenfolge mit Beta-Feedback prüfen. Spezialwerte wie Punkte, Schläge oder Klettergrade bleiben außerhalb des ersten Umfangs. |

Ein **Trainingsformat** wie Intervalle ist gesondert von der Sportart zu behandeln. Ein Intervalllauf bleibt ein Lauf. Das verhindert beispielsweise, dass eine von der Uhr übernommene Laufeinheit und ein HIIT-Timer als zwei Trainings gewertet werden müssen.

## Was vor der Freigabe nachzuweisen ist

| Stufe | Abnahme am Beispiel |
| --- | --- |
| 1 · Verlauf und Speicherung | 45 Minuten Padel offline nachtragen, App neu öffnen, wieder verbinden und zweimal synchronisieren. Genau eine Einheit in Heute und Training. Bearbeiten, Löschen, Kontowechsel und Widerruf prüfen. Ein alter lokaler Eintrag geht nur mit geklärter Berechtigung an den Server. |
| 2 · Timer | Yoga ohne Sensorfreigaben starten, sperren, pausieren, fortsetzen und beenden. Nach Prozessabbruch eine sichere Wiederaufnahme oder einen klar markierten Teilstand anbieten. Keine erfundene Distanz, Herzfrequenz oder Belastung. |
| 3 · GPS | Mit echtem iPhone auf bekannter Strecke starten, 20 Minuten bei gesperrtem Display gehen, App wechseln, Signal verlieren und zurückkehren. Dauer, Abweichung und Akku protokollieren. Keine Verbindungslinie über Messlücken. Bei verweigertem Standort bewusst nur Zeit erfassen. |
| 4 · Mehrere Quellen | RYFT-Lauf und späteres Watch-Workout einmal zählen. Direkt anschließendes Krafttraining getrennt lassen. Auch umgekehrte Reihenfolge, Löschung einer Quelle und Tageswechsel prüfen. Diese Prüfung gilt vor jeder Freigabe mit Import. |

Die Plattform hat bereits zwei verschiedene Regeln. Bei [Workouts verschiedener Quellen](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L4831-L4834) gilt für gleiche Aktivität oder Sonstiges mindestens 80 % Überlappung der kürzeren Dauer. Bei [Kraft-Sessions](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L6614-L6620) genügt bei geeigneten HealthKit-Typen die Hälfte der Session. Für einen RYFT-Nachtrag oder Timer ist keine dieser Regeln automatisch vereinbart. Auch die [Anstrengung eines Workouts](https://github.com/timkrebs/ryft-platform/blob/f1159d26c2640ff48ec096e1dad6fde186a0c366/docs/API.md#L7255-L7261) ist nur für bestehende Workouts geregelt.

**Nächster gemeinsamer Schritt** ist ein minimaler [Vertrag für Aktivitätszusammenfassungen](../../API_REQUESTS.md#activity-summaries-open-2026-12-28) mit Beispielen für Nachtrag, Timer und spätere Uhrendaten. Die App kann parallel den Einstieg und die Wiederaufnahme mit Testdaten prüfen. Eine Freigabe setzt die offenen [Geräteprüfungen](../2026-12-24-direction-training/ABNAHME.csv) voraus.
