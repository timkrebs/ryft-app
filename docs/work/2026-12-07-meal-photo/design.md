# D3 design: the meal-photo upload rules (`MealPhotoUpload`)

Scope: ticket 2's upload part and how ticket 3's view model uses it. Contract: `API.md` → Meal recognition from a photo
("What the app does", "One rule for every 503", the checks table) and Errors → Meal recognition. Plan: `plan.md`.

## Problem and constraints
One `POST /v1/nutrition/recognition/image` (one JSON body, base64 JPEG, ~0.3–1 MB encoded) must follow rules that
`APIClient`'s generic loop does not: the same request resent after a `503` or a dropped connection only while the resend
*starts* within 45 s of the first send; abandoned (not resent) if still open at 45 s; one App Attest resend inside the
same window; never resent after any other `403`, any `409`, `422`, `429`. Encoding and upload stay off the main actor;
time goes through `AppClock`; the request's account never changes under it.

## Options
1. **Rules in `APIClient`** (a per-route policy): no new type, but `exchange` grows a third retry mode for one route.
2. **A dedicated `URLSession`** (`waitsForConnectivity = false`, 45 s resource timeout): the OS enforces a deadline, but
   it restarts per resend (the window runs from the *first* send) and loses the useful wait through a short drop.
3. **A small type over a transport seam** (the lead's shape); `APIClient` makes one attempt per call
   (`unavailableRetries: 0, retriesRateLimit: false`; 401 refresh-once and App Attest renew-once stay inside). **Chosen.**

## Types and seams (`Ryft/Features/Nutrition/MealPhoto/`)
- `MealPhotoTransport` (protocol, `Sendable`): `post(encodedBody:beforeAttempt:) async throws -> NutritionRecognitionDraft`
  and `epoch() async -> Int`. Live: `PlatformAPI.postMealRecognitionImage(encodedBody:beforeAttempt:)` →
  `APIClient.exchange(..., unavailableRetries: 0, retriesRateLimit: false, reportsGates: true, beforeAttempt:)`; the
  epoch is `APIStatus`'s, read inside the live adapter only. Demo: `MockPlatformAPI` returns a mock draft. Tests:
  `FakeMealPhotoTransport` (scripted results, records bodies and attempt uptimes).
- `MealPhotoUpload`: a `Sendable` **struct**, not an actor: no state between uploads; the per-upload first-send stamp
  lives in a local `Mutex` box. Init: `transport`, `clock: any AppClock` (the existing seam, not new `now`/`sleep`
  closures), `window = .seconds(45)`, `dropPause = .seconds(1)`. Entry: `@concurrent func run(body: Data) async ->
  MealPhotoUploadOutcome` (never throws). Window arithmetic on `clock.uptime()` (monotonic), never `now()`.
- `MealPhotoPreparer`: `@concurrent static func body(image:clientRequestID:revision:context:) throws -> Data`: decode
  (`CGImageSource` thumbnail, transform applied, max 1568 px, never upscaled), JPEG ~0.8 without metadata, base64, JSON
  once. Every resend reuses these bytes.

## 1. Outcome
```swift
enum MealPhotoUploadOutcome: Sendable {
    case draft(NutritionRecognitionDraft)                  // 201, or 200 (a replay); the VM switches on draft.state
    case unavailable(Unavailable, requestID: String?)      // "not available right now" + Try again (new id)
    case quotaUsedUp(retryAfter: Int?, requestID: String?) // offer search
    case imageUnsupported(requestID: String?)              // choose another photo
    case gate(Gate, requestID: String?)                    // the screen the code names; that id is dead
    case featureOff                                        // hide the entry, refresh config
    case offline                                           // a no-network error that a resend cannot fix
    case signedOut                                         // the auth flow takes over
    case failed(APIError)                                  // anything else; Details = diagnosticDetails
    case cancelled                                         // the user, or the account changed: show nothing
    enum Unavailable: Sendable { case busy, switchClosed, windowClosed, abandoned, appAttest, rateLimited, serverError }
    enum Gate: Sendable { case aiConsent, healthConsent, plus, invite, consentChanged }
}
```
| Answer | Outcome |
|---|---|
| 200 / 201 | `.draft` (a 2xx this build can't decode: `.failed`) |
| 503, `Retry-After` < 60 (none: 5), resend would start before first + 45 s | wait, resend the same body |
| 503 otherwise | `.unavailable(.switchClosed)` if ≥ 60, else `.unavailable(.windowClosed)` |
| 401 after `APIClient`'s refresh-once (it signed out already), `APIError.signedOut` | `.signedOut` |
| 403 `app_attest_required` (thrown: the one renewal was refused or none was had) | `.unavailable(.appAttest)` |
| 403 `ai_consent_required` / `consent_required` / `plus_required` / `invite_required` | `.gate(.aiConsent / .healthConsent / .plus / .invite)` |
| 409 `consent_changed` | `.gate(.consentChanged)`: VM reads `GET /v1/me`; the user takes the photo again |
| 403 other or none, 409 other or none, 400, 413, 422 without code, 404 with a code, `notConfigured` | `.failed` |
| 404 / 405 / 501 without code | `.featureOff` |
| 422 `image_unsupported` | `.imageUnsupported` |
| 429 `recognition_quota` | `.quotaUsedUp`, no retry |
| 429 without code | `.unavailable(.rateLimited)`, no automatic retry (plan: no resend for any other 4xx) |
| 500, 502, 504, other 5xx | `.unavailable(.serverError)`, no resend |
| `URLError` `.networkConnectionLost`, `.timedOut`, `.notConnectedToInternet`, `.cannotConnectToHost`, `.cannotFindHost`, `.dnsLookupFailed` | a drop: pause 1 s, resend the same body if it starts before first + 45 s, else `.unavailable(.windowClosed)` |
| `URLError` `.dataNotAllowed`, `.internationalRoamingOff` | `.offline` |
| any other `URLError` (TLS, certificate, `badServerResponse`) | `.unavailable(.serverError)` |
| the 45 s deadline won the race | `.unavailable(.abandoned)` |
| `beforeAttempt` refused (`WindowClosed`) | `.unavailable(.windowClosed)` |
| `CancellationError` (user Cancel, or the epoch changed) | `.cancelled` |
The 1 s pause stops a hot loop on errors that fail at once (DNS); the window bounds the count. `exchange` also reports
`consent_required`/`invite_required` to `APIStatus` (`reportsGates: true`), which is right here; `ai_consent_required`
is not `isGate`, so it stays local to the sheet.

## 2. The 45 s race
```swift
let (sent, markSent) = AsyncStream.makeStream(of: Duration.self)   // first-send uptime, yielded once
return await withTaskGroup(of: Lap.self) { group in
    group.addTask { defer { markSent.finish() }; return .done(await attempts(body, markSent)) }
    group.addTask {
        for await first in sent { try? await clock.sleep(for: first + window - clock.uptime()); return .deadline }
        return .noSend                                  // the stream finished: there was never a first send
    }
    var lap = await group.next()!
    if case .noSend = lap { lap = await group.next()! } // .done may land just after .noSend
    group.cancelAll()                                   // reaches URLSession.data(for:) and every sleep
    if Task.isCancelled { return .cancelled }           // the user's Cancel wins over everything
    return lap.outcome ?? .unavailable(.abandoned, requestID: nil)
}
```
- Structured, no `Task.detached`, no stored tasks: the group returns only after both children ended, so nothing
  outlives `run`. Cancelling the VM's task cancels the group; `APIClient.perform` maps `URLError.cancelled` to
  `CancellationError` and records it as cancelled, not as a failure.
- **First send is stamped in the first `beforeAttempt`**: after the bearer and App Attest token awaits, right before
  `session.data(for:)` (`exchange` awaits nothing between them). Token latency (up to 3 s for a first App Attest token,
  a Supabase refresh) sent and counted nothing and must not eat the window. The stamp is slightly *before* the bytes
  leave (upload time counts), so the app closes early, never late. An exact stamp needs a task delegate in `APIClient`.
- `beforeAttempt`, on every attempt including `exchange`'s own 401 and App Attest resends: (a) epoch still the pinned
  one, else `CancellationError`; (b) first call stamps and yields; later calls throw `WindowClosed` once
  `uptime ≥ first + 45 s`. The race is the guarantee; (b) names the reason and keeps bytes from leaving at 44.99 s.
- Before each own resend (503, drop), check `uptime + wait < first + 45 s` *before* sleeping.

## 3. Connectivity and `waitsForConnectivity = true`
Keep the default session: its wait is what lets a resend after a short drop (lift, Wi-Fi to cellular) succeed, and the
race bounds it. A drop mid-upload is `networkConnectionLost` (an open connection never waits): resend after 1 s; that
resend waits for a path until the deadline. **Pre-check** in the VM: `env.connectivity.isOnline == false` before the
first send → the offline state without calling `run`; nothing was sent, so the photo and its id are kept for its retry.
The monitor is optimistic before its first update, so a send can still start offline and end `.abandoned` at 45 s; the
VM then shows the offline copy if `isOnline` is false. No monitor observation during the upload.

## 4. Account change and Cancel
`exchange` pins the epoch per call only; our resends are new calls and would read the *new* epoch, sending A's photo
and A's `ai_consent_revision` with B's token. So `run` pins `await transport.epoch()` at its start and checks it in
every `beforeAttempt` and after a draft returns (`exchange` doesn't re-check a 2xx): changed → `.cancelled`, draft
dropped. **Cancel** cancels the VM's upload task → `.cancelled` → back to the picker, image and body released. The
server may still store a draft (and count it); it expires in 24 h. The app never replays the id to find it.

## 5. Isolation
- Main actor: the `@MainActor @Observable` VM (states, `isOnline`, the `GET /v1/me` revision read, Cancel), the views.
- Off main (`@concurrent`): `MealPhotoPreparer.body` (decode, scale, JPEG, base64, JSON) and `MealPhotoUpload.run`
  (so `exchange`, URLSession and the draft decoding run off main under approachable concurrency). The photo arrives as
  `Data` (`PhotosPicker` `loadTransferable`; camera output encoded off main); main does only the preview thumbnail.
- Logs: status, code, `Unavailable` reason, attempt count, request ID. Never bytes, revision, draft text, tokens.

## 6. Tests (`RyftTests/MealPhotoUploadTests.swift`: fake transport + `TestClock`)
Advance the clock only once `pendingDeadlines` shows the expected wait (the hop issue in `TestClock`'s doc).
1. 201 → `.draft`; one attempt.  2. 503 `Retry-After: 5`, then 201 → two attempts, identical bodies, second at +5 s.
3. 503 `Retry-After: 10` each time → resends at 10, 20, 30, 40; none at 50 → `.windowClosed`.
4. 503 `Retry-After: 60` (and 120) → one attempt, `.switchClosed`, no sleep registered.
5. 503 at 44 s with `Retry-After: 1` → no resend.  6. Transport hangs → `.abandoned` at 45 s, it saw cancellation, one attempt.
7. `networkConnectionLost` at 3 s → same body at 4 s; a drop at 44.5 s → `.windowClosed`.  8. `dataNotAllowed` → `.offline`.
9. `beforeAttempt`: stamps once; passes before 45 s; throws at ≥ 45 s (the App Attest resend path).
10. Thrown `403 app_attest_required` → `.appAttest`, no own resend.
11. One attempt each, the mapped case: 403 `ai_consent_required`/`consent_required`/`plus_required`/none, 409
    `consent_changed`/none, 422 with/without `image_unsupported`, 429 with/without code, 404 with/without code, 500, 401.
12. Cancel mid-request → `.cancelled`, transport cancelled; Cancel during a 503 wait → `.cancelled`, no resend.
13. Epoch changes during a 503 wait → `.cancelled`, no resend; changes before a 201 returns → `.cancelled`.
14. Preparer: `FF D8 FF`, upright, long edge 1568 (smaller never upscaled), no EXIF/GPS/TIFF orientation.

## What could go wrong
- App backgrounded mid-upload: URLSession pauses, `uptime` runs on → `.abandoned` on return. Accepted for alpha.
- Window tests flake if they advance before the sleep registered (see the test note).
- `APIStatus`'s 503 notice never shows for this route (`unavailableRetries: 0`); the sheet's "still working" state does.
