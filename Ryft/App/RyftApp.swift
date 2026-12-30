// xcode: set sdk=iOS

import SwiftUI
import BackgroundTasks
import UIKit
import os

/// The entry point. Under unit tests the app is only their host: an empty window
/// and none of the live work (bootstrap, HealthKit, background tasks, demo loads),
/// so tests never share the main actor with the real app. A fresh CI simulator
/// starts in demo mode, which made the live app load data while tests ran. UI
/// tests launch the app as a separate process without this variable, so they get
/// the real one.
@main
enum AppLauncher {
    static var isUnitTestHost: Bool { ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil }

    static func main() {
        if isUnitTestHost {
            TestHostApp.main()
            return
        }
        RyftApp.main()
    }
}

private struct TestHostApp: App {
    var body: some Scene {
        WindowGroup { Color.clear }
    }
}

struct RyftApp: App {
    /// APNs callbacks, the silent refresh and notification taps.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    /// Every dependency, built once (`docs/ARCHITECTURE.md`).
    private let env = AppEnvironment.live
    @State private var settings = Settings.shared
    @State private var auth = AuthService.shared
    @State private var sync = SyncService.shared
    @State private var state: AppState
    @State private var screens: ScreenModels
    /// Every sync runs through it: one in flight, priorities, cancellation.
    private let coordinator: SyncCoordinator
    @State private var trainLibrary = TrainLibrary.shared
    @State private var trainSync = TrainSyncService.shared
    @State private var trainCoordinator = TrainCoordinator.shared
    @State private var connectivity = ConnectivityMonitor.shared
    /// The launch sequence, for the life of the process (ADR 0017): a re-created scene reads it terminal.
    @State private var launch: LaunchSequenceModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let initialized = Date()
        LaunchSignpost.begin()
        let processStart = LaunchOrigin.current(initialized: initialized)
        // Read once: the coordinator and the launch sequence's decision both use it.
        let launchedInBackground = UIApplication.shared.applicationState == .background
        let state = AppState(env: .live)
        OutdoorActivityRegistry.live(in: state.env)?.reconcileAtLaunch()
        // The JSON response cache of earlier versions moves into SwiftData once.
        LegacyCacheMigration.runOnce(into: state.repository, train: .shared, defaults: .standard)
        // The store's copy from before the App Group, and export files an earlier run left: off the main actor, at
        // utility priority, so the first frame doesn't wait. After the store opened (`OrphanedStoreCleanup`).
        let liveStore = TrainStore.shared.storeURL
        Task(priority: .utility) {
            await OrphanedStoreCleanup.runOnce(live: liveStore)
            await DataExport.removeLeftoverFiles()
        }
        // Launched straight into the background (a HealthKit delivery, a BG task): the
        // coordinator starts there; the scene's activation brings it to the foreground.
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: .shared),
                                          clock: AppEnvironment.live.clock,
                                          inBackground: launchedInBackground) {
            // A run in the background left a backlog: the backfill task takes it.
            if let left = SyncService.shared.backlogBytes { BackgroundWork.scheduleBackfill(backlogBytes: left) }
        }
        self.coordinator = coordinator
        _state = State(initialValue: state)
        // Training logs are health data: Train's outbox waits for the same rule as every upload (ADR 0008).
        let screens = ScreenModels(state: state, sync: .shared, coordinator: coordinator,
                                   store: .shared, library: .shared, trainSync: .shared, train: .shared)
        if launchedInBackground { screens.homeSync.sceneEnteredBackground() }
        _screens = State(initialValue: screens)
        let pushEnv = state.env
        AppDelegate.installAtLaunch(PushHandlers(registrar: screens.push, router: screens.router, coordinator: coordinator,
                                                 binding: { AccountBinding(pushEnv) }, restoring: { pushEnv.auth.isRestoring },
                                                 awaitRestore: { await pushEnv.auth.awaitRestore() }, savePendingNow: pushEnv.reads.savePendingNow,
                                                 analytics: pushEnv.analytics,
                                                 settled: { await state.repository.settledBeforeCompletion() },
                                                 localAccount: { pushEnv.auth.accountID },
                                                 current: { (pushEnv.auth.pushBinding?.address, pushEnv.isDemo) }))
        // Sign-out first deletes this phone's push registration, while the session still works.
        AuthService.shared.beforeSignOut = { [push = screens.push] in await push.signOut() }
        // The local reminders follow a successful sync, the notification preferences, `push.enabled`, the journal and the
        // push registration from here on (ADR 0024).
        state.reminders.watch(journal: screens.journal, push: screens.push)
        // Activities: another account's rows go and the upload stops inside the sign-in, sign-out or wipe itself,
        // before anything reads (design.md §8.4).
        state.bindAccountHooks(.shared)
        screens.plus.start(launchedInBackground: launchedInBackground)
        // A build without its platform values stops here (Debug) or shows only the
        // misconfigured-build screen (Release, RootView). Never a fallback host.
        PlatformConfig.checkAtLaunch()
        // Background refresh, the backfill (in addition to HealthKit delivery) and the nightly
        // cache compaction.
        BackgroundWork.register(coordinator: coordinator, backlogBytes: { SyncService.shared.backlogBytes },
                                afterRefresh: { [bedtime = screens.bedtime, uploader = state.env.uploader, reminders = state.reminders] in
                                    await bedtime.refresh()
                                    // Yesterday answered on another device takes its reminder away; then one pass, which
                                    // the completion waits for.
                                    await reminders.readYesterdayIfOwed()
                                    await reminders.rescheduleNow()
                                    // Activities and nights still to send, on the background session, waited for
                                    // at most 20 s (the expiry stops the replay).
                                    await APIClient.$runsInBackground.withValue(true) {
                                        await uploader.flush(upTo: ActivityUploader.backgroundLimit, userInitiated: false)
                                    }
                                },
                                expired: { [uploader = state.env.uploader] in uploader.stopReplay() },
                                settled: { [repository = state.repository] in
                                    await repository.settledBeforeCompletion()
                                },
                                compact: { [repository = state.repository, env = state.env, train = TrainCoordinator.shared, bedtime = screens.bedtime] in
                                    await repository.compact()
                                    // A background-only run reaches an owed wipe here.
                                    await env.auth.finishOwedWipe(train: train, bedtime: bedtime)
                                    // Rows and workouts a session expiry parked more than 30 days ago.
                                    env.activities.deleteExpiredParked()
                                    (env.persistence as? TrainStore)?.deleteExpiredParked()
                                })
        // HealthKit wakes the app for deliveries, possibly in a background launch where the
        // scene's tasks don't run: the observers exist before launch finishes. Only for an
        // account that has seen the Health explanation (bootstrap covers the first time).
        if AuthService.shared.isSignedIn,
           HealthBootstrap.shouldRequest(introDone: Settings.shared.healthIntroDone,
                                         declined: Settings.shared.healthIntroDeclined,
                                         available: HealthKitManager.isAvailable) {
            Self.observeHealthKit(HealthKitManager.shared, coordinator: coordinator)
        }
        // A sync that found HealthKit locked runs again once the phone is unlocked.
        BackgroundWork.resumeOnUnlock(coordinator: coordinator) { SyncService.shared.waitingForUnlock }
        // Quick actions, App Intents and the control start a workout once the tabs are on screen
        // for an account (or demo data); before that they wait (`WorkoutLauncher`).
        WorkoutLauncher.hasAccount = { AuthService.shared.isSignedIn || Settings.shared.demoMode }
        WorkoutLauncher.isRestoring = { AuthService.shared.state == .restoring }
        TrainCoordinator.shared.onActiveChange = { WorkoutLauncher.updateShortcutItems(resume: $0) }
        TrainCoordinator.shared.analytics = { [env = AppEnvironment.live] in env.analytics.track($0) }
        // The demo's workouts (ADR 0019): the list's one-time seed for workouts logged before it, then, with Demo data
        // off, the sweep. "Signed in" also counts the account `auth.lastUserID` still names (`AccountScope`): its wipe may
        // have failed, and its workouts must never be seeded as the demo's. Before the first unlock that id (and the
        // Keychain session) can't be read, so the seed waits for protected data.
        TrainCoordinator.shared.demoAtLaunch(demoMode: Settings.shared.demoMode,
                                             signedIn: AuthService.shared.isSignedIn || AccountScope.current() != nil,
                                             protectedDataAvailable: UIApplication.shared.isProtectedDataAvailable)
        #if DEBUG
        // UI tests: `-RyftResetTrain YES` starts without sessions or a queue.
        // The coordinator already holds the last run's session: it lets go of it, or a banner reads a deleted row.
        if UserDefaults.standard.bool(forKey: "RyftResetTrain") {
            TrainStore.shared.wipe()
            TrainCoordinator.shared.refreshActive()
            Settings.shared.setColumn = nil
            Settings.shared.sessionLayout = .focused
        }
        #endif
        let workoutActive = TrainCoordinator.shared.active != nil
        WorkoutLauncher.updateShortcutItems(resume: workoutActive)
        // The launch sequence: decided now from a few reads, armed (the launch screen's colour) until the scene's
        // first `.active`; nothing waits for it. Links, notifications and quick actions at connect end it
        // (`QuickActionSceneDelegate`).
        #if DEBUG && targetEnvironment(simulator)
        let holdForTapTest = ProcessInfo.processInfo.arguments.contains("-RyftHoldLaunchForTap")
        #else
        let holdForTapTest = false
        #endif
        let designResolved = state.env.flags.designDirectionResolved
        let launch = LaunchSequenceModel(
            context: .current(launchedInBackground: launchedInBackground,
                              workoutActive: workoutActive, designRyft: state.env.flags.designRyftLatched,
                              designDirection: designResolved && state.env.flags.designDirectionLatched,
                              designDirectionResolved: designResolved),
            clock: AppEnvironment.live.clock, holdForTapTest: holdForTapTest,
            processStart: processStart, report: { $0.emit() })
        _launch = State(initialValue: launch)
        LaunchInterruptions.post = { [launch] in launch.send(.interrupted($0)) }
        // "Open in" never interrupts a workout: the file waits (ui.md E7).
        screens.importer.isWorkoutActive = { TrainCoordinator.shared.active != nil }
        #if DEBUG
        // UI tests: `-importUploadsUnavailable YES`, the import before the platform's contract (V5).
        ImportDemoFiles.applyLaunchArguments(to: env)
        // Measurements: `-RyftFrameLog YES` logs frames and hitches per second (`DebugFrameLog`).
        DebugFrameLog.startIfRequested()
        #endif
        let launchEnv = state.env
        if designResolved {
            Self.configureNavigationBar(flags: launchEnv.flags, usesDirection: launchEnv.flags.designDirectionLatched)
        } else if let featureFlags = screens.featureFlags {
            Task { @MainActor in
                await featureFlags.resolveDesignAtLaunch(in: launchEnv) { usesDirection in
                    Self.configureNavigationBar(flags: launchEnv.flags, usesDirection: usesDirection)
                }
            }
        }
    }

    @MainActor
    private static func configureNavigationBar(flags: FeatureFlagProvider, usesDirection: Bool) {
        guard flags.designRyftLatched, !usesDirection else { return }
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Theme.Ryft.paper)
        appearance.shadowColor = nil
        appearance.titleTextAttributes = [.foregroundColor: UIColor(Theme.Ryft.ink)]
        appearance.largeTitleTextAttributes = appearance.titleTextAttributes
        let bar = UINavigationBar.appearance()
        bar.standardAppearance = appearance
        bar.scrollEdgeAppearance = appearance
        bar.compactAppearance = appearance
        bar.compactScrollEdgeAppearance = appearance
    }

    var body: some Scene {
        WindowGroup {
            let usesDirection = env.flags.designDirectionResolved && env.flags.designDirectionLatched
            // The launch sequence over the root, never instead of it (ADR 0017). Two statements, not one chain: Swift 6.2
            // (Xcode 26) gave up type-checking the whole chain in reasonable time (docs/CI.md → Free runner).
            let root = LaunchHost(model: launch) { AppLaunchRoot(flags: env.flags) }
                .environment(\.appEnvironment, env)
                .environment(screens)
                .environment(settings)
                .environment(auth)
                .environment(sync)
                .environment(state)
                .environment(trainLibrary)
                .environment(trainSync)
                .environment(trainCoordinator)
                .environment(connectivity)
                // Apply the chosen design's appearance once its root is available.
                .modifier(RyftDesignScope(flags: env.flags, usesDirection: usesDirection))
                // Every toggle is the Nocturne switch (§P5-1.4); a screen that needs another style sets its own.
                // Presented content doesn't inherit the style: every sheet and cover ends with `presentedRoot()`.
                .toggleStyle(.ryft)
                // Signed out, or a different account: forget the previous user's screens.
                .onChange(of: auth.accountID) { old, new in
                    Task { await coordinator.cancel(preservingPushesFor: AccountBinding(env)) }
                    // A workout asked for before, or the previous account's open one, doesn't carry over.
                    WorkoutLauncher.discardPending()
                    trainCoordinator.accountChanged()
                    state.accountChanged(from: old)
                    // That account's gates, steps and sync state are its own.
                    screens.onboarding.switchAccount(new)
                    // What it wears too (the previous account's choice was wiped with the store), and the
                    // catalog's copy, which went with it.
                    screens.devices.accountChanged()
                    env.catalogStore.accountChanged()
                    // Its last requests and a report's draft too: nothing of A's goes out as B.
                    screens.profile.accountChanged(from: old)
                    // A file opened while signed out is shown now; another account's import flow goes.
                    Task { await screens.importer.accountChanged(signedIn: new != nil) }
                    // The previous account's reminders and alarms go; this one's come back.
                    Task {
                        await state.reminders.accountChanged()
                        await screens.bedtime.accountChanged()
                    }
                    sync.accountChanged()
                    // The training import's job is the account's: the previous one's pass stops, answers are dropped.
                    screens.trainImport.accountChanged()
                    // Flags are per account: that account's cached answer, then a fresh one.
                    (env.flags as? FlagStore)?.switchAccount(new)
                    guard new != nil else { return }
                    let binding = AccountBinding(env)
                    Task {
                        await screens.featureFlags?.refresh(force: true)
                        guard binding.isCurrent(in: env) else { return }
                        await screens.plus.sweepUnfinished()
                    }
                    // This account's activities and nights waiting on this iPhone (a sign-in after an expiry).
                    Task { await env.uploader.flush() }
                    // And an import it saved here.
                    Task { await screens.trainImport.resume() }
                    // A link that arrived signed out; this account's push registration.
                    screens.router.openPending()
                    Task { await screens.push.refresh() }
                }
                // Demo data on or off: its flags, or the account's, asked for again now.
                .onChange(of: settings.demoMode) { _, on in
                    (env.flags as? FlagStore)?.setDemo(on)
                    // Which day is being scored is the side's own (`ScoringWord`).
                    sync.forgetScoringWords()
                    // Train's outbox: demo's ops go when it's off, and the count follows the binding in use.
                    trainSync.demoModeChanged(on)
                    // Train's cache is one store for both sides (ADR 0019): what was read for the other side goes, and
                    // the plans and today's plan day are read for this one.
                    screens.trainDemoModeChanged()
                    // A start asked for in the demo doesn't carry over, as one doesn't across an account change.
                    if !on { WorkoutLauncher.discardPending() }
                    // Demo's remembered import matches and its import job go with it (also when it's switched off
                    // elsewhere); the import follows the binding in use.
                    if !on {
                        ImportMappingStore.forgetDemo(in: env.persistence)
                        TrainImportUploader.forgetDemo(in: env.persistence)
                    }
                    screens.trainImport.accountChanged()
                    // The import flow and any file it holds stay with the side they arrived on.
                    screens.importer.demoModeChanged()
                    // Tonight's plan, schedule and planned nights are the side's: the other side's went with the reset
                    // (`BedtimePlanner.forget`), and this one's plan is asked for now. Reminders and alarms are only ever
                    // the account's: demo data sets none and leaves the account's as they are; off again, they're set
                    // afresh.
                    Task { await screens.bedtime.refresh() }
                    Task { await screens.featureFlags?.refresh(force: true) }
                    // Demo data on: the account's local reminders stay exactly as they are; off: they follow again.
                    state.reminders.reschedule(.demo)
                }
                // A restore that ended signed out: a start asked for during it doesn't wait for a sign-in.
                .onChange(of: auth.state) { _, now in
                    if now == .signedOut { WorkoutLauncher.discardPending() }
                    if now == .signedIn { screens.schedulePendingEdits() }
                }
                // A gate the platform reported (a 403 with a code, or X-RYFT-Gate): what's missing now.
                .onChange(of: APIStatus.shared.gates) { _, _ in
                    Task { await screens.onboarding.check(force: true) }
                }
                // A path's data gate opened (consent, invite, the policy in force known): its queue goes, and a held
                // sync runs again (`ScreenModels.gateChanged`); never when one appears.
                .onChange(of: screens.onboarding.uploadGate(for: .healthKit)) { _, gate in
                    screens.gateChanged(.healthKit, to: gate)
                }
                .onChange(of: screens.onboarding.uploadGate(for: .activities)) { _, gate in
                    screens.gateChanged(.activities, to: gate)
                }
                .onChange(of: screens.onboarding.uploadGate(for: .train)) { _, gate in
                    screens.gateChanged(.train, to: gate)
                }
                .onChange(of: screens.onboarding.uploadGate(for: .trainImport)) { _, gate in
                    screens.gateChanged(.trainImport, to: gate)
                }
                .onChange(of: screens.onboarding.uploadGate(for: .recovery)) { _, gate in
                    screens.gateChanged(.recovery, to: gate)
                }
                // A flag flip that arrived meanwhile takes effect as the next screen appears.
                .onChange(of: state.selectedTab) { _, _ in (env.flags as? FlagStore)?.applyPending() }
                .onChange(of: state.selectedTab) { _, tab in
                    if tab == state.selectedTab { env.analytics.track(.screenViewed(AnalyticsScreen(tab))) }
                }
                // The first successful sync unlocks the push pre-prompt on Today.
                .onChange(of: sync.phase) { _, phase in
                    if phase == .done, !screens.push.hasSynced { env.analytics.track(.firstSyncCompleted) }
                    if phase == .done { screens.push.syncSucceeded() }
                }
                // Today was fetched again (after a sync that touched it): tonight's bedtime moves
                // with the day's strain.
                .onChange(of: state.lastUpdated) { _, _ in
                    Task(priority: .utility) { await screens.bedtime.refresh() }
                }
                // `sleep.planner` went off (or on again): the next pass takes the bedtime reminders and wake alarms off iOS
                // (or sets them again from the saved choices).
                .onChange(of: env.flags.isOn(.sleepPlanner)) { _, _ in
                    Task(priority: .utility) { await screens.bedtime.refresh() }
                }
            root
                // Resume the normal GET /v1/config cadence after the first frame and any owed wipe.
                .task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await auth.finishOwedWipe(train: trainCoordinator, bedtime: screens.bedtime)
                    // Reapply the signed-in account's answer after any owed wipe.
                    env.analytics.reevaluate()
                    env.crashReporting.reevaluate()
                    // Activities and workouts a session expiry parked more than 30 days ago go (design.md §8.4).
                    env.activities.deleteExpiredParked()
                    (env.persistence as? TrainStore)?.deleteExpiredParked()
                    // The tracker catalog: decoded off the main actor, its cached download re-validated.
                    await env.catalogStore.load()
                    await screens.featureFlags?.run()
                }
                #if canImport(Sentry) && !DEBUG
                .task(priority: .utility) { await env.resolveCrashReportingConfiguration() }
                #endif
                // Back online: upload what HealthKit collected meanwhile, then reload.
                .task(id: pendingMealOwner) {
                    if pendingMealOwner != nil { await env.mealOutbox.resume(in: env) }
                }
                .onChange(of: connectivity.isOnline) { _, online in
                    guard online else { return }
                    screens.schedulePendingEdits()
                    Task { await coordinator.run(.reconnect) }
                    Task { await screens.recoveryCheckin.load() }
                    Task { await screens.hydration.sync() }
                    // An agreement RYFT hasn't confirmed yet (its re-read failed offline): asked about again.
                    Task { await screens.onboarding.reconnected() }
                    Task { await refreshTrain() }
                    // Reports saved offline (Profile → Report a problem).
                    Task(priority: .utility) { await screens.profile.report.flush() }
                }
                // Runs at launch (restored session) and again after each sign-in.
                .task(id: BootstrapKey(account: auth.accountID, healthIntroDone: settings.healthIntroDone,
                                       healthIntroDeclined: settings.healthIntroDeclined,
                                       inviteBlocked: APIStatus.shared.inviteBlocked, restricted: APIStatus.shared.controls.locked)) {
                    guard settings.demoMode || !APIStatus.shared.controls.locked else { return }
                    await bootstrap()
                }
                // ryft://train/session — the rest timer Live Activity; everything else
                // (universal links, ryft://…, the auth callback) goes through the router.
                .onOpenURL(perform: openURL)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                screens.homeSync.sceneBecameActive()
                // Writes paused at a background completion go on: iOS doesn't suspend the app in the foreground.
                state.repository.resumeWrites()
                screens.schedulePendingEdits()
                (env.flags as? FlagStore)?.applyPending()
                Task { await screens.hydration.sync() }
                screens.hydrationHealth?.retryPending()
                Task { await screens.plus.revalidateIfStale() }
                Task {
                    // The quiet foreground sync when due or still scoring: HomeSyncModel. Also after
                    // "Not now": the sync's Apple Health part is skipped in `SyncService`, the rest runs.
                    await screens.homeSync.enterForeground(eligible: settings.healthIntroDone)
                }
                // After the first frame (at launch), concurrently and below the sync: Today
                // shows the cache meanwhile. The sync and bootstrap's gate check don't wait.
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await refreshTrain()
                }
                // Allowed in Settings meanwhile, a new token or language: tell the platform.
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await screens.push.refresh()
                }
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await screens.featureFlags?.refresh()
                    // ryftlab.de's tracker catalog once a day (behind `devices.setup`, never in demo mode).
                    await env.catalogStore.refreshIfDue()
                }
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await screens.onboarding.check()
                }
                // Tonight's bedtime, with what the day brought so far.
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await screens.bedtime.refresh()
                }
                // The local reminders: what iOS allows now, the journal and "not syncing" (one pass, coalesced).
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    state.reminders.reschedule(.appActive)
                }
                // Reports still waiting (saved offline, or the platform was busy).
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await screens.profile.report.flush()
                }
                // Saving workouts follows what Health allows now; a watch workout that arrived
                // after a session replaces RYFT's in Fitness.
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await WorkoutHealthExport.shared.appBecameActive(now: .now)
                }
                // Activities and nights still to send ("not available yet" is asked again).
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await env.uploader.appBecameActive()
                }
                // A training import still to upload; old jobs go.
                Task(priority: .utility) {
                    await LaunchSignpost.afterFirstFrame()
                    await screens.trainImport.appBecameActive()
                }
            } else if phase == .background {
                screens.homeSync.sceneEnteredBackground()
                // A reopen within 10 minutes, even of an evicted process, shows no launch sequence (L9).
                LaunchContext.recordBackground(at: env.clock.now())
                // What failed in the last 1.5 s is still waiting for its coalesced save: write it
                // before iOS may suspend (or kill) the app.
                state.env.reads.savePendingNow()
                // Not a cancel: the page in flight finishes (in a background task), and what's
                // left of an import goes to the backfill task.
                _ = BackgroundWork.finishInBackground(coordinator: coordinator, app: UIApplication.shared,
                                                      backlogBytes: { sync.backlogBytes },
                                                      settled: { [repository = state.repository] in
                                                          await repository.settledBeforeCompletion()
                                                      })
                // An activity upload in flight finishes too; the rest waits for the next trigger.
                env.uploader.finishInBackground(app: UIApplication.shared)
                screens.trainImport.finishInBackground(app: UIApplication.shared)
                BackgroundWork.scheduleRefresh()
                BackgroundWork.scheduleCompaction()
            }
        }
    }

    private func openURL(_ url: URL) {
        // "Open in RYFT" from Files or the Share sheet: a file, never a route (design §9).
        if url.isFileURL {
            Task { await screens.importer.openFile(url, router: screens.router) }
            return
        }
        // The active system authentication session owns provider completions.
        if Self.ownedByAuthSession(url) { return }
        if trainCoordinator.handle(url) { return }
        Task {
            if await screens.router.open(url) { return }
            let usesDirection = await env.flags.designDirectionAtLaunch()
            _ = await auth.handle(url, allowsLegacySignIn: !usesDirection)
        }
    }

    /// A provider completion (Google, or `ryft://connect`): the active system authentication session owns it. A function
    /// of its own: inline in `.onOpenURL`, Swift 6.2 (Xcode 26) timed out type-checking it (docs/CI.md → Free runner).
    private static func ownedByAuthSession(_ url: URL) -> Bool {
        if GoogleOAuth.isReturnPath(url) { return true }
        let scheme: String? = url.scheme
        let host: String? = url.host
        return scheme == "ryft" && host == "connect"
    }

    /// Queued sessions go up first (waited for 3 s at most: a slow upload goes on); then the
    /// library, plans and today's plan.
    private func refreshTrain() async {
        guard settings.demoMode || auth.isSignedIn else { return }
        trainCoordinator.refreshActive()
        await trainSync.flush(upTo: .seconds(3))
        await trainLibrary.refresh()
    }

    private func bootstrap() async {
        _ = await env.flags.designDirectionAtLaunch()
        guard !Task.isCancelled else { return }
        guard !env.isDemo else {
            await state.refresh()
            return
        }
        // Welcome first; HealthKit is asked for right after sign-in.
        guard auth.isSignedIn else { return }
        // Every start and sign-in: what the account still needs (invite, consent, about you).
        // This also creates the platform user and sets its timezone before anything syncs.
        let checkedSince = env.clock.now()
        await screens.onboarding.check()
        if !Task.isCancelled { screens.schedulePendingEdits() }
        // Behind an enforced invite gate nothing but onboarding answers; this reruns once
        // it's passed (`BootstrapKey.inviteBlocked`). A warning blocks nothing.
        guard !APIStatus.shared.inviteBlocked else { return }
        // Health access only after the explanation screen (RootView); reruns when it's answered.
        guard env.health.isAvailable, settings.healthIntroDone else {
            await state.refresh()
            return
        }
        // "Not now" (`healthIntroDeclined`): no request and no observers; the foreground sync below still runs, and
        // `SyncService` skips its Apple Health part. Clearing the flag reruns this (`BootstrapKey`).
        if HealthBootstrap.isEligible(in: env) {
            let binding = AccountBinding(env)
            await HealthBootstrap.requestIfNeeded(in: env)
            guard !Task.isCancelled, binding.isCurrent(in: env), !APIStatus.shared.inviteBlocked else { return }
            if HealthBootstrap.isEligible(in: env) { Self.observeHealthKit(env.health, coordinator: coordinator) }
        }
        if scenePhase != .background {
            await screens.homeSync.enterForeground(checkedSince: checkedSince)
        }
    }

    /// The observers (once; launch or bootstrap, whichever comes first) and `.immediate`
    /// delivery (every launch, idempotent). A delivery completes right after its upload: HealthKit stops delivering
    /// after three late completions, and the run's own read-model writes come after it anyway (the refreshes follow
    /// the upload), so waiting for the writes would delay it for none of them.
    @MainActor
    static func observeHealthKit(_ health: HealthStore, coordinator: SyncCoordinator) {
        health.startObserving { done in
            Task { await coordinator.run(.healthKit, afterUpload: done) }
        }
        Task { await health.enableBackgroundDelivery() }
    }

    private var pendingMealOwner: AccountBinding? {
        guard env.showsNutritionEntry, env.connectivity.isOnline,
              screens.onboarding.uploadGate(for: .nutritionDiary) == nil else { return nil }
        return AccountBinding(env)
    }

    private struct BootstrapKey: Equatable {
        let account: String?
        let healthIntroDone: Bool
        let healthIntroDeclined: Bool
        let inviteBlocked: Bool
        let restricted: Bool
    }
}

