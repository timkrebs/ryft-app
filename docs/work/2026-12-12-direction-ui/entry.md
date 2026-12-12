# Entry: how the Direction prototype launches with no side effects

Owner prompt → "Entry: how it runs on the iPhone". Written before any code, on `feat/direction-ui` at `origin/main`
3514b601. Every `file:line` below is from that commit. Nothing here changes code. It is the review surface for the
security-privacy-reviewer and the brief for slice 1. The review is folded in; see the last section.

**Summary.** `@main` is already a launcher (`AppLauncher`, `Ryft/App/RyftApp.swift:14-25`) that chooses between two
`App` types before either one exists. Unit tests use that today: `TestHostApp` is an empty window and nothing of the live
app. The prototype becomes a third host, `DirectionHostApp`, which is chosen in the same place under `#if DEBUG`. It
builds `DirectionRoot`, registers inert handlers for the three background-task identifiers that Info.plist declares, and
installs a Debug network tripwire. It does nothing else. `RyftApp`, `AppDelegate`, `AppEnvironment.live` and every
`.shared` singleton are never referenced, and Swift initialises statics lazily, so none of them is constructed. Of the
78 side effects listed in §1, the prototype itself starts none. The only work iOS requires at launch (the three
`BGTaskScheduler` registrations) stays, and each handler completes at once.

One door stays open, and no file this branch may touch can close it. The system performs the app's App Intents by type,
whatever `App` type runs, and "Resume my RYFT workout" reaches `TrainCoordinator.shared` (§1.7, finding B1). In the
prototype's Debug build, that path stops at the store's launch-order assertion, before any store, file, Keychain item,
Live Activity or network request is touched. It is an accepted, bounded risk (R12), pinned by test T9 and written into
the README notes.

---

## 1. Inventory

### How to read the table

- **Trigger**:
  - **L**: process launch, in `RyftApp`'s stored-property initialisers or its `init`, or in the delegate's
    `didFinishLaunching`. All of these run before any root view exists, so in the "Before root?" column they read **yes**.
  - **R**: the root appears (`.task`, `.onAppear` and what the root view tree starts).
  - **C**: a change while the normal root is up (`.onChange`, `.onOpenURL`, delegate callbacks).
  - **A**: the scene becomes active.
  - **B**: the scene goes to the background.
  - **S**: the system starts the process or calls into it (BG task, HealthKit, push, App Intent, quick action, URL).
- **In the prototype**: what happens under `DirectionHostApp`. "Not built" means the code is never referenced from
  the Direction branch, so the object or closure does not exist in the process.

Swift note that the whole design rests on: `static let` members and globals are initialised lazily, on first access
(`swift_once`). `RyftApp.main()` constructs `RyftApp()`, and that is what evaluates lines 35-48 and then `init`. If the
launcher never calls `RyftApp.main()`, nothing in this table is reached from our code.

### 1.1 Stored-property initialisers of `RyftApp` (L, before `init`'s body)

| # | Where | Trigger | What it does | Before root? | In the prototype |
|---|---|---|---|---|---|
| 1 | `RyftApp.swift:35` → `Push/AppDelegate.swift:135-145` | L | `@UIApplicationDelegateAdaptor` instantiates `AppDelegate`. `didFinishLaunching` sets `UNUserNotificationCenter.current().delegate` (`:143`) and adopts queued `PushHandlers`. | yes | Not built. `DirectionHostApp` has no adaptor, so SwiftUI's default delegate is used and no notification-centre delegate is set. |
| 2 | `AppDelegate.swift:148-155` → `Features/Train/TrainCoordinator.swift:469-482` | L | The scene configuration installs `QuickActionSceneDelegate`. At connect it posts a launch interruption and handles a home-screen quick action (`WorkoutLauncher.handle`). | yes | Not built. A quick action launches the prototype and is ignored. |
| 3 | `RyftApp.swift:37` → `Environment/AppEnvironment.swift:213-252` | L | Builds `AppEnvironment.live`, the whole live graph. Rows 4-17 are its members and what they do. Also sets `consent.requiresDurableStore` (`:249`). | yes | Not built. `DirectionRoot` must never read `\.appEnvironment`: its default value **is** `.live` (`AppEnvironment.swift:331-334`). See test T4. |
| 4 | `App/Settings.swift:13` (via `.live` and `RyftApp.swift:38`) | L | `Settings.shared` reads about 20 `UserDefaults.standard` keys and mints the install's `deviceId` if it is missing. | yes | Not built. |
| 5 | `Auth/AuthService.swift:173-174`, `:370-444`; `SupabaseAuthClient.init` `:73-81` | L | `AuthService.shared` builds the Supabase `AuthClient` with `KeychainLocalStorage`, **reads the session from the Keychain** (`:397`), resumes an owed wipe from the `WipeLedger` file (`:397`, `resumeOwedWipe` `:1200`), and writes `auth.lastUserID`, the recovery markers and the install opt-in to defaults (`:396`, `:1012-1023`). It also writes the push recipient into the App Group defaults (`:1098`). It starts the SDK's `authStateChanges` loop (`:405-436`): the SDK refreshes an expired token over the network and may `signOut()` over the network (`:408`). A 2 s restore timeout runs (`:437-442`). | yes | Not built. No Keychain read, no Supabase request, the signed-in account is untouched. |
| 6 | `Train/Model/TrainStore.swift:14-15`, `:64-81`, `:106-108` | L | `TrainStore.shared` runs the launch store step (`StoreReset.run` may **replace or delete** the store files for an owed wipe) and opens the SwiftData `ModelContainer` at `<App Group>/Library/Application Support/Train.store`. | yes | Not built. The store file is not opened. (The Resume intent reaches the start of this; §1.7.) |
| 7 | `Health/HealthKitManager.swift:33-34` | L | `HealthKitManager.shared` creates an `HKHealthStore` (no query yet). | yes | Not built. |
| 8 | `Networking/APIClient.swift:265`; `Networking/AppAttestor.swift:17-19` | L | `APIClient.shared` (its foreground, background and image `URLSession`s) and `AppAttestor.live` (DeviceCheck App Attest; key IDs in the Keychain on first use). | yes | Not built. |
| 9 | `Environment/FeatureFlags.swift:20-21` | L | `FlagStore.shared` reads the cached `GET /v1/config` from the store, the overrides and the `-RyftFlags` launch flags. | yes | Not built. |
| 10 | `Networking/ConnectivityMonitor.swift:10`, `:18-25` | L | `ConnectivityMonitor.shared` starts an `NWPathMonitor`. Its changes drive syncs (row 59). | yes | Not built. (The Resume intent builds it; §1.7.) |
| 11 | `Analytics/AnalyticsSink.swift:50-61` | L | Chooses the analytics sink: `PostHogSink` on a device in Release, or in Debug only with `-RyftAnalytics`; otherwise a no-op. PostHog runs no code until `setup` (row 44). | yes | Not built. |
| 12 | `AppEnvironment.swift:214-223`; `CrashReporting/SentryCrashReportingSDK.swift:10-24` | L | Constructs `SentryCrashReportingSDK` and the crash configuration. `SentrySDK.start` happens later (row 45). | yes | Not built. |
| 13 | `Environment/BackgroundAvailability.swift:19-34` | L | Reads `backgroundRefreshStatus` and Low Power Mode, and adds three `NotificationCenter` observers. | yes | Not built. |
| 14 | `AppEnvironment.swift:244` → `Plus/LiveStoreKitClient.swift:35-36` | L | `LiveStoreKitClient`. Its `Transaction.updates` listener starts with row 31. | yes | Not built. |
| 15 | `AppEnvironment.swift:242` (`WebContentSource`, `Seams.swift:375`) | L | The client for ryftlab.de's tracker catalog (rows 47 and 69). | yes | Not built. |
| 16 | `AppEnvironment.swift:241` (`SystemNotifier`, `Seams.swift:79-99`) | L | The notification seam: authorisation requests and `registerForRemoteNotifications` (`:87`, `:98`). | yes | Not built. |
| 17 | `AppEnvironment.swift:239-240` | L | `MockPlatformAPI` for the demo graph, in memory. | yes | Not built. |
| 18 | `RyftApp.swift:40` → `Sync/SyncService.swift:42`, `:124-130` | L | `SyncService.shared` builds a `SyncEngine` over HealthKit and `APIClient` and loads the engine state from defaults. | yes | Not built. |
| 19 | `RyftApp.swift:45-47` → `Train/TrainLibrary.swift:9`, `Train/TrainSyncService.swift:53`, `:223-262`, `TrainCoordinator.swift:12-16` | L | Train's library, its outbox (`startMonitoring()`: an `NWPathMonitor` and a count read from the store) and its coordinator (Live Activity controller). | yes | Not built. (The Resume intent reaches the start of this; §1.7.) |

### 1.2 `RyftApp.init` (L)

