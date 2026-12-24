# Direction week: pre-auth preview, goal handoff, About you split, device chooser

Owner: Tim. Architect note, 2026-12-23. Baseline is `feat/direction-week` at cd5e391b plus the uncommitted outdoor E work.
References are `file:line` in that tree. **UNVERIFIED** marks something I could not check. I could not read
`../plattform/docs/API.md` because access was refused. Contract claims below come from `Ryft/Networking/Models.swift` and
`docs/API_REQUESTS.md`. No new server fields or endpoints are proposed.

## Decisions at a glance

| | Decision |
|---|---|
| A | One in-memory value, `DirectionPreviewChoice` (goal, skipped flag, rhythm), owned by `OnboardingCoordinator`. It is not `Codable`, so it cannot be persisted by accident. It survives `.id(showsAccount)`, the Apple sheet and the Google web session. It is kept across nil→B, dropped on every other account change, and gone on relaunch. |
| B | `agree()` claims the choice only on a **fresh grant** (the existing `freshDirectionGrant`). A pure `DirectionGoalHandoff.decide` then returns adopt / defer / propose / discard. Adopt writes through the existing `patchUser` path while the setup interlude is on screen, so `.goal` never shows. Propose shows the existing goal page with the choice preselected plus a confirm note. A failed or offline write falls back to propose and shows the error. |
| C | **No change.** First run: own `.crashReports` step after analytics, before Health. Reconsent sheet: separate card, and Agree waits for it. Separate keys, off by default. Tests are listed in §C. |
| D | Three sub-pages inside the one `.aboutYou` flow step. The sub-page and draft live in `DirectionLiveAboutYou`'s existing `@State Draft`. A pure `DirectionAboutYouPager` handles paging. There is still a single `saveAboutYou(…, finishesOnSave: true)` on the last page. **No coordinator change.** |
| E | Rows come from the live flags. Garmin and Suunto open the direct page only when their flag is on for the account. Otherwise they go through Apple Health honestly. Suunto goes through Apple Health today because `connect.suunto` is not in the contract. New row "Apple Health directly". The no-device page is rebuilt with no "Coming soon" rows. |

## Current behaviour (what the decisions build on)

- **Welcome.** Both buttons call `openAccount` (`DirectionLiveSignIn.swift:23-26,39-42`). The path is
  `[DirectionOnboardingRoute]` and is `[.account]` when `showsAccount` is set (`:9-14`). The root re-creates the view with
  `.id(showsAccount)` (`DirectionLiveRoot.swift:13`). `returnToAccount` sets `showsAccount` to true (`:11`), and a new
  `accountID` resets it (`:17-19`). Signed in, `AppRootContent` drops the signed-out view entirely
  (`RyftApp.swift:802-804`), so any `@State` in the sign-in view is lost at sign-in.
- **Account changes.** `RyftApp` calls `screens.onboarding.switchAccount(new)` on every `accountID` change: nil→B, A→nil
  and A→B (`RyftApp.swift:242-249`). That covers sign-out, session expiry, deletion, `requestAccountSwitch` and
  `useOtherAccount` (`OnboardingCoordinator.swift:1119-1163`). `switchAccount` resets per-account state and reloads
  `goalDeferred` (`:1345-1392`, `:1358`).
- **Direction first-run order.** Consent (`flowStep`), then `.setupInterlude` (only after a fresh grant, which sets
  `.setup` at `:1517`), then `.goal`, then About you, Wear, `[analytics]`, `.crashReports`, Health, Notifications, and
  finally All set / location / intro. The milestone takes precedence over the flow (`RyftApp.swift:806-834`). `.goal`
  needs no pending gate, body or goal-detail fields served, and either no answer yet or a revisit
  (`OnboardingCoordinator.swift:311-314`). An answer is `directionGoalAnswered` or `user.goal`/`goalDetail`
  (`:236-238`). The first-run splash is `holdsFirstRun` (`:699`), which is checked before the milestone
  (`RyftApp.swift:806`).