/// Welcome until there's a session (or demo data); then what onboarding still needs
/// (invite, consent, about you, what you wear, usage analytics, Apple Health, tracker setup), then the tabs.
struct RootView: View {
    @Environment(\.designRyft) private var designRyft
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens
    @Environment(AppState.self) private var state
    @Environment(AuthService.self) private var auth
    @Environment(Settings.self) private var settings
    @Environment(TrainCoordinator.self) private var train
    @Environment(\.launchInterrupt) private var launchInterrupt

    private static let glassBlur: GlassBlur = {
        #if DEBUG
        let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        return arguments["RyftGlassBlur"] as? String == "material" ? .material : .none
        #else
        return .none
        #endif
    }()

    var body: some View {
        Group {
            #if DEBUG
            // `-RyftScreen consent` (or invite, aboutYou, accountHint, signInMethods): one screen
            // on mock data, for screenshots of states demo mode never reaches.
            if let screen = DebugScreen.requested {
                screen.view
            } else {
                root
            }
            #else
            root
            #endif
        }
        .environment(\.glassEnabled, env.flags.usesGlass(designRyft: designRyft))
        .environment(\.glassBlur, Self.glassBlur)
        .environment(\.tabPresentations, env.tabPresentations)
        // "Send to RYFT" on the refresh Details sheet (Today's error card).
        .environment(\.reportProblemDestination, reportProblem)
        .onChange(of: presentationPolicy.presentsSomething, initial: true) { _, presents in
            if presents { launchInterrupt(.presentation) }
        }
    }