| # | Where | Trigger | What it does | Before root? | In the prototype |
|---|---|---|---|---|---|
| 20 | `RyftApp.swift:54`, `:1269-1308` | L | `LaunchSignpost.begin()`: an os_signpost interval. Nothing is written apart from the log. | yes | Not reached. |
| 21 | `RyftApp.swift:57` → `App/AppState.swift:162-181` | L | `AppState(env: .live)` builds the `Repository` over the store, reads `-RyftTab`, `-RyftScenario` and the dismissed insights, and wires the read scheduler. | yes | Not built. |
| 22 | `RyftApp.swift:58-70` | L | Sets the global `UINavigationBar.appearance()` proxy when `app.design_ryft` is latched. | yes | Not reached. The prototype's navigation bars carry no app styling. |
| 23 | `RyftApp.swift:72` → `Persistence/LegacyCacheMigration.swift:26-29` | L | Once per install: imports the old JSON cache into SwiftData, **writes** the store, removes `Caches/ryft-responses` and sets a defaults flag. | yes | Not reached. |
| 24 | `RyftApp.swift:75-79` → `Persistence/OrphanedStoreCleanup.swift:203`, `Features/Profile/DataExport.swift:337` | L | Utility-priority task: **deletes** the pre-App-Group store files and leftover export files in tmp, and sets a defaults flag. | yes | Not reached. |
| 25 | `RyftApp.swift:82-88` | L | `SyncCoordinator`: when a background run ends with a backlog, it **submits** the backfill BG task (`Sync/ScheduledWork.swift:130-133`). | yes | Not built. |
| 26 | `RyftApp.swift:91-93` → `App/ScreenModels.swift:65-200+` | L | `ScreenModels` builds about 30 models: `PushRegistrar`, `OnboardingCoordinator`, `PlusStore`, `TrackerSelectionStore`, `HydrationStore` + `HealthKitHydrationSync`, journal, check-in, coach, status and the import uploader. It wires every upload gate and a widget-publish watch (`Repository.publishWidget` → `WidgetCenter.shared.reloadTimelines`, `Persistence/Repository.swift:835`, `:1279`). | yes | Not built. |
| 27 | `RyftApp.swift:95-100` | L | `AppDelegate.installAtLaunch(PushHandlers…)` flushes the push and notification work that was queued before launch (rows 1-2 and the doors in §1.7). | yes | Not reached. |
| 28 | `RyftApp.swift:102` | L | `AuthService.shared.beforeSignOut`: push deregistration (network) before a sign-out. | yes | Not reached. |
| 29 | `RyftApp.swift:105` → `Push/ReminderScheduler.swift:253` | L | `reminders.watch`: local reminders follow sync, journal and push. This adds and removes `UNUserNotificationCenter` requests. | yes | Not reached. |
| 30 | `RyftApp.swift:108` → `AppState.swift:572` | L | `bindAccountHooks`: purges and parks activities on account changes (SwiftData). | yes | Not reached. |
| 31 | `RyftApp.swift:109` → `Plus/PlusStore.swift:128-144` | L | `plus.start`: a config watch; when StoreKit is in use, the `Transaction.updates` listener and `sweepUnfinished()` (StoreKit, which talks to Apple). | yes | Not reached. |
| 32 | `RyftApp.swift:112` → `App/PlatformConfig.swift:47-53` | L | In Debug, a `fatalError` when the build lacks its platform URLs or keys. | yes | Not reached. The prototype needs no platform values. |
| 33 | `RyftApp.swift:115-139` → `ScheduledWork.swift:28-51` | L | **Registers** the three BG task handlers (`dev.timkrebs.ryft.refresh`, `.backfill`, `.compact`). Their runs sync, upload, reschedule reminders, compact and finish owed wipes, and refresh and compaction reschedule themselves (`:34`, `:47`). iOS requires a handler for each identifier in Info.plist (`Ryft/Info.plist:5-10`) before launch finishes. | yes | **Stays, inert**: the same three identifiers are registered (read from Info.plist), and each handler only calls `setTaskCompleted(success: false)` on the main actor. Nothing is scheduled. See §2.3. |
| 34 | `RyftApp.swift:143-148`, `:532-537` | L | Signed in and Health explanation done: `startObserving` (`HKObserverQuery`) and `enableBackgroundDelivery` (`.immediate`). | yes | Not reached. |
| 35 | `RyftApp.swift:150` → `ScheduledWork.swift:187-196` | L | Observes `protectedDataDidBecomeAvailable` and starts a HealthKit sync. | yes | Not reached. |
| 36 | `RyftApp.swift:153-156` | L | `WorkoutLauncher.hasAccount` and `isRestoring` hooks; `TrainCoordinator` shortcut and analytics hooks. | yes | Not reached. `WorkoutLauncher`'s defaults stay `{ false }` (`TrainCoordinator.swift:400-401`). |
| 37 | `RyftApp.swift:161-163` → `TrainCoordinator.swift:300` | L | `demoAtLaunch`: seeds or sweeps the demo's workouts (SwiftData writes). | yes | Not reached. |
| 38 | `RyftApp.swift:166-172` | L | Debug `-RyftResetTrain`: wipes `TrainStore` and resets Train settings. | yes | Not reached. |
| 39 | `RyftApp.swift:174-175` → `TrainCoordinator.swift:449-456` | L | Writes `UIApplication.shared.shortcutItems`, which SpringBoard persists. | yes | Not reached. The last set the app wrote stays as it is. |
| 40 | `RyftApp.swift:184-189` → `App/LaunchSequence.swift:96-115` | L | The launch sequence: reads defaults and process state, and installs `LaunchInterruptions.post`. | yes | Not reached. |
| 41 | `RyftApp.swift:191`, `:194` | L | Import hook; Debug `ImportDemoFiles.applyLaunchArguments` (`Preview/ImportMockData.swift:331`). | yes | Not reached. |

### 1.3 The root appears (R)

| # | Where | Trigger | What it does | Before root? | In the prototype |
|---|---|---|---|---|---|
| 42 | `RyftApp.swift:202-218` | R | `LaunchHost { RootView() }` with ten environment objects, `RyftDesignScope` (`preferredColorScheme`, tint) and `.toggleStyle(.ryft)`. | no | Replaced by `DirectionRoot` and its own environment. |
| 43 | `RyftApp.swift:334-336` | R | Root `.task`: `auth.finishOwedWipe` (SwiftData, Keychain and file deletes for an owed wipe). | no | Not reached (see §5, R6). |
| 44 | `RyftApp.swift:338` | R | `analytics.reevaluate()`: PostHog `setup`/`stop` according to the account's answer. | no | Not reached. |
| 45 | `RyftApp.swift:339` | R | `crashReporting.reevaluate()`: `SentrySDK.start` when opted in (`SentryCrashReportingSDK.swift:24`). | no | Not reached. |
| 46 | `RyftApp.swift:341-342` | R | `deleteExpiredParked` for activities and workouts (SwiftData writes). | no | Not reached. |
| 47 | `RyftApp.swift:344-345` | R | `catalogStore.load()` (file read, then a revalidation against ryftlab.de) and `featureFlags.run()` (`GET /v1/config`). | no | Not reached. |
| 48 | `RyftApp.swift:347-349` | R | Release only: `AppTransaction.shared` (StoreKit) for the crash configuration. | no | Not reached. Not compiled in Debug anyway. |
| 49 | `RyftApp.swift:351-353` | R | `mealOutbox.resume`: meal uploads. | no | Not reached. |
| 50 | `RyftApp.swift:366-370`, `:495-525` | R | `bootstrap()`: `onboarding.check()` (`GET /v1/me`; creates the platform user and sets its time zone), `HealthBootstrap.requestIfNeeded` (**HealthKit authorisation sheet**), the observers, and `homeSync.enterForeground` (anchored HealthKit queries, then uploads). | no | Not reached. |
| 51 | `RyftApp.swift:555-767` and every view below it | R | `RootView`'s tree: splash, Welcome, onboarding steps and tabs. Analytics events (`:695`, `:742`, `:841`, `:848`); `NotificationPrimer` (permission prompt, push registration); `HealthPermissionView` (HealthKit request); `WorkoutLauncher.tabsAppeared` (`:740`); `journal.load` (`:850`); each tab's reads through `Repository` → `ReadScheduler` → `APIClient`, with SwiftData writes and widget publishes after them. | no | Not reached. None of these views is used by the prototype (§3, T4). |

### 1.4 Changes while the normal root is up (C)

| # | Where | Trigger | What it does | Before root? | In the prototype |
|---|---|---|---|---|---|
| 52 | `RyftApp.swift:220-260` | C | Account change: cancels the coordinator, resets per-account state, refreshes flags (network), sweeps Plus, flushes the uploader, resumes the import, opens pending links and refreshes push (network). | no | Not reached. |
| 53 | `RyftApp.swift:262-290` | C | Demo data switched: flags, Train outbox, import, bedtime, reminders. | no | Not reached. |
| 54 | `RyftApp.swift:292-298` | C | Auth state change; a platform gate → `onboarding.check(force:)` (network). | no | Not reached. |
| 55 | `RyftApp.swift:301-315` | C | An upload gate opens → that path's queue goes out (network). | no | Not reached. |
| 56 | `RyftApp.swift:317-320` | C | Tab change: pending flags applied; `screenViewed` analytics. | no | Not reached. |
| 57 | `RyftApp.swift:322-325` | C | First sync done: `firstSyncCompleted` analytics; unlocks the push pre-prompt. | no | Not reached. |
| 58 | `RyftApp.swift:328-330` | C | Today re-fetched → `bedtime.refresh()`. | no | Not reached. |
| 59 | `RyftApp.swift:354-364` | C | Back online: sync, check-in load, hydration sync, onboarding re-check, Train refresh, report flush (all network). | no | Not reached. |
| 60 | `RyftApp.swift:373`, `:462-475` | C, S | `onOpenURL`: a file import (`importer.openFile`), the auth callback (Supabase code exchange, network), the router, a Train deep link. | no | `DirectionRoot` has no `.onOpenURL`. A `ryft://` link or "Open in RYFT" brings the prototype forward and is ignored. |

### 1.5 The scene becomes active (A), `RyftApp.swift:375-439`

| # | Where | Trigger | What it does | Before root? | In the prototype |
|---|---|---|---|---|---|
| 61 | `:378` | A | `repository.resumeWrites()`. | no | Not reached. |
| 62 | `:379` | A | `flags.applyPending()`. | no | Not reached. |
| 63 | `:380` | A | `hydration.sync()` (network). | no | Not reached. |
| 64 | `:381` | A | `hydrationHealth.retryPending()` (HealthKit writes). | no | Not reached. |
| 65 | `:382` | A | `plus.revalidateIfStale()` (StoreKit). | no | Not reached. |
| 66 | `:383-387` | A | `homeSync.enterForeground` (HealthKit queries and uploads, or a status read). | no | Not reached. |
| 67 | `:390-393` | A | `refreshTrain()`: Train outbox flush and library refresh (network). | no | Not reached. |
| 68 | `:395-398` | A | `push.refresh()`: `registerForRemoteNotifications` and the token `POST` (`Push/PushRegistrar.swift:133`, `:164`). | no | Not reached. |
| 69 | `:399-404` | A | `featureFlags.refresh()` and `catalogStore.refreshIfDue()` (network). | no | Not reached. |
| 70 | `:405-408` | A | `onboarding.check()` (network). | no | Not reached. |
| 71 | `:410-413` | A | `bedtime.refresh()` (network; AlarmKit alarms). | no | Not reached. |
| 72 | `:415-418` | A | `reminders.reschedule(.appActive)` (`UNUserNotificationCenter`). | no | Not reached. |
| 73 | `:420-423` | A | `profile.report.flush()`: queued problem reports (network). | no | Not reached. |
| 74 | `:426-429` | A | `WorkoutHealthExport.appBecameActive` (HealthKit reads and writes). | no | Not reached. |
| 75 | `:431-438` | A | `uploader.appBecameActive()` and `trainImport.appBecameActive()` (network). | no | Not reached. |

