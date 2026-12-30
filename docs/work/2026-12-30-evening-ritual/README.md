# Der letzte Blick aufs Handy

## Die Idee

Wir testen RYFT mit Menschen, die abends noch kurz ihre Schlafdaten prüfen und dann länger am Handy bleiben als geplant. Der Satz für die erste Nutzerprobe lautet „Noch drei Atemzüge, dann ist Feierabend.“ Ob diese Situation häufig genug vorkommt, ist offen.

Die erste Einladung knüpft an die eigene Bettzeit an. Am nächsten Abend steht die zuletzt gewählte Option zuerst. Ein Abend darf ausfallen. Die Wahl bleibt freiwillig, auch ohne Figur. Das Ziel ist ein kurzer, hilfreicher Abschluss. Nach der Atempause öffnet sich kein weiterer Inhalt, der eine Antwort verlangt.

## So lässt sich der Ablauf prüfen

In Xcode im Debug-Schema die SwiftUI-Vorschau von `EveningStudio` öffnen oder die App im Simulator mit `-demoMode YES -EveningStudio` starten. Alle Angaben sind Beispiele. Die Auswahl der Figur, die Bettzeit und der Wechsel zum zweiten Abend dienen nur der Vorschau.

1. Zum Beispielabend mit Bettzeit 22:30 Uhr die Atempause starten. Pausieren und weiteratmen. Nach 30 aktiven Sekunden erscheint der Gute-Nacht-Gruß. Mit „Nächsten Abend testen“ die Reihenfolge der beiden Optionen prüfen.
2. Zurücksetzen und die Atempause vorzeitig schließen. Der Einstieg bleibt offen. Direkt zum nächsten Beispielabend wechseln. Die abgebrochene Übung darf keine Vorliebe setzen.
3. „Handy jetzt weglegen“ wählen. Diese Wahl führt sofort zum Abschluss. Am zweiten Abend steht sie zuerst. Die Auswahl sagt nichts darüber aus, ob jemand sein Telefon tatsächlich weggelegt hat.
4. Eine andere Figur und „Ohne Begleiter“ testen. Ohne Schlafplan die manuelle Variante ohne Zeitangabe prüfen. „Heute auslassen“ beenden und den zweiten Abend ohne Bewertung öffnen.
5. Die App neu starten. Die Auswahl ist verworfen. Es gibt keine Benachrichtigung, Sperre, automatische Bestätigung eines Fokustags, XP oder Speicherung im Nutzerprofil.

## Was wir aus einer kleinen Nutzerprobe lernen wollen

Fünf Personen können die beiden Abende ohne Erklärung ausprobieren. Als erste Entscheidungshilfe gilt, ob mindestens vier die beiden Möglichkeiten und die freie Wahl verstehen. Am Folgetag fragen wir freiwillig, wann ihnen der Ausstieg geholfen hat und was gestört hat. Wer eine Überwachung des Handys, eine Schlafbewertung oder eine Pflicht zur Bestätigung vermutet, gibt uns einen konkreten Anlass, die Formulierung zu ändern. Keine Bildschirmzeit aus App-Schließungen ableiten.

## Vor einer Freigabe

- Für „Heute“ nur nach freiwilliger Aktivierung und mit aktueller bestätigter Bettzeit aus dem bestehenden Schlafplaner anbieten. Das vorgeschlagene Zeitfenster von 15 Minuten ist ein Versuch. Es endet zur Bettzeit. Bei aktivem Training, einem alten Plan oder einer zwischenzeitlichen Kontoänderung keine automatische Einladung zeigen. Die Atempause unter Gesundheit bleibt manuell erreichbar.
- Die Vorschau simuliert zwei Abende im Speicher. Für die spätere App die Gültigkeit einer Präferenz, Rücknahme, Löschung und Kontotrennung klären. Die Begleiterwahl und den Verzicht auf eine Figur respektieren. Weder frühere Handlungen noch eine bevorzugte Figur erfinden.
- In der kostenlosen Variante genügen eine lokale Zeitregel und die bestehende Atempause. Der Versuch braucht keinen zusätzlichen Push, keinen KI-Dienst und keinen neuen Plattformvertrag. Ein späterer Plus-Coach mit persönlicher Historie erfordert eigene Freigaben. Der Wochenplan in der Begleiterdemo und der Vorschlag zur Trainingsentscheidung bleiben getrennte Versuche.
