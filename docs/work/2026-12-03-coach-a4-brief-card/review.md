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

## PR 2 `feat/coach-brief-card`, round 1 (read-only, 2026-12-03)

No blockers from code-reviewer, security-privacy-reviewer or ui-validator. Fixed in 9060838d:

| Finding | From | Resolution |
|---|---|---|
| Post-await guard untested (late answer after `forget()` / flag off) | code-reviewer | `beforeCoachBrief` hold in the mock, two tests |
| Cached brief shown during an unanswered withdrawal | code-reviewer, security | hidden while `withdrawalUnresolvedSince` / `withdrawalInFlight` |
| Withdrawal only hid the cache; re-consent offline could show it again | security | the doc is deleted when a withdrawal is recorded (the hook chained, not replaced) |
| Not-served state reset only via Today's task | code-reviewer | resets on any `enabled` change |
| Mapper ran on every Today redraw | code-reviewer | memo on (brief, strain so far, locale, day) |
| CHANGELOG line for a dark feature | code-reviewer | added, behind the flag |
| `OutlineTag` capsule broke at AX3 | ui-validator | rounded rectangle and padding at accessibility sizes |
| German times in 12-hour format | ui-validator | the simulator forced 12-hour time; a `de_DE` test pins 21:15–21:45 and 06:30 |
| Why-sheet section titles on `textTertiary` | ui-validator | `textSecondary` |