### 1.6 The scene goes to the background (B), `RyftApp.swift:440-458`

| # | Where | Trigger | What it does | Before root? | In the prototype |
|---|---|---|---|---|---|
| 76 | `:442`, `:445` | B | `LaunchContext.recordBackground` (defaults write); `reads.savePendingNow()` (SwiftData write). | no | Not reached. |
| 77 | `:448-455` | B | `finishInBackground` for the sync, the uploader and the import: `beginBackgroundTask`, and the upload in flight finishes. | no | Not reached. |
| 78 | `:456-457` | B | `scheduleRefresh()` and `scheduleCompaction()`: **`BGTaskScheduler.submit`** (`ScheduledWork.swift:101-113`). | no | Not reached. **Nothing is scheduled.** |

### 1.7 System entry points into the process (S): what reaches the prototype

These are not separate side effects; they are the doors through which rows 1-2, 6, 10, 19, 33-34 and 60 would be
reached. Each one is listed with what it does when the prototype is the root.

| Door | Declared at | Normal app | Prototype |
|---|---|---|---|
| A scheduled BG task fires | `Info.plist:5-10`, `UIBackgroundModes` `:115-120` | Row 33's handlers | The process launches as `DirectionHostApp`, and the inert handler completes the task at once, on the main actor. No resubmission (§2.3). |
| HealthKit background delivery | Enabled earlier by the normal app (row 34) | Observer → sync | The process launches; there is no observer query, so nothing is read. HealthKit backs off. The normal app re-enables `.immediate` on its next launch (`RyftApp.swift:527-529`). |
| A silent push (`content-available`) | `remote-notification` mode | `AppDelegate:172-182` → sync | No delegate implements the callback, so iOS launches the process and nothing runs. |
| A notification tap | Local reminders and pushes already delivered | `AppDelegate:230-273` → router, analytics, sync | Opens the prototype; nothing is handled. |
| A home-screen quick action | `shortcutItems` the app set earlier (row 39) | `QuickActionSceneDelegate` | Opens the prototype; ignored. |
| App Intents that start a workout: `StartStrengthWorkoutIntent` and `OpenWorkoutIntent` (Siri, Shortcuts, Spotlight, the Action Button, the Control) | `TrainCoordinator.swift:506-526`, `:544-555`; their metadata is compiled into the bundle | `WorkoutLauncher.start` | The system runs `perform()` in the process by type, whatever `App` type runs. `WorkoutLauncher.hasAccount` and `isRestoring` keep their `{ false }` defaults (`:400-401`). `start` reaches `.shared` only inside `if hasAccount(), tabsVisible` (`:406-412`), so it returns without touching anything. Inert. |
| `ResumeWorkoutIntent` ("Resume my RYFT workout", `RyftShortcuts` `:564-566`) | `TrainCoordinator.swift:528-539` | `WorkoutLauncher.resume` | **Not inert (finding B1).** `resume` builds `TrainCoordinator.shared` at `:418`, before its guard at `:419`. See the trace below this table. Accepted, bounded risk (R12). |
| A `ryft://` URL or a CSV "Open in" | `Info.plist:29-56` | Row 60 | Ignored (no `.onOpenURL`). iOS itself may copy a shared file into `Documents/Inbox`; see R9. |

**The Resume intent (finding B1), traced.** This is what happens when the intent runs while the prototype is the root:

1. `ResumeWorkoutIntent.perform` (`TrainCoordinator.swift:535-538`) calls `WorkoutLauncher.resume()`. There,
   `let c = coordinator ?? .shared` (`:418`) runs **before** `guard hasAccount(), tabsVisible` (`:419`).
2. `TrainCoordinator.shared` calls `init` (`:56-66`). Its first statement builds `TrainSyncService.shared` (`:58`).
3. `TrainSyncService.init` reads two defaults keys (`TrainSyncService.swift:228`, `:232`). It builds
   `ConnectivityMonitor.shared` (`:239`), which starts an `NWPathMonitor` but sends no request. Then it reaches
   `TrainStore.shared` (`:241`).
4. `TrainStore.shared` evaluates its arguments, which do no I/O:
   - `liveConfiguration()`;
   - `WipeLedger.live`, which reads no file until `entry` is asked for (`Auth/WipeLedger.swift:52`, `:67-73`);
   - `OrphanedStoreCleanup.Locations.current()`, which builds two directory URLs.
5. `init(opening:)` then runs. Its first statement is the launch-order `assert` (`TrainStore.swift:70-72`).
   `AuthService.shared` never ran in the prototype, so `resolvedAtLaunch` is false.
6. The prototype exists only in Debug, where Swift assertions are live (`SWIFT_OPTIMIZATION_LEVEL = -Onone`). So **the
   process traps at that `assert`**. Nothing after it runs: not `StoreReset`, not the container, not
   `RestActivityController` or `endAll` (`TrainCoordinator.swift:61-65`), not the outbox flush on a path change.

What it leaves behind: two defaults reads, a path monitor that runs for a few milliseconds, and a crash log on the
device. Sentry is not started, so no report leaves the phone. Without the assertion, which would only be the case in a
Release build and the prototype is never in one, the chain would continue as the reviewer describes: the store step,
the App Group store opened read-write, the active-session fetch, Live Activities ended, and a Train outbox flush on the
next path change.

**Why nothing inside the allowed paths closes this door.**
- App Intents and `AppShortcutsProvider` are compiled metadata (`Metadata.appintents`). The system indexes them from
  the installed bundle and performs an intent by type in the app's process. No `App` type registers or unregisters
  them, and `DirectionHostApp` cannot hook `perform()`.
- The intent lives in `Features/`, and the files that could change its exposure are off limits on this branch.
- A fix on `main` is paused (D-A0).

The fix belongs to integration: move `.shared` below the guard in `WorkoutLauncher.resume`. Until then the risk is
accepted and bounded (R12), and T9 pins every assumption in this trace.

**Outside the process, and unaffected by any root**: the widget extension (reads the App Group store), the notification
service extension, a Live Activity still on screen, local reminders and AlarmKit alarms already scheduled, and pushes
the platform sends. The prototype changes none of these, and none of them changes because of it.

**Linked SDKs**: sentry-cocoa, posthog-ios and supabase-swift are linked into the binary, so their classes load in every
launch whatever the root. None starts without our call: no `SentrySDK.start`, no PostHog `setup`, no `AuthClient`.
Sentry's launch profiling, the one SDK path that can start from `+load`, is not configured: `configureProfiling` is
nil and `enableProfiling` is false (`SentryCrashReportingSDK.swift:175`, `CrashReporting/CrashReportingConfiguration.swift:30`).

**Count: 78 side effects** (rows 1-78). The prototype itself reaches none of them. One (row 33, the BG-task
registration) stays in inert form because iOS requires it. Only an outside trigger reaches any other: invoking "Resume
my RYFT workout" reaches the start of rows 10 and 19 and then stops at an assertion (§1.7, R12).

---

## 2. Design

### 2.1 Options

| Option | What | Verdict |
|---|---|---|
| A. A third host in `AppLauncher` | `#if DEBUG`: the launcher calls `DirectionHostApp.main()` instead of `RyftApp.main()`. That mirrors `TestHostApp` (`RyftApp.swift:19-31`). | **Chosen.** It is the smallest change, and the decision comes before anything in §1 exists. It is the pattern the unit-test host already proves. |
| B. A switch inside `RootView` | Show `DirectionRoot` in `RootView.body`. | Rejected. Rows 1-41 run before `RootView` exists, and rows 52-78 hang on `RyftApp`'s scene. Every row would need its own guard. |
| C. A guard inside `RyftApp.init` | Skip the environment when the flag is on. | Rejected. Rows 1-19 are stored-property initialisers that run before `init`'s body, and the delegate adaptor is created by SwiftUI. It would mean restructuring `RyftApp`. |

### 2.2 The launch decision

```mermaid
flowchart TD
    M["AppLauncher.main()"] --> T{"XCTestConfigurationFilePath set?"}
    T -- yes --> TH["TestHostApp.main(): empty window (unchanged)"]
    T -- no --> D{"#if DEBUG: DirectionSwitch.isOn(arguments, defaults)"}
    D -- on --> DH["DirectionHostApp.main(): inert BG handlers + network tripwire + DirectionRoot"]
    D -- off / Release --> R["RyftApp.main(): today's app, unchanged"]
```

`DirectionSwitch.isOn` is a pure function in `Ryft/Direction/Launch/DirectionSwitch.swift` (Foundation only). It decides
from the top down:

1. `-RyftDirection 1` or `-RyftDirection 0` (argument domain): that value.
2. Any `-Direction…` launch argument (`-DirectionScenario`, `-DirectionStart`, `-DirectionFont`): on.
3. Any other launch argument (`arguments.count > 1`): **off**. This is a harness launch: every UI test passes
   `-demoMode YES` (for example `RyftUITests/Support/UITestSupport.swift:12`), and so do `scripts/screenshots.sh`,
   `ui-shots` and `-RyftScreen` captures. The launch sequence already uses the same rule: any argument skips it
   (`LaunchSequence.swift:105`, `RyftUITests/LaunchSequenceUITests.swift:3-4`). Without this step the branch default
   would put every UISmoke test into the prototype, and CI on the draft PR would turn red.