    private var presentationPolicy: AppRootPresentationPolicy {
        AppRootPresentationPolicy(env: env, screens: screens, state: state, auth: auth, settings: settings,
                                  train: train, usesProfileSheet: true)
    }

    private var root: some View {
        AppRootContent(usesProfileSheet: true) {
            WelcomeView().safeAreaInset(edge: .top) { importSignInNote }
        } tabs: {
            RootTabs()
        }
    }

    /// Report a problem, pre-filled with what failed, pushed onto the Details sheet's stack.
    private var reportProblem: ReportProblemDestination {
        { [screens] resource, status, code, requestID in
            AnyView(ReportProblemView(model: screens.profile.report,
                                      context: ReportContext(resource: resource, status: status, requestID: requestID,
                                                             code: code)))
        }
    }

    /// E6: a file opened while signed out waits in memory for the sign-in.
    @ViewBuilder private var importSignInNote: some View {
        if screens.importer.hasFileForSignIn {
            InlineMessage(message: String(localized: "Your file is ready. Sign in to continue.",
                                          comment: "Training import E6: a file was opened while signed out."),
                          systemImage: "doc.text")
                .padding(.horizontal, Theme.Metrics.screenPadding)
        }
    }
}

/// The presentation rules shared by the launch interrupt and the account gates.
@MainActor
private struct AppRootPresentationPolicy {
    let env: AppEnvironment
    let screens: ScreenModels
    let state: AppState
    let auth: AuthService
    let settings: Settings
    let train: TrainCoordinator
    let usesProfileSheet: Bool

