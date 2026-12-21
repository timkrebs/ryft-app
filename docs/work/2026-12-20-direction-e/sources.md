# Package E · Architect excerpts

## `/Users/tim.krebs/Development/Projects/ryft/docs/work/2026-12-15-beta-launch/screens.md`

Lines 91–117

### 0.5 Motion

Motion confirms what happened. It adds no element the frame does not draw, never delays data and never blocks input. One file holds the tokens (`Ryft/Direction/Design/DirectionMotion.swift`); views use the tokens, not literal durations.

| Token | Value | Used for |
|---|---|---|
| `nav.push` | the system push (Figma: slide from the right, 0.28 s ease-out) | detail pages |
| `nav.sheet` | the system sheet over a dimmed ground (Figma: move in from the bottom, 0.28 s ease-out) | sheets and covers |
| `nav.tab` | cross-dissolve, 0.2 s | tab change |
| `value.change` | numeric text transition, 0.35 s ease-out | any number that changes while it is on screen |
| `gauge.reveal` | 0.6 s, spring without overshoot (damping ≥ 0.85) | ring, dial, ruler needle, target dot, sleep dial arc |
| `chart.grow` | bars rise from the baseline in 0.4 s with a 20 ms stagger; lines draw in 0.5 s | bar and line charts |
| `state.swap` | cross-fade, 0.2 s | skeleton to content, a pill or label that changes |
| `banner` | slide and fade, 0.25 s | sync banner, journal prompt, announcement |
| `collapse` | height and opacity, 0.25 s ease-in-out | a dismissed card; the cards below move up |
| `press` | scale to 0.97 in 0.1 s, back in 0.15 s | buttons and tappable cards |
| `select` | the mark fills in 0.15 s | select rows, chips, the set check |
| `timer` | linear, once a second | elapsed time, the rest line |
| `launch` | tile in 0.35 s ease-out, hold 0.6 s, hand-off 0.5 s ease-in-out | cold start only (`168:1878` to `168:2174`) |

Rules:
1. **Reveal once.** A gauge sweeps from zero the first time a score exists in a launch. After that it moves from the old value to the new one. Coming back to a tab replays nothing.
2. **Reduce Motion** replaces every movement with `state.swap` or nothing. Every animation goes through the repo's Reduce Motion helpers (`ReduceMotionScanTests`).
3. Skeleton blocks pulse between 60 % and 100 % opacity over 1.2 s; they stand still with Reduce Motion. Nothing else loops except timers.
4. Elapsed time, countdowns and scores use tabular numerals so digits do not jump.
5. 60 frames a second while scrolling Today, Train and Health on the oldest supported iPhone. An animation that drops frames is removed, not tuned.


Lines 156–195

## 1. Launch and first run

**Job of the whole flow:** from install to the first real number in under three minutes, with consent before anything leaves the phone, and the user knowing what happens next.

Order: Launch → Welcome → Account → Consent → Setup interlude → Goal → About you → What do you wear → (data card or No device) → Apple Health → Reading your data → Connected → Notifications → All set → Introduction → Today. A returning account that finished onboarding goes from Account straight to Today.