- **Goal write.** `answerDirectionGoal`: patch nil means "Decide later", which sets a local `goalDeferred`. Otherwise it
  requires `uploadGate(.healthKit) == nil`, runs `perform` and then `state.patchUser`
  (`OnboardingCoordinator.swift:325-359`). The patch comes from `DirectionLiveProfile.goalPatch(for:user:)`
  (`DirectionLiveProfileSettings.swift:20-25`). `.fitter`, `.event` and `.sleep` have **no** `goal` mapping when the
  server lacks `goal_detail` (`:4-9`), so those rows are disabled there (`DirectionLiveMilestone.swift:60`).
- **Fresh-grant signal.** `freshDirectionGrant` is true only when all of these hold: Direction full screen, consent flow
  step, no checkpoint, `user.consent == nil`, no agreement and no withdrawal, no body-details consent, and nothing
  answered yet (`OnboardingCoordinator.swift:1455-1458`).

## A. The pending pre-auth choice

New pure types in `Ryft/Direction/Screens/Onboarding/DirectionPreview.swift` (ticket 1):

```swift
struct DirectionPreviewChoice: Equatable, Sendable {      // deliberately not Codable
    var goal: DirectionProfileGoal?                         // from DirectionProfileGoal.prototypeChoices
    var skippedGoal = false                                 // "Später auswählen"
    var rhythm: DirectionPreviewRhythm?                     // illustrative only, never leaves the preview
}
enum DirectionPreviewStage: Hashable, CaseIterable { case goal, goalExample, rhythm, week }
enum DirectionPreviewRhythm: String, CaseIterable, Sendable {
    case twice, thrice, daily                               // Tu/Fr · Mo/We/Sa · every day
    var weekdays: [Locale.Weekday] { get }
}
```

**Owner:** `OnboardingCoordinator`, ticket 2. It is the one object that exists before sign-in, survives the sign-in view
being re-created, and has to read the choice after consent. The choice lives in memory only: no `UserDefaults`, Keychain,
file, `@AppStorage` or `@SceneStorage`.

```swift
private(set) var directionPreview: DirectionPreviewChoice?   // stored, in-memory
private var previewAccount: String?                           // bound at nil→B
func updateDirectionPreview(_ choice: DirectionPreviewChoice) // no-op unless signed out, not demo, not leaving
func discardDirectionPreview()
```

`switchAccount(_:)` keeps the choice only when `self.account == nil && account != nil && previewAccount == nil`, and
then binds `previewAccount = account`. Every other case clears the choice and the handoff.

| Event | Choice | Handoff |
|---|---|---|
| "Get started" | created empty if nil, otherwise kept (answers come back) | – |
| Answer or Back inside the preview | updated / kept | – |
| Back from the preview to Welcome | kept | – |
| "Später auswählen" on the goal question | `goal = nil, skippedGoal = true`; push `.account` | – |
| "I have an account" | **cleared**, then `.account` | – |
| Sign-in cancelled (Apple `.canceled`, Google cancel) or sign-in error | kept | – |
| `.id(showsAccount)` re-creation | kept (it does not live in the view) | – |
| Sign-in success nil→B | kept, bound to B | – |
| Fresh grant in `agree` | – | `.claimed(B)` |
| Adopt saved, or the user answers the goal page | cleared | cleared |
| Not eligible (goal set or deferred) at the first `/me` | cleared | cleared |
| `reachedTabs()` | cleared | cleared |
| Sign-out, session expiry, account deletion (A→nil) | cleared | cleared |
| Account switch (`requestAccountSwitch`, `useOtherAccount`, A→B) | cleared | cleared |
| Forced sign-in (`showsAccount` after consent Back) | already cleared by A→nil | – |
| Demo data on | cleared, and the setter refuses | – |
| App relaunch | gone (memory only) | gone |

## B. Handoff into `OnboardingCoordinator`