    private var onboarding: OnboardingCoordinator { screens.onboarding }
    var needsHealthIntro: Bool { onboarding.isDue(.health) }

    /// Everything RootView presents. A new root sheet or cover joins this list (ADR 0017).
    var presentsSomething: Bool {
        presentsOtherRoot || env.tabPresentations.isOccupied || (allowsAnalyticsAsk && onboarding.showsAnalyticsAsk)
    }

    /// Every root sheet or cover but the analytics question.
    private var presentsOtherRoot: Bool {
        onboarding.accountHint != nil || train.live != nil || onboarding.sheetStep != nil
            || (!env.flags.designDirectionLatched && auth.needsNewPassword)
            || screens.importer.flow != nil || screens.importer.showsUnavailable || screens.recoveryCheckin.isPresentingSheet
            || (usesProfileSheet && (state.showsProfile || state.showsQuickLog || state.quickLogDestination != nil))
    }

    /// Also wait for root requests that are still opening.
    var allowsAnalyticsAsk: Bool {
        PlatformConfig.isComplete && auth.state == .signedIn && !needsHealthIntro
            && !presentsOtherRoot && !onboarding.isPresentingBodyDetails && !train.showsStart && train.summary == nil
    }

    /// The gate sheet or Apple Health primer on a phone that already reached the tabs.
    var afterFirstRunAnalyticsStep: OnboardingStepName? {
        guard !settings.demoMode, auth.state == .signedIn, !onboarding.isFirstRun else { return nil }
        if let step = onboardingSheetStep { return OnboardingStepName(step) }
        return needsHealthIntro ? .health : nil
    }

    /// Give a check-in or a finishing workout room to close before presenting the existing consent sheet.
    var onboardingSheetStep: OnboardingCoordinator.Step? {
        guard !onboarding.isPresentingBodyDetails, !screens.recoveryCheckin.isPresentingSheet,
              !env.recoveryCheckinEnabled || train.summary == nil else { return nil }
        return onboarding.sheetStep
    }
}

/// Both designs share session restoration, the onboarding coordinator, and gate presentation.
struct AppRootContent<SignedOut: View, Tabs: View, Gate: View>: View {
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens
    @Environment(AppState.self) private var state
    @Environment(AuthService.self) private var auth
    @Environment(Settings.self) private var settings
    @Environment(TrainCoordinator.self) private var train
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Environment(\.launchContentReady) private var launchContentReady
    @Environment(\.launchInterrupt) private var launchInterrupt

    #if DEBUG
    @State private var trainingChoice: TrainingDemoChoice.Selection?
    #endif
    let usesProfileSheet: Bool
    let direction: Bool
    private let configured: Bool
    private let firstScreen: LaunchSignpost.FirstScreen
    @ViewBuilder let signedOut: () -> SignedOut
    @ViewBuilder let tabs: () -> Tabs
    @ViewBuilder let gate: (AppRootGate) -> Gate

    init(usesProfileSheet: Bool, direction: Bool = false, configured: Bool = PlatformConfig.isComplete,
         firstScreen: LaunchSignpost.FirstScreen? = nil, @ViewBuilder gate: @escaping (AppRootGate) -> Gate,
         @ViewBuilder signedOut: @escaping () -> SignedOut, @ViewBuilder tabs: @escaping () -> Tabs) {
        self.usesProfileSheet = usesProfileSheet
        self.direction = direction
        self.configured = configured
        self.firstScreen = firstScreen ?? LaunchSignpost.firstScreen
        self.gate = gate
        self.signedOut = signedOut
        self.tabs = tabs
    }