| Step | Node | Status | What it must do | Reads and writes | Moves on when |
|---|---|---|---|---|---|
| Launch | `168:1878`, `168:2026`, `168:2174` | LIVE at cutover | An overlay on the root. It never delays the root; if Today is not ready the tile lands on Today's loading state. Cold start only. | none | by itself |
| 1 Welcome (3 pages) | `132:591`, `167:1873`, `167:1947` | LIVE | Say what RYFT gives: readiness, nights, training and food. The numbers are illustrations. | none | "Get started" or "I have an account". Pages change by swipe and every 4 s; the timer stops on touch and with Reduce Motion or VoiceOver. |
| 2 Account | `132:653`, error `144:3388` | LIVE | Sign in with Apple or Google. No email path. A held or failed sign-in says why in one line. | Supabase; `POST /v1/me/apple-authorization` after Apple | signed in |
| 3 Consent | `132:749` | LIVE | Two cards, both unticked: health-data processing (required) and anonymous usage (optional). Nothing syncs before the grant. | `GET /v1/config` (policy version and URL); `POST /v1/me/consent`; analytics opt-in is local | health processing granted |
| 3b Setup interlude | `215:2091` | NEW | One calm page: what the next three steps are. | none | Continue |
| 4 Goal | `132:795` | LIVE, 3 of 5 greyed until K1 | Five goals and "Decide later". The choice survives a relaunch and shows again in Profile. | `PATCH /v1/me` `goal` (and `goal_detail` once K1 is served) | a choice or "Decide later" |
| 5 About you | `132:850` | LIVE | Birth year, sex, weight. The first tap on sex or weight opens the named consent as a sheet. After saving it shows the estimated maximum heart rate and baseline sleep need the server returns. | `PATCH /v1/me`; `GET /v1/me` `max_hr`, `sleep_base_min` | Continue |
| 6 What do you wear | `132:898` | LIVE | One choice. A tap chooses and continues. Seven rows; "I don't have a device" is last. | local selection | a tap |
| 7a Direct connection | `132:962` | SOON | The Garmin data card, 1:1, with "Coming soon". Starts no connection. | none | Continue with Apple Health |
| Connect 1 (Suunto data card) | `209:2023` | SOON | The same for Suunto. | none | Continue with Apple Health |
| Connect 2 to 6 | `209:2097` to `209:2411` | OFF until Connections are served (D257) | Sign-in sheet, connecting, connected, not connected, provider is full: as `docs/DIRECTION_CONNECT_FLOW.md` rules. | `GET /v1/me/connections`, `start`, `confirm` | per state |
| 7b No device | `132:1028` | LIVE | Say what works without a device and what a device adds. | none | Continue to Apple Health (owner kept this route) |
| 8 Apple Health | `132:1088` | LIVE | Explain what RYFT reads, then show the real permission sheet. "Not now" is allowed and leads to Notifications. | HealthKit authorization | the sheet closes |
| 8b Reading your data | `215:2142` | NEW | The first import, visible. Shows what is being read. A progress figure is a real fraction or is not shown. | starts the first sync; `GET /v1/me/sync` | by itself: the first upload is acknowledged, or after 20 s. The import goes on in the background. |
| 9 Connected | `132:1154` | LIVE | What arrived: nights, workouts, days of heart rate. Until K3 is served it shows the newest receipt per kind instead of counts. | `GET /v1/me/sync`; K3 `import_coverage` | Continue |
| 10 Notifications | `132:1212` (reworked) | LIVE while `push.enabled` is on for the account | Two sample notifications on a lock-screen preview, then the real prompt. Skipping is allowed. The wind-down reminder it promises is the app's local notification (§8). | notification permission; `POST /v1/devices/{id}/push` | answered or skipped |
| 11 All set | `132:1262` | LIVE | What happens next, from the account's real state: scores now when the imported history gives a baseline, otherwise "Night N of 7". | `GET /v1/days/{today}` `baseline_days`, `calibrating_reason` | Continue |
| Intro 1 to 5 | `216:2110`, `216:2164`, `216:2267`, `216:2390`, `216:2493` | NEW | Welcome, then one page per score: what it is, how to read it, what goes into it. Shown once per account on this phone. The Readiness page (`216:2164`) appears only for an account whose Today shows Readiness (no device); an account with a device gets four pages and a four-part progress line (D2). Opens again from Profile → How RYFT scores. Back on pages 2 to 5; the last button opens Today. | the ring shows the user's value for today when one is served, otherwise the drawn sample, read by VoiceOver as an example | Next, swipe, or the last button |

Rules for the flow:
- The existing onboarding coordinator and its gates drive every step. Direction views call no upload or network path of their own.
- Each permission is asked on the page that explains it, never earlier.
- Leaving the app mid-flow and coming back resumes on the same step.
- A second account on the same phone sees nothing of the first (choices, goal, import facts).
- The copy on the Intro pages is checked against `plattform/docs/SCORING.md` before it ships (ranges, inputs, weights, and the three sentences named in `docs/DIRECTION_SETUP_INTRO_PLUS.md`).