New pure file `Ryft/Features/Onboarding/DirectionGoalHandoff.swift` (ticket 2). It follows the style of `missing(_:)` and
`gate(_:)`.

```swift
enum DirectionGoalHandoff {
    enum Phase: Equatable { case claimed(AccountBinding), writing(AccountBinding, timedOut: Bool), proposed(AccountBinding) }
    enum Decision: Equatable { case wait, adopt, deferGoal, propose, discard }
    struct Facts: Equatable {
        var firstRun, owns, demo, userKnown: Bool
        var goalSet: Bool            // user.goal != nil || user.goalDetail != nil
        var deferredLocally: Bool    // directionGoalAnswered (goalDeferred)
        var hasGoal, skipped: Bool
        var claimed: Bool            // freshDirectionGrant claimed for this binding in this session
        var accountHint: Bool        // user.accountHint != nil
        var profileTraces: Bool      // birthYear/sex/weightKg != nil || !user.sources.isEmpty
        var patchAvailable: Bool     // DirectionLiveProfile.goalPatch(for: goal, user:) != nil
        var uploadOpen: Bool         // uploadGate(for: .healthKit) == nil
    }
    nonisolated static func decide(_ f: Facts) -> Decision
}
```

`decide`, in this order:

1. If the run is not this account's first run, the account is not owned, or demo data is on: **discard**.
2. If `/me` is not known yet: **wait**.
3. If `goalSet` or `deferredLocally`: **discard**. The handoff never overwrites a goal.
4. If `skipped`: return **deferGoal** when `claimed && !accountHint && !profileTraces`, otherwise **discard**. With
   discard the normal goal page shows and nothing is proposed.
5. If `!patchAvailable`: **discard**. This server cannot store the choice, so the normal goal page shows.
6. If `claimed && !accountHint && !profileTraces`: **adopt** when `uploadOpen`, otherwise **propose**.
7. Everything else is ambiguous: **propose**.

**Eligible new setup** means `claimed` plus nothing to overwrite plus no hint plus no traces. `claimed` already implies
`isFirstRun`, `user.consent == nil` before this Agree, no restored checkpoint, and no local progress.

**Ambiguous** means there is a choice for this account but the setup does not look new. Examples: the consent was
already current, so no consent step and no claim; the account hint is up; a birth year or sources exist; or the account
is re-consenting. In that case the coordinator proposes and writes nothing until the user taps.

**Triggers.** All of them run `adoptDirectionPreviewIfEligible(owner:)`, which is idempotent and keyed on the phase.

1. Inside `agree`'s `perform`, next to `resumeDirection(at: .setup)` at `:1517`: set the phase to `.claimed(going.binding)`
   when `freshDirectionGrant` is true and `previewAccount == account`.
2. After `agree`'s read-back and the `startSync` line (`:1565`), when the read succeeded and the upload gate is open:
   decide. The setup interlude is on screen at this point.
3. In `continueDirectionSetup` (`:266-269`), when the phase is still `.claimed` (for example because the read failed):
   decide again. If the decision is not adopt, set the phase to `.proposed`.

**Write.** Move lines `:341-358` out of `answerDirectionGoal` into
`private func saveDirectionGoal(_ patch: UserPatch, owner: AccountBinding) async -> Bool`. `answerDirectionGoal` keeps
its `directionMilestone == .goal` guard and calls the helper. Adopt calls the same helper with the patch from
`DirectionLiveProfile.goalPatch(for:user:)`, which is a static and pure call. This gives one PATCH and the same
`perform`, flight and account checks. On success: `directionGoalAnswered = true` and the choice is cleared. The
**deferGoal** decision sets the same local `goalDeferred` key as "Decide later" (`:336-338`). It makes no server write.

**No flicker.** The coordinator gets `var hidesDirectionGoal: Bool`. It is true while the phase is
`.writing(_, timedOut: false)` for the current binding **and** `directionResume != .setup`. While it is true:

