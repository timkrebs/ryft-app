# Review: Coach A4 steps 1–2 (RFT-171)

## PR 1 `feat/coach-components`, round 1 (read-only, 2026-12-03)

### code-reviewer: no blockers

| # | Finding | Severity | Resolution |
|---|---|---|---|
| 1 | Wire models decoded required fields; API.md's A4 note says "decode every field as optional"; a `null` list would hide the card | should fix | b401e156: tolerant `init(from:)`, lists `?? []`, test with null lists and missing keys |
| 2 | Strain so far compared unrounded vs the shown one decimal (15.24 vs 15.2 read "above") | should fix | b401e156: compared at one decimal, edge test |
| 3 | Times placed on the account day: a DST night shifts "02:15" | should fix | b401e156: one `HH:MM` formatter on a fixed GMT calendar; two-digit hours in 24 h locales |
| 4 | `Bundle+Strings` duplicated `TrackerCheckText.init` with a different check | should fix | b401e156: one shared helper (prefix check kept: the stricter one missed `en-GB`), resolved once per mapper |
| 5 | `withKnownIssue` locked in spec/code disagreements | nit | b401e156: fixed in code, wrappers removed |
| 6 | The conventions skill still says English only | nit | open: fleet docs, not this PR |
| 7 | Snapshot marker file runs AX3 boards locally if left behind | nit | kept: env vars can't reach the test here; the marker is git-ignored and removed after each run |

### ui-validator: no blockers (43 PNGs, re-rendered; German shows German)

| # | Finding | Severity | Resolution |
|---|---|---|---|
| 1 | Wake "6:45" / axis "0:00" vs "22:00" | should fix | b401e156 (as code-review 3) |
| 2 | `PillarConfidenceLine` one-line branch never fits in English | nit | kept: stacking is the designed fallback |
| 3 | Paused line repeated the title | nit | b401e156: "Rest up. Targets are off until you say so." |
| 4 | AX3 confidence marks touch their text; tag tight | nit | b401e156: spacing, tag padding |
| 5 | 44 pt Check-in link leaves a tall gap | nit | b401e156: hit area via content shape |
| 6 | Chip paragraph line spacing looser than plain paragraph | nit | open (Plus, phase 2) |
| 7 | Stance "Recover" and row "Recover" on one card (spec D8) | owner | open: owner decides |

### test-engineer
- Wake leading zero and confidence sentence case: fixed in b401e156.
- "Plus" in the spoken delta: the copy is now "250 kilocalories more than yesterday's plan".

### Lead
- German "weil %@" with main-clause fragments → "denn %@" (c27614c7); `coach.delta.reason.sessionClass` German to main-clause order.
- Contract gaps CB1–CB6 filed in `docs/API_REQUESTS.md`.
