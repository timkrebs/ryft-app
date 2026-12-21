# Package E · review round 1 (Codex adversarial review on the uncommitted tree, 20 Dec) and the lead's triage

Base `8f4a4639`, uncommitted tree after Codex E1 plus the lead's lint fix in `DirectionIntro.swift`.
Gate failure carried into the same fix round: `DirectionFirstRunETests/readingDataOfflineShowsOfflineLineAndFinishes()`
fails every run: `Caught error: .timeout("Offline (200 polls in 6.0 s)")` at line 203 (the live root never shows
`live_offline` on 8b). `DirectionLiveHostedTests/plusRendersWithoutPurchaseAccess` timed out once at 60 s in the
parallel run and passes alone (load; not ours).

| # | Sev | Finding (file:line) | Class | Lead's call |
|---|---|---|---|---|
| R1 | high | 8b's own `GET /v1/me/sync` read never records a `consent_required` refusal in `ConsentState` (OC:329-338); runCheck does (OC:1099-1111) | 1 | **fix**: share runCheck's gate handling (statusSpeaksForConsent, freshness) for the 8b read |
| R2 | high | Health Not now → Back to Wear → same wearable → Connected loop (OC:248-266) | 6 | **fix** |
| R3 | high | failed cold `/me` read + Health/Notifications writes a post-Health checkpoint; later `/me` success skips About you/Wear/Goal (OC:586-601) | 6 | **fix**: never write or honour a post-Health checkpoint while account prerequisites are unknown or unanswered |
| R4 | high | thrown/`.notAsked` Health request advances as skipped and bootstrap re-prompts later; `.unknown`/`.unavailable` count as granted (HealthPermissionView:55-65) | 6 | **fix** in the Direction path only |
| R5 | high | pending push kill switch (`newest` false) leaves step 10 visible with an inert Allow (DirectionLivePermissionGates:67-75) | 7 | **fix**: routing predicate and both actions require current and newest |
| R6 | high | real sign-out wipes Health settings and device selection; returning to A mid-Intro loses Readiness and can show Health again after the Intro | 3/6 | **fix if contained** in OC/DirectionLive; else residual with a test that documents it |
| R7 | high | Intro Recovery shows a value Today withholds (pending scoring, calibration) (DirectionLiveIntro:13-16) | 10 | **fix**: reuse Today's withholding; withheld → example |
| R8 | high | Intro copy describes the wrong score; example/estimate status only spoken, not visible | 10 | **owner**: the copy is the pending-wording list; a visible example marker isn't drawn in the frames → added to the pending list as a question, no new UI now |
| R9 | med | process killed between the Health sheet and its callback drops 8b (OC:931-941) | 6 | **fix**: account-bound awaiting-Health checkpoint written before the request, reconciled on launch |
| R10 | med | Connected shows "no confirmed data" after an acknowledged upload (no status read after the ack) (OC:374-385) | 6/10 | **fix**: one non-blocking, account-bound status read after the ack (coordinator read path, not Sync) |
| R11 | med | flag on→off→on restores `.setup` over newer legacy answers; fresh-grant omits `user.goal`/`goalDetail` (OC:248-253) | 7 | **fix** |

## Round 2

The regression tests below are in `RyftTests/Direction/DirectionFirstRunETests.swift`.

| # | Finding | Fix | Regression test |
|---|---|---|---|
| 1 · R1 | Completing the Intro cancelled a pending status read and lost a late body-only consent refusal. | `OnboardingCoordinator.swift:614` stops the timer and receipt observation. The reads check the account and withdrawal revision before accepting an answer. Withdrawal and account changes cancel outstanding work even after the checkpoint clears. | `r2_1_lateGateAfterIntro` |
| 2 · R1 | A gate-free status requested before a 403 could clear that newer refusal. | `ConsentState.swift:341,708` tracks the latest Direction consent refusal. `OnboardingCoordinator.swift:395,1227` requires a later request time to clear it, including when a check uses the stored account answer. A tie keeps the refusal. | `r2_2_refusalOrder` covers both arrival orders, a repeated refusal and a fresh check. |
| 3 · R6 | Changing Wear left stale tracker information on Notifications or sent a no-device account back to Reading. | `OnboardingCoordinator.swift:2053` stops the reading wait, replaces incompatible Health positions and rewrites the existing account checkpoint with the current no-device choice. A store wipe can then restore Readiness. | `r2_3_noDeviceAfterDecline`, `r2_3_noDeviceDuringReading` |
| 4 · R5 | A pending push disable during the iOS prompt still allowed registration. | `PushRegistrar.swift:63,160,208` checks both current and newest flags for Direction after authorization, on refresh and before sending the token. The legacy path keeps its current-flag check. | `r2_4_disableDuringPrompt` exercises both designs with a real pending flag update. |
| 5 · R10 | The status read after an upload could return a cached pre-upload body with no import coverage to trigger another poll. | `OnboardingCoordinator.swift:447` opens Connected immediately and schedules one more account-bound read at the end of the platform cache window using the receipt uptime and app clock. | `r2_5_cachedReceipt` |
| 6 · Legacy Health | The shared Health operation changed account-switch handling and the order of the skipped callback. | `HealthPermissionView.swift:54,80,105` restores the legacy methods from HEAD. Direction uses separate operations for account binding, retry and recording the deferral before its callback. | `r2_6_healthOrdering` exercises both paths. |

## Round 3: narrow adversarial review of the round-2 fixes (21 Dec, ConsentState and PushRegistrar)

The verdict was `needs-attention`, with three high findings, all class 1. It confirmed #4 (push) for both orders and found the legacy path, explicit grants and push re-enable intact. Codex E5 fixed the three findings, and I verified the fixes.

| # | Finding | Fix | Tests |
|---|---|---|---|
| 3.1 | A gate-free status asked after a 403 could come from the platform's 10 s cache and clear the refusal. | `ConsentState.canResolveConsent(askedAt:fromStatus:)`: a status resolves the refusal only if it was asked `statusCacheTime` or more after the refusal. A confirmed grant still resolves it at once. | `r3_1_statusCacheAfterRefusal(seconds:)`, `r3_1_confirmedGrantDuringStatusCache` |
| 3.2 | A late Direction status erased a newer enforced invite refusal. | `acceptStatus(…, resolvesInvite:)`: Direction-only reads pass `false`. The onboarding check (`:1228`) keeps `true`. | `r3_2_inviteRefusalOrder(refuseWhileHeld:gate:)` |
| 3.3 | Leaving Connected cancelled an in-flight poll and lost a late body-only `consent_required`. | The read runs in its own task through completion. The answer is recorded only if the flight, the account, the withdrawal revision and the agreement are unchanged. | `r3_3_connectedPollOrder(order:)` (6 cases) |
| Legacy | — | Flag off: `canResolveConsent` returns true and the check resolves both gates as at HEAD. | `r3_legacyStatusResolvesBothGates` |

The gate passed: lint, style, a strict build for testing, and 189 targeted tests with 0 failures. German was captured at AX5 under `build/scratch/e5-shots/`.
