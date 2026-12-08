# T1 design note: status, coach rows, guardrail, setup, notifications (RFT-171, steps 3–5)

Contract: the status switch (platform #281 contract, #287 served: `GET`/`PUT`/`DELETE /v1/me/status`,
`DailyScore.athlete_status`, `Trend.status_periods`), the brief (#316, #321) and A3's push (#324: `COACH_GUARDRAIL`).
Builds on the step-2 note (`docs/work/2026-12-03-coach-a4-brief-card/design-note.md`). The consent and grant hardening of
`CoachBriefModel` stays as it is: nothing here changes what the brief caches, when it is shown, or `mayAsk(under:)`.
New code touches the model only through `load(userInitiated:scoresUpdatedAt:)` and `presentation(strainSoFar:locale:)`.

**No ADR.** Each choice below follows a precedent already in the code, and each one names it. The one rule that comes
close to "the phone computes no scores" is leaving status days out of trend averages. The precedent is the usual range,
which the card already computes as mean ± SD from the served points (§P5-5.2). That rule goes in `docs/CHART_STYLE.md`,
not in an ADR.

**Names.** The keeper's types use `AthleteStatus`. The app already has `APIStatus`, `APIClientStatusTests` (HTTP status
codes) and `RecoveryCheckinStore.readStatus`, so every new type here uses the `AthleteStatus` prefix and never a bare
`Status…`.

---

## 0. Changes the keeper's draft needs (blocking for T3)

I read the api-contract-keeper's work in progress (`Models+Status.swift`, `APIClient+Status.swift`, `PlatformAPI.swift`,
`Models.swift`). Their draft needs four changes before T3 builds on it:

| # | Where | Change | Why |
|---|---|---|---|
| K1 | `APIClient+Status.swift` `putStatus` | Send it with `exchange("PUT", …, reportsGates: false)`, then `Self.decode(StatusState.self, from:)`, like `patchMe` for body details | With `send`, a `403 consent_required` reaches `APIStatus.observe` → `onGate(.consentRequired, true)` → `ConsentState.refused`. That closes **every** upload gate (HealthKit sync, activities, Train) and puts up the consent gate. No privacy version names the status yet, so every non-normal `PUT` would do this today. A status write must never move an app-wide gate. `invite_required` on `PUT` is learned from `GET /v1/me/sync` as before |
| K2 | `Models.swift` `TrendSeries` | **Encode** `statusPeriods`: add the key to the encoder, but keep the lossy decode | Insights paints only from the cache: `InsightsViewModel.card` → `state.cachedTrend` → `Repository.trend` → `CachedTrend` via `WireCoding`. If the field is never encoded, no status period ever reaches a card. Then AC 3 can't be met, and every average would include status days. The privacy hygiene that replaces "never encoded" is in §3.4. `DailyScore.athleteStatus` stays never-encoded: nothing in A4 reads it |
| K3 | `MockPlatformAPI.trends` / `MockData.trend` | Attach `statusPeriods` from `MockStatusPeriods` (overlapping `[from, to]`, newest first) while `remoteConfig.flags["today.recommendation"]` and `statusConsentNamed` hold, else `[]` | Demo and the UI test need marks after a write, as the server serves them |
| K4 | `MockPlatformAPI` | Add `beforePutStatus: (@Sendable () async -> Void)?`, a hold like `beforeCoachBrief` | Tests for late answers after an account switch |

---

## 1. Status owner (step 3)

### 1.1 Options

| Option | For | Against |
|---|---|---|
| Put the status in `CoachBriefModel` | one object | mixes a read-only cached document with writes, and the brief's consent hardening would have to reason about writes. The model is 360 lines and reviewed twice |
| Status state inside `AthleteStatusSheetModel` only | small | the card control's availability (`404` → hidden), the post-write fan-out and `forget()` need an owner that outlives the sheet |
| **`AthleteStatusStore` in `ScreenModels`** | one owner, the same shape as `JournalStore` and `RecoveryCheckinStore`. The sheet is a per-opening model over it, like `CheckinSheetModel(store:)` | one more store |

**Choice: `Features/Coach/AthleteStatusStore.swift`**, `@MainActor @Observable final class`. ScreenModels builds it once
(`let athleteStatus`) and registers it with `state.forgetsAccountState { athleteStatus?.forget() }`. The sheet is
`Features/Coach/AthleteStatusSheetModel.swift` (per opening, `Identifiable`) and `AthleteStatusSheet.swift`.