    private var onboarding: OnboardingCoordinator { screens.onboarding }
    private var presentationPolicy: AppRootPresentationPolicy {
        AppRootPresentationPolicy(env: env, screens: screens, state: state, auth: auth, settings: settings,
                                  train: train, usesProfileSheet: usesProfileSheet)
    }
    private var needsHealthIntro: Bool { presentationPolicy.needsHealthIntro }
    private var milestone: OnboardingCoordinator.DirectionMilestone? { direction ? onboarding.directionMilestone : nil }
    // Auth publishes the new session before the account-change hook resets the old onboarding phase.
    private var waitsForDirectionAccount: Bool { direction && !onboarding.ownsCurrentAccount }
    private var visibleFirstRunScreen: FirstRunStep? { !waitsForDirectionAccount && milestone == nil ? onboarding.firstRunScreen : nil }
    private var stepTransition: AnyTransition {
        direction ? .directionOnboarding(back: onboarding.firstRunReturnPath.count > 1, reduceMotion: reduceMotion) : .opacity
    }
    private var profileSheetUp: Bool { usesProfileSheet && state.showsProfile }

    private func screenAppeared() {
        firstScreen.screenAppeared(ready: launchContentReady)
    }

    private func tabsAppeared() {
        // The tab shell opens the startup barrier even when Today reports its own local frame separately.
        let waitsForToday = direction && state.selectedTab == .today && !state.showsProfile
        firstScreen.screenAppeared(ready: waitsForToday ? nil : launchContentReady)
    }

    private func directionSplash(firstRun: Bool) -> some View {
        DirectionSplash(delay: SplashSpec.captionDelay(firstRun: firstRun), fade: Theme.Motion.quick, sleep: env.clock.sleep(for:))
            .transition(.opacity)
    }

    var body: some View {
        let controls = APIStatus.shared.controls
        Group {
            if configured, !env.isDemo, auth.isSignedIn, controls.locked {
                LaunchControlView(blocked: controls.record.blocked)
                    .id(AccountBinding(env)).onAppear(perform: screenAppeared)
            } else {
                normalContent
            }
        }
        .modifier(LaunchMonitor(controls: controls))
    }

    private var normalContent: some View {
        ZStack {
            if !configured {
                Group {
                    if direction {
                        DirectionMisconfiguredBuild(missing: PlatformConfig.missing)
                    } else {
                        MisconfiguredBuildView()
                    }
                }
                .onAppear {
                    // This screen stays, but a broken build must never release the startup tasks.
                    guard let ready = launchContentReady, ready.isPending else { return }
                    NextFrame.after { ready.signal() }
                }
            } else if settings.demoMode {
                tabContent.transition(.opacity).onAppear(perform: tabsAppeared)
            } else {
                // Nothing personal is built before there is a session. Every screen but the
                // splash opens the launch barrier.
                switch auth.state {
                case .restoring:
                    if direction {
                        directionSplash(firstRun: false)
                    } else {
                        SplashView().transition(.opacity)
                    }
                case .signedOut:
                    signedOut()
                        .transition(.opacity).onAppear(perform: screenAppeared)
                // The account's first run waits for the platform's answer: no flash of the tabs.
                case .signedIn where waitsForDirectionAccount || onboarding.holdsFirstRun:
                    if direction {
                        directionSplash(firstRun: true)
                    } else {
                        SplashView(firstRun: true).transition(.opacity)
                    }
                case .signedIn where milestone != nil:
                    if let milestone {
                        gate(.directionMilestone(milestone, onboarding)).id(milestone)
                            .transition(stepTransition).onAppear(perform: screenAppeared)
                    }
                case .signedIn where onboarding.flowStep != nil:
                    gate(.flow(onboarding)).transition(stepTransition)
                        .onAppear(perform: screenAppeared)
                // The first run's usage analytics question, on its own, before Apple Health (decision B).
                case .signedIn where onboarding.firstRunScreen == .analytics:
                    let account = AccountBinding(env)
                    gate(.analytics(onboarding.progress(for: .analytics), onboarding.firstRunBackAction(from: .analytics), sheetOwner: nil) { share in
                        guard onboarding.showsAnalyticsStep else { return }
                        onboarding.answerAnalytics(share, for: account)
                    })
                        .transition(stepTransition).onAppear(perform: screenAppeared)
                case .signedIn where onboarding.firstRunScreen == .crashReports:
                    let account = AccountBinding(env)
                    gate(.crashReports(onboarding.progress(for: .crashReports), onboarding.firstRunBackAction(from: .crashReports)) { answer in
                        guard onboarding.showsCrashReportsStep else { return }
                        onboarding.answerCrashReports(answer, for: account)
                    })
                    .transition(stepTransition).onAppear(perform: screenAppeared)
                case .signedIn where onboarding.firstRunScreen == .health || (!onboarding.isFirstRun && needsHealthIntro):
                    gate(.health(onboarding.progress(for: .health), onboarding.firstRunBackAction(from: .health)) {
                        onboarding.healthIntroAnswered($0)
                    })
                        .transition(stepTransition).onAppear(perform: screenAppeared)
                case .signedIn where onboarding.firstRunScreen == .notifications:
                    gate(.notifications(screens.push, onboarding.progress(for: .notifications),
                                        onboarding.firstRunBackAction(from: .notifications)))
                        .transition(stepTransition).onAppear(perform: screenAppeared)
                // After the permission primers, once: the chosen trackers' setup (`devices.setup`).
                case .signedIn where onboarding.firstRunScreen == .trackerSetup:
                    gate(.trackerSetup(onboarding, onboarding.progress(for: .trackerSetup),
                                       onboarding.firstRunBackAction(from: .trackerSetup)))
                        .transition(stepTransition)
                        .onAppear(perform: screenAppeared)
                case .signedIn: tabContent.transition(.opacity).onAppear(perform: tabsAppeared)
                }
            }
        }
        .onChange(of: direction && presentationPolicy.presentsSomething, initial: true) { _, presents in
            if presents { launchInterrupt(.presentation) }
        }
        .animation(rootFade, value: settings.demoMode ? .signedIn : auth.state)
        .animation(rootFade, value: needsHealthIntro)
        .animation(rootFade, value: visibleFirstRunScreen)
        .animation(rootFade, value: milestone)
        .animation(nil, value: direction ? AccountBinding(env) : nil)
        .onChange(of: presentationPolicy.afterFirstRunAnalyticsStep, initial: true) { _, step in
            if let step { env.analytics.track(.onboardingStep(step)) }
        }
        // The step on screen, full screen or as the sheet: after Agree and continue, the agree line's `shown`.
        .onChange(of: onboarding.flowStep ?? presentationPolicy.onboardingSheetStep) { _, step in onboarding.stepShown(step) }
        // The first run's counted screen keeps its slot on show.
        .onChange(of: visibleFirstRunScreen, initial: true) { _, step in onboarding.firstRunScreenShown(step) }
        // "This is a new RYFT account": once, before the steps.
        .sheet(item: Binding(get: { onboarding.accountHint }, set: { if $0 == nil { onboarding.keepThisAccount() } })) { hint in
            gate(.accountHint(hint, onboarding, emailSignIn: auth.authEntry.emailEnabled, owner: AccountBinding(env)))
                .hydrationScanSurface()
                .presentedRoot()
        }
        // The live workout, from Today, Strain or the Live Activity. While the Profile sheet is up (`app.structure_v2`)
        // the sheet presents it: a Live Activity's or Siri's resume would otherwise set `live` under the sheet, unseen.
        .liveSessionCover(train, active: !profileSheetUp, direction: direction, owner: AccountBinding(env), reduceMotion: reduceMotion)
        #if DEBUG
        .onPreferenceChange(TrainingDemoChoice.self) { trainingChoice = $0 }
        .environment(\.companionSample, trainingChoice.flatMap {
            direction && $0.owner.demo && $0.owner.isCurrent(in: env) ? .constant($0.sample) : nil
        })
        #endif
        // A password-reset link signed the user in; ask for the new password now.
        .sheet(isPresented: Binding(get: { !direction && auth.needsNewPassword },
                                    set: { if !direction { auth.needsNewPassword = $0 } })) {
            SetNewPasswordView(mode: .recovery).hydrationScanSurface().presentedRoot()
        }
        .environment(\.hydrationScan, screens.hydrationScan)
    }

    /// One screen of the root replacing another (PR 6 A G10): `quick`, or none under Reduce Motion.
    private var rootFade: Animation? { Theme.Motion.respecting(reduceMotion, Theme.Motion.quick) }

    /// A workout asked for from the Home Screen, Siri or the control starts when the tabs appear.
    private var tabContent: some View {
        tabBar
            .onAppear { Task { await WorkoutLauncher.tabsAppeared(coordinator: train) } }
            .onDisappear { WorkoutLauncher.tabsDisappeared() }
            .onAppear { env.analytics.track(.screenViewed(AnalyticsScreen(state.selectedTab))) }
    }

