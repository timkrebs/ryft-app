# Interne Beta · Geräteprüfung vom 29. Dezember 2026

**1.1.0 (20261229.075641) · [a61536b4](https://github.com/timkrebs/ryft-app/commit/a61536b4c52c0ca465cd870fff30a97c201dba12) · Keine Freigabe für die öffentliche Beta**

Der [interne TestFlight-Lauf](https://github.com/timkrebs/ryft-app/actions/runs/52476986639) prüfte die signierte App und verteilte den Build. Das iPhone 16 Pro mit iOS 27.2.1 meldete diese Version vor und nach den Testläufen. Sie enthält #333 sowie die Ernährungsänderungen #330, #331 und #329. Die spätere Wiederherstellung unterbrochener Aufzeichnungen aus #334 ist nicht enthalten. Die [Ergebnisse des Vorgängers 20261229.062118](https://github.com/timkrebs/ryft-app/blob/b9460b05fede2c4155d7adcd881db20f2f6dbe1b/docs/work/2026-12-29-testflight-gps-acceptance/README.md) bleiben separat.

Die [Abnahmeliste](Abnahme.csv) umfasst die 28 Fälle aus dem [Beta-Prüfplan](../2026-12-25-beta19-reliability/README.md). „Blockiert“ bedeutet, dass ein notwendiger Zugang oder eine Funktion in diesem Testkonto fehlt. „Teilnachweis“ bedeutet, dass Schritte am Kandidaten belegt sind, aber weitere Kriterien fehlen. „Offen“ bezeichnet Fälle ohne ausreichenden Gerätenachweis.

| Priorität | Blockiert | Teilnachweis | Offen | Vollständig abgenommen |
| --- | ---: | ---: | ---: | ---: |
| P0 | 2 | 4 | 7 | 0 |
| P1 | 6 | 4 | 5 | 0 |
| Gesamt | 8 | 8 | 12 | 0 |

## Geräteergebnisse

Ein lokaler, separat signierter XCUITest-Runner hat die installierte TestFlight-App per Bundle-ID bedient. Es gab keine Demo- oder Freigabeparameter. Die Sprach- und Schriftvarianten galten jeweils nur für den App-Start. Sensible Inhalte, Bildschirmaufnahmen und Protokolle des Geräts sind nicht Teil dieser Übergabe.

| Bereich | Beobachtung |
| --- | --- |
| Start und Navigation | Alle vier Tabs ließen sich auswählen. Nach dem Wechsel zum Home-Bildschirm und zurück war „Heute“ weiterhin ausgewählt. Wiederholte Starts gelangen. Bei einzelnen Starts waren die Tasten während des Aufbaus bereits im UI-Baum, aber noch nicht antippbar. |
| Training | Über Minuten und Kalender die Woche geöffnet, einen Tag angetippt und beide Ansichten geschlossen. Mit großer Schrift war Scrollen nötig. Dieser Durchlauf gelang auf Deutsch und Englisch. Die Belastungsansicht ließ sich bei normaler Schrift öffnen und schließen. Mit großer Schrift erreichte der Test die Belastung nach drei Wischgesten auf Englisch und vier auf Deutsch. Der Rückweg funktionierte in beiden Fällen. |
| Bedienbarkeit | In beiden Sprachen meldete der Test beschriftete Tabs und eine beschriftete Plus-Schaltfläche mit Rahmen von mindestens 44 × 44 pt. VoiceOver war aus. Gesprochene Ausgabe, reduzierte Bewegung und das kleine Display auf iOS 18.6 bleiben offen. |
| Profil | Profil und Einstellungen geöffnet. Die Suche nach „Datenschutz“ zeigte den passenden Treffer. Nach dem Leeren war er verschwunden. Der Zugang zu Mitteilungen war vorhanden. Unter Geräte waren Apple Health, Synchronisierung und Hinzufügen auffindbar. Kein Sync erzwungen und keine Berechtigungen verändert. |
| Journal und Gesundheit | Journal aus dem Plus-Menü geöffnet. Bei unveränderter Eingabe war Speichern deaktiviert. In Gesundheit wurde ein Wochentag angetippt und „Heute“ erneut geöffnet. Keine Gesundheitswerte überprüft. |
| Begleiter | Kein Begleiterzugang im Profil gefunden. Die [Profilaktion](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Direction/Screens/Profile/DirectionProfile.swift#L160-L165) ist nur in Debug verfügbar. XP und Sammlung sind nicht abgenommen. |

Xcode meldete 23 erfolgreich abgeschlossene UI-Läufe. Ein erster Initialisierungsversuch scheiterte vor dem Start der App an der lokalen iOS-Authentifizierung. Der erneute Versuch gelang. Im Flugmodus blockierte iOS den Start des separaten Runners wegen der Zertifikatsprüfung. Beide Fehlversuche betrafen die Testumgebung. Die Läufe enthalten Wiederholungen, Sprachvarianten und die Rückkehr zum Ausgangszustand. Bei fehlenden Aktionen beendete der Runner den jeweiligen Pfad ohne Eingabe. Ein erfolgreicher Xcode-Lauf belegt daher nicht jedes Prüfkriterium.

### Flugmodus und Rückkehr ins Netz

1. **Offline.** Bei aktivem Flugmodus und ausgeschaltetem WLAN wurde der laufende TestFlight-Prozess über USB beendet und RYFT direkt neu gestartet. Der Tester bestätigte auf Deutsch, dass sich Heute, Gesundheit und Training öffnen ließen und der Offline-Hinweis sichtbar war.
2. **Wieder online.** Der UI-Test aktivierte die laufende App ohne Neustart. Heute → Gesundheit → Training → Heute gelang. Die Wochenansichten, das Briefing, der Verlauf und die Trainingseinstiege waren erreichbar. Auf Heute enthielt die Statusanzeige zu Beginn und am Ende „synchronisiert“ und keinen Offline-Hinweis.
3. **Grenze des Nachweises.** Start, Navigation und Statuswechsel gelangen. Die Anzeige allein bestätigt keinen Datentransfer. Für die vollständige Abnahme fehlen ein kontrollierter Ausgangsstand, der Vergleich von Daten und Alter vor und nach der Verbindung sowie ein Lauf ohne gespeicherten Tag. Es wurden keine Offline-Eingaben vorgenommen.

## Warum die Schnellzugriffe fehlen

Im internen Build 1.1.0 (20261229.075641) war der Befund nach mehreren Starts, einem Wechsel zum Home-Bildschirm sowie auf Deutsch und Englisch gleich. Training starten und Journal erschienen im Plus-Menü. Die drei untersuchten Aktionen fehlten auch außerhalb dieses Menüs. Die Plus-Schaltfläche in der Tab-Leiste ist der Schnellzugriff und sagt nichts über ein kostenpflichtiges Abo aus.

| Aktion | Befund auf dem iPhone | Voraussetzung im App-Code |
| --- | --- | --- |
| Barcode | Im Menü fehlen Barcode und Mahlzeit. Ernährung zeigt „Coming soon“. Dort fehlen auch die Schaltflächen für Scan und manuelle Eingabe. | Der [Zugang zum Tagebuch](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Environment/Seams.swift#L323-L326) braucht `nutrition.diary_enabled` oder die bestätigte Freigabe `nutrition.enabled`. Die KI-Fotoerkennung ist für den Barcode nicht erforderlich. |
| Wasser | Im Menü fehlt Wasser. Die Ernährungsansicht hat weder Wasserkachel noch Tagesbilanz. | Zusätzlich zu `hydration.enabled` müssen [Konto, Verfügbarkeit und Schreibfreigabe](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Features/Hydration/HydrationStore.swift#L165-L183) passen. Die [App vergleicht auch den lokalen Tag](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/DirectionLive/DirectionLiveRoot.swift#L159-L166). |
| Aktivität nachtragen | Kein Eintrag im Plus-Menü und keine Option zum Nachtragen im Trainingsdialog. | [Tagesbereich und manuelle Aktivitäten](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/DirectionLive/DirectionLiveRoot.swift#L172-L176) müssen aktiv sein. Die App prüft `today.my_day` und `activities.manual`. Beim Nachtragen gilt außerdem ein Datumsfenster. |

Der auf dem Gerät identifizierte [„Coming soon“-Zustand](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Direction/Screens/DirectionAppShell.swift#L833-L843) belegt, dass die App zu diesem Zeitpunkt keinen Live-Zugang für Ernährung bereitstellte. Dadurch entfallen Barcode und Wasser im [Schnellzugriff](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Direction/Screens/QuickAdd/DirectionQuickAdd.swift#L88-L97). Das Konto, die Sitzungsprüfung und die Freigaben können diesen Zustand beeinflussen. Über den Kamerazugriff und die Scannerqualität lässt sich daraus nichts ableiten.

### Aufzeichnung und Synchronisierung

„Training starten“ öffnete die Krafttrainingsauswahl. Auch nach „Weitere Aktivitäten“ und Scrollen waren Gehen, Laufen, Radfahren und Mobilität nicht auffindbar. Die Suche und Krafttraining waren vorhanden. Damit war kein GPS-Start möglich. Es gibt keinen Befund zu Empfang, Genauigkeit oder Aufzeichnung bei Gerätesperre.

Die [Aufzeichnungsprüfung](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/DirectionLive/DirectionLiveRecording.swift#L110-L143) verlangt unter anderem die angezeigte und die neueste Freigabe für `activities.recording`, ein passendes aktives Konto, aktuelle Einwilligung, einen offenen Uploadzugang und keine konkurrierende Einheit. Ein aktiver Trainingsbereich allein genügt nicht. Der [Live-Client](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Activities/ActivitiesAPI.swift#L32-L42) weist die Veröffentlichung von Aktivitäten separat als nicht verfügbar aus. Freischalten allein würde deshalb keinen serverseitigen Verlauf nachweisen. Der [API-Bedarf](../../API_REQUESTS.md#activity-summaries-open-2026-12-28) ist bereits erfasst.

### Produktive Freigaben am 29. Dezember um 20:40 Uhr MEZ

Die lesende Abfrage von `GET /v1/admin/flags` war erfolgreich (HTTP 200). Die [Plattform](https://github.com/timkrebs/ryft-platform/blob/87ce6569e79ce978d0da37e375864e26a12cd974/backend/internal/flags/flags.go#L46-L76) verlangt einen aktiven Schlüssel und eine passende Verteilung oder explizite Kontofreigabe. Die [App](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Environment/Seams.swift#L264-L275) behandelt fehlende Aktivitätsschlüssel standardmäßig als ausgeschaltet.

| Bereich | Produktive Einstellung | Folge für den Test |
| --- | --- | --- |
| Heute und Training | `today.my_day` und `train.enabled` aktiv für 100 % | Beide Bereiche stehen grundsätzlich bereit. |
| Mahlzeit und Barcode | `nutrition.enabled` aktiv für 0 % ohne Kontofreigaben. `nutrition.diary_enabled` aus. | Beide Zugänge zum Tagebuch sind geschlossen. |
| Wasser | `hydration.enabled` aus | Zusätzlich zum fehlenden Tagebuch fehlt die Wasserfreigabe. |
| Aktivität nachtragen | `activities.manual` fehlt | Der aktivierte Tagesbereich reicht nicht aus. |
| GPS-Aufzeichnung | `activities.recording` fehlt | Der aktivierte Trainingsbereich reicht nicht aus. |

Diese Einstellungen erklären die fehlenden Zugänge bereits unabhängig vom Tarif. Die gerätespezifische Antwort von `GET /v1/config` und der lokale Zwischenspeicher wurden nicht ausgelesen. Für den [Konfigurationscache](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Environment/FeatureFlags.swift#L41-L42) gilt standardmäßig eine Frist von sechs Stunden. Es wurden keine Freigaben verändert.

### Gegenprobe und nächste Schritte

51 ausgewählte Tests in fünf Testsuiten auf einem separaten iPhone-16-Pro-Simulator mit iOS 27.2 bestanden. Ein temporärer Test renderte die deutsche Schnellzugriffsansicht in allen acht Kombinationen aus Mahlzeiten, Wasser und manuellem Nachtragen. Die Kacheln entsprachen bei allen acht Kombinationen den Eingaben. Mit allen drei Zugängen waren sie gleichzeitig sichtbar. Ohne alle drei blieb das am Gerät beobachtete Muster. Die weiteren Tests umfassten unter anderem manuelles Nachtragen ohne Aufzeichnungsrecht und die Rücknahme einer Freigabe. Diese Gegenprobe prüft die Anzeige mit Testdaten. Sie gibt keine Auskunft über eine konkrete Serverantwort.

1. **Plattform.** Vor einem Pilotversuch die benötigten Dienste und Schreibwege bestätigen. Nach Freigabe nur das Testkonto für die jeweiligen Funktionen zulassen. Fehlende Aktivitätsschlüssel zuvor mit dem Plattformteam klären.
2. **App.** Nach Aktualisierung die ausgewerteten Werte von `GET /v1/config` für das Testkonto samt Zeitpunkt prüfen und die Einstiege erneut testen. Falls sie fehlen, Kontobindung, Einwilligung, Schreibsperren, Tagesgrenze und laufende Einheit getrennt prüfen. Keine lokalen Overrides einsetzen.
3. **Abnahme.** Erst nach sichtbarem Einstieg echte Kamera, Wasserabgleich und [GPS im Freien](../2026-12-28-gps-background/README.md) testen. Für die spätere Synchronisierung von Aktivitäten wird zusätzlich der Plattformvertrag benötigt.