- `directionMilestone` returns nil instead of `.goal` (`:311`).
- `holdsFirstRun` (`:699`) also returns true, so `AppRootContent` keeps the existing first-run splash. That only happens
  if the user tapped Continue on the interlude before the PATCH answered. The `directionResume != .setup` clause stops the
  splash from replacing the interlude.

A deadline on `env.clock` set to `checkTimeout` (10 s, `:135`) sets `timedOut: true`. From then the goal page shows in
proposal mode with Continue busy, because `isWorking` is still true. If the late write lands, the page leaves on its own.

**Failure or offline.** `perform` sets `errorMessage`, then the phase becomes `.proposed`. The goal page shows the
proposal preselected, with `model.directionGateError`. There is no automatic retry, and once the phase is `.proposed`
the coordinator never adopts again, so it cannot override a row the user is touching. Continue retries through
`answerDirectionGoal`, and "Decide later" still works.

**Goal page (ticket 2, `DirectionLiveMilestone.swift`).**

- `goal` becomes `draftGoal ?? savedChoice ?? model.directionGoalProposal` (`:16`).
  `directionGoalProposal: DirectionProfileGoal?` is non-nil only while the phase is `.proposed` for the current binding.
- Add the note string `onboarding_goal_from_preview` ("You chose this before signing in. Keep it or pick another.",
  EN and DE).
- "Decide later" stays as it is.

Back from About you still revisits the goal page and shows the saved goal (`:766-773`).

```mermaid
stateDiagram-v2
  [*] --> Pending: preview answered (signed out)
  Pending --> Bound: nil→B
  Bound --> Claimed: agree, freshDirectionGrant
  Bound --> Proposed: goal page due, not claimed (ambiguous)
  Claimed --> Writing: decide = adopt (interlude on screen)
  Claimed --> Done: decide = deferGoal (local key)
  Writing --> Done: PATCH stored
  Writing --> Proposed: error or 10 s timeout
  Proposed --> Done: Continue or Decide later
  Bound --> [*]: discard (goal set, deferred, no patch)
  Pending --> [*]: I have an account, demo
  Bound --> [*]: A→nil, A→B, reachedTabs
```

## C. Consent and crash reports: no change

The brief is already met:

- **The consent gate starts empty.** Both boxes start false (`DirectionConsentGate.swift:19-20`), and both reset when the
  policy version changes (`:58-63`). The analytics choice is recorded through the existing opt-in at the 204
  (`DirectionLiveGates.swift:186-192`, `OnboardingCoordinator.swift:929-936`). That makes `isDue(.analytics)` false, so
  there is no second analytics prompt (`:837`, `Analytics.swift:384-387`).
- **First run.** The crash question is its own step, shown after analytics and before Health
  (`OnboardingCoordinator.swift:857-859,899-902`, `RyftApp.swift:828-834`). Its copy is in `DirectionGateCopy.swift:26-38`.
  It shows while `crashReporting.showsPrompt` is true, meaning an SDK, a DSN, an account and no answer
  (`CrashReporting.swift:91-93`). The no-device path keeps it (`OnboardingCoordinator.swift:2094`), and so do Connected
  and All set (`:315-316`).
- **Reconsent sheet.** It shows a separate card, and Agree stays disabled until the card is answered
  (`DirectionLiveGates.swift:160-170`, `DirectionConsentGate.swift:22-24`, `OnboardingCoordinator.swift:968-970,998-1002`).
- **Independent and off by default.** The crash and analytics answers use separate per-account keys
  (`CrashReporting.swift:63,82-88` and `Analytics.swift:108`). Profile toggles each one separately
  (`DirectionLiveProfileSettings.swift:80-81`). An account switch asks the new account again, per its own key.
