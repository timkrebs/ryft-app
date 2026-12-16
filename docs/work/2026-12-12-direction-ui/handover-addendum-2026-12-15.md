# RYFT · Direction: one wearable, and connecting a service (design addendum)

**Status:** v1 · 2026-12-15 · owner: Tim Krebs
**Amends:** `docs/DIRECTION_HANDOVER.md` v8, onboarding steps 6 and 7a
**Figma:** file `MAChpyOXAIV6loMbRtzZx4`, page `RYFT · Direction`

Frame summary (owner, 2026-12-15):
- Onboarding 6 · What do you wear: seven rows with a chevron, and a tap chooses and continues. The Continue button is gone, and "I don't have a device" is now the last row.
- Onboarding 7a · Garmin data card: it now says that data arrives from today on, that history still comes from Apple Health, and that disconnecting deletes what Garmin sent.
- Select row component: two new chevron variants (one and two lines).
- New section Onboarding · Connect a service (above the Onboarding section): Suunto data card; Sign in at the provider (the secure browser sheet); Connecting; Connected; Not connected (cancelled or timed out); Provider is full.

## What changed

| Screen | Node | Change |
|---|---|---|
| Onboarding 6 · What do you wear | `132:898` | A single choice. Seven rows with a chevron; a tap chooses and continues. The Continue button and the quiet button are gone; "I don't have a device" is the last row. |
| Onboarding 7a · Direct connection (Garmin) | `132:962` | The data card now says what the API contract asks for: data arrives from today on, history still comes from Apple Health, and disconnecting deletes what the provider sent. |
| Component `Select row` | set `131:780` | Two new variants: `Kind=Navigate, Selected=No, Lines=1` (`208:2015`) and `Lines=2` (`208:2022`). |

New section `Onboarding · Connect a service` (`209:2022`), above the Onboarding section:

| Screen | Node | When |
|---|---|---|
| Connect 1 · Suunto · Data card | `209:2023` | The data card for a second provider |
| Connect 2 · Sign in at the provider | `209:2097` | The provider's own page in the system's secure browser sheet. Only the frame around it is ours; the grey area stands for the provider's page |
| Connect 3 · Connecting | `209:2178` | After the sheet returns, while the confirm runs |
| Connect 4 · Connected | `209:2256` | `status: connected` |
| Connect 5 · Not connected | `209:2337` | The sheet was cancelled, failed or the confirm came too late |
| Connect 6 · Provider is full | `209:2411` | `accepting: false`, or `connection_limit` |

## Where each row leads