4. The stored setting `direction.prototype` in `UserDefaults.standard`, if present.
5. The branch default: **on** (`DirectionSwitch.branchDefault = true`, with a comment that names the owner prompt).

So a launch from the home screen, from Xcode's Run with no scheme arguments (the shared scheme has none), or by iOS for
a background reason shows the prototype until it is switched off. Reading launch arguments and defaults writes nothing.

**Before the first unlock (finding S3).** In a background launch before the first unlock, `UserDefaults.standard` cannot
be read. A stored `direction.prototype = false` then reads as absent, and step 5 chooses the prototype. That process
may live on into the owner's first foreground. To handle this, `DirectionRoot` reads `DirectionSwitch.isOn` again on its
first `.active`, when the phone is unlocked. If the switch now says off, it does not show the prototype. It shows only
a Debug note, "RYFT started before the iPhone was unlocked. Close it and open it again.", with **Close now**.

Nothing writes a `direction.*` key from an `init`, a property initialiser or anywhere before that first `.active`
(T4), so a store that cannot be read is never overwritten. While the wrong host runs in the background, the cost is
bounded: the inert handlers complete the task, and the normal app's next run catches up (R13).

### 2.3 What changes in `Ryft/App/RyftApp.swift` (the only root file touched)

1. **`AppLauncher.main()` (lines 18-24).** Between the unit-test branch and `RyftApp.main()`:

   ```swift
   #if DEBUG
   // The Direction prototype (docs/work/2026-12-12-direction-ui/entry.md): chosen before anything of the app exists.
   if DirectionSwitch.isOn(arguments: ProcessInfo.processInfo.arguments, defaults: .standard) {
       DirectionHostApp.main()
       return
   }
   #endif
   ```

   The unit-test branch stays first, so `RyftTests` keeps its empty host.
2. **After `TestHostApp` (line 31)**, a `#if DEBUG` block with three types:
   - `struct DirectionHostApp: App`. Its `init()` calls `InertBackgroundTasks.register()` and
     `DirectionNetworkTripwire.install()`, and its `body` is `WindowGroup { DirectionRoot() }`. It has no
     `@UIApplicationDelegateAdaptor`, no `@Environment(\.scenePhase)` work, no `.onOpenURL` and no `.backgroundTask`.
     For tests it also has a static `root(defaults:)` that builds the same view, and
     `init(registerTasks:installTripwire:)`. A test passes a spy and a no-op, so neither `BGTaskScheduler` nor a global
     `URLProtocol` is touched in the shared test process.
   - `enum InertBackgroundTasks`. It reads `BGTaskSchedulerPermittedIdentifiers` from `Bundle.main`, so it covers every
     identifier Info.plist declares now or later, without naming `BackgroundWork`. For each one it registers a handler
     that calls `task.setTaskCompleted(success: false)` and nothing else. It never calls `submit`. The registration goes
     through a `register: (String, @escaping @MainActor (BackgroundTaskHandle) -> Void) -> Bool` parameter, whose live
     value wraps `BGTaskScheduler.shared.register(forTaskWithIdentifier:using:launchHandler:)`. `BackgroundTaskHandle`
     is the existing seam (`ScheduledWork.swift:211-218`).
   - **Isolation (finding N1).** `BackgroundTaskHandle` is `@MainActor` (`ScheduledWork.swift:212-216`), and a launch
     handler registered with `using: nil` runs on a background queue. So the live registrar passes **`using: .main`**,
     and inside the handler it calls `MainActor.assumeIsolated { handler(task) }`. That is valid because the main
     queue's handler runs on the main thread. The task completes synchronously, at once, and without a `Task` hop that
     could outlive the system's time. If `using: .main` were ever not possible, the fallback is
     `Task { @MainActor in … }`, which is asynchronous but still prompt.
   - **`final class DirectionNetworkTripwire: URLProtocol`, the device guard. It is required (lead decision O7).**
     `install()` calls `URLProtocol.registerClass(DirectionNetworkTripwire.self)` once. Its
     `canInit(with request: URLRequest)` calls `assertionFailure("Direction prototype made a request: <scheme>://<host>")`
     and returns `false`. It logs only the scheme and host, never the path or query. Any request through
     `URLSession.shared`, or through a session that consults the registered classes (`AsyncImage` and most incidental
     loads), therefore stops a device or simulator run loudly. It cannot see a session that sets its own
     `protocolClasses`, such as an SDK's, so T8 stays the acceptance check.

   These types stay in `RyftApp.swift`, not under `Ryft/Direction/`. That way nothing in the prototype imports
   `BackgroundTasks` or names `URLProtocol`, `URLRequest` or an app type, and T4's bans hold unchanged.
   `SignedOutOnboardingTests.rootFades` (`RyftTests/SignedOutOnboardingTests.swift:572-578`) reads this file: the block
   adds no animation, so that test stays green.

**Why the BG registration stays.** `BGTaskScheduler` requires a handler for each permitted identifier before launch
finishes (`ScheduledWork.swift:22` notes it is done in `App.init`). The normal app submits refresh, compaction and
backfill requests (rows 25, 33 and 78), so requests from before the switch are pending when the prototype starts. If iOS
launches the process for one of them and no handler is registered, `BGTaskScheduler` treats it as a programming error and
raises `NSInternalInconsistencyException` ("No launch handler registered for task with identifier …"). The process then
crashes in the background, and the crash recurs for each pending request. Registering an inert handler is the passive
choice: the system hands over the task, the prototype completes it, and nothing is scheduled.

Two alternatives were rejected:
- Skipping registration risks those background crashes.
- `cancelAllTaskRequests()` would actively change the normal app's schedule.

The consequence is that refresh and compaction stop rescheduling themselves. The normal app schedules both again the
first time it goes to the background (rows 33 and 78), and it reschedules the backfill when it next has a backlog.
Whether iOS really raises in this case is to be confirmed on the device. The inert handlers are correct either way.

### 2.4 Switching back and forth: relaunch, not live

**Relaunch is required in both directions**, for four reasons:
- `App.main()` runs once per process, so SwiftUI cannot swap the `App` type.
- The normal app's BG handlers, HealthKit observers and notification delegate must exist before launch finishes
  (rows 1, 33 and 34). Once the prototype has registered the identifiers, the same process cannot register them again.
- Hosting the prototype as a cover over a running `RyftApp` would let rows 42-78 run while the prototype is shown, which
  the owner forbids.
- Building `RyftApp`'s graph lazily so it could start mid-process would mean restructuring `RyftApp`, which is not the
  smallest change.

How each direction works:
- **"Open the current app"** (the prototype's controls sheet, Debug only, English, `Text(verbatim:)` as the Debug rows
  are). It stores `direction.prototype = false` and shows "Close RYFT now, then open it from the Home Screen", with a
  **Close now** button that calls `exit(0)`. That is safe on this side because the prototype holds nothing but its own
  `direction.*` defaults.
- **The Debug row in Profile** (`Ryft/Features/Profile/ProfileDeveloperGroup.swift`, inside the existing
  `#if DEBUG` `GroupedCard`, next to "Test connection"). It is a `GroupedRow.action(Text(verbatim: "Open the Direction
  prototype") …)` that stores `direction.prototype = true` and shows the note "Close RYFT from the app switcher and open
  it again". It **never calls `exit`**. A swipe-away first takes the normal app to `.background`, which saves pending
  writes and finishes uploads in flight (rows 76 and 77); `exit(0)` would cut those off.
- **"Reset the prototype"** (controls sheet). It removes exactly the keys that `DirectionDefaults.keys` lists, all of
  them `direction.`-prefixed. It never removes keys by prefix, never removes a domain and never touches a suite
  (finding S4, tests T1 and T4).
- **`-RyftDirection 0|1`** overrides both, for one launch.

### 2.5 Release

- Every Swift file under `Ryft/Direction/` is wrapped whole in `#if DEBUG … #endif`, and test T7 enforces that.
- The launcher branch, `DirectionHostApp`, `InertBackgroundTasks`, `DirectionNetworkTripwire` and the Profile row are
  all inside `#if DEBUG`.

So a Release build compiles the same Swift as today: the launcher calls `RyftApp.main()`, and no Direction symbol is in
the binary. One thing does differ. The synchronized folder copies the prototype's resources (`Direction.xcstrings`, its
asset catalog) into every configuration's bundle, where nothing reads them. Excluding them per configuration would need
`EXCLUDED_SOURCE_FILE_NAMES[config=Release]`, which is a build setting in Xcode and therefore a stop reason. Since the
branch is never merged or archived, the recommendation is to accept this and record it in `decisions.md`.

### 2.6 Files touched outside `Ryft/Direction/` and `RyftTests/Direction/`

| File | Change |
|---|---|
| `Ryft/App/RyftApp.swift` | §2.3: about 6 lines in `AppLauncher.main()`, plus one `#if DEBUG` block for `DirectionHostApp`, `InertBackgroundTasks` and `DirectionNetworkTripwire` (about 60 lines). |
| `Ryft/Features/Profile/ProfileDeveloperGroup.swift` | §2.4: one row in the existing Debug group. |
| `scripts/lint-strings.py` | §4: adds `Ryft/Direction/Resources/Direction.xcstrings` to `CATALOGS`. |
| `scripts/sync-strings.py` | §4: fails when a key from `Ryft/Direction/` lands in the `Localizable` table. |
| `RyftTests/PresentedRootTests.swift` | §4: the one gate exclusion, with its mirror in `RyftTests/Direction/`. |
| `Makefile`, `scripts/direction-*` | `direction-shots`, with its own `-derivedDataPath` (`check-derived-data.py`). |

No other file changes. In particular: not `Info.plist`, not the entitlements, not `Environment/` or `Sync/`. The root
view (`RootView`) is not touched.

### 2.7 Sign in with Apple (finding S1, decision D-L9)