- **Tests that prove it.**
  - `CrashReporting/CrashReportingOnboardingTests.swift` (all of it, `:8-101`)
  - `Direction/DirectionLiveHostedTests.swift`: `firstRunConsentLeavesCrashReportsForTheirOwnStep` (`:646`),
    `failedHealthConsentLeavesAnalyticsUnanswered` (`:722`), `consentPolicyLoadFailureLeavesAgreeDisabledUntilRetrySucceeds`
    (`:744`), `consentBackSignsOutToAccountWithoutSavingEitherChoice` (`:766`),
    `switchingAccountsDuringConsentSendsNothingForTheOldAccount` (`:785`)
  - `ConsentAgreeTests`, `ConsentGateTests`, `OnboardingSingleSendTests`, `Analytics/AnalyticsOnboardingStepTests`
- **What this work must keep.**
  - Ticket 4 sends every chooser outcome through `finishDirectionWear`, never `resumeDirection` directly, so the guard at
    `:2094` stays in effect.
  - Ticket 2 does not reorder anything after the goal.
- **Known by design (ADR 0028 §Decision, `docs/adr/0028…:26-28`).** An account past its first run with no answer is asked
  again only at a reconsent that names Sentry. A checkpoint resumed past Health skips the step (`pastDirectionHealth`,
  `:895,900`), and that can only happen with a build that added Sentry during the run. Tim decides whether to change that;
  this work does not.

## D. About you split

- **Pages:** `.birthYear`, then `.sex`, then `.weight`. Sex and weight appear only when `user.servesBodyFields`. Without
  body fields, birth year is the last page.
- **Where the state lives.** The flow step stays `.aboutYou`, and `DirectionLiveGate` keys the view with `.id(step)`
  (`DirectionLiveGates.swift:22-26`). So `@State Draft` (`DirectionLiveAboutYou.swift:17-45`) survives paging. Add
  `var page: DirectionAboutYouPage` to `Draft`. An account change rebuilds the draft (`:92-95`). That remains the
  ownership boundary.
- **Paging reducer** in a new file `Ryft/Direction/Screens/Onboarding/DirectionAboutYouPager.swift` (ticket 3, pure):

```swift
enum DirectionAboutYouPage: Hashable, CaseIterable { case birthYear, sex, weight }
enum DirectionAboutYouPager {
    static func pages(servesBodyFields: Bool) -> [DirectionAboutYouPage]
    static func initialPage(returning: Bool, pages: [DirectionAboutYouPage]) -> DirectionAboutYouPage // returning → last
    static func next(after: DirectionAboutYouPage, in: [DirectionAboutYouPage]) -> DirectionAboutYouPage? // nil → submit
    static func previous(before: DirectionAboutYouPage, in: [DirectionAboutYouPage]) -> DirectionAboutYouPage? // nil → coordinator Back
    static func canContinue(_ page: DirectionAboutYouPage, year: Int?, weightValid: Bool, editingBody: Bool) -> Bool
}
```

- **Back.**
  - On the first page, Back is the coordinator's `firstRunBackAction(from: .aboutYou)`, which revisits the goal (`:766-773`).
  - On later pages, Back is local and the draft is kept.
  - `returning` is `model.aboutYouBaseline != nil`, which is true only when coming back from Wear (`:733-736`). In that
    case the flow opens on the last page.
  - Progress stays at step 3 on every page (`DirectionOnboardingFlow.swift:34`). The page transitions copy
    `DirectionLiveWear`'s ZStack and `.directionOnboarding` pattern (`DirectionLiveTrackers.swift:18-44`).
- **Birth year.** A wheel `Picker` from `bodySettings.birthYears` (1920 up to this year minus 16,
  `OnboardingCoordinator.swift:1921-1934`). A first `nil` row reads "Choose", so nothing is preselected. Continue waits
  for a year, as it does today (`DirectionLiveAboutYou.swift:59`).
- **Sex.** Radio rows for `Sex.allCases` plus "Not set". "Skip" keeps the baseline value.
- **Weight.** A kg wheel from 25 to 350 with a 0.1 component (`BodyWeight` range, `BodyDetailsFields.swift:4-11`). It
  starts on a `nil` "Not set" row. The Units readout moves here. The Apple Health prefill keeps today's rule: it shows,
  and it is saved only if the user edits it (`:40-44`, `OnboardingCoordinator.swift:1662`). That rule is what prevents
  saving made-up defaults.
