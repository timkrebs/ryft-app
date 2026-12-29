# RYFT · Auftrag an den Plattform-Builder

**Ziel für die interne Beta** · Ein einziges Testkonto kann Mahlzeiten, Wasser und Aktivitätszusammenfassungen verlässlich speichern. Eine Wiederholung nach Netzverlust erzeugt keine zweite Buchung. Die übrigen Konten behalten ihren bisherigen Zugang.

**Bitte zuerst die vier Freigaben absichern.** Liefere getrennte, prüfbare PRs im Repository [ryft-platform](https://github.com/timkrebs/ryft-platform). Beginne parallel mit dem Aktivitätsvertrag und der Abstimmung der Einwilligungstexte. Dieser Auftrag umfasst Implementierung, synthetische Tests und Rolloutplanung. Eine Veröffentlichung neuer Texte, produktive Änderungen und die Ausweitung des Testkreises bleiben eigene Entscheidungen des Owners.

## Ausgangslage am 29. Dezember 2026

[App-PR #348](https://github.com/timkrebs/ryft-app/pull/348) ist gemergt. [Gerätebericht und Abnahmematrix](https://github.com/timkrebs/ryft-app/blob/c6c22b12993c275bf91aefecdfc547d69b5e78d3/docs/work/2026-12-29-testflight-gps-acceptance/README.md) betreffen TestFlight **1.1.0 (20261229.075641)**, Commit `a61536b4`. Plattformvergleich mit [main 87ce6569](https://github.com/timkrebs/ryft-platform/tree/87ce6569e79ce978d0da37e375864e26a12cd974). Vor Umsetzung Heads und Betriebszustand erneut vergleichen.

| Freigabe | Am Gerät belegt | Was noch fehlt |
| --- | --- | --- |
| `nutrition.diary_enabled` | Lebensmittelsuche und manuelle Barcode-Prüfung | Mahlzeit anlegen, ändern, löschen und Bilanz neu laden |
| `hydration.enabled` | Formular weist zu große Mengen ab | Wasser buchen, erneut senden und abgleichen |
| `activities.manual` | „Gehen“ zum Nachtragen geöffnet | Dauerhafte Speicherung und Verlauf auf einem zweiten Gerät |
| `activities.recording` | Timer ohne GPS pausiert, fortgesetzt und verworfen | Zusammenfassung speichern und mit HealthKit abgleichen |

Die vier Schlüssel hatten um 20:54 und 20:59 Uhr MEZ jeweils `enabled=true`, `rollout_pct=0` und dieselbe einzelne Konto-ID in `allow_user_ids`. Das Konto wurde zweimal eindeutig abgeglichen. Der Test hat keine Mahlzeit, kein Getränk und keine Aktivität auf den Server geschrieben. Die Schreibgrenzen folgen aus Konfiguration und Code. Der Kamerascan und der GPS-Außentest bleiben gesonderte Geräteprüfungen.

## 1 · Zuerst den Pilotzugang vor Überschreiben schützen

**Konflikt vor dem nächsten Lauf von `beta_flags.py --apply` lösen.** Auf [main](https://github.com/timkrebs/ryft-platform/blob/87ce6569e79ce978d0da37e375864e26a12cd974/scripts/beta_flags.py#L134-L158) setzt der Plan alle vier Schlüssel auf aus und leert die Listen. Im [Entwurf #431 bei 7ebff514](https://github.com/timkrebs/ryft-platform/blob/7ebff514ce4ce62c5a895d717b466b339c2e0221/scripts/beta_flags.py#L144-L169) würde ein Lauf bei erfüllter Bedingung Wasser auf **100 %** stellen. Die anderen drei bleiben im Zielzustand „aus“. Auch `train.import` wird dort separat berührt. Den Schutz auf beiden Entwicklungslinien prüfen und beim Zusammenführen erhalten.

1. **Allgemeines Beta-Skript.** Die vier Schlüssel separat verwalten. Bei gültigem Zustand keinen PUT planen. Fehlende Schlüssel bleiben gesperrt, deaktivierte bleiben aus. Eine Abweichung vom erwarteten Pilotkreis blockiert die Anwendung vor dem ersten Schreibzugriff. Nur Schlüssel, Anzahl und Fehlergrund ausgeben. Die vorhandene Ausgabe entfernter UUIDs auch in Vorschau und Verifikation bereinigen.
2. **Plattformschutz.** Für die Pilotphase die vier Schlüssel in `backend/internal/flags/flags.go` über `AllowListOnly` absichern. Mit `backend/cmd/api/config.go` und den Store-Tests belegen, dass die Admin-API eine Verteilung über 0 % ablehnt und ein alter Prozentwert keinen Zugriff verleiht. Zusätzlich bei diesen vier Schlüsseln höchstens das vorgesehene Konto zulassen. Der Prozentfilter allein prüft keine Identität.
3. **Gezielte Verwaltung.** Die Soll-ID ausschließlich aus einer geschützten Betreiberkonfiguration beziehen und vor Zuweisung gegen das aktive Testkonto prüfen. Pro Schlüssel leere Liste oder exakt dieses Konto. Bei unbekannter Identität keine Erweiterung. Eine gezielte Abschaltung muss weiterhin möglich sein. Keine ID in Git, CI-Ausgaben oder Tickets. Ein eigener Abgleich soll Abweichungen melden, eine bewusste Sperre oder Kontolöschung darf er niemals automatisch rückgängig machen.
4. **Konkurrierende Änderungen.** `PUT /v1/admin/flags/{key}` ersetzt die gesamte Zeile. Für gezielte Änderungen eine atomare Versionsprüfung im Store oder einen gleichwertigen Konfliktschutz vorsehen. Nach Timeout zuerst zurücklesen. Bei Fremdänderung stoppen. Nur eigene, seither unveränderte Änderungen gezielt zurücknehmen. Kein pauschales Wiederherstellen eines alten Snapshots.
5. **Nachweis.** `scripts/tests/beta_flags_test.sh` und API-/Store-Tests erweitern. Ein unveränderter zweiter Lauf erzeugt null Pilot-Schreibzugriffe. Testkonto A erhält alle vier Werte in `GET /v1/config`. Kontrollkonto B erhält keinen aktiven Wert. Zusätzlich falsche Einzel-ID, zweites Konto, Löschung, manuellen Stopp, veraltete Konfiguration und Ausfall beim dritten Schreibzugriff testen. Fremde Flags einschließlich Plus, KI, `nutrition.enabled` und Garmin unverändert lassen.

## 2 · Mahlzeiten und Wasser tatsächlich speicherbar machen

Die produktive Version `2026-12-17` deckt laut [Tagebuchprüfung](https://github.com/timkrebs/ryft-platform/blob/87ce6569e79ce978d0da37e375864e26a12cd974/backend/internal/model/account.go#L113-L124) und [Wasserprüfung](https://github.com/timkrebs/ryft-platform/blob/87ce6569e79ce978d0da37e375864e26a12cd974/backend/internal/model/hydration.go#L14-L25) beide Zwecke nicht ab. Die offene Folge [#430](https://github.com/timkrebs/ryft-platform/pull/430) → [#462](https://github.com/timkrebs/ryft-platform/pull/462) → [#431](https://github.com/timkrebs/ryft-platform/pull/431) sieht Wasser vor. [Der Test in #431](https://github.com/timkrebs/ryft-platform/blob/7ebff514ce4ce62c5a895d717b466b339c2e0221/backend/internal/model/policy_in_force_test.go#L43-L60) lässt das Ernährungstagebuch ausdrücklich aus. [#513](https://github.com/timkrebs/ryft-platform/pull/513) für Katalog und Barcode ersetzt diese Freigabe ebenfalls nicht.

- **Entscheidungsvorlage für den Owner.** Vorhandene Entwürfe mit dem Textverantwortlichen abgleichen. Eine neue, fachlich freigegebene Fassung für beide Zwecke in DE und EN vorbereiten. Speicherung der Aktivitätszusammenfassungen gleich mitprüfen. Bereits veröffentlichte Fassungen weder umdeuten noch ändern. Die globale Policy-Version kann auch andere Konten zur erneuten Zustimmung auffordern. Diese Auswirkung vor dem Rollout ausdrücklich ausweisen.
- **Veröffentlichung vorbereiten.** Texte unter `web/content/legal/{de,en}/privacy/`, Versionsliste `web/content/legal/privacy-versions.json`, `deploy/run/config.env`, die beiden Modelllisten und `backend/internal/model/policy_in_force_test.go` konsistent halten. Alle bisherigen Versionen und ihre Zwecke als Regression testen. Keine Zustimmung stellvertretend setzen.
- **Server und App.** Die geltende Fassung und die aktuelle Zustimmung des Kontos müssen den jeweiligen Zweck abdecken. Beim Speichern unter der Transaktionssperre erneut prüfen. In `docs/API.md` dokumentieren, wie iOS vor dem Speichern zwischen verfügbarem Lesezugang, fehlender Zustimmung und einem noch nicht unterstützten Zweck unterscheidet. Falls die bestehende Antwort nicht genügt, eine additive, kontogebundene Auskunft mit Beispielen vorschlagen. Der App-Builder kann dann Speichern vorab erklären und blockieren, ohne wiederholt dieselbe Zustimmung anzufordern.
- **Reihenfolge nach separater Freigabe.** Das Verfahren aus `docs/OPERATIONS.md` für `consent.grants` verwenden. Während des Versionswechsels neue Zustimmungen pausieren, Widerrufe erreichbar halten. Website, `GET /v1/config` und alle Revisionen von API und Ingest mit Traffic vergleichen. Erst bei Übereinstimmung wieder öffnen. Bei Abweichung pausiert lassen und gemäß Betriebsanleitung korrigieren. Pilotkonto selbst neu zustimmen lassen. Danach den Schreibtest wiederholen.

### Verbindliche Staging-Fälle

| Fall | Erwartetes Ergebnis |
| --- | --- |
| A mit aktivem Schlüssel, aber Fassung vom 17.12., veralteter oder während des Schreibens widerrufener Zustimmung | `403 consent_required`, keine neue Zeile, keine Änderung der Bilanz. Kein automatischer Versand nach erneuter Zustimmung ohne Prüfung des Entwurfs. |
| A mit passender Fassung und Zustimmung, `POST /v1/nutrition/meals` mit gleicher `client_request_id` nach verlorener Antwort | Zuerst 201, identische Wiederholung 200. Eine Mahlzeit, eine Auswirkung auf die Tagesbilanz. Geänderte Nutzdaten unter derselben ID führen zu einem Konflikt. |
| A mit passender Zustimmung, `POST /v1/hydration/logs` mit 250 ml Wasser und gleicher `client_log_id` zweimal | 201, dann 200. Genau 250 ml zusätzlich. Geänderte Menge mit derselben Erstellungs-ID ergibt `409 hydration_conflict`. |
| Bearbeiten, veraltete Revision, mehrfaches Löschen, Neustart | Konflikt überschreibt nichts. Die Bilanz stimmt nach erneutem Laden. Eine verspätete Wiederholung belebt keinen gelöschten Eintrag. |
| B ohne Pilotzugang und ohne alternativen Ernährungszugang | Geschützte Routen bleiben gesperrt. Kein Zugriff auf Daten von A. Eigene Exporte und Löschungen bleiben gemäß bestehendem Vertrag möglich. |

## 3 · Aktivitätszusammenfassungen in drei PRs liefern

Im [TestFlight-Client](https://github.com/timkrebs/ryft-app/blob/a61536b4c52c0ca465cd870fff30a97c201dba12/Ryft/Activities/ActivitiesAPI.swift#L32-L42) ist `publishesActivities` aus. Auch nach einem Plattform-Deploy braucht es einen neuen iOS-Build. Maßgeblich sind [API-Anfragen der App](https://github.com/timkrebs/ryft-app/blob/c6c22b12993c275bf91aefecdfc547d69b5e78d3/docs/API_REQUESTS.md#activity-summaries-open-2026-12-28) und der [gemeinsame Lieferplan](https://github.com/timkrebs/ryft-app/blob/c6c22b12993c275bf91aefecdfc547d69b5e78d3/docs/work/2026-12-28-training-delivery/README.md).

1. **P1 · Vertrag zuerst.** In `docs/API.md` mit Changelog und typgeprüften JSON-Beispielen Erstellen, Wiederholen, Lesen, Bearbeiten und Löschen festlegen. `/v1/activities` ist ein Vorschlag. Definiert stabile Client-ID, Besitzer aus der Sitzung, Revision, Konflikte, Herkunft, Sport, Beginn und Ende mit Zeitzone, aktive Zeit und Pausen, Distanz samt Herkunft, optionale Anstrengung und Notiz. Unbekannte Werte bleiben unbekannt. Legt betroffene Tage, Verlauf, ausstehende Berechnung und den Fall ohne Score fest. Für diese Stufe keine Routenpunkte, Rohpulswerte, Runden oder manuellen Schlaf übertragen.
2. **P2 · Speicherung.** Rückwärtsverträgliche Migration und kontogebundene API-/Store-Operationen mit Wiederholschutz, Schutz vor veralteten Änderungen, Widerruf, Export, Löschung und Kontolöschung. Die beiden UI-Schalter erlauben für sich keinen Upload. Den Beginn der serverseitigen Unterstützung separat vereinbaren. Altbestände bleiben lokal, bis eine Übernahme mit ausdrücklicher Nutzeraktion und passender Zustimmung definiert ist. Keine künstlichen HealthKit-Workouts. Krafttraining bleibt im bestehenden Session-Pfad.
3. **P3 · Abgleich und Tageswerte.** HealthKit vor und nach dem App-Eintrag durchspielen. Bestätigte Treffer als eine sichtbare Aktivität mit beiden Quellen führen. Mehrdeutiges offenlassen, eine explizite Trennung respektieren. Bei Bearbeitung und Löschung alte und neue Tage neu berechnen. Dokumentieren, welche Identität, Notiz und Anstrengung beim Wegfall einer Quelle erhalten bleiben. Rücknahme des Uploads muss offene lokale Einträge erhalten.

Für [A-03, A-04, A-07 und B-03](https://github.com/timkrebs/ryft-app/blob/c6c22b12993c275bf91aefecdfc547d69b5e78d3/docs/work/2026-12-28-training-delivery/Abnahme.md) bitte dieselben synthetischen Testdaten an iOS zurückgeben.

| Test | Nachweis in der Antwort und im Tageswert |
| --- | --- |
| A-03 · 45 Minuten Padel, Anstrengung 6, Notiz „Doppel“, Antwortverlust und erneuter Versand | Eine ID und ein Datensatz, auf Gerät zwei sichtbar, Angaben unverändert |
| A-04 · Passendes HealthKit-Workout in beiden Reihenfolgen | Nach bestätigter Zuordnung einmal 45 Minuten bei vollständiger Deckung, keine doppelte Belastung oder Energie |
| A-07 · 23:20–00:40 ohne Pause, danach Verschieben und Löschen | Ein Verlaufseintrag, unter den Testbedingungen 40 Minuten je lokalem Tag. Ergänzend Pause über Mitternacht und Zeitumstellung prüfen. |
| B-03 · 30 Minuten Laufband, 5 km vom Display | 6:00 min/km aus Eingabe ableitbar. Ohne Strecke keine Pace. Teilmessung per GPS bleibt als solche erkennbar. |

## Übergabe zurück an den App-Builder

- Je PR bitte Link, Commit, betroffene Dienste, Vertragsbeispiele, Testergebnisse, offene Entscheidungen und Rücknahmeweg liefern. **PR grün, auf Staging belegt und produktiv aktiviert getrennt ausweisen.** Testergebnisse ohne Personenbezug, Tokens, Gesundheitswerte realer Personen oder Ortsdaten.
- Nach P1 übernimmt iOS die fixierten Beispiele in `Networking/Models.swift` und Dekodiertests. Der App-Builder verbindet den bestehenden `APIClient` und `ActivityUploader`, trennt manuellen Schlaf, prüft Kontowechsel und hält alte lokale Einträge zurück. Die Geltungsbereiche von [App-PR #309](https://github.com/timkrebs/ryft-app/pull/309), Analyse- und Absturzberichten mit der endgültigen Einwilligungsfassung abgleichen.
- Vor der Geräteabnahme die Konfiguration für A und B nach Aktualisierung vergleichen. Der Standardcache beträgt sechs Stunden. Ein serverseitiger Stopp muss auch bei altem Clientstand greifen. Erst nach Staging-Nachweis und Owner-Freigabe mit einem frischen TestFlight-Build und dem einzelnen Testkonto erneut prüfen. Bei fremdem Zugriff, Duplikat oder Verlust veröffentlichte Funktion gezielt schließen, Belege sichern und keine wartenden Daten ungeprüft erneut senden.

## Prüfkommandos für den Plattform-Builder

Im Plattform-Repository mit synthetischen Daten ausführen. Die folgenden Befehle sind für die jeweiligen PRs vorgesehen. Die bestehende Staging-Suite um die oben genannten Szenarien erweitern.

```sh
bash scripts/tests/beta_flags_test.sh
bash scripts/check_privacy_versions.sh origin/main
bash scripts/check_policy_in_force.sh origin/main
make check-api-doc
make test
make test-scripts
make web-test
python3 scripts/staging.py test
```

### Sofort reproduzierbarer Test für die vier Schalter

Dieser Test ruft nur die lokale Planungsfunktion aus dem geprüften Checkout auf. Kein Netz, kein Admin-Schlüssel, kein Schreiben. Auf `87ce6569` am 29. Dezember ausgeführt. Ergebnis **8 unerwünschte Änderungen** im Plan, vier je Bedingung. Fehlende und abgeschaltete Schlüssel blieben in diesen Beispielen unverändert. Ziel nach Korrektur **0**. Die beiden Durchläufe simulieren eine nicht erfüllte und eine erfüllte Policy-Bedingung. Bei einer Änderung der Funktionssignatur den Fall direkt in die Skripttests übernehmen.

**Gegenprobe im Arbeitsspeicher.** Mit dem vorhandenen Modus `listed` für genau diese vier Schlüssel ergab derselbe Test **0 unerwünschte Änderungen**. Das ist ein möglicher erster Schritt. Der Modus allein würde auch eine falsche oder zu lange Liste erhalten. Die Prüfung der Soll-ID, der serverseitige Schutz und die Tests mit A und B bleiben erforderlich.

```sh
python3 -I -B - <<'PY'
from runpy import run_path
from types import SimpleNamespace
from uuid import UUID

plan = run_path("scripts/beta_flags.py")["plan"]
keys = ("nutrition.diary_enabled", "hydration.enabled",
        "activities.manual", "activities.recording")
opts = SimpleNamespace(push=False, design_direction=False)
violations = []
for state in ("missing", "off", "pilot"):
    for policy in (False, True):
        rows = [] if state == "missing" else [
            dict(key=k, enabled=state == "pilot", rollout_pct=0,
                 allow_user_ids=[str(UUID(int=1))] if state == "pilot" else [])
            for k in keys
        ]
        for change in plan(rows, policy, opts):
            if change.key in keys and change.before != change.after:
                violations.append((state, policy, change.key))
for item in violations:
    print(*item)
print("Unexpected pilot changes", len(violations))
raise SystemExit(int(bool(violations)))
PY
```