- Apple Watch, Oura, Polar, Other via Apple Health → Onboarding 8 · Apple Health.
- Garmin → 7a data card → sign-in sheet → connecting → connected → Onboarding 8 · Apple Health.
- Suunto → Connect 1 → the same steps (drawn once, with Garmin's name).
- I don't have a device → Onboarding 7b.

Apple Health comes after a connection too, because it stays the only source with history.

## Rules for the build (from `docs/API.md` → Connections)

- A row shows "Direct connection available" and leads to the data card only when the provider is in `GET /v1/me/connections` → `available` and this build has copy for it. Otherwise the row leads straight to Apple Health.
- `accepting: false`: show Connect 6 and do not call `start`.
- The sign-in opens in `ASWebAuthenticationSession`. RYFT draws nothing inside it.
- A connection delivers data from the moment it is connected, nothing from before. No screen may promise history from a provider.
- Disconnecting deletes everything received through the connection. The data card says so.
- The choice on step 6 is one device. More sources are added later under Profile → Devices and sync.
- Connections are not served yet (D257). Until they are, both rows behave like the others and the supporting line is hidden.

## Placeholders and open points

- **Suunto's data list** ("Sleep, heart rate and workouts.") is a placeholder. The real list comes from what the provider grants (`Connection.permissions`).
- **No provider logos.** The device tile is the neutral watch icon; the provider is named in text.
- **Host name** on the sheet (`sso.garmin.com`) is an example and has no string.
- The states Connect 2 to 6 are drawn for Garmin. A second provider uses the same screens with its name.
- English titles on Connect 3 and 5 leave a line of space below them, because the German titles need two lines.

## New strings (24)

| Key | English | German |
|---|---|---|
| `choose_the_one_you_wear_most` | Choose the one you wear most. You can add more later. | Wähle das Gerät, das du am meisten trägst. Weitere kannst du später hinzufügen. |
| `connect_garmin_lead` | Sleep and overnight HRV arrive straight from Garmin Connect, from today on. | Schlaf und nächtliche HRV kommen ab heute direkt von Garmin Connect. |
| `connect_garmin_deletes` | RYFT then deletes what Garmin sent. | RYFT löscht dann, was Garmin gesendet hat. |
| `from_today_on` | From today on | Ab heute |
| `history_from_apple_health` | Your history still comes from Apple Health. | Dein Verlauf kommt weiterhin aus Apple Health. |
| `connect_suunto_directly` | Connect Suunto directly | Suunto direkt verbinden |
| `connect_suunto_lead` | Your data arrives straight from Suunto, from today on. | Deine Daten kommen ab heute direkt von Suunto. |
| `never_writes_suunto` | RYFT never writes to your Suunto account. | RYFT schreibt nie in dein Suunto-Konto. |
| `sleep_heart_rate_workouts` | Sleep, heart rate and workouts. | Schlaf, Herzfrequenz und Workouts. |
| `connect_suunto_deletes` | RYFT then deletes what Suunto sent. | RYFT löscht dann, was Suunto gesendet hat. |
| `continue_to_suunto` | Continue to Suunto | Weiter zu Suunto |
| `garmin_sign_in_page` | Garmin’s sign-in page | Anmeldeseite von Garmin |
| `sign_in_at_garmin_note` | You sign in at Garmin and choose what to share. RYFT never sees your password. | Du meldest dich bei Garmin an und wählst, was du teilst. RYFT sieht dein Passwort nie. |
| `secure_sheet_note` | Garmin shows this page in a secure browser sheet. Closing it changes nothing. | Garmin zeigt diese Seite in einem sicheren Browser-Fenster. Schließen ändert nichts. |
| `finishing_the_connection` | Finishing the connection | Verbindung wird abgeschlossen |
| `takes_a_moment_keep_open` | This takes a moment. Keep RYFT open. | Das dauert einen Moment. Lass RYFT geöffnet. |
| `garmin_is_connected` | Garmin is connected | Garmin ist verbunden |
| `garmin_connected_lead` | New nights and workouts now arrive straight from Garmin Connect. Next, allow Apple Health for your history. | Neue Nächte und Workouts kommen jetzt direkt von Garmin Connect. Erlaube als Nächstes Apple Health für deinen Verlauf. |
| `arrives_on_garmin_schedule` | Data arrives on Garmin’s schedule. | Daten kommen im Rhythmus von Garmin an. |
| `garmin_not_connected` | Garmin isn’t connected | Garmin ist nicht verbunden |
| `connect_cancelled_note` | The sign-in was cancelled or took too long. Nothing was shared. | Die Anmeldung wurde abgebrochen oder hat zu lange gedauert. Es wurde nichts geteilt. |
| `garmin_connections_full` | Garmin connections are full right now | Garmin-Verbindungen sind gerade voll |
| `connections_full_note` | We open more places step by step. Until then RYFT reads your Garmin data through Apple Health. | Wir geben nach und nach mehr Plätze frei. Bis dahin liest RYFT deine Garmin-Daten über Apple Health. |
| `continue_with_apple_health` | Continue with Apple Health | Weiter mit Apple Health |

A 25th text, "Try again", uses a string the file already had. The collection `Strings` now holds 623 strings (599 before). `strings.json` in the package `2026-12-12-direction-ui` does not have these yet.

No longer used on step 6: "Choose everything you use. You can change it later" and the Continue button of that screen.