- **Consent gates.** With no editing version, the sex and weight pages show one row that opens
  `DirectionBodyDetailsConsentSheet`, through today's `open(field)`, `allow` and `deferConsent` (`:113-170`). "Skip" needs
  no consent.
- **Submit once.** Continue on the last page calls today's `submit()` and then `Self.save(…)` once (`:178-207`). The
  guards `draft.saving`, `model.isWorking` and `flowStep == .aboutYou` stay. Errors show on the last page. A birth-year
  field error (`isFieldError`, `:1724-1726`) moves the draft back to `.birthYear`.
- **Interrupted setup.** Nothing is saved before the end. A relaunch starts on page 1 with the server's values.
- **Coordinator change: none.**

## E. Device chooser

**Routing today**

- Apple Watch, Oura, Polar and Other: `saveDirectionWear(id)` then `finishDirectionWear`, which leads to the crash step
  and Health (`DirectionLiveTrackers.swift:31-39`).
- Garmin and Suunto: save the id and open `DirectionLiveDirectTracker`. Connect is enabled only with `newest(.connectGarmin)`
  or `newest(.connectSuunto)` for this account, a connector, `canDiscoverForWear`, an accepting offer, the phone online
  and the upload gate open (`:88-109`). Otherwise the button is disabled and a **"Coming soon"** tag shows. "Use Apple
  Health instead" leads to `finishDirectionWear` (`DirectionTrackerGates.swift:45-55`).
- The row subtitle "direct_connection_available" shows **whatever the flags say** (`:13`). That is not honest.
- No device: save `"iphone"`, show a local no-device page (`DirectionLiveTrackers.swift:62-74`), then Health is not due
  (`OnboardingCoordinator.swift:840`). That page's rows include **"Coming soon"** for Fuel and Journal
  (`DirectionOnboardingFlow.swift:163-172`).
- Both flags are compiled off (`Seams.swift:253-254,273`). `connect.suunto` is **not in the contract**: the request is
  still open in `API_REQUESTS.md:6-12`. **Suunto direct is not supported today**, so it goes through Apple Health. Garmin
  direct depends on the remote flag and the server's offer (API.md lines cited there, UNVERIFIED).

**Changes (ticket 4)**

1. Add a pure `DirectionWearRouting` in a new file `Ryft/Direction/Screens/Onboarding/DirectionWearRouting.swift`:

   ```swift
   enum DirectionWearDestination: Equatable { case direct, appleHealth, noDevice }
   static func destination(for: DirectionWearable, direct: Set<DirectionWearable>) -> DirectionWearDestination
   static func rows(direct: Set<DirectionWearable>) -> [DirectionWearRow]
   ```

   `DirectionWearRow` is a choice plus a subtitle key that explains the path. `direct` comes from the live layer, using
   the same predicate as `providerEnabled` minus the offer.
2. `DirectionWearGate` takes `rows`. Garmin with its flag off saves `"garmin"` and goes straight to Health, without the
   "Coming soon" page. With the flag on, the existing direct page stays, with the real connection and "Use Apple Health
   instead".
3. Add `DirectionWearable.appleHealth`. It calls a coordinator API that ticket 2 adds:
   `func saveDirectionWearAppleHealth(owner: AccountBinding) -> Bool`. It has the same guards as `saveDirectionWear`
   (`:2072-2077`) and calls `devices.set([])`, so no device is claimed and `worn()` stays unfiltered
   (`ProfileViewModel.swift:3434-3444`). Then `finishDirectionWear`. This is a local store only.
4. Add a new pure `DirectionNoDevicePage(works:limited:later:proceed:back:)`. The live layer builds its rows only for
   features that are on, such as workouts, manual activities, Add sleep, journal and check-in. There are no
   "Coming soon" rows, plus a "Profile → Devices & sync later" note. The flags that gate journal and Add sleep are
   UNVERIFIED; ticket 4 reads them from `DirectionLiveRoot.swift:139-158`.