Onboarding draws the Sign in with Apple button. The prototype draws a replica from the frame's values. **As an auth
control it is inert**: it starts no authorisation, talks to no server and produces no credential. A tap does **advance
onboarding** to the next frame, as the Figma prototype's connection shows, following the owner prompt's "a transition
that is drawn works" (D-L9 in `decisions.md`). The prototype uses neither `SignInWithAppleButton` nor anything else from
`AuthenticationServices` (T4 bans the import): the real control would start an authorisation with Apple's servers and
hand back a credential. This narrows the owner prompt's allowed difference ("System controls where the handover names
them").

---

## 3. Seams and tests (`RyftTests/Direction/`)

The proof is **by construction**: the Direction branch never references the app, and lazy statics mean an unreferenced
singleton never exists. **Three static tests carry it** and keep it true as the prototype grows:
- **T2**: the launcher's shape.
- **T4**: the prototype's isolation from the app.
- **T9**: every entry point the system can call into the process, which T2 and T4 cannot see.

T6 is a runtime smoke check with stated blind spots, and it is not proof (finding S2). On device runs, the tripwire
(§2.3, required by O7) stops anything that slips through `URLSession.shared`. The device run is the acceptance test (T8).

A runtime "was `AppEnvironment.live` built?" probe is **not** offered as proof. `RyftTests` runs in parallel in one
process, previews' graphs touch `Settings.shared` (`AppEnvironment.swift:286`), and a process-wide observation could not
be attributed to the prototype. No seam in `Networking/`, `Sync/`, `Health/` or `Persistence/` is added (those folders
are off limits), and none is needed.

| Test | Asserts | Seam |
|---|---|---|
| **T1 `DirectionSwitchTests`** | The decision table in §2.2, row by row: `-RyftDirection 1` with a stored `false` is on; `-RyftDirection 0` is off; `-DirectionScenario offline` alone is on; `-demoMode YES` alone is off even with a stored `true`; no arguments and no stored value is on; a stored `false` is off; reading never writes. "Reset" removes exactly the keys in `DirectionDefaults.keys`, and a non-`direction.` key planted in the suite survives a reset (finding S4). | A pure function over `[String]` and a `UserDefaults` suite of its own. |
| **T2 `DirectionLauncherShapeTests`** (static, reads `Ryft/App/RyftApp.swift`) | `AppLauncher.main` tests `isUnitTestHost` first, then the `#if DEBUG` Direction branch, then `RyftApp.main()`. The Direction branch returns before `RyftApp.main()`. The `DirectionHostApp`, `InertBackgroundTasks` and `DirectionNetworkTripwire` blocks lie inside `#if DEBUG`. Their code names no identifier but `DirectionRoot`, `DirectionSwitch`, `BGTaskScheduler`, `BackgroundTaskHandle`, `MainActor`, `Bundle`, `ProcessInfo`, `UserDefaults`, `WindowGroup` and `App`/`Scene`, plus `URLProtocol`, `URLRequest` and `assertionFailure`. Those three are allowed **for the required tripwire (O7) only**: it lives in this block, not under `Ryft/Direction/`, so T4's bans on `URLRequest` and networking stay as they are. So the block names no `AppEnvironment`, `RyftApp`, `AppDelegate`, `URLSession` or `.shared` of the app. There is no `submit(` and no `@UIApplicationDelegateAdaptor` in the block. The tripwire's `canInit` returns `false` after `assertionFailure`, and the tripwire defines no `startLoading` that would serve or forward a request. | Source text, comments blanked (`NocturneGateComponentsTests.code`, which already exists in the test target). |
| **T3 `InertBackgroundTasksTests`** | `register` is called once per identifier in the host's `BGTaskSchedulerPermittedIdentifiers`, exactly those three. Each handler, given a fake `BackgroundTaskHandle`, calls `setTaskCompleted(success: false)` once and sets no `expirationHandler`. A test of `DirectionHostApp(registerTasks:installTripwire:)` sees its registrar and its tripwire installer called once each. Isolation (finding N1): the registrar's handler type is `@MainActor`, and the fake is `@MainActor`. A static check of the live registrar in `RyftApp.swift` finds `using: .main` and `MainActor.assumeIsolated` around the handler call, and no `using: nil`. | The `register` and `installTripwire` closure parameters, and the existing `BackgroundTaskHandle` protocol (`ScheduledWork.swift:213`). |
| **T4 `DirectionIsolationTests`** (static, every Swift file under `Ryft/Direction/`) | See the list after this table. | Source text, as the repo's other scans do. |
| **T5 `DirectionStringTableTests`** (static) | Every `Text("…")`, `String(localized:)`, `LocalizedStringKey` and `LocalizedStringResource` in `Ryft/Direction/` names `table: "Direction"` (or `tableName:`), or is `Text(verbatim:)` inside the Debug controls. Every key named exists in `Direction.xcstrings`. This keeps `Localizable.xcstrings` untouched, which the owner requires. | Source text and the catalog JSON. |
| **T6 `DirectionNoSideEffectsHostedTests`** (runtime smoke check; **not proof**, finding S2) | Renders `DirectionHostApp.root(defaults: suite)` in a `HostedWindow` (`RyftTests/HostedAccessibility.swift:10`) for every scenario, both starts and both typefaces. It drives first appearance, a tab change, a sheet, the controls sheet, and `scenePhase` set to `.active`, `.background` and `.active` again through the environment. After the run it checks four things. (a) A recording `URLProtocol` saw no request to the build's `RyftAPIURL`, `RyftIngestURL` or `RyftSupabaseURL`, to `*.posthog.com`, `*.sentry.io` or to `ryftlab.de`. Its `canInit` records the request and returns `false`, so other suites are undisturbed; this is the test's own recorder, not the asserting tripwire. (b) The injected defaults suite holds only `direction.` keys. (c) `shortcutItems` and `isRegisteredForRemoteNotifications` are unchanged. (d) The pending notification requests are unchanged. **Blind spots.** A globally registered `URLProtocol` is consulted only by `URLSession.shared` and by sessions that did not set their own `protocolClasses`, so an SDK's or `APIClient`'s own session bypasses it. Unit tests run in parallel and in random order in one process (`TestPlans/Unit.xctestplan`), so a process-wide observation cannot be attributed to the prototype. (a), (c) and (d) can only show that the effects they see are absent, and nothing here shows that no `.shared` object was built. That proof is T2, T4 and T9. | `URLProtocol.registerClass`; `DirectionRoot`'s injected `UserDefaults` (the prototype's one state seam); read-only system queries. |
| **T7 `DirectionDebugOnlyTests`** (static) | Every Swift file under `Ryft/Direction/` begins, after its leading comments, with `#if DEBUG` and ends with `#endif`, so Release compiles none of it (§2.5). | Source text. |
| **T8 Device acceptance** (manual, in `README.md`) | Settings → Privacy & Security → App Privacy Report on before a prototype session. Afterwards RYFT shows **no network domains** for the session. The report does not list HealthKit, so it says nothing about Health; T4 and T9 cover Health. The tripwire never fired, so the session ran without an assertion stop. Xcode's console, filtered to subsystem `dev.timkrebs.ryft`, shows no `api`, `sync`, `train`, `appattest` or `auth` lines. The prototype's own lines are under `dev.timkrebs.ryft.direction` (finding N2, T4), so they never pollute that filter. Background the app, wait, reopen: still the prototype, nothing logged under the app's subsystem. Then "Open the current app" → Close now → reopen: the normal app, signed in as before. | The device. This is the one check that sees every `URLSession`, including SDK-owned ones. |
| **T9 `DirectionSystemEntryPointsTests`** (static, all of `Ryft/`) | Pins every entry point the system can call into the process whatever `App` type runs, plus the ones `RyftApp` installs. It searches for conformances to `AppIntent`, `AppShortcutsProvider`, `AppEntity`, `EntityQuery`, `AppIntentsPackage`, `WidgetConfigurationIntent`, `ControlConfigurationIntent`, `LiveActivityIntent`, `UIApplicationDelegate`, `UIWindowSceneDelegate` and `UISceneDelegate`, and for `.onContinueUserActivity`. Today the list is exactly `StartStrengthWorkoutIntent`, `ResumeWorkoutIntent`, `OpenWorkoutIntent` and `RyftShortcuts` (`TrainCoordinator.swift:506-568`), `AppDelegate` (`Push/AppDelegate.swift:116`) and `QuickActionSceneDelegate` (`TrainCoordinator.swift:469`). A new entry point fails the test until §1.7 assesses it and the list is updated. For the known ones the test pins the reasoning in §1.7: `WorkoutLauncher.hasAccount` and `isRestoring` default to `{ false }` (`:400-401`); `start` reaches `.shared` only inside `if hasAccount(), tabsVisible` (`:406-412`); `resume`'s `.shared` at `:418` is the one known exception (R12); `TrainStore.shared` keeps `checksLaunchOrder: true` (`TrainStore.swift:14-15`) and its `assert` (`:70-72`); and the Debug configuration keeps `SWIFT_OPTIMIZATION_LEVEL = "-Onone"` (read-only from `project.pbxproj`). `AppDelegate` and `QuickActionSceneDelegate` are referenced only from `RyftApp` and `AppDelegate`. None of these conformances appears in `Ryft/Direction/`. | Source text of `Ryft/`, and `Ryft.xcodeproj/project.pbxproj` read-only for the one build setting. |

**What T4 checks in each file:**

- **Imports**: only `SwiftUI`, `Foundation`, `UIKit`, `Charts`, `Observation`, `CoreGraphics` and `os` (`os` for
  `Logger` only; see Logging below). No `HealthKit`, `BackgroundTasks`, `UserNotifications`, `WidgetKit`, `SwiftData`,
  `StoreKit`, `Security`, `Network`, `ActivityKit`, `AppIntents`, `AlarmKit`, `DeviceCheck`, `Supabase`, `Auth`,
  `PostHog`, `Sentry`, `CoreNFC`, `AVFoundation` or `AuthenticationServices`. The Sign in with Apple button is a drawn
  replica (§2.7, finding S1).
