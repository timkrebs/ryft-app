# T6 design note: how Today reads and shows the coach brief (RFT-171, PR 2)

Contract: `GET /v1/coach/brief[?day=]` (platform PR #316, API.md "Coach — the daily brief": the checks table,
"Which day", "What the app does"). Behind `today.recommendation`. Computed on read. Wire type `CoachBrief`
(`Networking/Models+Coach.swift`, PR 1). Mapper `CoachBriefPresentation` (PR 1). No ADR: every choice below follows a
precedent that is already in the code (`RecoveryCheckinStore`, `RyftAgeViewModel`, `FlagStore`).

## 1. The call, the seam, the error mapping

**Decision.** `func coachBrief(day: String?) async throws -> CoachBrief` goes on `PlatformAPI`, in a new `// Coach`
group next to "Recovery without a watch". Both sides of the seam implement it:
- live: `Networking/APIClient+Coach.swift`, `send("GET", path: "/v1/coach/brief" + (day.map { "?day=\($0)" } ?? ""))`.
- demo, previews and tests: `MockPlatformAPI.coachBrief(day:)`, which calls `try enter("coachBrief")` (so faults and
  `count` work), then returns `coachBriefOverride ?? MockCoach.brief(scenario, on: accountToday)`. Add
  `"/v1/coach/brief": "coachBrief"` to `FaultInjection.routes`, add `coachBriefLive = true` (`false` answers
  `404`, like `journalLive`), and in DEBUG read `-RyftCoachBrief mara|jonas|stale|…` (default `mara`, fixture 1).
  The mock moves the fixture's `day`/`as_of` to the account's today, or to yesterday for `stale`. Without that,
  2027-01-18 would be a future day.

**Today never sends `day`.** The server decides between today and yesterday (`stale`). `?day=` is there only for a
later history view, so a `422` can't happen from Today.

**The read goes through `env.reads`** (ADR 0001, one retry layer). This needs a new `ReadResource.coachBrief`
(`Persistence/Repository.swift`, display name "Coach brief" for Sync details), with
`ReadKey(.coachBrief, id: <owner generation>)`. The scheduler already coalesces, budgets, honours `Retry-After`,
sends nothing offline and records the read for Sync details. Other resources never raise Today's refresh-issue card
(`AppState.issue`), so a failed brief can't put up "Couldn't load today". RyftAge's hand-rolled `singleAttempt`
backoff is the pattern **not** to copy.

| Outcome | Inside the fetch / model | Shown |
|---|---|---|
| `200` | store it in memory and in the cache (§2), `availability = .live` | the card. Dated when `day` < the account's today |
| `404` without a `code` (also 405/501, `isEndpointMissing`) | caught **inside** the fetch closure and returned as `.notLive`, as `RecoveryCheckinStore.readStatus` does, so the scheduler records a success and not a failure | hidden, along with the Why sheet. **Nothing local is dropped** (the cached doc stays). `notLive` is memory only: it resets when the account, Demo or the flag changes, and on the next launch |
| `503` / `429` / timeout / 5xx | the scheduler retries up to its cap, then throws, and its `Retry-After` hold stops automatic re-reads | the brief shown before stays. Never an error card for the brief |
| offline | the scheduler sends nothing and returns nil | the cached brief, dated if it is not today's (§2) |
| `403 invite_required` | the gate is the onboarding coordinator's job (status line) | hidden. Not cached over |
| `401` | APIClient refreshes once, then signs out (wipe) | — |
| decode failure, `400`, `422`, other | logged with the request ID only, **no brief values** | the brief shown before stays |

## 2. Cache: yes, a per-account `CachedDocument`

| Option | For | Against |
|---|---|---|
| Memory only (RyftAge) | nothing on disk | a cold start offline or before the read shows no card, and the card jumps in on every launch. Offline-first fails |
| **`CachedDocument` "coach.brief" via `env.accountDocuments`** | offline-first ("the network only revalidates"). The same path, store and wipe as `recovery.status`. Demo writes nothing (`accountDocuments` is nil in Demo) | derived health data on disk |

