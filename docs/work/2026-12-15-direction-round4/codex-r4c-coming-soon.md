# R4c′ · Connect pages visible with "Coming soon" (owner's decision, 2026-12-15)

Owner, verbatim: "Neben die seiten mit rein. Baue die seiten so wie in figma und schreibe unten dazu "Coming soon". wir
werden sie später nachtragen sobalg ich bei garmin und suunto approved bin."

This replaces "Garmin/Suunto behave like the other rows and the supporting line is hidden" from round 4.

Read first: `handover-addendum-2026-12-15.md` (in `docs/work/2026-12-12-direction-ui/`), `codex-r4c.md` (the contract
part, for the wiring), and `../plattform/docs/API.md` → Connections and the `/v1/config` flag list (quote line numbers).

## Step 6 and the data cards (reachable now)
- On step 6 the **Garmin** row leads to 7a (`132:962`) and the **Suunto** row to Connect 1 (`209:2023`), **always**
  (no longer gated on `available`). The supporting line "Direct connection available" follows Figma's step-6 frame
  (`132:898`): show it as the frame draws it.
- Build Connect 1 exactly as `209:2023` (the 7a layout with the Suunto strings from the addendum; they're already in the
  catalog). 7a is done; keep it.
- **One addition at the bottom of both cards:** "Coming soon" / "Demnächst" in the existing Coming-soon style the tab
  bar uses (`DirectionComingSoonTag`, key `coming_soon`; reuse, no new string unless "Demnächst" isn't its German —
  check).
- **The connect button doesn't start a connection.** Pick whichever matches the frame with the least change: replace
  "Continue to Garmin Connect"/"Continue to Suunto" by the Coming-soon tag, or show it disabled next to the tag. Say which.
- The way on is Figma's "Continue with Apple Health" (`continue_with_apple_health`) → Onboarding 8 · Apple Health.
  If the frame's quiet button is "Use Apple Health instead", use the string the frame draws and name it in the report.
- The device choice (Garmin or Suunto, one device) is still saved through the existing path when the row is tapped.

## The wiring stays, behind a check
- **No call to `start`, `confirm`, or `GET /v1/me/connections`** while the flag for that provider is off, or the
  server answers 404. Flags: `connect.garmin` and `connect.suunto`. If they are in API.md's config list, mirror them
  exactly; if not, add them to `FeatureFlag` in `Ryft/Environment/Seams.swift` with compiled default **off**, and file
  the missing flags in `docs/API_REQUESTS.md`. An absent/unknown flag is off (class 7). Update any test that pins the
  flag count (trap 7).
- With the flag on and the provider in `available` and `accepting`, the card's connect button runs the existing
  `DirectConnectionsModel.link` path (the code R4a left), so the pages go live later without new UI. Don't build more
  of the live flow than that in this task.

## Connect 2–6 as views only
`209:2097` Sign in at the provider, `209:2178` Connecting, `209:2256` Connected, `209:2337` Not connected, `209:2411`
Provider is full: read each (`get_screenshot`, `get_design_context`, `get_interaction_context`; log the calls; save under
`figma/frames/`; rows in `frames.md`), build each as a view in `Ryft/Direction/Screens/Onboarding/` on plain inputs and
closures with a `#Preview` (EN, mock data, Garmin's name; one Suunto preview for Connect 4). **Not reachable in the flow
yet.** Connect 2: RYFT draws nothing inside the system sheet; build only the frame around it if Figma shows ours, and say
which. Strings: the addendum's (already in the catalog); "Try again" uses the existing key.

## Tests (each must fail without the change; frozen mock day; stubbed client that records every call)
- Garmin row → 7a; Suunto row → Connect 1; both show "Coming soon" (EN and DE).
- With `connect.garmin`/`connect.suunto` off (default) and with the connections endpoint answering 404: the stub records
  **no** Connections call (`GET /v1/me/connections`, `start`, `confirm`) from step 6 through the card and on to Apple Health.
- "Continue with Apple Health" on each card → Onboarding 8 (Apple Health).
- Class 3: an account switch on a card shows nothing of the previous account. Class 10: VoiceOver reads "Coming soon";
  44 pt targets.
- Replace the round-4 tests that pinned "404 → straight to Apple Health, no supporting line" with these; say which.

## Captures
I run `make direction-shots`; make sure the Debug scenario's `.direct` route still renders 7a, and add a Connect 1
scenario screen if the screenshot list can take one without breaking its pinned names test (else skip and say so).
