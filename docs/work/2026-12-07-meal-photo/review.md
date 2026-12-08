# D3 review log

## Round 1: parts 1–3 (`ea9fb44c..0542044d`), code-reviewer and security-privacy-reviewer

| # | From | Severity | Finding | Decision |
|---|---|---|---|---|
| S1 | security | blocking | Try again re-read `GET /v1/me` for the revision, so a photo taken before a withdrawal and a new grant could go out under the new grant. The contract: the request carries the revision **as read when the photo was taken or chosen**. (The lead's part 3 prompt asked for a fresh read: the lead's error.) | Fix: keep the revision with the photo; Try again = new `client_request_id`, same revision; a `409` then drops the photo. |
| C1 | code | should-fix | Leaving after a confirm whose answer was lost (or cancelled while saving) sends `DELETE`; the meal may exist (`204` on a `confirmed` tombstone), the diary never hears, the user logs it twice. | Fix: with an unanswered confirm, `GET` the draft first; `confirmed` → read the meal and hand it to the diary, no `DELETE`. |
| C2 | code | should-fix | The photo `POST` reports `consent_required` to `APIStatus` (`reportsGates: true`); row 6 refuses regardless of `CONSENT_ENFORCE`, so one photo try can hold HealthKit uploads. | Fix: `reportsGates: false` on the photo route; the flow routes the 403 itself. |
| S2 | security | should-fix | `declined` requires a privacy version and a revision; without a config the user can't withdraw (Art. 7(3)). | Fix: only `granted` needs them; a `declined` is always offered. |
| S3 | security | should-fix | The cached `User` stores each purpose's `revision` on disk; the contract says a revision is not kept beyond the screen. | Fix: the cache keeps `choice`/`policy_version`/`decided_at`, the revision is written as `""`; the sending paths already re-read and refuse an empty revision. |
| S4 | security | should-fix | The JPEG stripper is a blocklist (keeps APP0 with a possible JFXX thumbnail, reserved markers, and everything after SOS). | Fix: allowlist (SOI, DQT, SOF0, DHT, DRI, SOS, scan, one EOI; drop APP0 too), truncate after EOI. |
| C4 | code | nit | A draft that arrives after 45 s is reported `.abandoned` and never deleted. | Fix: best-effort `DELETE` of that draft. |
| C5 | code | nit | `Retry-After: 0` resends the body at once, repeatedly. | Fix: floor the wait at 1 s. |
| C6 | code | nit | One malformed `ai_consents` entry drops the whole map. | Fix: decode entry by entry, skip a bad one. |
| C7 | code | nit | Only `.right` orientation tested. | Fix: test all 8. |
| C3 | code | process | `origin/main` has #205 since; the branch conflicts in `OnboardingCoordinator`, `AnalyticsErrorCode`, `APIErrorCode`, strings, STATUS, API_REQUESTS. | Lead merges `origin/main` before the PR and reviews the merged result. |
| S5 | security | owner | Recipient in the USA: transfer basis (DPF or SCCs + TIA), an Art. 9(2)(a) consent that names the USA, and whether Anthropic retains API inputs (else "the photo is not kept" is wrong). | Owner/lawyer; listed in the PR's open questions. |
| S6 | security | PR content | App Privacy label: "Photos or Videos", linked, app functionality (`docs/APP_STORE.md`). | Lead adds to `docs/APP_STORE.md` in this PR. |

All rows fixed in `8e47a822` (round 5), with tests that failed without the fix; S5 open with the owner, S6 in `8321a517`.

## Round 2: ui-validator on the captures (`f0b45f48`)

| # | Severity | Finding | Decision |
|---|---|---|---|
| U1 | should-fix | German Review showed the English Save caption (models built copy with `String(localized:)`). | Fixed in `8321a517`: models expose kinds/resources, views render with the view's locale. |
| U2 | should-fix | At AX5 the pinned bar takes about 40 % of the screen (spec: about a third). | Open, nit for the owner: the caption wraps to three lines at AX5; shortening the copy is an owner call. |
| U3 | should-fix | No Save-enabled capture. | Fixed: `review-ready-en.png`. |
| U4 | should-fix | The stitched capture repeated the pinned bar (a capture artifact; the screen pins one bar). | Fixed in the stitcher (`PagedWindowShot`, opt-in parameter). |
| U5 | nit | Hints 18 pt under the AI label (spec 12). | Fixed. |
| U6 | nit | Mock photo was a black square. | Fixed: a synthetic Core Graphics photo. |
| U7 | nit | "Could also be" and "Estimated" lines in the item header beyond the spec. | Kept: the contract asks to show alternatives as hints and the model's amount as an estimate. |

## Round 3: Codex review r1 and the owner's decisions of 2026-12-07