### 1.2 State

| Stored | Derived |
|---|---|
| `state: StatusState?` (**memory only**), `fetchedAt` | `canSetStatus: Bool` = `env.coachBriefEnabled && availability != .notWritable && availability != .notServed` |
| `availability: .unknown / .live / .notServed (GET or PUT normal 404: an older server) / .notWritable (a non-normal PUT 404: the flag is off for the account)` | `current: StatusPeriod?` = `state?.current` |
| `generation`, `writing: Bool` | `owner = (AccountBinding(env), generation)`, the RyftAge and recovery pattern |

- **Gate:** `env.coachBriefEnabled`, the same flag and the same rule, so it is reused and not copied. The control exists
  only on the brief card, so it is offered only while the card shows. The flag's newest-off kill switch hides both.
- **Memory only, no cache.** The status is health data, and the card already knows "a status is set" from the brief
  (stance `paused`), which is cached under its grant. The sheet is the only reader, and it is useful only online,
  because writes need the network. A cache would need a second copy of the brief's grant binding (CB7), and that is
  something to delete, not to add.
- **Read:** `GET /v1/me/status` through `env.reads` with a new `ReadResource.athleteStatus` (display name "Status" in
  Sync details), `ReadKey(.athleteStatus, id: String(generation))`, `.latest`, when the sheet opens. A `404` without a
  code is caught inside the fetch closure and returned as `.notServed`, as `RecoveryCheckinStore.readStatus` does, so the
  scheduler records a success. Offline: the scheduler sends nothing. The sheet shows the last state, if there is one, or
  the brief-derived line ("Your status is set."), and Save is disabled with an offline note. Never a blank sheet.
- **Late answers** are applied only when `owner` is unchanged after the await.

### 1.3 Writes

`set(_ input: StatusInput, until: String?) async -> AthleteStatusWriteResult` and `clearHistory() async -> …` (DELETE).
Both go through `SettingsWrite.answer(in: env)`, the settings-write precedent: one attempt, an answer within 25 s, and
`NoAnswer` when the network goes. Map failures with `SettingsWriteFailure`. One write at a time (`writing`); a second
`set` while one is out returns `.busy` (precedent: `NotificationSettingsViewModel.inFlight`).

- **The body.** A4 never sends `from`: absent means today. Back-dating is out of scope (open question 2). A new status:
  `{status, until?}`. An end date on a running status: the same status with `until` (the contract's join rule keeps the
  earlier start). "Back to normal": `{"status":"normal"}` (past days keep theirs). `until` is a day in the **account's**
  zone: `AccountClock(user.tz)`, as the brief uses. The picker range is today … today + 180 in that calendar.
- **Retry safety.** `PUT` is idempotent (contract: the same body twice leaves the same periods). After `NoAnswer` the
  store re-reads `GET` (it may have saved), and the sheet offers Try again with the same body.

| Answer | Store | Sheet / card |
|---|---|---|
| `200 StatusState` | `state` = the answer, `availability = .live`, then `written(at:)` (§1.5) | the sheet closes |
| `400`, `422` (`isFieldError`) | nothing changes | inline "That date can't be used", request ID in Details. The sheet stays |
| `404` without a code, status ≠ normal | `availability = .notWritable` (memory). **Nothing local is dropped**: the brief, its document and `state` stay | the sheet closes. `onStatus` becomes `nil`, so the control goes and VoiceOver reads five elements |
| `404` on `GET` / `PUT normal` / `DELETE` | `availability = .notServed` | the same |
| `403 consent_required` | nothing stored, **no app-wide gate moves** (K1) | the D306 body-details path (§1.4) |
| `403 invite_required` | — | inline generic line. The gate belongs to `OnboardingCoordinator` |
| `401` | `APIClient` refreshes once, then signs out | — |
| `429` / `503` / `5xx` | — | `SettingsWriteFailure.busy/.serverError`: inline, Try again |
| offline / `NoAnswer` | `NoAnswer` → `GET` again | inline offline or "may have saved" line |

`notWritable` and `notServed` reset on any change of `enabled`, the owner or the confirmed grant, the same rule as the
brief's `noteEnabled` and `consentChanged`. They also reset on the next launch.

### 1.4 `403 consent_required`: which consent path