    private var tabBar: some View {
        tabs()
            // The training import: one cover for My Plans, Profile → Data and "Open in" (ui.md §2). While the Profile
            // sheet is up (`app.structure_v2`) it presents them itself: a presenter under a sheet can't.
            .importPresentations(screens.importer, active: !profileSheetUp)
            // From now on this account's gates are sheets, not the full-screen flow.
            .onAppear { onboarding.reachedTabs() }
            .afterFirstRunSheet(onboarding: onboarding, env: env,
                                gate: { profileSheetUp ? nil : presentationPolicy.onboardingSheetStep },
                                allowsAsk: { presentationPolicy.allowsAnalyticsAsk },
                                content: gate)
    }
}

extension View {
    /// The live workout's cover. `active` false: this presenter steps aside (the root's while the Profile sheet is up,
    /// which presents it itself); `live` stays, so the other presenter shows it.
    func liveSessionCover(_ train: TrainCoordinator, active: Bool = true, direction: Bool = false,
                          owner: AccountBinding? = nil, reduceMotion: Bool = false) -> some View {
        fullScreenCover(item: Binding<SessionController?>(get: {
            guard active, let live = train.live else { return nil }
            return !direction || DirectionLiveWorkout.admits(live, in: train) ? live : nil
        }, set: { if active { train.live = $0 } })) { controller in
            Group {
                if direction, let owner {
                    DirectionLiveWorkout(controller: controller, owner: owner)
                        .directionPresented()
                } else {
                    SessionView(controller: controller)
                }
            }
            .hydrationScanSurface()
            .presentedRoot()
        }
        .transaction {
            if direction && reduceMotion { $0.disablesAnimations = true }
        }
    }
}

private extension View {
    /// Profile can present gates while its own sheet is up.
    func onboardingGateSheet(_ onboarding: OnboardingCoordinator) -> some View {
        sheet(item: Binding(get: { onboarding.sheetStep },
                            set: { if $0 == nil { onboarding.sheetStep = nil } })) { step in
            OnboardingStepView(step: step, model: onboarding)
                .interactiveDismissDisabled(!onboarding.canDefer(step))
                .hydrationScanSurface()
                .presentedRoot()
        }
    }
}

/// The five tabs (design.md §P5-2): still a `TabView`, so each tab keeps its stack and scroll while another shows, but its
/// system bar is hidden and `RyftTabBar` is drawn over the bottom edge, each tab ending at its top (`ryftTab()`). Tapping
/// the selected tab bumps its stack ID (`AppState.reselect`): the tab is rebuilt at its root, scrolled to the top. Its own
/// view so the hosted tests and shots draw the same host as the app.
struct RootTabs: View {
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(TrainCoordinator.self) private var train
    @Environment(\.appEnvironment) private var env
    @State private var quickLogSelection: (action: QuickLogRoute, account: AccountBinding, todayStack: Int)?
    @State private var nutritionMealEditor: NutritionMealEditorRoute?
    /// `profile_sheet` was sent for the sheet on screen.
    @State private var profileSheetTracked = false

    var body: some View {
        let structureV2 = state.structureV2
        TabView(selection: Bindable(state).selectedTab) {
            tab(.today) { TodayView() }
            tab(.sleep) { SleepView() }
            tab(.strain) { StrainView() }
            if structureV2 && env.showsNutritionTab { tab(.nutrition) { NutritionTab(mealEditor: $nutritionMealEditor) } }
            tab(.insights) { InsightsView() }
            if !structureV2 { tab(.profile) { ProfileView() } }
        }
        .ryftTabBar(RyftTabBar(items: RyftTabBar.appTabs(structureV2: structureV2, nutrition: env.showsNutritionTab),
                               selection: state.selectedTab.rawValue,
                               select: { state.selectedTab = AppTab(rawValue: $0) ?? state.selectedTab },
                               reselect: { if let tab = AppTab(rawValue: $0) { state.reselect(tab) } }))
        .sheet(isPresented: Bindable(train).showsStart) { StartWorkoutSheet().hydrationScanSurface().presentedRoot() }
        .sheet(isPresented: Bindable(state).showsProfile, onDismiss: {
            profileSheetTracked = false
            screens.router.profileDismissed()
        }) {
            ProfileView(onDone: { state.showsProfile = false })
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.background)
                .hydrationScanSurface()
                // What starts over the tabs from Profile's rows (Review consent, a gate's step, Profile → Data →
                // Import) or meanwhile (a Live Activity's resume) shows over the sheet; the root's presenters step aside.
                .importPresentations(screens.importer)
                .onboardingGateSheet(screens.onboarding)
                .liveSessionCover(train)
                .presentedRoot()
                .onAppear {
                    screens.router.profileAppeared()
                    // Once per presentation: `onAppear` runs again when a cover over the sheet closes.
                    guard !profileSheetTracked else { return }
                    profileSheetTracked = true
                    env.analytics.track(.screenViewed(.profileSheet))
                }
        }
        .sheet(isPresented: Bindable(state).showsQuickLog, onDismiss: openQuickLogSelection) {
            QuickLogSheet(actions: quickLogActions, workoutInProgress: train.active != nil, select: selectQuickLogAction)
                .hydrationScanSurface()
                .presentedRoot()
                .onAppear { env.analytics.track(.screenViewed(.quickLog)) }
                .task {
                    if screens.journal.availability == .unknown { await screens.journal.load() }
                }
        }
        .sheet(item: Bindable(state).quickLogDestination, onDismiss: { screens.recoveryCheckin.isPresentingSheet = false }) {
            quickLogSheet(for: $0).hydrationScanSurface().presentedRoot()
        }
        // As Today's card: a check-in no longer offered (a tracker night arrived, the flag went off, a new day) closes.
        .onChange(of: screens.recoveryCheckin.sheetStatus?.date) { _, _ in
            if case .checkin(let model)? = state.quickLogDestination, !model.isWorking { state.quickLogDestination = nil }
        }
        .onChange(of: structureV2, initial: true) { _, enabled in
            state.normalizeTabSelection()
            if !enabled {
                state.showsProfile = false
                resetQuickLog()
            }
            #if DEBUG
            state.openDebugProfileSheet()
            #endif
        }
        .onChange(of: AccountBinding(env)) { _, _ in resetQuickLog() }
        .onChange(of: env.showsNutritionTab) { _, _ in state.normalizeTabSelection() }
        .onChange(of: screens.myDay.addsManually) { _, enabled in
            guard !enabled else { return }
            switch state.quickLogDestination {
            case .activity, .sleep: state.quickLogDestination = nil
            default: break
            }
        }
        .onChange(of: env.showsNutritionEntry) { _, available in if !available { nutritionMealEditor = nil } }
        .hydrationScanSurface()
        .environment(\.hydrationScan, screens.hydrationScan)
    }

    private func tab<Content: View>(_ tab: AppTab, @ViewBuilder _ content: () -> Content) -> some View {
        content()
            .id(state.stackID(for: tab))
            .ryftTab()
            .tag(tab)
    }

    private var activityDay: Date {
        QuickLogRoute.activityDay(selectedTab: state.selectedTab, fitnessDay: screens.strain.date, today: screens.myDay.today)
    }

    private var quickLogActions: [QuickLogRoute] {
        let myDay = screens.myDay
        return QuickLogRoute.available(nutrition: env.showsNutritionEntry, train: screens.today.showsTrain,
                                       myDay: myDay.isEnabled, canAddActivity: myDay.canAdd(on: activityDay),
                                       journal: screens.journal.isLive, sleep: sleepRoute)
    }

    /// A4: the morning check-in when it's offered for the night (no tracker sleep), else the manual Add sleep.
    private var sleepRoute: QuickLogSleepRoute? {
        let myDay = screens.myDay
        let recovery = screens.recoveryCheckin
        let offersAddSleep = myDay.isEnabled && myDay.addsManually && myDay.offersAddSleep(on: myDay.today, content: myDay.card)
        return QuickLogSleepRoute.resolve(structureV2: state.structureV2, checkinEnabled: recovery.enabled,
                                          checkinOffered: recovery.sheetStatus != nil,
                                          manualOffered: offersAddSleep)
    }

    private func selectQuickLogAction(_ action: QuickLogRoute) {
        guard state.structureV2, quickLogActions.contains(action) else { return }
        env.analytics.track(.quickLogAction(action.analytics))
        quickLogSelection = (action, AccountBinding(env), state.stackID(for: .today))
        state.showsQuickLog = false
    }

    private func openQuickLogSelection() {
        guard let selection = quickLogSelection else { return }
        quickLogSelection = nil
        guard state.structureV2, selection.todayStack == state.stackID(for: .today),
              selection.account.isCurrent(in: env), quickLogActions.contains(selection.action) else { return }
        switch selection.action {
        case .meal, .barcode:
            // Never `reselect`: that rebuilds the stack and drops a meal being edited. The diary opens the editor only
            // when none is open and no draft waits (`NutritionView`).
            state.selectedTab = .nutrition
            nutritionMealEditor = NutritionMealEditorRoute(startsWithBarcode: selection.action == .barcode)
        case .workout:
            if train.active != nil { train.resume() } else { train.showsStart = true }
        case .activity:
            state.quickLogDestination = .activity(screens.myDay.addActivityModel(on: activityDay))
        case .journal:
            state.quickLogDestination = .journal(JournalSheetModel(store: screens.journal))
        case .sleep:
            let recovery = screens.recoveryCheckin
            switch sleepRoute {
            case .checkin?:
                guard let status = recovery.sheetStatus else { return }
                recovery.isPresentingSheet = true
                state.quickLogDestination = .checkin(CheckinSheetModel(store: recovery, status: status,
                                                                       canSkip: recovery.card == .due))
            case .manual?:
                state.quickLogDestination = .sleep(screens.myDay.addSleepModel(on: screens.myDay.today))
            case nil:
                return
            }
        }
    }

    private func resetQuickLog() {
        quickLogSelection = nil
        state.showsQuickLog = false
        state.quickLogDestination = nil
        nutritionMealEditor = nil
    }

    @ViewBuilder private func quickLogSheet(for destination: QuickLogDestination) -> some View {
        switch destination {
        case .activity(let model): AddActivitySheet(model: model)
        case .journal(let model): JournalSheet(model: model)
        case .sleep(let model): AddSleepSheet(model: model)
        case .checkin(let model): CheckinSheet(model: model)
        }
    }
}