5. Keep the Health primer, Notifications with "Not now", and E's location page as they are
   (`DirectionOnboardingCompletion.swift:23,40-48`). No location prompt and no background mode change.

Keep the identifiers `wear.tile.*`, `wear.connect.*` and `wear.noDevice.continue` stable for the hosted tests.

## F. File ownership

| Ticket | Owns (edits) | New files | API other tickets use |
|---|---|---|---|
| 1 Preview views (pure) | – | `Direction/Screens/Onboarding/DirectionPreview.swift`, `DirectionPreviewPages.swift` | types in §A; `struct DirectionPreviewActions { var next, back, skipGoal: () -> Void }`; `DirectionPreviewPage(stage: DirectionPreviewStage, choice: Binding<DirectionPreviewChoice>, actions: DirectionPreviewActions)`; `enum DirectionPreviewFlow { static func next(after:choice:) -> DirectionPreviewStage?; static func canContinue(_:_:) -> Bool }`; `DirectionPreviewWeek.days(goal:rhythm:calendar:) -> [DirectionPreviewDay]` |
| 2 Sign-in wiring + handoff | `OnboardingCoordinator.swift`, `DirectionLiveSignIn.swift`, `DirectionLiveRoot.swift` (expected unchanged), `DirectionLiveMilestone.swift` | `Features/Onboarding/DirectionGoalHandoff.swift` | `updateDirectionPreview(_:)`, `discardDirectionPreview()`, `directionGoalProposal`, `hidesDirectionGoal`, `saveDirectionWearAppleHealth(owner:)`; `enum DirectionSignInRoute: Hashable { case preview(DirectionPreviewStage), account }` |
| 3 About you split | `DirectionLiveAboutYou.swift`, `DirectionAboutYouGate.swift`, `DirectionLiveGates.swift` (expected unchanged), `RyftTests/Direction/DirectionLiveHostedTests.swift` | `DirectionAboutYouPager.swift`, `DirectionAboutYouPages.swift` | §D pager |
| 4 Device chooser | `DirectionTrackerGates.swift`, `DirectionOnboardingFlow.swift`, `DirectionLiveTrackers.swift`, `Direction/Mock/DirectionOnboardingFixtures.swift` | `DirectionWearRouting.swift`, `DirectionNoDevicePage.swift` | §E routing |
| 5 Consent and crash | none (no change) | – | – |

- **Shared exception: strings.** `Ryft/Direction/Resources/Direction.xcstrings` and `scripts/direction-strings-extra.json`.
  Each ticket adds a contiguous block of EN and DE keys. Merge order is 1, then 3, then 2, then 4, rebasing on each.
  Ticket 2 adds its coordinator seams in its first commit, because ticket 4 compiles against
  `saveDirectionWearAppleHealth`.
- **Sign-in path (ticket 2).**
  - The path becomes `[DirectionSignInRoute]`: "Get started" pushes `.preview(.goal)`. The `account` view is reused
    unchanged, including providers, legal, notice and error (`DirectionLiveSignIn.swift:44-98`).
  - `openAccount` drops its `path.isEmpty` guard but keeps `!isSignedIn && !isLeaving`.
  - "I have an account" calls `discardDirectionPreview()` and then pushes `.account`.
  - `showsAccount` still starts with the path `[.account]`.

**Test seams**

- **T1.**
  - `DirectionPreviewFlow` and `DirectionPreviewWeek` as pure tests.
  - A source guard test, modelled on `DirectionLiveSourceTests`: the preview files and `DirectionLiveSignIn` mention none
    of `UserDefaults`, `AppStorage`, `SceneStorage`, `Keychain`, `env.api`, `analytics`, `crashReporting`, `env.health`,
    `URLSession` or `openURL`.