| # | Severity | Finding / decision | Fix | Test (fails without the fix) |
|---|---|---|---|---|
| F1 | high | A later grant could authorize a photo taken before a withdrawal (the revision was read after the photo, so an offline Try again could attach a newer revision). | The revision is read when the user picks Camera or Library, before either opens, and bound to that one photo (single-use source id). No read after the photo exists. A photo without a bound revision is never sent; a stale `409 consent_changed` drops it and asks for a new one. | `f1_sourceRequiresRevisionAndOfflineRetryKeepsIt` (4 cases) |
| F2 | medium | An open flow ignored a local gate closing. | Before every POST attempt (first send and each 503 / connection / App Attest resend) the newest recognition flag, diary access, Plus, age, account and local consent are rechecked (`MealPhotoAvailability.allowsCapture`); closed → no POST, flow closes, photo released. | `f2_closingALocalGateStopsTheFirstPostOrThe503Resend` |
| F3 | medium | The app-switcher snapshot could keep the photo. | Opaque theme-background cover over the whole flow whenever `scenePhase != .active`, no animation, hidden from VoiceOver. | `f3_privacyCoverAppearsBeforeBackgrounding`. **Device check by the owner** (the snapshot itself can't be checked in the simulator). |
| F4 | medium | Discard reported success when the DELETE never arrived. | Discard waits for the `204`. On failure the photo and all draft text are released, only the draft id stays, bound to the account; a quiet "will try again" screen; retried when connectivity returns or the entry opens; sign-out or an account switch drops it. | `f4_failedDiscardClearsTheSuggestionAndRetriesOnlyForItsAccount` (4 cases); `discardAndLeaveDeleteOnlyOnceEvenAfterFailure` line 229 changed to `.discardPending` (lead-authorised behaviour change) |
| F5 | medium | Consent copy promised more than the policy (#338). | `mealPhoto.consent.kept`: RYFT doesn't keep the photo; Anthropic may keep it if the law requires it or its safety checks flag it; suggestion text 24 h (EN, DE). | `f5_consentNamesRYFTRetentionAndAnthropicExceptionsInBothLanguages` |
| F6 | medium | Consent read-back ignored a newer choice. | Completion, the next step and the Profile card use the read-back; a newer decline closes capture and shows the decline. | `f6_aNewerDeclineControlsCompletionCaptureAndProfile` |
| D1 | owner | The Plus introduction sells photo meals. | `shippedInThisBuild = [.photoMeals]`; `PlusFeature.nutritionPhoto` follows `nutrition.recognition`. The pinned `shippedInThisBuild.isEmpty` (PlusProfileTests ×2) and the flag row (PlusLogicTests) changed on the lead's instruction; those scenarios now inject `shipped: []`. | `d1_photoEntryOpensPlusWhenPhotoMealsAreIncluded` |
| D2 | owner | Best match preselected; Save still needs the tap. | Already built; now pinned. | `d2_readyReviewPreselectsServerRankedCandidatesWithoutSaving` |
| D3 | owner | Compact Save bar at the largest sizes (was ~40 %). | At accessibility sizes the bar holds only Discard and Save (same style and size, capped at AX3 with the Large Content Viewer); the caption and footnote move to the end of the list. | `d3_saveBarIsCompactAtAccessibilitySizes`; capture `review-ready-en-ax5.png` |

Residuals:
- F4: the pending deletion lives in memory only. If the app is closed first, the draft stays on the server until it
  expires (24 h). If a confirm's answer was lost and the user then discards offline, the retry deletes without first
  checking for a saved meal; the meal stays saved (the DELETE answers `204` on a confirmed tombstone), but the diary
  sees it only on its next reload.
- F3: verified by test and preview only; the owner checks the app switcher on an iPhone.

Verified sound by both: no resend after 403/409 except App Attest (within 45 s); a new id per send; the 503 window;
units on confirm; tombstone fields; the TaskGroup race and epoch pin; no logging/disk/analytics of photo or draft text;
`allowedBehindInviteGate` only on decline and DELETE.

## Round 4: Codex review r2 (last round)

Fixes written by Codex, checked hunk by hunk by the lead. Each test was run once with its fix reverted (it failed) and
again with the fix (it passed), on iOS 27.2 with 1 worker.

| # | Severity | Finding | Fix | Test (revert-checked) |
|---|---|---|---|---|
| R2-1 | medium | The image POST ignored the local health-consent gate. | `allowsCapture` (before capture and every POST) needs the shared upload gate open (`UploadPath.mealPhoto`, `AppEnvironment.mealPhotoGate`, wired in `ScreenModels`, closed by default), and no recorded, in-flight or unresolved withdrawal and no consent refusal. | `healthConsentWithdrawalStopsTheNextPhotoAttempt` |
| R2-2 | medium | A second withdrawal could reuse the finished consent model without a POST. | `MealPhotoPrivacyCard.declineModel`: each Don't allow tap gets a fresh model; only the inline retry reuses the failed one. | `explicitWithdrawalAfterARegrantPostsAgainAndRetryReusesTheOperation` |
| R2-3 | medium | URLSession could send a queued photo after the gate check expired (`waitsForConnectivity`). | Own session for the image POST: `waitsForConnectivity = false`, no URL cache, 45 s request and resource timeouts; a drop comes back through `MealPhotoUpload`'s resend and the gate hook. | `imagePostFailsFastAndRechecksTheGateBeforeResending` |
| R2-4 | medium | The camera's Use Photo screen sat outside the privacy cover. | `MealPhotoPrivacyCover` is shared by the flow and the camera's full-screen content. | `cameraPresentationCoversItsContentWhenTheSceneIsInactiveOrBackgrounded` (renders the cover over a stand-in) |

Residual: R2-4 is verified by a rendering test only. Whether UIKit's app-switcher snapshot of the native camera
picks up the SwiftUI cover needs an iPhone: open the app switcher on Use Photo.