A non-normal status needs a consent to a version that **names the status**, and none does yet (D332, the January
version will). Sending everyone to the consent screen would loop: they agree to the version in force, `PUT` again, and
get `403` again. The precedent is D306 body details (`ProfileViewModel.holdBodyDetails`,
`ConsentState.consentCurrentWithoutBodyDetails`, `offerBodyDetailsConsent = { show(.consent) }`):

- `ConsentState.statusVersions: Set<String> = []` and `namesAthleteStatus(_:)`, the same pattern as
  `profileBodyVersions` (sync-engineer). The January version is added when the contract lists it (CB10).
- `statusConsentCanHelp(of user:)` = the policy in force is fresh (`isPolicyFresh`), `namesAthleteStatus(latest)`, and
  the account's grant (`env.confirmedConsent()`) is not to it.
- Can help → `onboarding.show(.consent)`. The sheet stays, with its selection kept in the sheet model's memory, and the
  user taps Save again after agreeing. There is **no replay outbox**: it is one tap, and nothing is stored before RYFT
  says yes.
- Can't help (today's case for everyone) → the inline line "Setting a status needs a privacy update that isn't out yet."
  Copy comes from the ui-designer. No consent screen.

### 1.5 After a write

ScreenModels wires `athleteStatus.written = { at in … }` (closure precedent: `onboarding.statusReceived`):

1. `Task { await coachBrief.load(userInitiated: true, scoresUpdatedAt: at) }`. `since = max(at, midnight)`, so no
   flight asked before the write answers it: it gets the follow-up (step-2 §3). The brief comes back `paused` or
   unpaused.
2. `Task { try? await state.refreshDays([], includeToday: true) }`: today and the 90-day history with
   `.changed(since: now)`, because `strain_target` and `athlete_status` changed. That moves `scoresUpdatedAt`, which
   also re-keys Today's coach task (the scheduler coalesces it).
3. `state.repository.trendsChanged(at:)`: the cached trends count as stale even inside their 1 h TTL. Precedent:
   `userOutdated`. Insights' next `load()`, and Today's readiness-week read, then fetch.

### 1.6 Wipes, privacy

- `forget()` (account switch, sign-out, Demo switch): `generation += 1`, `state = nil`, `availability = .unknown`. Also
  in the `withdrawalRecorded` chain beside `recoveryCheckin.consentClosed()` and `coachBrief.consentWithdrawn()`.
  Nothing is on disk.
- **No status value, date or period** goes into analytics, `os_log`, Sync details or Copy diagnostics. Only the
  resource, the HTTP status and the request ID (`Logger` category `status`, the same `privacy: .public` fields as the
  brief). No analytics event for a status write (open question 6).

## 2. Paused brief and the sheet on Today

- `TodayView`: `@State private var statusSheet: AthleteStatusSheetModel?` and
  `.sheet(item: $statusSheet) { AthleteStatusSheet(model: $0).presentedRoot() }`, the same pattern as `checkinSheet` and
  `addingActivity`. It closes on `onChange(of: screens.athleteStatus.owner)` and when `canSetStatus` turns false, as
  `CoachWhySheetPresenter` does.
- `coachBriefCard`: `BriefCard(card, onWhy:…, onCheckIn:…, onStatus: athleteStatus.canSetStatus ? { statusSheet =
  AthleteStatusSheetModel(store: athleteStatus, accountClock:) } : nil)`. Six elements with the control, five without.