**Choice: cache it.** Store `Cached { account: String?; brief: CoachBrief; fetchedAt: Date; grant: Consent? }` per
account.
- **What is shown is derived, not stored.** It shows when `enabled && availability != .notLive && brief.day >=
  accountToday − 1`. It is dated (the "From yesterday · Sun 17 Jan" line, **not greyed**) when `brief.day <
  accountToday`. That covers both `stale: true` and an offline copy from yesterday. Older copies are hidden.
  `accountToday` comes from `AccountClock(user.tz)`, as in the recovery store.
- **Privacy.** The brief holds derived health data (the recovery reason values, the strain range, the fuel kcal and
  grams, the status stance). It sits in the same SwiftData store with the same protection as `CachedDay` (the
  recovery and HRV values) and `recovery.status`, which are already on disk, so the class of data on the phone is
  not new. It goes in every `Persistence.wipe` (sign-out, account switch, deletion).
- **Consent (review round 2, 1).** `grant` is the account's consent as RYFT confirmed it when the read was asked:
  `env.confirmedConsent()`, the stored `GET /v1/me` → `consent` (`AppState` wires it from the `Repository`;
  `consentedPolicyVersion` reads the same closure). This phone's `withdrawnAt` alone isn't enough: a withdrawal on
  another device leaves it nil, and only `GET /v1/me` → `consent: null` says so.
  - **Shown** (signed in) only while `sameGrant(cached.grant, confirmedConsent())` (both known, the same
    `policy_version`, `granted_at` under a second apart: `ConsentState.sameGrant`), `withdrawnAt == nil` and no
    withdrawal is on its way. No stored user shows nothing. Demo has no grant and skips the check (it writes nothing).
  - **Kept:** `load()` captures the grant before the read and keeps the answer only when the task isn't cancelled, a
    grant exists and it is still the account's.
  - **Deleted:** a consent `ObservationWatch` on `confirmedConsent()` and `withdrawnAt` calls `consentWithdrawn()`
    (the document and memory go, a read in flight is dropped) once the cached grant no longer stands; `restore()` and
    the start of `load()` run the same check. An agreement again the same day is a new `granted_at`, so the old copy
    never matches again. A copy from before `grant` existed decodes without one and is deleted.
- **No brief value goes into analytics events, `os_log`, Sync details or Copy diagnostics.** Only the resource name,
  status and request ID go there (API.md "What the app does", the privacy note in §10).

## 3. Who owns the state: `CoachBriefModel` in `ScreenModels`

**Choice:** `Features/Coach/CoachBriefModel.swift`, `@MainActor @Observable final class`, built once in
`ScreenModels` (`let coachBrief`) and registered with `state.forgetsAccountState { coachBrief?.forget() }`. It is
**not** folded into `TodayViewModel`, for three reasons. Today's model is already 1.7k lines. Step 4's coach rows in
Fitness, Nutrition and Sleep read the same brief and open the same sheet, so the brief must have one owner and not
one copy per tab. `JournalStore` and `RecoveryCheckinStore` are the precedent: shared, owned by `ScreenModels`.

- **Stored:** `brief: CoachBrief?`, `fetchedAt`, `availability (.unknown/.live/.notLive)`, `generation`.
- **Derived:** `card: CoachBriefPresentation?` (nil = hidden) and `isDated`. The mapper runs on main: it is small
  and pure.
- **Gate:** `AppEnvironment.coachBriefEnabled = flags.isOn(.todayRecommendation) && flags.newest(.todayRecommendation)
  && (isDemo || auth.isSignedIn)`, the same as `recoveryCheckinEnabled` and `ageEnabled`. `isOn` means the card
  appears only on the next appearance, never mid-scroll. `newest` means a remote off hides it at once (kill
  switch). **`load()` returns before any request when the gate is off.**