- **System APIs that cause side effects never appear in code**: `URLSession`, `URLRequest`, `URLProtocol`,
  `AsyncImage`, `NWPathMonitor`, `UNUserNotificationCenter`, `registerForRemoteNotifications`, `BGTaskScheduler`,
  `WidgetCenter`, `HKHealthStore`, `SecItem`, `ModelContainer`, `UIPasteboard`, `UIApplication.shared`, `openURL`,
  `Link(`, `ShareLink`, `@SceneStorage`, `@AppStorage`, `UserDefaults(suiteName:`, `removePersistentDomain`,
  `setPersistentDomain`, the App Group ID `group.dev.timkrebs.ryft` (finding S4), `FileManager`, `.onOpenURL`,
  `.backgroundTask(`, `Task.detached`, and `extension UIWindow`. The last one matters because the shake gesture must
  be a local responder in Direction's hierarchy, not an override that would change the normal app's windows too.
- **No SF Symbols** (owner prompt → "What 1:1 means": "No SF Symbols in the prototype's own UI"). `Image(systemName:`,
  `UIImage(systemName:` and any `systemImage:` argument (`Label`, `Button`, `ContentUnavailableView` and others) never
  appear. Icons come from `icons.json` as `Shape`s or template vector assets.
- **No app type**: no top-level type, enum or protocol declared in `Ryft/` outside `Ryft/Direction/` is named. The test
  collects those names from the sources, so the list never goes stale. That covers `AppEnvironment`, `Settings`,
  `AuthService`, `APIClient`, `SyncService`, `TrainStore`, `Repository`, `HealthKitManager`, `FlagStore`, `Analytics`,
  `CrashReporting`, `Theme`, `MockData`, `Signposts` and every view in `Design/` and `Features/`. Neither the key path
  `\.appEnvironment` nor `.shared` on an app type appears.
- **No app extension member**: no member declared in an app `extension` of an Apple type is called as `.name`
  (for example `.presentedRoot()`, `.ryftTab()` or `.toggleStyle(.ryft)`). There is one allowlist entry with its
  reason: `served(digits:)` and `servedPrecision(_:)` from `Ryft/App/Rounding.swift`, which are pure (§4,
  check-rounding, O3).
- **Logging (finding N2)**: every `Logger(subsystem:category:)` in `Ryft/Direction/` uses the one subsystem constant
  `DirectionLog.subsystem`, which is `<Bundle.main.bundleIdentifier>.direction` (`dev.timkrebs.ryft.direction` on this
  build). None names the literal `"dev.timkrebs.ryft"`, an app category (`api`, `sync`, `train`, `appattest`, `auth`,
  `crash-reporting`, `launch`, …) or an app logger (`TrainStore.log`, `AppAttestor.log`, `Signposts`, `OSSignposter`
  instances of the app). There is no `print(` and no `NSLog(`.
- **Defaults**: `UserDefaults` appears in exactly one file (`DirectionDefaults`), and every key it writes is a literal
  that starts with `direction.`. The keys come from a closed list, `DirectionDefaults.keys`. `@AppStorage` is banned
  (above). No `UserDefaults` write appears in an `init`, a property initialiser or `onAppear`; writes come only from a
  user's action in the controls or on a screen (findings S3 and S4).
- **Control cases**: each forbidden form is planted in a snippet and caught, and each allowed form passes, as the other
  scan tests in the repo do. They include `Image(systemName: "xmark")`, `Label("Close", systemImage: "xmark")` and
  `Button("Add", systemImage: "plus") {}` (all caught), against `DirectionIcon.close.image` and an image from the
  prototype's own catalog (both pass). A `systemImage` inside a comment or a string passes.

---

## 4. Gates that scan source

The prototype uses Volt `#D1FA38`, rounded corners, glass, blur and shadows, literal hex in `Ryft/Direction/Design/`, its
own catalog, its own presentations and animations, and Inter. Below is every gate that reads `Ryft/` source or, through
the new Makefile target, the scripts.

### 4.1 Tests in `RyftTests/` that walk all of `Ryft/`

| Test | Checks | Trips on Direction? | Decision |
|---|---|---|---|
| `PresentedRootTests.everyPresentationHasIt` (`RyftTests/PresentedRootTests.swift:396-415`) | Every `.sheet`, `.fullScreenCover` and `.popover` content closure in `Ryft/` ends with `.presentedRoot()`. | **Yes.** Quick Add, Profile, What's new, the check-in, Add sleep and the controls are all presentations. | **Exclude** `Ryft/Direction/` (the comment names the owner prompt → "Where you may write"), **and mirror the gate**. `RyftTests/Direction/DirectionPresentedRootTests` uses the existing `PresentationScan` to require `.directionPresented()` on every presentation in `Ryft/Direction/`. That modifier carries the prototype's root environment into sheets: its typeface switch, tint, light scheme and the Direction/Sheet look. The design forces this. The app's `presentedRoot()` installs Nocturne's ink as the tint (`Design/PresentedRoot.swift:31-34`), its toggle style and the corner radius `nil`, and it cannot carry the typeface switch. Obeying would also break isolation. The gate's intent survives in full for `Ryft/` and in mirrored form for the prototype. |
| `NocturneGateTests.noRetiredTokensRemain` (`RyftTests/NocturneGateTests.swift:21-26`, `:59-64`) | No retired token: `.preferredColorScheme(.light)`, `scheme: .light`, `#Preview("… · light")` or `"· de"`, `.teal`, `.accentColor`, `Color("Accent")` and so on. | Only if the prototype spells those forms. It must be light while `Info.plist` forces Dark (`:130-131`). | **Obey; no exclusion** (decided, O4). That is always possible by spelling, following the app's own precedent. The Ryft light system applies light through a named value, `.preferredColorScheme(RyftDesign.colorScheme(on))` (`App/RyftDesignScope.swift:16`); Direction does the same with `DirectionTheme.colorScheme`. Preview names carry no "· light" because every Direction preview is light. Tint comes from a Direction token, never `.accentColor`; and never `.teal` or `Color("Accent")`. |
| `ReduceMotionScanTests.noBareAnimation` (`RyftTests/ReduceMotionScanTests.swift:63-84`) | Every `withAnimation`, `.animation`, `.contentTransition`, `withTransaction`, `.transaction`, `.symbolEffect` and `TimelineView(.animation` in `Ryft/` respects Reduce Motion. `phaseAnimator` and `keyframeAnimator` must be listed in `guarded`. | Only for bare forms. | **Obey.** Write the accepted forms the scan already knows: `reduceMotion ? nil : DirectionMotion.x`, a local declared only that way, `.contentTransition(reduceMotion ? .identity : …)`. Avoid `phaseAnimator`, `keyframeAnimator` and `TimelineView(.animation)`, because adding a `guarded` entry would change the gate beyond an exclusion. The 1.6 s loading state and any shimmer use the ternary form. (`.symbolEffect` cannot occur: SF Symbols are banned, T4.) |
| `NocturneGateComponentsTests.oneCircleMenu` (`:100-125`) | No `Menu { } label:` in `Ryft/` whose label contains `Circle()`, `CircleButton.diameter` or `CircleButton.borderOpacity`. | Only if a Direction menu draws its circle inline, or names `…CircleButton.diameter` in a label. That is a substring match, so `DirectionCircleButton.diameter` would hit. | **Obey.** A Direction menu's label is a component call (`DirectionIconButton(…)`). Don't name a Direction type `…CircleButton`. |
| `NocturneGateComponentsTests.retiredComponentsAreGone`, `offlineSentenceOnce`, `valueChipRowCallers` (`:128-136`, `:182-220`) | The names `MetricGauge`, `MetricTile`, `ZoneBar` and `ScoreRing` as whole words; one live-workout offline sentence; `ValueChipRow(` callers. | No, if Direction types are prefixed (`DirectionScoreRing` has no word boundary before `ScoreRing`). Direction strings are catalog keys, not that English literal. | **Obey**: prefix every Direction type, including nested ones. |
| `NocturneHeaderTests.noLeadingTitleOutsideTheTabRoots` (`:72-90`) | `SubpageHeader`, `ScreenHeaderTitle(` and `ScreenHeader(title:` only in their files. | No. Direction uses its own headers. | Obey (it is automatic). |
| `LocalPasteboardTests.everyCopyIsLocal` (`:11-33`) | Only `LocalPasteboard` touches `UIPasteboard`. | Only if the prototype copies. | **Obey.** Copying is a side effect, and no drawn target needs it. T4 bans `UIPasteboard`. |
| `SleepStageTokenTests.theStageTokensCallers` (`SleepModesTests.swift:487-503`) | `Theme.stage*` callers. | No. Direction never names `Theme`. | Obey (it is automatic). |
| `RyftTokenTests.colourSetsMatchTheDesign` (`:9-40`) | Exactly 16 `Ryft*` colour sets in `Ryft/Assets.xcassets`. | No. That catalog is outside Direction's write paths, and Direction's colours are code tokens (literal hex in `Ryft/Direction/Design/`). | Nothing to do. |
| Folder-scoped scans: `BedtimeNocturneTests` (`Features/Sleep`), `RyftAgeViewTests` (`Features/RyftAge`), `ImportNocturneTests` (`Features/Train/Import`), `WidgetNocturneTests` (`RyftWidgets/`), `DevicesSyncNocturneTests`, `ProfileSubpagesTests`, `SleepNeedEditorsTests` (named files) | Their own folders and files. | No. | Nothing to do. |
| `SignedOutOnboardingTests.rootFades` (`:572-578`) | Reads `App/RyftApp.swift`: no `.easeInOut(duration: 0.3)`, no `struct SplashView`, and it contains `Theme.Motion.respecting(reduceMotion, Theme.Motion.quick)`. | No, if §2.3's block adds no animation. | Keep it true (T2 sits beside it). |

### 4.2 Scripts run by `make lint` and `make style`

