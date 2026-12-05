# Review, coach A4 steps 3–5 (RFT-171)

## PR A (`feat/coach-status`), round 1 (read-only: code-reviewer, security-privacy-reviewer, ui-validator, performance-profiler)

No blocking findings. Build: zero warnings (validator). All existing and new UI tests green on the validator's run.

| # | Finding | From | Severity | Decision | Owner |
|---|---|---|---|---|---|
| A1 | A write that may have saved (no answer, 5xx) re-reads but never calls `written`: brief stays un-paused, trends keep old marks | code | should-fix | fix: call `written` when the re-read shows the sent state; test asserts it | ios-developer |
| A2 | After that re-read the sheet's Try again is dead and says "Nothing was changed" on a 5xx that may have saved | code | should-fix | fix: re-read showing the draft = saved (announce, close); "Nothing was changed" only for 429 | ios-developer |
| A3 | `open()` reads `.latest`; a GET from before a PUT can overwrite its answer | code | nit | fix: `.changed(since:)` the last accepted write | ios-developer |
| A4 | A trend read in flight across a grant change writes status marks back to disk | security + code | should-fix | fix: `grantChangedAt`, strip marks from answers asked before it; test | sync-engineer |
| A5 | No way to erase past status periods (`deleteStatus` unused) | security | should-fix before January | **follow-up**, not A4: no status can be stored today (no version names it, every non-normal PUT is `403`); listed under "Needs you" with a Profile → Data "Status history" row before the January version | — |
| A6 | `GET /v1/me/status` still reports gates; the export calls it | security | nit | fix: `reportsGates: false` | sync-engineer |
| A7 | Demo pauses the brief on a stored period without the flag/consent check | code | nit | fix in the mock | sync-engineer |
| A8 | `marks()` in `body` per card builds `DateFormatter`s (est. 10–15 ms per re-render of 14 cards) | perf | should-fix | fix: precompute in `TrendCardContent.make`; cache a formatter per time zone | ios-developer |
| A9 | `showsStatusMarks` re-evaluated per card | perf | nit | fix: hoist into `cards(_:)` | ios-developer |
| A10 | Legend says "Outlined days" but line charts draw dotted spans | ui | should-fix | fix copy: "Marked days …" / „Markierte Tage …“ | localization (via ios-developer key) |
| A11 | German "Auf Reisen" vs spec "Unterwegs" | ui | nit | keep „Auf Reisen“: „Unterwegs“ also reads as "on the way" | — |
| A12 | Sheet, paused card, Insights status days not captured (needs taps) | ui | should-fix (AC) | add tap-driving review shots to `TodayStatusUITests` (like the existing `testShots*`), then re-validate | ios-developer, ui-validator |
| A13 | `onPreferenceChange` may warn on newer SDKs | code | nit | no warning on this SDK (validator's build); leave | — |
| A14 | Sync details lists `PUT /v1/me/status` with its HTTP status | security | nit | acceptable (no value, no dates); note for the diagnostics PII review | — |
| A16 | A one-day status span at the window's edge draws as a small corner bracket on collapsed cards (no label there; the label is in the open card's legend) | lead (shots) | nit | owner compares with `coach/trend-with-status` | — |
| A17 | Save stays enabled under the consent notice (a save would be refused again) | lead (shots) | nit | follow-up with step 5 | — |
| A15 | Stale demo fixture has `delta: null`, so the dated Fuel line only shows in unit tests | ui | nit | accept; unit tests cover en_GB and de_DE | — |

Round 1 fixes: `62c16759` (A4, A6, A7; sync-engineer), `a0cffaa0` (A1–A3), `d0b3ece6` (A10), `d9ec277c` (A8, A9),
`63bfe2c2` (A12 review shots; ios-developer). Each behaviour fix has a test that was red on the old code. Shots (30,
EN/DE, default/AX3) in `previews/pr-a/` (local, not committed), checked by the lead: sheet, consent notice, paused
card, Insights legend and Avg/Min/Max.
