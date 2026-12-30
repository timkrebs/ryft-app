# Interne Beta · Prüflauf für den nächsten App-Build

[Gerätestand](../2026-12-29-testflight-gps-acceptance/README.md) · [Plattformauftrag aus #350](../2026-12-29-platform-pilot-handoff/README.md) · [API-Bedarf](../../API_REQUESTS.md#diary-and-water-write-availability-open-2026-12-29)

Die Änderungen betreffen den nächsten App-Build. TestFlight 1.1.0 (20261229.075641) enthält sie noch nicht. Den bisherigen Gerätebericht unverändert lassen. Für jeden neuen Lauf Commit, Build, Gerätemodell, iOS, Sprache und Ergebnis pro Fall protokollieren. Nur synthetische Testdaten verwenden. Keine IDs, Ortsdaten oder Gesundheitswerte im Bericht.

## Was die App selbst absichert

- Bei der bekannten Fassung `2026-12-17` in der Konfiguration oder in der bestätigten Zustimmung pausieren Tagebuch- und Wasserschreibvorgänge. Auch nach einem Netzwechsel darf derselbe Versuch nicht am Schutz vorbeikommen. Die Meldung fordert keine wiederholte Zustimmung an.
- Diese Prüfung kann nur sperren. Jede andere Fassung unterliegt weiter den bisherigen Konto-, Einwilligungs-, Aktualitäts- und Serverprüfungen. Vor Freigabe einer neuen Fassung die beiden Zwecke separat mit dem Plattform-Builder abgleichen. Eine Fassung nur für Wasser genügt für das Tagebuch nicht.
- Neue lokal angelegte Aktivitäten merken sich beim Speichern, ob der Client den Upload unterstützt. Bei älteren Datensätzen ohne dieses Merkmal bleiben bisher ungesendete, unbestätigte Aktivitäten ebenfalls lokal. Bearbeiten, Neustart, ein neuer Client und „Zuerst senden“ geben sie nicht zum Versand frei. Bestätigte oder möglicherweise schon versandte Einträge behalten ihre bisherige Abgleich- und Löschlogik. Eine spätere Übernahme braucht einen eigenen, ausdrücklichen Schritt.
- Ein Gerätespeicher ist kein Backup. Abmeldung mit lokaler Löschung, Kontolöschung und eine entfernte App können lokale Einträge entfernen. Die Warnung vor Verlust muss bei verbleibenden lokalen Daten erhalten bleiben.

## Abnahme auf dem nächsten internen Build

| Fall | Vorgehen | Erwartung |
| --- | --- | --- |
| 01 · Zugang | Mit dem Pilotkonto „Heute“ und Schnell-Log in DE und EN öffnen. Bei fehlendem Einzelzugriff erneut prüfen. | Nur die zugewiesenen Zugänge erscheinen. Die Suche und Wasserübersicht versprechen im Lesemodus keine Buchung. |
| 02 · Tagebuch | Suche, Produktdetail und manuelle Barcode-Eingabe öffnen. Bei einem vorhandenen Eintrag die Detailansicht öffnen. | Verfügbarkeit vor dem Speichern erklärt. Keine neue Mahlzeit, kein künstlicher Erfolg. Bestehende Einträge bleiben lesbar. Löschen behält seinen eigenen Bestätigungsweg. |
| 03 · Wasser | Wasser über „Heute“ und Schnell-Log öffnen. Eine ältere Schnellaktion nach Konfigurationswechsel auslösen. | Tageswert bleibt lesbar. Kein neues Getränk, kein HealthKit-Schreibauftrag, kein doppelter Zähler. |
| 04 · Ausstehender Entwurf | Mit synthetischem Entwurf offline starten, dann bei gesperrtem Zweck verbinden und erneut starten. | Entwurf bleibt lokal sichtbar. Kein automatischer Versand. Gezieltes Verwerfen mit Bestätigung bleibt möglich. |
| 05 · Manuell | Eine Testaktivität anlegen, bearbeiten, App neu starten und lokal löschen. | Hinweis vor dem Speichern, genau ein lokaler Eintrag, keine angekündigte Belastungsberechnung. Löschen hinterlässt keinen Uploadauftrag. |
| 06 · Aufzeichnung | Timer ohne GPS starten, pausieren, fortsetzen und speichern. Separat aus einem gesicherten Zwischenstand fortsetzen. | Hinweis beim Abschluss, ein lokaler Eintrag pro Aufnahme. Kein Upload und keine erfundene Strecke. |
| 07 · Konto und Rücknahme | Nur mit freigegebenem Kontrollkonto und ohne ungesicherte Daten wechseln. Eine verspätete Antwort des Pilotkontos und eine Sperre in Staging simulieren. | Keine übernommenen Daten oder Berechtigungen. Ein ausstehendes Aus schließt den Zugriff sofort. |
| 08 · Plattform | Nach dokumentiertem Vertrag, synthetischem Staging-Nachweis und Owner-Freigabe die Wiederholungs- und Konfliktfälle aus #350 wiederholen. | Jede Buchung wirkt genau einmal. Alte lokale Aktivitäten bleiben ohne ausdrückliche Übernahme lokal. |

## Freigabegrenze

Diese Liste ergänzt die bestehende Gerätematrix. Sie ersetzt weder den echten Kamera- und GPS-Test bei gesperrtem Display noch HealthKit über den Tageswechsel, Push, Provider-Anmeldung, Zweitkonto oder den Test auf iOS 18.6. Vor dem nächsten allgemeinen Rollout der Flags zuerst den Schutz der vier Pilotlisten umsetzen. Bei fremdem Zugriff, Datenverlust oder Doppelbuchung die betroffene Freigabe stoppen und den Fall mit synthetischen Daten reproduzieren.