| Script | Checks | Trips? | Decision |
|---|---|---|---|
| `scripts/lint-strings.py` (allowed to change) | Catalogs in `CATALOGS` (`:24-25`): source `en`; `en`/`de` only; no stale keys; manual keys have `en`; German complete; plurals have `one`/`other`. | It does not see Direction's catalog at all, which is the problem. | **Change**: add `Ryft/Direction/Resources/Direction.xcstrings`. `scripts/direction-strings.py` writes every key with `extractionState: "manual"`, an `en` and a `de` value with `state: "translated"`, and plural variations where needed. Then the lint holds it to the same rules and Xcode never marks the keys stale. |
| `scripts/sync-strings.py` (allowed to change) | Adds keys the code uses to `Localizable.xcstrings` and removes unused ones. It reads table `Localizable` only (`:91`). | Indirectly. A Direction `Text("…")` that forgets its table would be **added to `Localizable.xcstrings`**, which the owner forbids. | **Change**: an entry in table `Localizable` whose `source` lies under `Ryft/Direction/` is an error ("Direction string without table: \"Direction\""), with or without `--check`. Optional: under `--check`, report table-`Direction` keys the code uses that the catalog lacks. T5 holds the same rule from the test side. |
| `scripts/check-rounding.py` (**not** on the allowed list) | Scans every `Ryft/**/*.swift` except `Ryft/Preview/` and `Ryft/App/Rounding.swift` (`:37-39`, `:94`), with comments and string literals masked by `check-accent-use.py`'s `mask`. It reports two things. (1) Any `.precision(` call. (2) A `.number` format style written as `formatted(.number…`, `format: .number…`, `numberFormatStyle: .number…`, `FloatingPointFormatStyle<…>.number` or `…FormatStyle<…> = .number`, unless its modifier chain contains `.served(` or `.servedPrecision(` (`:13-16`, `:21-34`). A line ending in `// rounding: not a served value` is exempt. | **Yes**, the first time a screen formats a fixture number with a `.number` style or `.precision`. | **Decided (O3): obey, the cheapest way.** Integers, which are most of the frames' values: `value.formatted()` or `Text(value, format: IntegerFormatStyle())`. Neither contains a `.number` token, and neither needs anything from the app. Fractions (`7.4`, `1.2 kg`): `.number.served(digits:)` or `.number.servedPrecision(_:)` from `Ryft/App/Rounding.swift`. That is a pure extension on `FloatingPointFormatStyle<Double>` that applies the platform's display rule (`.toNearestOrAwayFromZero`). It is a function, not a view, so it does not break "no views from `Ryft/Design` or `Ryft/Features`". It is T4's only allowlist entry. Measurements with a `numberFormatStyle:` take the same `.served(digits:)`. The opt-out comment is not used: these fixture values stand in for served values, so the comment would be false. |
| `scripts/check-accent-use.py` (**not** on the allowed list) | In `Ryft/`, `Shared/` and `RyftWidgets/`: retired tokens by name (`Theme.accent`, `.teal`, `.accentColor`, `Color("Accent")` and others); Volt by name only (`Theme.signal`, `Brand.signal`, `Color("Signal")` and the named aliases, `:142-148`); the hygiene rules in Train, MyDay, Activities and the Journal. | **No**, if the prototype defines Volt as its own token (`#D1FA38`, which is not the app's `Signal` asset `#D8FF4F`) and never spells the retired names. | **Obey.** This is the lint's documented blind spot: "A colour reached through indirection is invisible" (`:28-30`). It is not evasion: the prototype does not use the app's Volt, and the owner's exception 1 grants it Volt. Record this in `decisions.md` so a reviewer does not read it as a dodge. If the script ever trips, that is a stop reason, because the script cannot be changed. |
| `scripts/check-shared-types.py` | `Shared/`, and the colour sets in `Ryft/Assets.xcassets` against `RyftWidgets/Assets.xcassets`. | No. Direction is not in `Shared/`, and its catalog, if any, is its own. | Nothing to do. |
| `scripts/check-derived-data.py` | Every `xcodebuild` in the `Makefile`, `scripts/*.sh` and the workflows passes its own `-derivedDataPath`. | **Yes**, if `make direction-shots` or a `scripts/direction-*.sh` forgets it. | **Obey**: use `-derivedDataPath $(DERIVED)` as `ui-shots` does. |
| `make style` (SwiftFormat `--maxwidth 160` with its small rule set; SwiftLint over `Ryft` and `RyftTests` with `line_length` 160/280 and `function_parameter_count` 6/12) | Style, not design. | Only if the code breaks it (for example long hex tables or fixture builders with many parameters). | Obey. Fixture builders take a struct, not 12 arguments. |
| CI build-log gate (`.github/workflows/ios.yml:173`) and coverage (`scripts/coverage.py`, areas `Networking`, `Sync`, `Persistence`, `Features/*ViewModel*`) | No warning in our folders; coverage floors per area. | Warnings: obey. Coverage: no, because `Ryft/Direction/` is in none of the areas. | Nothing to change. |

**Gates that need an exclusion: exactly one.** `PresentedRootTests.everyPresentationHasIt` excludes `Ryft/Direction/` and
is mirrored by `DirectionPresentedRootTests`. Every other gate is obeyed, `NocturneGateTests` included: obeying it is
always a matter of spelling.

**Script gates that would trip and may not be changed: one.** `check-rounding.py`. It is obeyed as decided above (O3), so
it is not a stop reason.

---

## 5. Risks and open points for the lead

**Risks**

- **R1. Background-task crash assumption.** §2.3 relies on `BGTaskScheduler` raising for an unregistered identifier at a
  task launch. Confirm on the device by scheduling a refresh in the normal app, switching to the prototype and using the
  debugger's `_simulateLaunchForTaskWithIdentifier:`. The inert handlers are correct whether or not iOS raises.
- **R2. The account goes quiet while the prototype is the root.** No HealthKit upload, no sync and no flag refresh
  happen, so the platform computes no new scores from this iPhone, and the backlog uploads on return through the anchors.
  If the Supabase project enforces refresh-token inactivity, a long prototype period could expire the session; the
  normal app would then sign out on return ("session expired"). Pushes and local reminders still arrive and open the
  prototype. Tell the owner in the README.
- **R3. "Open the current app" is the Debug build of this branch, not the installed TestFlight build.** It runs `main`
  at 3514b601 with Debug's settings: analytics off without `-RyftAnalytics` (`AnalyticsSink.swift:54-56`), the Debug
  crash configuration and the development `aps-environment`. A Debug run of the normal app can therefore re-register
  this iPhone's push token as a sandbox token. If the installed app was a **newer** TestFlight build, this older build
  opens a newer SwiftData store schema (a downgrade), which can fail and fall back to memory (`TrainStore.lostItsFile`)
  while queued uploads wait in the file. The README must say: install over a TestFlight build no newer than 3514b601,
  or use the side-by-side install (a separate bundle ID, which is an Xcode step and a stop reason if the owner wants it).
- **R4. Isolation is textual, not enforced by the compiler.** `Ryft/Direction/` is in the same module as the app, so
  T2, T4 and T9 carry the guarantee. A separate framework target would make the compiler enforce it, but that is an
  Xcode target change (a stop reason). Leave it for integration.
- **R5. The launch screen is dark.** `UIUserInterfaceStyle` Dark and `UILaunchScreen` → `Background`
  (`Info.plist:121-131`) show a dark frame before `DirectionRoot` switches to light. Info.plist may not change. It is
  system chrome, so leave it out of the comparison and note it in `compare.md`.
- **R6. Owed privacy work waits.** An owed account wipe (rows 5, 6 and 43), the 30-day deletion of parked rows (row 46),
  and analytics and crash opt-out clean-ups (rows 44 and 45) do not run while the prototype is the root. They run on the
  first normal launch. Accepted by the reviewer and the lead (finding N3): the prototype does not refuse to start while
  a wipe is owed, and the deferral is documented in the README notes.
- **R7. The harness rule.** Any launch argument turns the prototype off unless it is a Direction argument (§2.2,
  step 3). If someone later adds scheme arguments in Xcode, Run will open the normal app. The rule is documented in the
  README and in the `DirectionSwitch` comment.
- **R8. Resources ship in Release bundles** (§2.5). Nothing reads them there, and the branch is never archived. This
  goes in `decisions.md`.
- **R9. An "Open in RYFT" from the share sheet.** iOS copies the CSV into `Documents/Inbox` before it opens the app.
  That is the system writing into the container, not the prototype. The normal app does not pick it up later, because
  it handles files only through `onOpenURL`, so the copy lingers. The README should say: don't share files to RYFT while
  the prototype is on.
- **R10. A second asset catalog.** The wordmark and the body figure are vector assets, so they need
  `Ryft/Direction/Resources/Direction.xcassets`. Synchronized folders compile `.xcassets`, but this is unverified in this
  project. If the build doesn't pick it up, that is a stop reason (owner prompt → Stop and hand back). Icons from
  `icons.json` can be SwiftUI `Shape`s built from the path data, which needs no catalog and renders as template-tinted
  vectors.
- **R11. Instruction drift.** The `ryft-app-conventions` skill in the session context says dark only and "only
  supabase-swift". The worktree's `CLAUDE.md` (ADR 0031, 0026 and 0028) says light, with PostHog and Sentry allowed.
  The lead confirmed that `CLAUDE.md` wins.
- **R12. "Resume my RYFT workout" while the prototype is on (finding B1).** Siri, Shortcuts, Spotlight, or an Action
  Button set to that shortcut runs `ResumeWorkoutIntent` in the prototype's process. That reaches
  `TrainCoordinator.shared` and traps at `TrainStore`'s launch-order assertion (§1.7). The damage is bounded: two
  defaults reads and a crash log on the device. No store, file, Keychain item, network request or Live Activity is
  touched. It happens only when the owner invokes that intent; "Start a RYFT workout" and the Control are inert. T9 pins
  it, the fix belongs to integration, and it is in the README notes.
- **R13. A background launch before the first unlock (finding S3).** See §2.2. A stored `false` can read as absent, so
  the background process runs the prototype. `DirectionRoot` checks the switch again on its first `.active` and asks
  the owner to close and reopen. Nothing writes `direction.*` before that.
- **R14. `Config/Debug.xcconfig` decides where the Debug normal app connects (finding S5).** "Open the current app"
  runs the normal app with the Debug configuration. If `Debug.xcconfig` points at a compose stack or another Supabase
  project, the owner's real session and Health uploads go there. The README tells the owner to keep `Debug.xcconfig`
  at the production values for this build.
- **R15. The tripwire is an assertion on device runs.** An incidental request made through `URLSession.shared` or a
  session that consults the registered classes stops the prototype in Debug (§2.3). That is intended: it turns a hidden
  side effect into a visible stop. The assertion message names only the scheme and host.

**Open points: lead decisions, record each in `decisions.md`**

- **O1.** The harness rule in §2.2, step 3, as the way to keep UISmoke on the normal app without touching
  `RyftUITests/`.
- **O2.** For `PresentedRootTests`: exclude and mirror (recommended), against calling the app's `presentedRoot()` and
  overriding inside it, which would mean importing Nocturne's tint and breaking isolation.
- **O3. Decided (§4.2).** Integers use `formatted()`. Fractions and measurements use `served(digits:)` or
  `servedPrecision(_:)` from `Ryft/App/Rounding.swift`, which is T4's one allowlist entry. No opt-out comments.
- **O4. Decided.** `NocturneGateTests` is obeyed by spelling (a named colour-scheme value, no "· light" preview names,
  no `.accentColor`). There is no exclusion and no fallback; `PresentedRootTests` stays the only exclusion.
- **O5.** "Close now" (`exit(0)`) on the prototype side only (recommended); the Profile row only sets the key and
  explains.
- **O6.** Whole-file `#if DEBUG` for `Ryft/Direction/**` (T7), against compiling it unreachable into Release.
- **O7. Decided.** The Debug network tripwire is required. It is `DirectionNetworkTripwire` in `RyftApp.swift`'s
  `#if DEBUG` block, installed by `DirectionHostApp.init` (§2.3), and T2's allowlist names `URLProtocol`, `URLRequest`
  and `assertionFailure` for it.

---

## README notes (carry into `README.md` at Finish)

- Install over a TestFlight build no newer than 3514b601, or ask for the side-by-side install, which needs an Xcode step
  (R3).
- Keep `Config/Debug.xcconfig` at the production values (R14, finding S5).
- While the prototype is on, RYFT does not sync; real scores wait for the next normal launch (R2).
- Don't use "Resume my RYFT workout" (Siri, Shortcuts, Spotlight, the Action Button) while the prototype is on. It
  closes the prototype with a crash and touches nothing else (R12, finding B1).
- Don't share files to RYFT while the prototype is on (R9).
- After a restart, open RYFT once the iPhone is unlocked. If it says it started before the unlock, close it and open it
  again (R13, finding S3).
- An owed account wipe and the clean-ups wait for the next normal launch (R6, finding N3).
- The Sign in with Apple button is a drawing. It signs nothing in and contacts nobody; a tap only moves onboarding on to
  the next screen, as in Figma (§2.7, finding S1, D-L9).
- If the prototype ever stops with "Direction prototype made a request", something tried to use the network; report it
  (R15, O7).
- Acceptance on the device: the App Privacy Report check, and Xcode's console filtered to `dev.timkrebs.ryft`. The
  prototype logs only under `dev.timkrebs.ryft.direction` (T8, finding N2).

---

## Security and privacy review

Reviewer: security-privacy-reviewer. The lead passed on the findings and decisions below; each finding is summarised as
the lead gave it. Under each is this note's answer, with what changed in the body.

### B1 (blocking): `ResumeWorkoutIntent` builds `TrainCoordinator.shared` before its guard

`WorkoutLauncher.resume` (`TrainCoordinator.swift:418`) evaluates `coordinator ?? .shared` before the guard at `:419`.
When the system runs the intent while the prototype is shown, that reaches Train's store: the wipe ledger, the store
step, the App Group store read-write. It also ends Live Activities. §1.7 had said `resume` returns before `.shared`, and
that was wrong.

**Answer:** The finding holds, and §1.7 is corrected. The trace also shows where the chain stops. The prototype exists
only in Debug, where `TrainStore.shared`'s launch-order `assert` (`TrainStore.swift:70-72`) is live, so the process
traps there. That is before the store step, the container, the Live Activity controller and any network request. What
is left is two defaults reads, a path monitor for a few milliseconds, and a local crash log.

Nothing inside the allowed paths closes this door:
- App Intents and `AppShortcutsProvider` are compiled metadata that the system performs by type in the app's process,
  whatever `App` type runs.
- `DirectionHostApp` cannot unregister them or hook `perform()`.
- The intent lives in `Features/`, which is off limits, and a fix on `main` is paused (D-A0).

So it is an accepted, bounded risk for the owner: it triggers only when he invokes "Resume my RYFT workout" while the
prototype is on. The fix (move `.shared` below the guard) belongs to integration.

Changed:
- the summary;
- §1.7: two rows, and the traced paragraph with the reason nothing here closes the door;
- the count;
- §3: the intro, and the new **T9**, which pins every system-called entry point and every assumption in the trace;
- §5: R12;
- the README notes.

### S1: Sign in with Apple

The owner prompt allows the system's Sign in with Apple control. A real control would bring `AuthenticationServices`
and a real authorisation into the prototype.

**Answer:** Decided by the lead, refined in D-L9. The prototype draws a replica of the button. **As an auth control it
is inert**: no authorisation, no server, no credential. A tap advances onboarding to the next frame, as the Figma
connection shows ("a transition that is drawn works"). `AuthenticationServices` stays banned in `Ryft/Direction/`.
Changed: §2.7, T4's import ban, and the README notes.

### S2: T6 overclaimed

**Answer:** Accepted. T6 is now described as a smoke check, with its blind spots stated: a global `URLProtocol` misses
sessions with their own `protocolClasses`, and the test process is shared and parallel. The §3 intro says the proof rests
on T2, T4 and T9. T8 no longer claims that the App Privacy Report shows Health access.

### S3: the switch before the first unlock

**Answer:** Accepted and documented. `DirectionRoot` reads the switch again on its first `.active` and asks the owner to
close and reopen if it is now off. Nothing writes `direction.*` from an `init` or before that first `.active`, and T4
checks this. Changed: §2.2, T4, R13, the README notes.

### S4: defaults hygiene

**Answer:** Accepted in full:
- T4 bans `@AppStorage`, `UserDefaults(suiteName:`, `removePersistentDomain`, `setPersistentDomain` and the App Group
  ID.
- "Reset the prototype" removes only the keys `DirectionDefaults.keys` lists (§2.4).
- T1 asserts that a non-`direction.` key survives a reset.

### S5: the Debug configuration's endpoints

**Answer:** Accepted. Changed: R14, and a README note to keep `Config/Debug.xcconfig` at the production values.

### N1: the background-task handler's isolation

`BackgroundTaskHandle` is `@MainActor` (`ScheduledWork.swift:213-217`). `InertBackgroundTasks` must register with
`using: .main`, or hop to the main actor inside the handler, before it calls `setTaskCompleted`.

**Answer:** Accepted. The source confirms it: the protocol carries `@MainActor` at `:212`. The live registrar uses
`using: .main` and calls the handler inside `MainActor.assumeIsolated`, so the task completes synchronously. The
fallback is `Task { @MainActor in … }`. The registrar's handler parameter is typed `@MainActor`. Changed: §2.3 (the
"Isolation" bullet), row 33, §1.7's BG-task door, T2 (`MainActor` is allowed in the block) and T3 (the fake is
`@MainActor`, plus a static check for `using: .main` and `assumeIsolated`, and no `using: nil`).

