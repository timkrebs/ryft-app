# Mit Pli in die erste Woche

Dieser Debug-Pilot verbindet den Wochenplan mit „Heute“, den vorhandenen Figuren und dem ersten gemeinsamen Ritual. Die Demo speichert ausschließlich ihren eigenen Stand auf dem Simulator. Sie ruft keinen Begleiterdienst auf und sendet weder Aktivitäten noch Gesundheitsdaten. Der öffentliche Build und echte Sitzungen behalten ihren bisherigen Umfang.

## Ausprobieren

In einem abgemeldeten iPhone-Simulator das Schema Ryft in Debug starten. Unter „Arguments Passed On Launch“ diese Argumente eintragen.

```text
-demoMode YES -RyftTab today -RyftCompanionJourney -RyftJourneyOpen
```

Ohne das letzte Argument öffnet sich die Woche über den Eintrag bei „Dein Tag“. Den alten Schalter `-RyftCompanions` für die separate Level-9-Vorschau weglassen. Für eine unabhängige Testreihe kann `-RyftJourneyTestID` eine neue zufällige UUID erhalten. Die gleiche Kennung bei einem Neustart beibehalten.

1. Pli auf Level 1 kennenlernen, die Figur wechseln oder ohne Begleiter planen. Drei flexible Zieltage sind voreingestellt. Bei wenig verbleibenden Tagen gilt die gekürzte Woche bis Sonntag.
2. Aktivität bestätigen, zurücknehmen und wieder bestätigen. Das Wochenziel folgt der Korrektur. XP, Level und Form bleiben erhalten. Ein Haken erzeugt keinen Eintrag im Trainingsverlauf.
3. Unter „Demo steuern“ einen Tag weiterschalten. Ein bewusst gewählter Ruhetag zählt im flexiblen Plan einmal zusammen mit Bewegung. Im individuellen Plan braucht er einen eigenen Platz.
4. Eine Woche mit zwei Krafttrainings und einem Lauf für Montag planen. Tag für Tag weitergehen, bis die neue Woche aktiv ist. Nachträge bleiben sieben lokale Kalendertage in der Vorwoche möglich. Die Demo behält ihre anfängliche Zeitzone bei.
5. „Offline simulieren“ einschalten und einen offenen Tag bestätigen. Die Anzeige bleibt bis zur Bestätigung bei „Lokal vorgemerkt“. App beenden und neu starten. „Nächste Antwort verlieren“ einschalten, wieder online gehen und erneut starten. Der Tag erhält nur einmal Punkte.
6. Am See eine der beiden Möglichkeiten wählen. Noch einmal abspielen, die Ansicht verlassen und zurückkommen. Pli greift die letzte bestätigte Wahl auf. Nach zwei getrennten Besuchen mit derselben Wahl erscheint ein Hinweis auf „Heute“. Die Vorliebe gehört Pli. Die XP gehören der gemeinsamen Woche.
7. Textmodus, „Aus“ und eine Auszeit getrennt ausprobieren. Im Textmodus bleibt der Fortschritt sichtbar. „Aus“ lässt den Wochenplan weiterlaufen. Die Auszeit pausiert künftige Ziele. Verpasste Tage lösen keine Strafpunkte aus.

## Auf eine Berührung reagieren

In der Wochenansicht die rechte Hälfte der oberen Karte antippen. Die Figur blickt zum Berührungspunkt, verlagert ihr Gewicht und grüßt. Bei einem zweiten Tipp wechselt die Blickrichtung aus der laufenden Bewegung. Der Wechselknopf links und das Scrollen bleiben nutzbar. Die Begrüßung kostet keine Punkte und erzeugt weder einen Besuch noch eine Erinnerung.

| Figur | Geste |
| --- | --- |
| Pli | Neigt sich neugierig und winkt mit einer Hand. |
| Zip | Reagiert schnell und salutiert. |
| Loop | Federt zweimal und öffnet die Arme. |
| Bloc | Nickt und legt eine Hand an die Brust. |
| Moa | Öffnet langsam die Augen und führt die Hände zusammen. |
| Pip | Winkt kurz und zwinkert. |

Die Bewegung läuft auf den vorhandenen gezeichneten Körpern. Sie ist nur in der Wochenansicht der Demo aktiv. Die sechs Tagesszenen auf „Heute“ bleiben davon unabhängig, insbesondere Plis ursprünglicher Hampelmann. „Bewegung reduzieren“, VoiceOver, eine überlagerte Seite und ein inaktives Fenster halten die Darstellung an. Alle Aktionen für die Woche sind auch ohne die Geste erreichbar.

Für eine lokale Bewegungsprobe vor dem Simulatortest einen leeren Marker anlegen. Der Test `JourneyTests/renderCompanionGreetings` zeichnet sechs Sekunden mit 25 Bildern pro Sekunde nach `build/JourneyShots/RYFT-Companions.gif`. Die hellgrünen Punkte markieren die simulierten Berührungen. Die Bilddateien bleiben außerhalb der Versionsverwaltung.

```sh
mkdir -p build/JourneyShots
touch build/JourneyShots/render-greetings
```

## Grenzen und Übergabe

- [Offene Plattformanforderungen](../../API_REQUESTS.md) und [Abnahmeliste](../2026-12-27-weekly-focus/Abnahme.csv). Nur die Plattform darf später Kontoauswahl, Rechte, XP und das einmalige Ausspielen von Aufstiegen bestätigen. Die Demo-Datei darf bei einer Anmeldung nie migriert werden.
- `JourneyTests` prüft die fachlichen Fälle mit synthetischen Daten. Ein logischer Import und ein zweiter Absender sind dort Eingaben der Simulation. Der Simulator testet keine echte Garmin-Lieferung, keinen Provider-Login und keinen zweiten Server-Client.
- `JourneyPilotUITests` prüft den Weg von der ersten Woche über den See bis zum erneuten Start. Die lokale Simulation ist kein Nachweis für Uploads, Mehrgerätebetrieb oder echte Verbindungsabbrüche.
- Für den nächsten Schritt müssen Beispielantworten im Plattformvertrag vorliegen. Danach die App über die vorhandenen Clients und Konto-Prüfungen anbinden. Vor dem Pilotstart mit zwei Testkonten und zwei Geräten die Wiederholung, den Widerruf, Export und die Löschung verifizieren.
- Die übrigen Orte, das Album, die Verwaltung der Gewohnheiten und die individuellen Rituale für alle sechs Figuren gehören zu den Folgephasen.