- **T2.**
  - Pure `DirectionGoalHandoff.decide`, one test per row of §B.
  - Rig tests with `DirectionLiveHostedTests.Rig` (`:2798`), `MockPlatformAPI` (`mePatches`, `beforePatchMe`,
    `beforeConsent`, `accountConsent`, `enforcesConsent`), `RequestHold` (`Activities/UploadHarness.swift:8`),
    `eventually` (`EnvironmentTests.swift:24`) and `TestClock`. They cover:
    - exactly one PATCH;
    - `directionMilestone` is never `.goal` while writing;
    - the splash only appears after the interlude;
    - the 10 s timeout leads to propose;
    - offline leads to propose plus the error;
    - an existing goal means zero PATCHes;
    - A→B in the middle of the write leaves nothing on B;
    - every row of the §A table.
  - Extend `freshConsentShowsSetupInterludeBeforeGoal` (`DirectionFirstRunETests.swift:63`) and
    `signInSwitchClearsTheRestoredGoalDraft` (`DirectionLiveHostedTests.swift:995`).
- **T3.**
  - Pager pure tests.
  - Rework the hosted tests `directionAboutYou*` (`:1064-1444`): a single save at the end, Back keeps answers, a consent
    sheet per page, and re-edit from Wear lands on weight.
- **T4.**
  - `DirectionWearRouting` pure tests: flag off means no direct destination and no "Coming soon".
  - Hosted wear tests (`:1638-1827`), `DirectionLiveDirectConnectionTests`, `DirectionLiveNoDeviceTests`.
  - A check that the crash step still shows before Health on every chooser path.
- **Also run:** `DirectionWelcomeAutoAdvanceTests`, `SignInHoldTests`, `LogOutSignInMethodTests`, `AuthServiceTests`,
  `FirstRunPlanTests` and `DirectionOnboardingFlowTests`.

## G. Risks

- **Privacy before sign-in.**
  - The preview has no environment access and the choice is not `Codable`. The source guard enforces both.
  - Signed out there is no account, so analytics has no opt-in and drops events, and the crash `Inputs` stop it
    (`CrashReporting.swift:48-50`).
  - Nothing is sent; only local `OSLog` signposts run.
  - **No new `AnalyticsEvent`.** The adopt path's failure reuses `perform`'s existing `.errorShown`, which needs the opt-in.
- **Account-boundary races.**
  - The claim and the adopt both check `previewAccount`, the `AccountBinding` and `Flight` (`:1988-1999`).
  - The PATCH is unconditional, so another device could set a goal in the seconds between the read-back and the PATCH.
    That is possible only for an account with no prior consent. It is accepted, because no `If-Match` exists for
    `/v1/me` (UNVERIFIED).
- **Flicker.** The splash hold is bounded and excludes the interlude. A test pins that `.goal` never renders while writing.
- **Layering.** The coordinator calls the static `DirectionLiveProfile.goalPatch`. There is precedent: it already uses
  `DirectionWearable` (`:225`).

## Conflicts with code, contract or Figma (for Tim)

1. I could not read `API.md`. The contract claims here rely on `Models.swift` and `API_REQUESTS.md`.
2. Suunto direct is not allowed: `connect.suunto` is not served.
3. The `.fitter`, `.event` and `.sleep` choices cannot be stored without `goal_detail`. There the user sees the normal goal
   page, so a second question is unavoidable.
4. Today the wear subtitle and the no-device "Coming soon" rows break the brief. Ticket 4 fixes both.
5. Oura and Polar are not in the brief's list. I propose keeping them as "via Apple Health" rows, and the list is
   data-driven so dropping them is a one-line change.
6. "Apple Health directly" has no catalog id. It uses an empty local selection.
7. Skipping before sign-in becomes a silent local "Decide later" for eligible new setups. Please confirm.
8. There are no Figma frames for the preview or the split pages, so they are checked against tokens. The English copy
   for the new keys and the pre-auth progress indicator (none proposed) need approval.
9. The crash re-ask gap is by design (ADR 0028), unchanged.
