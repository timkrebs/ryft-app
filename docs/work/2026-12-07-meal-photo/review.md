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

Verified sound by both: no resend after 403/409 except App Attest (within 45 s); a new id per send; the 503 window;
units on confirm; tombstone fields; the TaskGroup race and epoch pin; no logging/disk/analytics of photo or draft text;
`allowedBehindInviteGate` only on decline and DELETE.