extension RyftTabBar {
    static var appTabs: [Item] { appTabs(structureV2: false) }

    /// The app's visible tabs, identified `tab.<rawValue>`.
    static func appTabs(structureV2: Bool, nutrition: Bool = false) -> [Item] {
        AppTab.tabs(structureV2: structureV2, nutrition: nutrition).map { tab in
            Item(tab: tab.rawValue, title: tab.title(structureV2: structureV2), identifier: tab.identifier)
        }
    }
}

#if DEBUG
/// Screens a screenshot run can open directly (`scripts/screenshots.sh`, `-RyftScreen <name>`).
enum DebugScreen: String {
    /// Profile → Notifications.
    case notifications
    case invite, consent, aboutYou, aboutYouSaved, accountHint, signInMethods, syncDetails, baselineSleepNeed, sleepNeed
    /// Bedtime & wake's editor, and Tonight with the default schedule.
    case bedtime, tonight
    /// Profile → About → Report a problem: the form, from Details, and its results.
    case reportProblem = "report-problem", reportProblemDetails = "report-problem-details"
    case reportProblemSent = "report-problem-sent", reportProblemQueued = "report-problem-queued"
    case reportProblemRateLimited = "report-problem-rate-limited"
    /// "What's included" open, scrolled to it.
    case reportProblemIncluded = "report-problem-included"
    /// Today's refresh Details sheet (503, 3 failures) with "Send to RYFT".
    case refreshDetailsSend = "refresh-details-send"
    /// "What do you wear?", the setup screen after Apple Health, Profile → Devices & sync, and one tracker's card
    /// (`-RyftTrackers garmin,oura` picks, `-RyftTracker fitbit` the card, `-RyftScrollBottom YES` starts at the end).
    case wear, trackerSetup = "tracker-setup", devices, trackerCard = "tracker-card"
    /// Check sync, pushed; with `-RyftSyncCheck <scenario>` in demo mode (`SyncCheckScenario`).
    case syncCheck = "sync-check"
    /// Welcome after a session expiry, with a parked run and night on a preview store (`activities.manual` off).
    case welcomeParked = "welcome-parked"
    /// The usage analytics step, its sheet over the tabs, and Profile → Privacy's switch.
    case analyticsPrompt = "analytics-prompt", analyticsAsk = "analytics-ask", analyticsRow = "analytics-row"
    /// Sex and weight (RFT-142): Today's once-per-account card and its sheet, Profile's Body and baselines with both set
    /// and not set, and the weight's page.
    case bodyDetailsCard = "body-details-card", bodyDetailsSheet = "body-details-sheet"
    case profileBodySet = "profile-body-set", profileBodyUnset = "profile-body-unset", profileWeight = "profile-weight"
    case ageOK = "age-ok", agePreliminary = "age-preliminary", ageCheckIn = "age-checkin"
    case ageNoSexWeight = "age-no-sex-weight", ageLimited = "age-limited"
    case ageLockedData = "age-locked-data", ageLockedBirthYear = "age-locked-birth-year", ageCard = "age-card"
    case ageCards = "age-cards"
    /// Profile → Developer → Ryft light preview: the swatches and the type scale (ADR 0031).
    case ryftLight = "ryft-light"
    /// The type scale alone, for a capture without scrolling.
    case ryftLightType = "ryft-light-type"
    /// The preview's Components section alone (PR 3), for a capture without scrolling.
    case ryftComponents = "ryft-components"
    /// Profile → Devices and sync → Advanced → Feature flags, with its link to the Ryft light preview.
    case featureFlags = "feature-flags"
    #if targetEnvironment(simulator)
    case nutrition
    #endif

    static var requested: DebugScreen? {
        UserDefaults.standard.string(forKey: "RyftScreen").flatMap(DebugScreen.init(rawValue:))
    }

    @MainActor @ViewBuilder
    var view: some View {
        switch self {
        case .notifications: NavigationStack { NotificationSettingsView() }
        case .invite: OnboardingStepPreview(step: .invite)
        case .consent: OnboardingStepPreview(step: .consent)
        case .aboutYou: OnboardingStepPreview(step: .aboutYou)
        case .aboutYouSaved: OnboardingStepPreview(step: .aboutYou, saved: true)
        case .accountHint:
            AccountHintSheet(hint: AccountHint(kind: "other_account_on_device", otherProvider: "email",
                                               otherLastSync: .now.addingTimeInterval(-86_400)),
                             keep: {}, useOther: {})
        case .signInMethods:
            NavigationStack { SignInMethodsView() }.environment(Self.emailAccount)
        case .syncDetails:
            DebugSyncDetails()
        case .baselineSleepNeed, .sleepNeed:
            DebugBodySettings(screen: self)
        case .bedtime, .tonight:
            DebugBedtime(screen: self)
        case .reportProblem, .reportProblemDetails, .reportProblemSent, .reportProblemQueued,
             .reportProblemRateLimited, .reportProblemIncluded:
            DebugReportProblem(screen: self)
        case .refreshDetailsSend:
            DebugRefreshDetails()
        case .wear, .trackerSetup, .devices, .trackerCard:
            DebugDevices(screen: self)
        case .syncCheck:
            DebugSyncCheck()
        case .welcomeParked:
            DebugWelcomeParked()
        case .analyticsPrompt: AnalyticsStepPreview()
        case .analyticsAsk: AnalyticsAskPreview()
        case .analyticsRow: AnalyticsOptInRowCapture()
        case .bodyDetailsCard: DarkPreview { BodyDetailsPromptCard(add: {}, dismiss: {}) }
        case .bodyDetailsSheet:
            BodyDetailsSheet(model: OnboardingCoordinator(state: AppState.preview(), apiStatus: APIStatus()) {})
        case .profileBodySet: ProfilePreview.page(.bodyDetailsSet, route: .body)
        case .profileBodyUnset: ProfilePreview.page(.bodyDetailsUnset, route: .body)
        case .profileWeight: ProfilePreview.page(.bodyDetailsSet, route: .weight)
        case .ageOK: RyftAgePreview.screen(MockRyftAge.ok)
        case .agePreliminary: RyftAgePreview.screen(MockRyftAge.preliminary)
        case .ageCheckIn: RyftAgePreview.screen(MockRyftAge.checkInOnly)
        case .ageNoSexWeight: RyftAgePreview.screen(MockRyftAge.noSexOrWeight)
        case .ageLimited: RyftAgePreview.screen(MockRyftAge.limitedHeartZones)
        case .ageLockedData: RyftAgePreview.screen(MockRyftAge.lockedNotEnoughData)
        case .ageLockedBirthYear: RyftAgePreview.screen(MockRyftAge.lockedBirthYearMissing)
        case .ageCard: InsightsAgePreview()
        case .ageCards: AgeCardStatesCapture()
        case .ryftLight: NavigationStack { RyftLightPreviewScreen() }
        case .ryftLightType: ScrollView { RyftTypeScale().padding(Theme.Ryft.screenPadding) }.ryftDesignPreview()
        case .ryftComponents:
            ScrollView {
                VStack(spacing: Theme.Ryft.space(6)) {
                    RyftComponentsCatalog().padding(.horizontal, Theme.Ryft.screenPadding)
                    RyftNavigationCatalog()
                }
            }
            .ryftDesignPreview()
        case .featureFlags:
            NavigationStack {
                FeatureFlagsDebugView()
                    .navigationDestination(for: ProfileRoute.self) { route in
                        if route == .ryftLight { RyftLightPreviewScreen() }
                    }
            }
        #if targetEnvironment(simulator)
        case .nutrition: NutritionSimulatorView()
        #endif
        }
    }