### N2: the prototype's logging subsystem

Direction logs under its own subsystem (for example `<bundle id>.direction`, via `os.Logger`), never under the app's
`dev.timkrebs.ryft` categories, so T8's console filter stays clean.

**Answer:** Accepted. There is one constant, `DirectionLog.subsystem` (`<bundle id>.direction`, which is
`dev.timkrebs.ryft.direction` here). The prototype names no app category or logger and uses no `print` or `NSLog`.
Changed: T4 (the "Logging" bullet; `os` is allowed for `Logger` only), T8 (the filter, and where the prototype's own
lines appear) and the README notes.

### N3: owed privacy work is deferred

**Answer:** Accepted as proposed in R6. An owed account wipe, the 30-day deletion of parked rows, and the analytics and
crash opt-out clean-ups run on the first normal launch. The prototype does not refuse to start while a wipe is owed.
Changed: R6 and the README notes.

### Consistency review (slice 0 docs)

1. **The O7 tripwire against T2 (blocking).** **Answer:** The tripwire is now a required part of §2.3
   (`DirectionNetworkTripwire`, installed by `DirectionHostApp.init`, injectable for tests). T2's allowlist names
   `URLProtocol`, `URLRequest` and `assertionFailure` for it, because it lives in `RyftApp.swift`'s `#if DEBUG` block
   and not under `Ryft/Direction/`. T4's bans are unchanged, and `URLProtocol` is added to them. Changed: the summary,
   §2.2, §2.3, §2.5, §2.6, §3 (intro, T2, T3, T6, T8), R15, O7 and the README notes.
2. **Sign in with Apple (D-L9).** **Answer:** The replica is inert as an auth control, and a tap advances onboarding as
   drawn. Changed: §2.7, the S1 answer and the README notes.
3. **No second gate exclusion.** **Answer:** The `NocturneGateTests` fallback is gone from §4.1, from the gates
   paragraph and from O4. The prototype obeys that gate by spelling, and `PresentedRootTests` is the one exclusion.
4. **No SF Symbols.** **Answer:** T4 bans `Image(systemName:`, `UIImage(systemName:` and every `systemImage:` argument,
   with control cases. Changed: T4, and a note in §4.1's `ReduceMotionScanTests` row.