- **Late answers:** an answer is applied only when `generation` and `AccountBinding` are unchanged after the await
  (the RyftAge and recovery pattern).
- **Flag:** `FeatureFlag.todayRecommendation = "today.recommendation"`, compiled default off. In
  `MockPlatformAPI.demoFlags` **DEBUG only**: App Review can open Demo data in Release, and the brief stays
  allow-list-only until the January privacy version.

**When it reads.** One `.task(id: CoachBriefLoadKey)` on Today, keyed on `(AccountBinding, enabled, accountToday,
model.lastUpdated, isOnline)`.

| Trigger | Covered by |
|---|---|
| Today appears | `.task` |
| Pull to refresh, Try again | today's revalidation moves `lastUpdated` |
| Sync completes or a silent push lands (the morning input that ends `stale`) | Today's day is rewritten, which moves `lastUpdated` |
| Scene becomes active | RyftApp's foreground revalidation moves `lastUpdated`. The flag switches on the same appearance (`applyPending`) |
| Midnight or a time-zone change | `accountToday` |
| Coming back online | `isOnline` |

Every trigger passes `scoresUpdatedAt: model.lastUpdated`, and `load()` reads with
`ReadMode.changed(since: max(scoresUpdatedAt, the account's midnight))` (review round 2, 3). A trigger joins a flight
in flight only when that flight was asked at or after `since`; one asked before it (yesterday's brief out when the
morning's scores land, or a read from before midnight) gets one shared follow-up read, so its answer is never the
pre-update brief. There is no extra timer.

**Strain so far** (the Train needle) is not in the brief. TodayView passes Today's own value with its day:
`TodayContent.strainSoFar: CoachBriefModel.DayStrain?` (`day`, `value`) from `tiles.source`'s `day` and `strain`
(review round 2, 2). The model draws the needle only when the brief isn't dated and `strainSoFar.day == brief.day`.
A strain of another day (the tiles still on an earlier score, or already on a later one) goes to the mapper as
`scoreIsOtherDay`: no needle, the range-only caption. A dated brief gets no strain at all: today's strain against
yesterday's range would be a false comparison.

## 4. The Why sheet

- In TodayView, use `@State private var whyOpening: CoachWhyOpening?` and `.sheet(item: $whyOpening) {
  CoachWhySheet(model: screens.coachBrief, opening: $0).presentedRoot() }`. That is the same pattern as
  `checkinSheet` and `addingActivity`. The card's button sets `CoachWhyOpening(section: nil)`.
- `struct CoachWhyOpening: Identifiable, Hashable { let section: CoachWhySection? }` and `enum CoachWhySection {
  training, recovery, fuel, yesterday }`, in `Features/Coach/`.
- The sheet reads the **live model** (not a snapshot), so a refresh while it is open updates it.
  `.onChange(of: screens.coachBrief.card == nil)` closes it (a 404, the kill switch, an account change). The
  account-change reset closes it as well, like `resetLogging()`.
- **Open at a section:** each section carries `.id(section)`. The sheet's `ScrollViewReader` calls
  `scrollTo(opening.section, anchor: .top)` on appear, without animation under Reduce Motion. Step 4 needs no new
  type: a coach row in Fitness, Nutrition or Sleep sets `CoachWhyOpening(section: .training/.fuel/.recovery)`. To
  keep that to one line per tab, ship `View.coachWhySheet(_ opening: Binding<CoachWhyOpening?>, model:)` in
  `Features/Coach/` now and have Today use it first.

## 5. Tests the implementer writes

`RyftTests/CoachBriefModelTests.swift` (Swift Testing, `AppEnvironment.test`, `TestClock`, `MockPlatformAPI`, own
defaults suite):

| Case | Assert |
|---|---|
| flag off (`isOn` false), and `isOn` true with `newest` false | `card == nil`, `api.count("coachBrief") == 0` after `load()` |
| `404` without a code | card hidden, cached doc **still there**, a second `load()` on the same binding sends nothing, a flag or account change probes again, the read record is not a failure |
| `503` with `Retry-After: 5` and a brief on screen | brief kept. An automatic `load()` within 5 s sends nothing, a user-initiated one does |
| offline, with cached briefs of today, yesterday and 2 days ago | no request. Today's undated, yesterday's dated, the older one hidden |
| `stale: true` (the stale fixture) | dated. A `lastUpdated` change with fixture 1 → undated |
| success (fixture 1) | card is set, doc `coach.brief` is written for the account. Demo writes no doc |
| account switch, Demo toggle, sign-out wipe | memory cleared. Another account's doc is never shown. A late answer from before the switch is dropped |
| consent withdrawn after caching | the cached brief is not shown until a new read |
| dated brief | `strainSoFar` passed to the needle is nil |

Also:
- `APIClientCoachTests`: path `/v1/coach/brief` without a query, and `?day=` when given.
- `MockPlatformAPI`: serves fixture 1 by default and fixture 2 with `jonas`, both rebased to today.
- `FaultInjection.parse` knows the route.
- `FeatureFlagsTests`: `today.recommendation` defaults to off, and is in `demoFlags` in DEBUG only.
- UI test (`RyftUITests/TodayCoachBriefUITests.swift`, Demo):
  - the card is under the tiles and above My Day;
  - a tap opens the sheet with Training, Recovery, Fuel and Close;
  - `-RyftCoachBrief jonas` shows `ease`;
  - `-RyftFault "/v1/coach/brief=404"` shows no card, and Today is otherwise unchanged.

## Files and owners (keep the writers apart)

| Owner | Files |
|---|---|
| **sync-engineer** (seams, Networking, Persistence) | new `Networking/APIClient+Coach.swift`. `Environment/PlatformAPI.swift` (protocol method, `MockPlatformAPI.coachBrief`, override, `coachBriefLive`, `-RyftCoachBrief`, `demoFlags`, `FaultInjection.routes`). `Environment/Seams.swift` (`FeatureFlag.todayRecommendation` + `compiledDefault`). `Environment/AppEnvironment.swift` (`coachBriefEnabled`). `Persistence/Repository.swift` (`ReadResource.coachBrief` + display name). Tests: `APIClientCoachTests`, the FaultInjection and flag tests |
| **ios-developer** (Features, App) | new `Features/Coach/CoachBriefModel.swift`, `CoachWhySheet.swift`, `CoachWhyOpening.swift` (+ `coachWhySheet` modifier). `App/ScreenModels.swift` (one property + forget). `Features/Today/TodayView.swift`, `TodayLayout.swift` (placement, task, sheet). `Features/Today/TodayViewModel.swift` (`TodayContent.strainSoFar` only). Tests: `CoachBriefModelTests`, the UI test |
| **localization-editor** (T7) | new keys: "Coach brief" (Sync details) + the sheet and card strings |
| read-only here | `Models+Coach.swift`, `Preview/MockCoach.swift`, `Features/Coach/CoachBriefPresentation.swift` (PR 1). If MockCoach needs a `brief(_:on:)` rebase helper, sync-engineer adds it in PR 2 |

**Order:** sync-engineer first (the seam compiles on its own and the mock serves fixtures). Then ios-developer.
`docs/ARCHITECTURE.md` §8 gets a gate row for `today.recommendation` (the coach brief card and the Why sheet).

## What could go wrong

- The mock fixtures aren't rebased → the "future" brief shows undated in Demo. The rebase helper is covered by a test.
- `lastUpdated` doesn't move while only `syncStatus` changes → `stale` lingers until the next today revalidation.
  This is acceptable: today's score landing always rewrites the day.
- A long `Retry-After` from the platform → the card shows the last brief, dated where that applies. It never shows
  a spinner or an error.