Follow-ups, not fixed: the export of `GET /v1/coach/decisions` before the January privacy version (security);
an answer applied after its caller is cancelled; a UI check of open-at-section (step 4); a 403 followed by offline
shows the cache again (low risk: the user's own data).

### Lead (PR 1)
- German "weil %@" with main-clause fragments → "denn %@" (c27614c7); `coach.delta.reason.sessionClass` German to main-clause order.
- Contract gaps CB1–CB6 filed in `docs/API_REQUESTS.md`.

## Codex r1 (architect, both PRs against `main`), fix round 1 of 2

### Verified (before fixing)

Each test was written first and run on the head before the fix (#183 `a05ded32`, #184 `7077bf96`, iPhone 18 Pro simulator,
iOS 27.2). "Fails" means a red test on that head. A fix goes in the PR that owns the code.

| # | Finding | Holds? | Test (fails on the old head) | Fix | PR |
|---|---|---|---|---|---|
| 1 | [high] Cache and in-flight brief bound only to this phone's withdrawal marker | yes | `aRemoteWithdrawalHidesAndDeletesTheBrief`, `aBriefInFlightAcrossARemoteWithdrawalIsDropped` | `env.confirmedConsent` (the stored `/v1/me` grant); `Cached.grant`; shown and kept only while policy + `granted_at` match and no local withdrawal; a consent watch deletes a copy under another grant (memory and disk); no read without a grant | #184 |
| 2 | Needle compares the phone's day score with the account's day brief | yes | #184: model test; #183: `aScoreFromAnotherDayShowsTheRangeOnly` (new mapper input) | #183: `scoreIsOtherDay` gives range only, no needle; #184: score's day travels with its strain | #183 + #184 |
| 3 | A newer trigger joins the old flight and keeps the pre-update brief | yes | `aTriggerDuringAFlightGetsAFollowUp` | `load(scoresUpdatedAt:)` reads `.changed(since: max(scores updated, account midnight))`; Today passes `lastUpdated` | #184 |
| 4 | Stale Why sheet calls Jan 16 "Yesterday" | yes (code read; the sheet uses a fixed word) | `staleYesterdayTitleIsTheDate` (en_GB, de_DE), `freshYesterdayTitle` (new title field) | #183: `Yesterday.title` = the short date of brief day − 1 unless that day is yesterday; #184: sheet uses it | #183 + #184 |
| 5 | `deficit_reason` `availability` claims under-plan intake | yes | `availabilityDeficitMakesNoIntakeClaim` (fails); `unknownDeficitReasonIsNeutral` (passes: lock-in) | `availability` falls to the neutral paused/halved sentence; `coach.deficit.availability` removed | #183 |
| 6 | Paused line says all targets are off while fuel and sleep show | yes | `pausedFixtureSaysRangeOnlyAndKeepsFuelAndWindow` | `coach.line.paused`, `coach.why.status`: training range only (EN, DE) | #183 |
| 7 | Rest-day delta ignores macro deltas; omitted protein decodes as 0 | yes | `deltaOmittedMacroDecodesNil`, `restDeltaNamesCarbAndProtein`, `restDeltaZeroEnergy`, `restDeltaPositiveFallsBack` (3 cases); `nonRestSessionClassDeltaStaysNeutral` (passes: lock-in) | `CoachFuelDelta` macros `Int?`; REST + `session_class` + carb < 0 → "less carbohydrate on a rest day", "protein unchanged" only for a served 0; an increase gets the plain line | #183 |

Not in this round: the push strings for `MORNING_SCORE_BODY_BRIEF` and `COACH_GUARDRAIL` (waiting for #324's keys). The
German stance words wait for the owner. Follow-up: a stale brief's "vs yesterday's plan" delta line has the same
relative-day issue as finding 4.

### Review of the fixes (read-only)

| Finding | From | Resolution |
|---|---|---|
| A disk copy survives a remote withdrawal when nothing is in memory (gate off, no load yet) | security-privacy | the consent watch deletes a disk copy whose grant no longer stands; `aRemoteWithdrawalDeletesACopyNeverLoaded` |
| A grant change A→B with nothing kept never asks again | code-reviewer | the watch tracks the standing grant; any change to a grant with nothing kept moves the owner; `aGrantStoredAfterAReadAsksAgain` |
| A read is sent that can never be kept (no stored user) | code-reviewer | no read without a confirmed grant (signed in) |
| No test crosses the account's midnight or cancels the first caller | code-reviewer | `aFlightAcrossTheAccountsMidnightGetsAFollowUp` (kills the no-midnight mutant); `aCancelledCallerKeepsNoPreUpdateAnswer` pins the outcome; the `!Task.isCancelled` guard stays as a defence (its race isn't reproducible here) |
| `granted_at` tolerance (1 s) could admit an old copy if the platform reused `granted_at` on a same-version re-grant | security-privacy (nit) | open: platform question, not checkable from the app |

Local only: `TodayTwoUpTileTests` (2 layout cases) fail on the iPhone 18 Pro / iOS 27.2 simulator on both branches,
including #183, which doesn't touch Today.

## Codex r2 (architect, both PRs), the last fix round

Each test was written first and run red on the old code (#183 `18c28019`, #184 `a07bc1e8`, iPhone 18 Pro, iOS 27.2).
For finding 5, Today's trigger was first moved into `AppState.scoresUpdatedAt` with its old body (`detailFetchedAt`),
and the test was red against that.

| # | Finding | Holds? | Test (red on the old code) | Fix | PR |
|---|---|---|---|---|---|
| 1 | [high] A late `PATCH /v1/me` answer restores a withdrawn grant | yes: a GET doesn't advance the user-change count, so the PATCH answer is written through with grant A | `aLatePatchAnswerNeverRestoresAWithdrawnGrant` | `Repository.confirmedConsent()`: a record only `GET /v1/me` (latest `askedAt` wins) and this phone's withdrawal write; `env.confirmedConsent` reads it; analytics keeps the stored user | #184 |
| 2 | [high] A retry is sent after a withdrawal with nothing cached | yes | `aWithdrawalDuringA503BackoffSendsNoRetry` (remote `consent: null` and this phone's `DELETE` in flight) | `mayAsk(under:)` before every attempt (owner, gate, grant, no withdrawal in flight); any grant change moves the owner, cache or not | #184 |
| 3 | [medium] A same-version re-grant within 1 s reuses the old brief | yes: 1 s tolerance; the store kept whole seconds | `aSameVersionRegrantWithinASecondDiscardsTheOldBrief`, `aResponseHeldAcrossASameVersionRegrantIsDropped`, `theGrantsIdentityIsItsServedTimeExactly` (µs, through the store) | `Consent.grant` = `granted_at` as served, encoded as that text; exact equality. No grant ID in the contract: CB7 | #184 |
| 4 | [medium] A 404 verdict outlives a new grant | yes | `aNewGrantClearsAnOld404Verdict` | a grant change resets `availability` to `unknown` | #184 |
| 5 | [medium] A history score write never queues a coach follow-up | yes: the key used `detailFetchedAt` only | `aHistoryScoreWriteQueuesAFollowUp` | `AppState.scoresUpdatedAt` (the newer of detail and `scoreFetchedAt`) keys Today's coach task and its `since` | #184 |
| 6 | [medium] Stale Why delta and effect copy say yesterday/today | yes | `staleDeltaLineIsDated` (5 deltas × en_GB, de_DE), `staleDeltaLineReadsAsTheSpecWrites`, `staleEffectLinesAreDated`; `freshDeltaAndEffectKeepTheirWords` (lock-in, passes) | dated variants from the served day and the day before it (12 keys, EN + DE) | #183 |

Changed by finding 3: `aCopyFromAnotherGrantIsDeletedNotShown` used to pin the 1 s tolerance (0.4 s = the same grant).
It now pins exact identity: 0.4 s is another grant.

Also green after the fixes, one class per run: `ConsentGateTests`, `ConsentAgreeTests`, `BodyDetailsTests`,
`ProfileDataTests`, `MirrorDecodingTests`, `WithdrawalHoldModelTests` (`Consent` equality is now by `grant`).

Open, not in this round: the card's Fuel row (`coach.fuel.delta`, "vs yesterday's plan", and its two VoiceOver
strings) has the finding 6 wording on a stale brief. The first launch of this build has no consent record, so the brief
stays hidden until the next `GET /v1/me` (fail closed).