- **Paused** needs no new mapping. `CoachBriefPresentation` already has `coach.line.paused`, `coach.status.paused` /
  `coach.status.change` and no status word on the card (PR 1). The paused card comes from the server's brief after §1.5
  step 1. In Demo, `MockPlatformAPI.coachBrief` serves `.paused` while a mock period covers the day (the keeper's code).
- AC 4, the dated Fuel delta: `CoachBriefPresentation.fuelRow` takes the `datedDays` variant the Why sheet uses (Codex r2
  finding 6) for `coach.fuel.delta` and its two VoiceOver keys (ios-developer and localization-editor).

## 3. Status days in Trends

### 3.1 Data flow

```mermaid
flowchart LR
  API["GET /v1/trends → TrendSeries.statusPeriods"] --> Repo["Repository.store(trend:) → CachedTrend (encoded, K2)"]
  Repo --> IVM["InsightsViewModel.card(metric)"]
  Gate["env.coachBriefEnabled ∧ grant stands"] --> IVM
  IVM --> TCC["TrendCardContent.make(…, statusPeriods:)"]
  TCC --> SD["TrendStatusDays (pure): days in window, spans, labels"]
  SD --> TL["TrendLine(statusMask:)"]
  SD --> TC["TrendChart(statusSpans:)"]
  SD --> Stats["avg/min/max, band, delta (status days out)"]
```

- `InsightsViewModel.card` passes `statusPeriods` only while
  `env.coachBriefEnabled && !isWithdrawing && consent.withdrawnAt == nil && (isDemo || env.confirmedConsent() != nil)`,
  else `[]`. That is derived at read time, never stored, so a kill switch or a withdrawal hides the marks at once,
  whatever the cache holds. "Flag off → `[]`" is also what the server sends.
- New pure `Features/Insights/TrendStatusDays.swift`: from the periods and the window `[to − days + 1, to]` it builds
  `days: Set<String>` (an open `until` is clipped to `to`, and an unknown status counts like `on_break`, the keeper's
  `resolved`) and `spans: [(status, from, until)]`, clipped for drawing, with the VoiceOver label
  ("Sick, 29 Nov to 3 Dec"). It runs on main: at most 90 days × 14 cards, the same cost class as `usualRange`.
- `TrendCardContent` gains `statusMask: [Bool]` (aligned with `values`) and `statusSpans`. `TrendLine` and `TrendChart`
  (`Design/`) get optional parameters that default to empty, so Today's readiness week, the debug catalog and the
  previews stay unchanged. The ui-designer's spec decides how marks are drawn (outlined, bracket). The marks are not
  colour alone: the bracket label and VoiceOver carry them.

### 3.2 Which averages exist, and what happens to each

| Average | Where | Today | With status days in the window |
|---|---|---|---|
| `TrendSeries.avg` / `min` / `max` (server, every point) | the card note "Avg X", the expanded "Avg · Min · Max" | shown as served | recomputed from the points **not** on a status day. Rounded to one decimal with `Rounding.rule` (half away from zero, the platform's `round1`; `check-rounding.py` polices it). With no status day valued in the window: the **served values, verbatim** |
| Usual range (mean ± 1 SD of the 30-day series before the newest value) | the band on the four banded cards | client | status days are left out of `before`. The 7-value minimum counts what is left |
| "vs 7 d" (`MetricDelta.vsSevenDayMean`) | the card's change, `TrendChart` header | client | `vsSevenDayMean(_:excluding:)` (default `[]`, Today unchanged) leaves status days out of the **prior** mean. The newest value stays itself, even on a status day |
| `TrendChart.scrubDelta` "vs average", VoiceOver "average X over N days" | the expanded chart | client mean of the plotted values | the same exclusion. N counts the counted days |
| `baseline` (hrv, rhr) | the dashed rule | server's 30-day baseline | **unchanged**. It is the platform's, not a window average |

Min and Max follow Avg: one rule, one helper, so the stat row reads one set (open question 3).

### 3.3 Cached trends from before

A row written by an older build, or before K2, decodes `statusPeriods == nil`, which is treated as `[]`: no marks, and
the served averages. It is replaced at its TTL (1 h) or at once after a status write (`trendsChanged`). That is
acceptable: only allow-listed accounts have the flag, and no one can store a status before the January version.

### 3.4 Privacy of the cached marks (what replaces "never encoded")

The class of data on disk is not new: the cached brief already holds the paused stance and the status reason, under its
grant. Sync-engineer, in `Repository`:

- `forgetStatusMarks()` rewrites every `CachedTrend` row with `statusPeriods = nil` (at most 14 metrics × 3 ranges). It
  runs when the **confirmed grant changes**, nil included. That covers a remote withdrawal (`GET /v1/me` → `consent:
  null`), this phone's withdrawal, and a new grant to a version that may not name the status. It hooks where
  `Repository.confirmedConsent` records a new answer, so there is one place, whether or not Insights is on screen.
  This mirrors `aRemoteWithdrawalDeletesACopyNeverLoaded`.
- A wipe (sign-out, account switch, deletion) already removes `CachedTrend`.

## 4. Data export

Precedent: `DataExport.RyftAgeHistory` (asked whatever the flag, with a status in the file, never left out silently).

- `DataExport.Archive.athleteStatus: AthleteStatusExport?`, which is `included` with the served `StatusState`
  (`status`, `current`, `periods`, all stored periods) or `not_included` with `reason` `not_served` (`404`, an older
  server) or `failed`. It is `nil` in Demo.
- `ProfileViewModel.export()` adds `fetchStatus` beside `fetchAge`: `auth.withBoundAccount(owner) { try await
  api.status() }` with the same `owner.isCurrent` guards. `GET` is outside the beta gate and works whatever the flag
  (K-list `openBehindInviteGate`, the keeper's), so it is asked **whatever this phone's flag says**.
- It doesn't go through `AthleteStatusStore`: the export is its own binding-guarded read, as Age is, and must not fill
  the sheet's memory.
- No share-sheet warning: a withdrawal doesn't delete the periods (contract), unlike Age.

## 5. Coach rows (step 4)

- **One owner:** `screens.coachBrief`, with no second read and no second cache.
- **Gate (one place):** `CoachBriefModel.row(_ section: CoachWhySection, strainSoFar:locale:) -> CoachRowContent?`
  returns nil unless the presentation is non-nil. The tab adds `state.structureV2` (the shown flag) and "the tab shows
  the account's today". Fitness and Sleep have day pickers: no row on another day. The row mirrors the card exactly,
  dated kicker included when the card is dated. The rows' copy (kicker "Today's brief · {Stance}", the Nutrition
  rest-day rule, the halved or paused tag) is a new mapper file, `CoachBriefPresentation+Rows.swift`, which reuses the
  fuel-delta and rest-day logic of #183. No new rule.
- **Opening the Why sheet:** each tab gets `@State var whyOpening: CoachWhyOpening?` plus
  `.coachWhySheet($whyOpening, model: screens.coachBrief)` (already shipped for this). Fitness → `.training`,
  Nutrition → `.fuel`, Sleep → `.recovery`.
- **Strain so far (Fitness):** `CoachBriefModel.DayStrain(day: detail.score.day, value: detail.score.strain)` from
  `StrainViewModel.detail` of the shown day: the score's own `day`, as Today's `tiles.source`. The model's rule then
  holds unchanged: no needle on a dated brief or on another day's score. Nutrition and Sleep pass `nil`: their rows
  show no needle.
- **Who triggers `load()`: every tab that shows a row, through one modifier.** Move Today's `CoachBriefLoadKey` and
  `.task(id:)` into `Features/Coach/CoachBriefLoading.swift` as `View.coachBriefLoad(_ model:, state:)`, keyed on
  `(owner, enabled, accountToday, state.scoresUpdatedAt, isOnline)`, the same key with no new trigger. Today switches
  to it with identical behaviour, and Fitness, Nutrition and Sleep attach it. `.task` runs only for the tab on screen,
  so a user who opens Nutrition first (a deep link, `-RyftTab`) gets the brief. Overlapping triggers join one flight
  (`ReadKey(.coachBrief, id: generation)`, `.changed(since:)`), so there is still one request. A root-level trigger was
  considered and rejected: it would read during onboarding and move Today's tested trigger for no gain.
- **Nutrition in Demo:** `showsNutritionEntry` is false in Demo, so the row must sit in `NutritionEntryView` above that
  branch, or the Demo UI test can't see it (ui-designer places it).

## 6. Guardrail and "Set up your coach" (step 5)

**Guardrail: no new data and no new view.** `CoachBrief.guardrails` is decoded (PR 1). `GuardrailPanel` is drawn under
Fuel by `BriefCard` and uses only `textPrimary`, `textSecondary` and `surfaceRaised`: no warning colour or icon. The Why
sheet lists `guardrail.changes` in Fuel. PR C verifies this with the `guardrail` fixture (UI test) and adds nothing.

**Setup.** The entry shows on the card (placement from the ui-designer) when `brief.setup.state != ready` and
`missing ∩ {goal, height, weight, birth_year, consent} ≠ ∅` and `missing` doesn't hold `nutrition_access`. Without
Nutrition access no write can make a plan, so the entry isn't offered. There is never a Plus ask. The flow is a
per-opening model, `Features/Coach/CoachSetupModel.swift` (`Identifiable`, `.sheet(item:)`, like
`CheckinSheetModel`). Its screens come from `missing` at opening: goal (if `goal`), body (only the missing ones of
height, weight, birth year), done.

| `missing` | Existing write | Seam / precedent |
|---|---|---|
| `consent` | none: `onboarding.show(.consent)` (contract: "the consent screen, not the Nutrition setup") | `offerBodyDetailsConsent` |
| `birth_year` | `PATCH /v1/me` `birth_year` (`422` outside 1920 … year − 16) | `BodySettingsEditor` → `AppState.patchUser` (SettingsWrite, re-read on no answer) |
| `weight` | `PATCH /v1/me` `weight_kg` (D306: `403` without a naming consent → the existing hold) | `BodySettingsEditor` and its body-details hold. **Which weight counts is a gap (CB8)** |
| `goal`, `height` | `PUT /v1/users/goal-profile` (`NutritionGoalProfile.goal`, `heightCm`), read-modify-write after `GET`. The goal is pre-filled from `User.goal` by D304's table (endurance → MARATHON, strength → HYPERTROPHY, body composition → FAT_LOSS_RECOMP) | today only on concrete `APIClient` (NutritionSettingsView bypasses the seam). **PR C moves `nutritionGoalProfile()` and `saveNutritionGoalProfile(_:)` onto `PlatformAPI`** with a mock (sync-engineer), so the flow runs in Demo and tests |
| `nutrition_access` | none | no entry |

After each successful write: `coachBrief.load(userInitiated: true, scoresUpdatedAt: answeredAt)`. Partial success keeps
what saved, and the done screen says what is still missing from the next brief's `setup.missing`.

## 7. Notifications (step 5)

| Item | Finding | Decision |
|---|---|---|
| `case coachGuardrail = "COACH_GUARDRAIL"` | `NotificationCategory` in `Models.swift:1966`. API.md's Swift block now has the case | keeper adds it (PR C) |
| `allCases` uses | `NotificationPrefs.allOn` (`Models.swift:1982`, the fallback when `notifications` is absent and the mock's prefs); `NotificationSettingsView:209` `ForEach(allCases)`; `NotificationSettingsViewModel.rolloutRows:101`; `PushCategories.ids` (`PushRegistrar.swift:284`); tests `DecodingTests:68`, `ReminderSchedulerTests:1561` | `allOn` lists the **four base cases** explicitly (an old server or no user never gets a guardrail toggle). New `NotificationPrefs.shownCategories` = `allCases.filter { categories[$0.rawValue] != nil }` (server keys, in app order). The view and `rolloutRows` read it, never `allCases`. `PushCategories.ids` **keeps** `allCases`: registering a category is harmless and must precede the first alert |
| Exhaustive switches | `NotificationSettingsViewModel.title/detail` | new cases: "Plan changes" / "When today's plan changes because of your fuel, once per stretch. Not during quiet hours." (the owner decided quiet hours win; final copy from the designer) |
| Hidden-preview placeholder | `PushCategories.placeholder` (`default: nil`) | `HIDDEN_PREVIEW_COACH_GUARDRAIL` "Plan update": no value |
| Registration | `PushCategories.all` → `Notifier.setCategories` | automatic through `ids` |
| Foreground and tap | `options` default `[.banner, .list]`; `route` → `.open(url)`; `AppRoute` parses `/day/<day>` (`AppRoute.day`) | already handled. `PushMessage` now decodes `.coachGuardrail` instead of `nil`; no exhaustive switch on it |
| Mirror check | `scripts/swift/CheckMirror.swift` is the **platform's** (categories == `allCases` there). The app's `scripts/contract/run.sh` decodes API.md examples only | nothing in the app compares categories. The keeper re-runs `scripts/contract/run.sh` |
| Mock | `MockPlatformAPI.prefs = .allOn` | the mock adds `COACH_GUARDRAIL: true` to `me().notifications.categories` only while its config has `today.recommendation`, and answers `422` to a `PATCH` naming it otherwise, as the server does |
| Push strings | `MORNING_SCORE_*` sit in `Ryft/Resources/Localizable.xcstrings` (main table) with `extractionState: "manual"`. `sync-strings.py` keeps manual keys (line 134), and `lint-strings.py` requires `en` for them. `RyftNotificationService` gets the text already resolved from the app bundle's table | `MORNING_SCORE_BODY_BRIEF`, `COACH_GUARDRAIL_TITLE`, `COACH_GUARDRAIL_BODY` go in the same table, `manual`, EN and DE exactly as API.md, with no format specifier. The PR names the build that carries them |

## 8. Files, owners, tests, risks

### 8.1 Owners per PR (one writer per file)

| PR | Owner | Files |
|---|---|---|
| A | api-contract-keeper | `Models+Status.swift`, `APIClient+Status.swift` (K1), `Models.swift` (K2), `PlatformAPI.swift` (K3, K4), `Preview/MockStatus.swift`, fixtures, `StatusDecodingTests` |
| A | sync-engineer | `Persistence/Repository.swift` (`ReadResource.athleteStatus` + name, `trendsChanged(at:)`, `forgetStatusMarks()` on grant change); `Environment/ConsentState.swift` (`statusVersions`, `namesAthleteStatus`, `statusConsentCanHelp`) |
| A | ios-developer | new `Features/Coach/AthleteStatusStore.swift`, `AthleteStatusSheetModel.swift`, `AthleteStatusSheet.swift`, `Features/Insights/TrendStatusDays.swift`; `App/ScreenModels.swift`; `Features/Today/TodayView.swift`; `Features/Insights/{InsightsViewModel,TrendCardContent,TrendCard}.swift`; `Design/{TrendLine,TrendChart,MetricSpec}.swift` (defaulted params only); `Features/Coach/CoachBriefPresentation.swift` (dated delta); `Features/Profile/{DataExport,ProfileViewModel}.swift`; `docs/ARCHITECTURE.md` §8 row, `docs/CHART_STYLE.md` |
| B | ios-developer | new `Features/Coach/CoachBriefLoading.swift`, `CoachBriefPresentation+Rows.swift`, `Design/CoachRow.swift`; `TodayView.swift` (moves to the modifier); `Strain/StrainView.swift`, `Sleep/SleepView.swift`, `Nutrition/NutritionView.swift` (entry) |
| C | api-contract-keeper | `Models.swift` (`coachGuardrail`, `allOn`, `shownCategories`); `PlatformAPI.swift` (mock categories) |
| C | sync-engineer | `PlatformAPI.swift` + `APIClient+Nutrition.swift` (goal profile on the seam, mock). **After** the keeper's commit: same file, one writer at a time |
| C | ios-developer | `Profile/NotificationSettings{ViewModel,View}.swift`, `Push/PushRegistrar.swift`, new `Features/Coach/CoachSetupModel.swift`, `CoachSetupFlow.swift`, `TodayView.swift` (entry) |
| A–C | localization-editor | `Localizable.xcstrings` only, targeted edits |

### 8.2 Tests (Swift Testing, `AppEnvironment.test`, `TestClock`, `MockPlatformAPI`)

**PR A**
- `RyftTests/AthleteStatusStoreTests.swift`:
  - `gateOffSendsNothing`
  - `openReadsTheStateOnce`
  - `setSickStoresTheAnswerAndRereadsTheBrief`: `count("coachBrief")` +1, the brief is `paused`
  - `nonNormal404HidesTheControlAndDropsNothing`: the brief doc stays; a flag, account or grant change resets
  - `consentRequiredStoresNothingAndMovesNoGate`: `consent.refusals` and `uploadGate(.healthKit)` unchanged
  - `consentRequiredOffersTheScreenOnlyWhenItCanHelp`: an empty list → inline; a named newer version → `show(.consent)`
  - `fieldErrorKeepsTheSheet`, `noAnswerRereads`, `offlineSendsNothing`
  - `lateAnswerAfterAccountSwitchIsDropped` (K4)
  - `forgetAndWithdrawalClearMemory`
  - `writeMarksTrendsStaleAndRevalidatesToday`: `count("trends")` within the TTL
  - `writeTracksNoAnalytics`: a recording sink stays empty
- `RyftTests/APIClientAthleteStatusTests.swift` (URLProtocol stub): `putStatus403DoesNotReportGates`, `paths`.
  (Not `APIClientStatusTests`: that name is taken by the HTTP-status suite.)
- `RyftTests/TrendStatusDaysTests.swift`:
  - `openUntilClipsToTheWindow`, `unknownStatusCounts`
  - `noStatusDayKeepsServedAvgMinMaxVerbatim`, `statusDaysLeaveAvgMinMaxOneDecimal`
  - `bandAndDeltaPriorExcludeStatusDays`, `newestOnAStatusDayKeepsItsValue`
  - `gateOffOrWithdrawnShowsNoMarks`
  - `voiceOverNamesTheSpan` (en_GB, de_DE)
- `RepositoryTrendStatusTests`: `statusPeriodsRoundTripTheCache`, `aGrantChangeStripsStatusMarks` (remote `consent:
  null`, with nothing loaded), `trendsChangedRefetchesInsideTTL`.
- `CoachBriefPresentationTests`: `staleFuelDeltaLineIsDated` (en_GB, de_DE, both VoiceOver keys).
- `DataExportTests`: `statusIncluded`, `status404NotServed`, `statusFailed`, `demoHasNone`, `accountChangeCancels`.
- `RyftUITests/TodayStatusUITests.swift` (Demo):
  - control → sheet (five options, Close)
  - Sick → Paused and "Your status is set. Change it"
  - `-RyftFault "PUT /v1/me/status=404"` → no control
  - Insights: the marked card's bracket identifier

**PR B**
- `CoachRowsTests`: kicker, unknown stance → hold, Nutrition rest-day rule, halved or paused tag, dated row.
- `CoachBriefModelTests` + `rowsAndTodayShareOneFlight`: `count == 1`.
- Gate tests: `structureV2` off, card hidden, Fitness on a past day, another day's strain → no needle.
- `RyftUITests/CoachRowsUITests.swift`:
  - `-RyftTab strain` (no Today first) → row → sheet at Training
  - Sleep → Recovery
  - Nutrition → Fuel

**PR C**
- `NotificationCategoryTests`:
  - `togglesComeFromServerKeys` (without the key no row, with it a row)
  - `allOnHasNoGuardrail`
  - `patchSendsOnlyThatKey`
  - `guardrailIsRegisteredWithAPlaceholderWithoutDigits`
  - `guardrailPayloadDecodesAndOpensTheDay` (API.md payload)
- Update `ReminderSchedulerTests:1561` to `shownCategories`.
- `PushStringsTests`: the three keys are in the main table, `manual`, EN and DE as API.md, no `%`.
- `CoachSetupModelTests`:
  - `stepsFromMissing`
  - `consentOpensTheGate`
  - `birthYearPatches`
  - `goalProfileReadModifyWrite`
  - `briefRereadsAfterEachWrite`
  - `nutritionAccessHidesEntry`
  - `demo`
- UI: `-RyftCoachBrief guardrail` shows "Fuel first" under Fuel; `notSetUp` shows the entry.

### 8.3 What could go wrong

- **K1 not done:** one status tap closes every upload for the account and shows the consent gate. This is the highest
  risk in PR A, and the test is `putStatus403DoesNotReportGates`.
- **K2 not done:** marks never show and averages include sick days. The bug is silent and tests on content alone won't
  catch it. Hence `statusPeriodsRoundTripTheCache`.
- Every non-normal `PUT` is `403` until January. The Demo mock defaults `statusConsentNamed = true`, so add a Demo
  launch argument for the `403` path or it is never seen before release.
- The client averages and the platform's `avg` disagree on rounding. Only the shared `Rounding.rule` and the
  verbatim-when-no-status rule keep the cards byte-identical for most users.
- `PlatformAPI.swift` has two writers in PR C (keeper, sync-engineer). Sequence them.
- A flag flip mid-session: `isOn` versus `newest` (card on the next appearance, kill switch at once) applies to the
  control too, because it reads `coachBriefEnabled`.

## Open questions for the owner

1. Removing a status while the flag is off (the contract: "can always be seen and removed"): A4 shows it in the export
   and removes it only through the sheet (flag on). Should we add a Profile → Data "Status history" row (`GET`,
   `DELETE`) as a follow-up?
2. Back-dating (`from` up to 30 days back) in the sheet: out of A4?
3. Should Min and Max in the expanded trend also leave status days out (proposed: yes, one rule)?
4. A goal of `health` or `performance` has no coaching plan until A5: should setup still offer a training goal, or say
   "from February"?
5. The guardrail toggle's name and detail copy.
6. No analytics event for a status write: confirm.

## Contract gaps (for `docs/API_REQUESTS.md`, next free numbers)

- **CB8** Which stored values satisfy `setup.missing` `weight` and `height`: `User.weight_kg`, the N2R profile's
  `body_mass_kg`, or Apple Health body mass; the goal profile's `height_cm`?
- **CB9** Can `PUT /v1/users/goal-profile` be sent with only `goal` and `height_cm` (the setup doesn't ask
  `gut_trained`, `recreational`, `train_low`)? Is it open without `nutrition_access`?
- **CB10** The policy versions that name the status (like `NamesProfileBody`), or a field in `GET /v1/config`, so the
  app knows whether agreeing can help on the status `403`.
- **CB11 (P3)** `Trend` `avg`, `min` and `max` without status days, so the app and the web agree. Until then the app
  recomputes from the points.
