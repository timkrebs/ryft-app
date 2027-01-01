# Plattformauftrag · Gemeinsam aktiv in RYFT

**Beginne mit G0, dem Vertrag für Freundschaften und gemeinsame Runden.** Liefere einen PR gegen den aktuellen Plattform-Hauptzweig mit API-Dokumentation, Beispieldaten, Go-Modellen und ausführbaren Vertragstests. Gib den Vertrag früh zur Prüfung an die App zurück. Implementiere G1 bis G4 anschließend in getrennt prüfbaren Schritten.

Der [Auftrag für P1 und P2](../2026-12-28-training-delivery/Plattformauftrag.md) bleibt bestehen. [P1 #526](https://github.com/timkrebs/ryft-platform/pull/526) definiert persönliche Aufzeichnungen. [App #401](https://github.com/timkrebs/ryft-app/pull/401) bereitet deren Transport vor. Beide waren am 01.01.2027 noch offen. Prüfe den aktuellen Stand im Plattform-Repository vor Beginn. G0, Freundschaften und die Tests der Zeitberechnung lassen sich parallel entwickeln. Die echte Verknüpfung eines Beitrags mit seiner Aktivität braucht die Eigentumsprüfung, Revisionen, Löschung und Einwilligung aus P2.

Arbeite ausschließlich im Plattform-Repository nach den dortigen Regeln mit synthetischen Konten und isolierter Datenbank. Keine produktive Migration, Änderung der Pilotlisten, GPS-Freigaben, Veröffentlichung von Links, Freischaltung oder Merge im Rahmen dieses Auftrags.

## G0 · Was die App zuerst braucht

1. Beschreibe in `docs/API.md` samt Änderungsprotokoll die Operationen aus der Tabelle. Lege Namen, Typen, Autorisierung, Statuscodes, Fehler, Versionsgrenzen und Wiederholung nach verlorener Antwort fest. Halte den geschlossenen persönlichen Schreibvertrag aus P1 unverändert. Verknüpfe Runde und eigene gespeicherte Aktivität separat.
2. Liefere vollständige, maschinenlesbare JSON-Beispiele für Erfolg und Fehler jeder Operation, Zeitschema mit ganzen UTC-Sekunden, Ablauf und Versionen sowie den Swift-Spiegel für die App-Tests. Gib an, welche Teile ausschließlich als Vertrag verfügbar sind.
3. Definiere die deaktivierte Voreinstellung in der Remote-Konfiguration und eine getrennte Rücknahme für neue Runden und Beitritte. Dokumentiere Voraussetzungen für Freigabe, Datenverarbeitung und Löschung. Nenne die erforderlichen Einwilligungen und offenen Entscheidungen vor einem Pilot.
4. Stimme einen eigenen Einladungspfad unter der RYFT-Domain, AASA und die Behandlung nach Anmeldung ab. Solange die Zuordnung fehlt, bleiben App-Verknüpfungen deaktiviert. Konfiguriere keine iOS-Capabilities.

| Bereich | Benötigte Operationen und Antworten |
| --- | --- |
| Freundschaften | Anfragen senden, annehmen, ablehnen, Freundschaften auflisten, entfernen und sperren. Nur berechtigte Kontakte und deren erlaubte Aktionen liefern. |
| Runden | Vorbereiten, starten, Ist-Stand lesen und Ende bestätigen. Rolle, Status, Revision, bestätigte Zeitpunkte, laufende Fristen und Aktualität für den Aufrufer liefern. |
| Einladungen | Direkt adressieren oder widerrufbaren, rundenbezogenen Link für QR-Code und Teilen erzeugen. Anfragen auflisten, annehmen, ablehnen und Beitritt quittieren. |
| Teilnahme | Eigene Teilnahme bestätigen oder verlassen, Status ändern, persönlichen Beitrag mit der Runde verknüpfen, ausstehenden Abgleich sichtbar machen. |
| Ergebnisse | Private Karte lesen, Titel und Notiz versioniert ändern, eigenen Punktestand und Abzeichen lesen. Export, Löschung und Sperrung berücksichtigen. |

## G1 · Wer beitreten kann

- Eine Freundschaft entsteht durch gegenseitige Bestätigung. Nur der eingeladene Freund darf die direkte Einladung selbst annehmen. Fremde Konten, alte Sitzungen und widerrufene Einladungen abweisen.
- Link und QR-Code erlauben ausschließlich eine Anfrage für diese Runde. Auch ein weitergeleiteter Link und ein Freund über diesen Weg warten auf Bestätigung des Einladenden. Der erste App-Ablauf lässt den Gastgeber einladen. Eine Bestätigung erzeugt keine Freundschaft.
- Vor der Freigabe keine Liste der Beteiligten, Aktivitätsdetails oder Statusdaten liefern. Einladungen zeitlich begrenzen und widerrufbar machen. Einladungswerte, Namen und private Inhalte gehören weder in Diagnoseprotokolle noch in Analysen. Wiederholungen und missbräuchliche Anfragen begrenzen.
- Beitritt vor Start oder während der aktiven Runde nur online. Die erste Bestätigung je Konto und Runde ist verbindlich, auch bei parallelen Geräten. Sperren bei jedem Lese- und Schreibzugriff prüfen.

## G2 · Aufzeichnung und Verbindungsabbrüche

Jede Person wählt selbst eine verfügbare Timer- oder GPS-Sportart. Sportarten dürfen verschieden sein. Kein Satztraining, manueller Nachtrag oder importiertes Training. Nach Online-Zusage müssen Geräte unabhängig starten, pausieren, fortsetzen und speichern können. Keine Standortprüfung für Gruppen. Keine Übertragung von Koordinaten, Route, Tempo, Gesundheitswerten oder persönlichen Trainingsnotizen an andere.

Teile nur den Aktivitätsstatus und gemeinsamen Fortschritt. Vorschlag für die erste Version sind Statusänderungen, regelmäßige Abfragen bei offener Ansicht und ein vollständiger Abgleich nach Wiederverbindung. Fehlende Aktualität kennzeichnen. Bei fehlendem Gastgeberstatus weitere Beitritte vorsorglich sperren. Ein Funkloch erzeugt keine Pause.

Das bestätigte Gastgeberende begrenzt nur die Gruppenzeit. Andere können privat weiterlaufen. Die Endmeldung ist vom persönlichen Beitrag unabhängig und muss auch beim Verwerfen der eigenen Aufzeichnung wiederholbar sein. Bei verspätetem Ende gilt die tatsächliche Endzeit. Veraltete Ereignisse dürfen eine geschlossene Runde weder öffnen noch verlängern.

| Ereignis | Erwartung |
| --- | --- |
| 24 Stunden nach Start fehlt das Ende | Live-Runde schließen, Beitritte sperren, Abschluss ausstehend anzeigen. Keine Gutschrift auf Basis des automatischen Endes. |
| In den anschließenden sieben Tagen trifft ein belegtes Ende ein | Nur rechtzeitig übermittelte Beiträge bis zum tatsächlichen Ende auswerten. |
| Kein Ende innerhalb dieser Wartefrist | Endgültig nur persönliche Einträge behalten. Keine Karte und keine Punkte. |
| Persönlicher Beitrag trifft ein | Eigene Frist von sieben Tagen ab tatsächlichem Gastgeberende. Ersten Eingang merken, auch wenn die Endmeldung noch fehlt. Nach Fristablauf bleibt die Aktivität privat. |

Vorschlag für beide Grenzen sind inklusive 168 Stunden ab dem jeweiligen Ereignis in UTC. Prüfe jeweils die Sekunde davor, darauf und danach. Verarbeitung im Hintergrund, Sommerzeit, Wiederholung und verspätete Endbestätigung verschieben die Fristen nicht.

## G3 · Berechnung und Gutschrift

Validiere eigenen P2-Datensatz, aktuelle Revision und Mitgliedschaft. Bilde je Konto die aktiven Intervalle aus Beginn, Ende und belegten Pausen. Kläre unbekannte Pausen im Vertrag, ohne Aktivzeit zu erfinden. Begrenze auf bestätigten Beitritt, Gruppenstart und tatsächliches Gastgeberende. Verwende halboffene Intervalle. Schneide die eigene Aktivzeit mit der Vereinigung aller anderen Aktivzeiten. So zählt jede Sekunde höchstens einmal.

Ab einer gemeinsamen Sekunde gehört die Person auf die Karte. Ab 600 Sekunden erhält sie einen Freundschaftspunkt pro Runde, unabhängig von Leistung und Gruppengröße. Über alle Runden gelten die Schwellen 1, 5, 10, 25, 50 und 100. Punkte sind unabhängig von XP. Gutschrift, Zähler und Abzeichen atomar schreiben. Gleichzeitige Geräte, Wiederholungen und verspätete Beiträge dürfen nichts doppelt vergeben.

## G4 · Karte und Datenlebenszyklus

Nur tatsächlich gemeinsam Aktive sehen die Karte. Nur der Gastgeber bearbeitet Titel und Notiz. Bei Konflikten aktuelle Fassung liefern. Persönliche Notizen bleiben separat. Die App erstellt die freiwillige externe Vorschau ohne Namen, Gruppentexte, Fotos, Standort, Route oder individuelle Werte. Keine öffentliche Karte anlegen.

Beim Löschen einer gewerteten Aktivität die Person aus der Karte entfernen. Alle behalten bestehende Punkte und Abzeichen, auch bei einer Zweiergruppe. Alte Geräte dürfen die Teilnahme nicht wiederherstellen. Vorschlag für die Restkarte ist, den Zugriff der löschenden Person zu entziehen und beim Entfernen des Gastgebers dessen Texte zu löschen. Definiere separat Kontolöschung, Widerruf, Blockierung, Aufbewahrung und Export einschließlich der Daten anderer Personen.

## Abnahme und Rückgabe

- Gemeinsamer Testfall mit drei bestätigten Konten, Zeitangaben am selben Tag in derselben Zone. Tim läuft von 18:00 bis 18:30 Uhr. Lisa macht Yoga von 18:05 bis 18:35 Uhr mit Pause von 18:10 bis 18:15 Uhr. Max fährt von 18:22 bis 18:40 Uhr Rad. Tim beendet um 18:30 Uhr. Erwartet werden 20, 20 und 8 Minuten, Punkte 1, 1 und 0 sowie alle drei auf der Karte.
- Wiederhole mit Offline-Ende, vertauschter Zustellung, zweitem Gerät, parallelen Schreibversuchen und Löschung. Prüfe 0, 1, 599 und 600 gemeinsame Sekunden, fehlendes Ende, ungültige Zuordnungen, abgelaufenen Link, Kontowechsel, Sperren, getrennte private Fortsetzung und Freigabe ausschließlich für berechtigte Konten.
- Liefere pro Paket PR, geprüften Commit, Vertragsabschnitte, Fixtures, Testergebnisse und verbleibende Abhängigkeiten. Belege vor dem internen Pilot Migration und Rücknahme in einer isolierten Datenbank. Bei einer Rücknahme müssen der persönliche Verlauf, Abschluss laufender Runden, Nachreichungen, Export und Löschung weiter funktionieren.