    /// One instance for the run: the screen loads its sign-in methods into it.
    @MainActor private static let emailAccount = AuthService.preview(provider: "email")
}

/// Welcome signed out after a session expiry, its parked activities and nights on a store of their own.
private struct DebugWelcomeParked: View {
    @State private var env = AppEnvironment.previewWithParkedRows()
    @State private var auth: AuthService = {
        let auth = AuthService.preview(signedIn: false)
        auth.signOutNotice = AuthService.SignOutReason.sessionExpired.notice
        return auth
    }()

    var body: some View {
        WelcomeView()
            .environment(auth)
            .environment(\.appEnvironment, env)
    }
}

/// Bedtime & wake, or Tonight planned with the default schedule.
private struct DebugBedtime: View {
    let screen: DebugScreen
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        NavigationStack {
            if screen == .bedtime {
                SleepScheduleView(planner: screens.bedtime, placement: .root)
            } else {
                ScrollView { TonightCard(planner: screens.bedtime).padding() }
                    .background(Theme.background.ignoresSafeArea())
                    .task { if screens.bedtime.schedule == nil { await screens.bedtime.update(.default) } }
            }
        }
    }
}

/// The baseline sleep need editor, or Sleep's need breakdown, without the taps.
private struct DebugBodySettings: View {
    let screen: DebugScreen
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        if screen == .sleepNeed {
            SleepNeedSheet(need: MockData.todayDetail.sleep?.need, total: "8h 58m", editor: screens.bodySettings)
        } else {
            NavigationStack { BaselineSleepNeedForm(editor: screens.bodySettings, showsClose: true) }
        }
    }
}

/// Today with its refresh Details sheet open at the opening (medium) detent: the issue a pull left after three
/// 503s, data from 14:05.
private struct DebugRefreshDetails: View {
    @State private var showsDetails = true

    var body: some View {
        TodayView()
            .sheet(isPresented: $showsDetails) { RefreshDetailsSheet(issue: Self.issue).presentedRoot() }
    }

    private static var issue: RefreshIssue {
        let calendar = Calendar.current
        let at = { (h: Int, m: Int) in calendar.date(bySettingHour: h, minute: m, second: 12, of: .now) ?? .now }
        let error = ResourceError(kind: .transient, status: 503, code: nil,
                                  requestID: "01a14ffa-eb7c-73e3-9cf9-262c70d5ed9c", transport: nil, attempts: 3,
                                  at: at(14, 7))
        return RefreshIssue(reason: .busy, resource: .today, dataFrom: at(14, 5), failures: 3, error: error)
    }
}

/// Report a problem in one state: staged before the screen appears, so it isn't reset.
private struct DebugReportProblem: View {
    let screen: DebugScreen
    @Environment(ScreenModels.self) private var screens
    @State private var ready = false

    var body: some View {
        NavigationStack {
            if ready {
                ReportProblemView(model: screens.profile.report,
                                  context: screen == .reportProblemDetails ? .preview : nil,
                                  showsIncluded: screen == .reportProblemIncluded)
                    .defaultScrollAnchor(screen == .reportProblemIncluded ? .bottom : .top)
            }
        }
        .task {
            let model = screens.profile.report
            let message = "Pulling to refresh on Today showed an error, then the numbers came back."
            switch screen {
            case .reportProblemSent: model.stage(result: .sent)
            case .reportProblemQueued: model.stage(result: .queued, waiting: 1)
            case .reportProblemRateLimited: model.stage(message: message, result: .rateLimited)
            default: break
            }
            ready = true
        }
    }
}

/// The tracker setup's screens on demo data (`devices.setup` on), staged before they appear.
private struct DebugDevices: View {
    let screen: DebugScreen
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens
    @State private var ready = false

    var body: some View {
        ZStack {
            // Something to hang the staging task on before the screen exists.
            Theme.background.ignoresSafeArea()
            if ready {
                switch screen {
                case .wear: TrackerPickerView(model: screens.onboarding, picked: [])
                case .trackerSetup: TrackerSetupStepView(model: screens.onboarding)
                case .trackerCard:
                    NavigationStack {
                        TrackerDetailView(tracker: tracker, model: screens.profile.devices, placement: .root) {}
                    }
                default: NavigationStack { DevicesAndSyncView(model: screens.profile.devices, placement: .root) }
                }
            }
        }
        // `-RyftScrollBottom YES`: the end of a long card (its store button) for a capture.
        .defaultScrollAnchor(UserDefaults.standard.bool(forKey: "RyftScrollBottom") ? .bottom : .top)
        .task {
            // The demo choice is an Apple Watch, which needs no setup: the setup screen shows two that do. A real
            // account shows its own choice (or `-RyftTrackers`), nothing staged.
            if env.isDemo, screen == .trackerSetup, UserDefaults.standard.string(forKey: "RyftTrackers") == nil {
                screens.devices.stage(["garmin", "oura"])
            }
            ready = true
        }
    }

    /// `-RyftTracker <id>`, else the first chosen.
    private var tracker: Tracker {
        let catalog = env.trackerCatalog
        let id = UserDefaults.standard.string(forKey: "RyftTracker") ?? screens.devices.trackers.first ?? "garmin"
        return catalog.tracker(id) ?? MockData.tracker("garmin")
    }
}

/// Check sync as Devices & sync pushes it; the scenario picks the trackers in demo mode.
private struct DebugSyncCheck: View {
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        NavigationStack { TrackerCheckView(model: .make(env: env, trackers: screens.devices.trackers), placement: .root) }
    }
}

/// Profile → Data → Sync details, without the taps.
private struct DebugSyncDetails: View {
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        NavigationStack { SyncDetailsView(model: screens.profile.syncDetails, placement: .root) }
    }
}
#endif

/// Cold launch → the first Today frame (with or without cached data), for Instruments;
/// and the barrier optional startup work waits behind (flags, push, Train, the gate
/// re-check): the first frame of a screen that stays, not the splash.
@MainActor
enum LaunchSignpost {
    private static var state: OSSignpostIntervalState?
    static let firstScreen = FirstScreen()

    static func begin() {
        state = Signposts.launch.beginInterval("launch", id: Signposts.launch.makeSignpostID())
    }

    /// Today appeared: its first frame has been committed by the next display refresh,
    /// which ends the interval (only the first time).
    static func todayAppeared(cached: Bool, ready: LaunchReadyAction? = nil) {
        guard state != nil || ready?.isPending == true else { return }
        NextFrame.after {
            ready?.signal()
            guard let state else { return }
            Signposts.launch.endInterval("launch", state, "\(cached ? "cached data" : "no data")")
            Self.state = nil
        }
    }

    static func afterFirstFrame() async {
        await firstScreen.afterFirstFrame()
    }

    @MainActor
    final class FirstScreen {
        private(set) var presented = false
        private var waiting: [CheckedContinuation<Void, Never>] = []

        /// Tabs, Welcome and onboarding release startup work even when covered by the launch sequence.
        func screenAppeared(ready: LaunchReadyAction?) {
            guard !presented || ready?.isPending == true else { return }
            NextFrame.after { [self] in
                ready?.signal()
                guard !presented else { return }
                Signposts.launch.emitEvent("first-screen")
                presented = true
                let resumed = waiting
                waiting = []
                resumed.forEach { $0.resume() }
            }
        }

        func afterFirstFrame() async {
            guard !presented else { return }
            await withCheckedContinuation { waiting.append($0) }
        }
    }
}

/// Calls `body` on the next display refresh: the frame committed in this run loop turn
/// has gone to the render server by then.
@MainActor
private final class NextFrame: NSObject {
    private var body: (@MainActor () -> Void)?
    private var link: CADisplayLink?

    static func after(_ body: @escaping @MainActor () -> Void) {
        let frame = NextFrame()
        frame.body = body
        // The link holds its target until it's invalidated.
        let link = CADisplayLink(target: frame, selector: #selector(tick))
        frame.link = link
        link.add(to: .main, forMode: .common)
    }

    @objc private func tick() {
        link?.invalidate()
        link = nil
        body?()
        body = nil
    }
}

#Preview("App · dark") {
    RootView().previewEnvironment()
}

#Preview("Tabs · Today") {
    RootTabs().previewEnvironment()
}

#Preview("Tabs · Today · AX3") {
    RootTabs().previewEnvironment().environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Tabs · Fitness and Nutrition") {
    RootTabs().previewEnvironment(.preview(flags: [.structureV2: true]))
}

#if DEBUG
/// The workout is presented above the tab shell. The pilot choice expires with its owner.
struct TrainingDemoChoice: PreferenceKey {
    struct Selection: Equatable {
        let owner: AccountBinding
        let sample: CompanionSample
    }
    static let defaultValue: Selection? = nil
    static func reduce(value: inout Selection?, nextValue: () -> Selection?) { value = nextValue() ?? value }
}
#endif