Motion: progress ticks fill with `select`. Welcome pages cross-fade their picture while wordmark, dots and buttons stand still. On 8b only the drawn indicator moves. Intro rings use `gauge.reveal` once per page. On "All set" nothing moves except the button press.

Done when (first run): a fresh install with a new Apple account reaches Today with real numbers; "Not now" on Apple Health reaches Today with honest empty cards; a no-device account reaches the morning check-in; airplane mode during 8b shows the offline line and the flow can still finish; the whole flow in German at the largest text size clips nothing.

---


## `/Users/tim.krebs/Development/Projects/ryft/docs/work/2026-12-15-beta-launch/plan.md`

Lines 54–55

| 4 | The introduction explains Readiness; the device Today does not show it | a score is introduced that the user never finds | the Readiness page only where Today shows Readiness (D2) | E |
| 5 | The first-run screens drawn on 15 December are not briefed | the import moment and the score introduction are what make a first minute feel cared for | build them | E |

Lines 89–125

## 4. Packages

| ID | What | Fleet | Needs | Spec | Size |
|---|---|---|---|---|---|
| R4 | round 4 follow-ups: Connect pages "Coming soon", Today the current day only | app | in flight | §1, §2 | S |
| S | sync: pull to refresh, one banner, re-read after scoring | app | in flight | §0.2 | M |
| P | notifications: account binding, then N5 live, `push.enabled`; the existing wind-down reminder driven from Direction's page | app, platform | #386, your five mornings | §8 | M |
| C | Train, the running workout, check-in, journal, no-device Today | app | in flight | §4, §5 | L |
| D | RYFT Age, What's new, Profile pages, Fuel and Plus as "Coming soon" | app | in flight | §3.4, §6, §7 | M |
| T | Today's headline: the three briefing sentences, the Strain tile's tap, the check-in offer on a morning without a night, the beta's welcome card | app | R4 committed | §2.1 | S |
| U | the missing screens, built 1:1 from your new frames, tier by tier; it starts with the test that lists every old-look screen. **Tier 3 (U3) includes the training import (A) and the drinks scan (B)**; U3 is built and waits for the owner's device test with an NFC sticker (19 Dec), with the consent list naming 2026-12-22, the export with drinks and tags, and the withdrawal confirmation in the approved §9 words | app | C committed; the frames of each tier; for U3 the platform's privacy chain | `missing-screens.md`, brief `2026-12-17-u3-import-hydration-app.md` | L |
| V | privacy 2026-12-22 for the import and the drinks scan: #430 (text) → #432 (automatic erasure after a withdrawal, D442) → #435 (journal writes need the consent) → #437 (behaviors writes need the consent) → the app release that names 2026-12-22 → #431 (in force, D443); the lawyer reviews the full text first | platform, app, owner | the owner's three open answers; the lawyer | `go-live-privacy`, D442, D443 | M |
| M0 | pull to refresh with the system control, one tick, no jump | app | – | §0.2, §0.5 | S · **merged #256, 18 Dec** |
| U1+ | the earlier exercises as narrow tiles in the running workout (a frame exception the owner approved on bundle 21, 19 Dec) | app | U1 | – | S · #259 |
| X | cutover: the flag on, the launch colour, the default icon, version 1.1.0 | app, platform, owner | R4, S, C, D, T and U tier 1 | plan §5 | S |
| E | first run: setup interlude, Reading your data, the introduction, the reworked notification step | app | X | §1 | M |
| M | motion and haptics: tokens first (no visible change), then **M-sync** (owner 19 Dec, `brief-m-sync-pill-2026-12-19.md`: the pull springs back at once and is measured; the pill waits for his frame), then Today and details, then Train, workout, check-in, journal, Profile | app | X | §0.5, §0.6 | L |
| CF | the core fixes of Codex's review of 19 Dec: stale scores not "Synced", the check-in takes the entered night, Repeat Last starts the whole workout; one commit per finding, one draft PR, no merge without the owner (his order, 20 Dec 00:4x) | app | the train | Codex's `CLAUDE_FOLLOWUP_RYFT_CORE_FIXES.md` | M · 3 of 4 sessions done (`a5d83897`, `04e67445`, `cbd42119`) |
| C1 | `hydration_action` named from privacy 2026-12-22 only, and one test that keeps every policy list honest (progress check 19 Dec, C2) | app | – | brief `2026-12-20-c1-policy-lists-app.md` | S |
| F | the fix rounds for `main`: #261 (the re-tap test and the PlusStore waits), the two scheduled UI tests | app | – | briefs `2026-12-20-main-hang-app.md`, `2026-12-20-fullplan-ui-app.md` | S |
| PM | **performance and motion, phases PM1–PM7** (the owner calls them M1–M7; renamed here so they don't clash with package M): baseline and probe, glass, data preparation, abrupt changes, the running workout, pull and sync with M, release. Two device rounds (A after PM1, B after PM6). PM4 and PM5 absorb M's screen slices; M keeps the tokens (M0) and the sync pill. | app | CF pushed | `docs/work/2026-12-20-direction-motion/plan.md` | L |
| K | contract K1 goals and focus, K2 usual ranges, K3 import counts | platform | none | `data-contract.md` §2 | M |
| R | the app reads K1 to K3: all goals, "Based on your goals", the rulers, the counts | app | K merged and deployed | §1, §2.1, §3.1 | M |
| L | German review of every Direction string; largest text size and VoiceOver on every screen | app | E, M, R ready | §0.7 | M |
| H | hardening: the device matrix per scope row, account switch, offline, midnight, background refresh, performance, crash-free check, one analytics event seen arriving | app, platform | freeze | §0.9 | L |
| O | operations before strangers arrive | platform | none | `data-contract.md` §6 | M |
| W | the site in the Direction design with the TestFlight link | platform (web) | #387 | `docs/DIRECTION_WEB_HANDOVER.md` | M |
| Z | release: the candidate, What to Test in English and German, the public link | app, owner | G4 | plan §9 | S |

Order and parallelism, within your limits of two app sessions, two platform sessions and one local Xcode build:

```
app 1:  R4 → C → T → X → F (#261, the UI tests) → C1 → CF4 → PM1 … PM7 → R → L     (as of 20 Dec)
app 2:  S → P → D → U (tier 1, 2, 3) → E (from Tue 22) → M (the pill, once framed) → H
plat 1: #386 → K1 → K2 → K3 → flags for the cutover
plat 2: W → O → H (server side)
```

Lines 142–144

| Mon 21 | **G2.** X: `app.design_direction` on for everyone, launch colour, default icon, the first build of 1.1.0 to the external group | flip the flag; submit the build for Beta App Review |
| Tue 22 | privacy 2026-12-22: the chain #430 → #432 → #435 → #437 merges; the app release that names 2026-12-22 follows; #431 puts it in force after the lawyer's review | the lawyer's review; merges; the three open privacy answers |
| Tue 22 | E and M (tokens) start; U goes on with tier 2 | the draft wording of N22, N23, N24, N28, N29 (consent, privacy, account), handed over by the head architect |

Line 152

| Wed 23 | E ready for the device | device window 1 |

Line 194

| D2 | Readiness | The introduction's Readiness page is shown only to accounts whose Today shows Readiness (no device). Accounts with a device get four pages. Whether Readiness stays as a score is decided after the testers' feedback. |

## Companion document search

No `docs/DIRECTION_SETUP_INTRO_PLUS.md` found under `/Users/tim.krebs/Development/Projects/ryft/` (including ignored files, excluding Git internals and DerivedData). For `plattform` only the requested path on `origin/main` was checked with `git show`.
