import Foundation
import Observation

/// The tab screens' view models, built once with the shared read state so a tab
/// keeps its selection and loaded data when you switch away and back. Detail
/// screens (a workout, an exercise, a plan) make their own per item.
@MainActor
@Observable
final class ScreenModels {
    let firstReview = FirstReviewStore()
    let todayChoices = TodayChoiceStore()
    let today: TodayViewModel
    let sleep: SleepViewModel
    let strain: StrainViewModel
    let insights: InsightsViewModel
    let profile: ProfileViewModel
    let profileAccountSettings: ProfileAccountSettings
    let profileNotifications: NotificationSettingsViewModel
    let plus: PlusStore
    /// The Plus introduction's entrance: the teaser row's rule and "seen" per account (`plusIntroduction(isPresented:)`).
    let plusIntroduction: PlusIntroduction
    /// Bedtime & wake: tonight's bedtime, the reminder and the wake alarm.
    let bedtime: BedtimePlanner
    /// Baseline sleep need, maximum heart rate, birth year: onboarding, Sleep and Profile.
    var bodySettings: BodySettingsEditor { profile.bodySettings }
    let trainToday: TrainTodayViewModel
    let coordinator: SyncCoordinator
    let homeSync: HomeSyncModel
    let push: PushRegistrar
    /// The journal (M5), shared by Today, Profile and Insights.
    let journal: JournalStore
    let recoveryCheckin: RecoveryCheckinStore
    let hydration: HydrationStore
    let hydrationHealth: HealthKitHydrationSync?
    let hydrationScan: HydrationScanCoordinator
    /// The coach's daily brief (`today.recommendation`): Today's card and the Why sheet, later the tabs' coach rows.
    let coachBrief: CoachBriefModel
    let coachConsentEntry: CoachConsentEntry
    /// The status the user sets for the coach (`today.recommendation`): the brief card's control and its sheet. Memory only.
    let athleteStatus: AthleteStatusStore
    let router: DeepLinkRouter
    /// Remote flags (`GET /v1/config`); nil when the environment's flags are static (tests, previews).
    let featureFlags: FeatureFlags?
    /// Invite, consent and "about you" before the first sync; the gates mid-session.
    let onboarding: OnboardingCoordinator
    /// What the user wears (`devices.setup`): onboarding, Today, Profile → Devices & sync.
    let devices: TrackerSelectionStore
    /// My Day (`today.my_day`): the card on Today and its full screen.
    let myDay: MyDayViewModel
    /// The training import's upload (`train.import`): step 6, the resume row on My Plans and in Profile → Data.
    let trainImport: TrainImportUploader
    /// The training import's flow (`train.import`): one cover for My Plans, Profile → Data and "Open in".
    let importer: ImportCoordinator
    private let state: AppState
    let sync: SyncService
    /// Republishes the widget when the tracker choice or `devices.setup` changes.
    private let widgetSetupWatch: ObservationWatch
    /// Registers with APNs when the invite gate opens (`PushRegistrar.refresh` held it back behind the gate).
    private let inviteGateWatch: ObservationWatch
    /// Resumes the hydration outbox when an account, flag or upload gate becomes available.
    private let hydrationSyncWatch: ObservationWatch
    /// Train's outbox (the app's; nil in tests and previews that don't upload sessions).
    private let trainSync: TrainSyncService?

    func resumeUploads(_ scopes: Set<LaunchControls.Scope>, owner: AccountBinding) async {
        guard owner.isCurrent(in: state.env) else { return }
        if scopes.contains(.training) { await trainSync?.flush() }
        guard owner.isCurrent(in: state.env) else { return }
        if LaunchControls.resumesImports(scopes) { await trainImport.resume() }
        guard owner.isCurrent(in: state.env), scopes.contains(.sync) else { return }
        await state.env.uploader.flush()
        if owner.isCurrent(in: state.env) { await sync.syncNow() }
    }
    /// Train's plans and reads (the app's: `TrainLibrary.shared`, RyftApp's `trainLibrary`).
    let library: TrainLibrary

    /// `train`: the live workout's coordinator, which Profile asks what ending the demo would discard (nil in tests
    /// and previews that don't need it). `plusShipped`: the Plus benefits this build ships (previews inject the designed set).
    init(state: AppState, sync: SyncService, coordinator: SyncCoordinator, store: TrainStore, library: TrainLibrary,
         apiStatus: APIStatus? = nil, trainSync: TrainSyncService? = nil, train: TrainCoordinator? = nil,
         plusShipped: Set<PlusIntroFeature> = PlusIntroFeature.shippedInThisBuild) {
        self.coordinator = coordinator
        let homeSync = HomeSyncModel(state: state, sync: sync, coordinator: coordinator)
        self.homeSync = homeSync
        self.state = state
        state.forgetsAccountState { [weak todayChoices] in todayChoices?.forget() }
        state.forgetsAccountState { [weak firstReview] in firstReview?.forget() }
        let plus = PlusStore(state: state)
        self.plus = plus
        state.forgetsAccountState { [weak plus] in plus?.accountChanged() }
        plusIntroduction = PlusIntroduction(env: state.env, store: plus, shipped: plusShipped)
        self.sync = sync
        self.trainSync = trainSync
        self.library = library
        let devices = TrackerSelectionStore(env: state.env)
        self.devices = devices
        // The widget's calibration decides with the same tracker setup as Today's (F3), and is published again when
        // the choice or `devices.setup` changes (neither write goes through the repository).
        state.repository.chosenTrackers = { [devices] in devices.trackers }
        // The raw ids, not `trackers`: that maps them through the catalog, which must not be decoded at launch.
        widgetSetupWatch = ObservationWatch(read: { [devices, flags = state.env.flags] in
            _ = flags.isOn(.devicesSetup)
            _ = devices.selection?.trackers
        }, changed: { [repository = state.repository] in repository.publishWidget() })
        let apiStatus = apiStatus ?? .shared
        let push = PushRegistrar(env: state.env, apiStatus: apiStatus)
        self.push = push
        profileNotifications = NotificationSettingsViewModel(state: state, push: push, retainsFailedEdits: true)
        let accountSettings = ProfileAccountSettings(state: state)
        profileAccountSettings = accountSettings
        state.forgetsAccountState { [weak accountSettings] in accountSettings?.forget() }
        onboarding = OnboardingCoordinator(state: state, apiStatus: apiStatus, devices: devices, push: push) {
            await coordinator.run(.userInitiated)
        }
        // Every upload waits for the same rule, per path and kind of write (ADR 0008): consent to the policy in force,
        // known and fresh, and no enforced invite gate; a DELETE only the invite gate. Until these lines run the two
        // outboxes' gates are closed. Close them again if the screens go away: nil means permission to upload.
        let uploadGate: @MainActor (UploadPath, UploadWrite) -> UploadGate? = { [weak onboarding] path, write in
            guard let onboarding else { return .gate(.consentRequired) }
            return onboarding.uploadGate(for: path, write: write)
        }
        sync.gate = { uploadGate(.healthKit, .data) }
        state.env.uploader.gate = { uploadGate(.activities, $0) }
        if let trainSync {
            trainSync.gate = { uploadGate(.train, $0) }
            trainSync.revalidatePolicy = { [consent = state.env.consent] in try await consent.revalidate() }
        }
        // Train's reads while an account's wipe is owed (RFT-124, Codex round 6): that account's own session sees its
        // rows, Demo only Demo's, anyone else nothing (`TrainStore.ReadScope`).
        // Only the shared preview fixtures are read between graphs, without an account or a wipe ledger.
        let sharedPreview = store !== state.env.persistence && store === TrainPreview.store
        store.readScope = { [weak env = state.env] in
            guard let env else { return sharedPreview ? .everything : .nothing }
            return TrainStore.ReadScope.resolve(owed: env.auth.owedWipe, demo: env.isDemo, account: env.auth.accountID,
                                                demoSessions: TrainStore.listedDemoSessions())
        }
        trainImport = TrainImportUploader(env: state.env, library: library, coordinator: coordinator)
        trainImport.gate = { uploadGate(.trainImport, $0) }
        state.env.recoveryGate = { uploadGate(.recovery, $0) }
        state.env.hydrationGate = { uploadGate(.hydration, $0) }
        state.env.nutritionDiaryGate = { uploadGate(.nutritionDiary, .data) }
        state.env.mealPhotoGate = { uploadGate(.mealPhoto, .data) }
        // The launch check's sync status reaches the sync (an operator's re-sync request), with when it was asked for: the
        // sync's ledger counts from then (code review round 2, 9).
        onboarding.uploadReceipt = { [weak sync] in sync?.lastUploadReceipt }
        onboarding.statusReceived = { [weak sync] in sync?.receive($0, requestedAt: $1) }
        // A step's failure, its sentence and request ID (Profile → Privacy shows them), is the side's: it goes with the
        // account-state forgetters, so the Demo data switch takes it both ways (an account change's `switchAccount` does too).
        state.forgetsAccountState { [weak onboarding] in onboarding?.clearError() }
        // `refresh` holds the registration while the invite gate is closed; an account that redeems its code has none
        // until the next app active otherwise (review code should-fix, round 3).
        inviteGateWatch = ObservationWatch(read: { _ = apiStatus.inviteBlocked }, changed: { [weak push] in
            guard !apiStatus.inviteBlocked else { return }
            Task { await push?.refresh() }
        })
        // Its APNs token goes with every side the state forgets: an account change, a wipe, a Demo switch (review S-2).
        state.forgetsAccountState { [weak push] in push?.forgetAccount() }
        // The journal is the account's: it forgets the previous one's with the other account-state forgetters.
        journal = JournalStore(state: state)
        recoveryCheckin = RecoveryCheckinStore(state: state, apiStatus: apiStatus)
        let hydrationHealth = (state.env.health as? any HydrationHealthStore).map {
            HealthKitHydrationSync(env: state.env, health: $0)
        }
        self.hydrationHealth = hydrationHealth
        let hydration = HydrationStore(env: state.env, storedWeightKg: { [weak state] in state?.user?.weightKg },
                                       healthSink: hydrationHealth, externalWater: hydrationHealth,
                                       refreshConsent: { [repository = state.repository] in
                                           try await repository.readUserBack(since: $0)
                                       })
        self.hydration = hydration
        hydrationHealth?.connect(to: hydration)
        state.forgetsAccountState { [weak hydration, weak hydrationHealth] in
            hydrationHealth?.accountChanged()
            hydration?.accountChanged()
        }
        hydrationScan = HydrationScanCoordinator(state: state, store: hydration)
        let hydrationInputs: @MainActor () -> (account: AccountBinding, leaving: Bool, enabled: Bool, knownFlag: Bool?,
                                                dataGate: UploadGate?, erasureGate: UploadGate?) = { [env = state.env] in
            (account: AccountBinding(env), leaving: env.auth.isLeaving, enabled: env.hydrationEnabled, knownFlag: env.knownHydrationFlag,
             dataGate: env.hydrationWriteHold(.data), erasureGate: env.hydrationWriteHold(.erasure))
        }
        var previousHydrationInputs = hydrationInputs()
        hydrationSyncWatch = ObservationWatch(read: { _ = hydrationInputs() }, changed: { [weak hydration, weak hydrationHealth] in
            let current = hydrationInputs()
            let previous = previousHydrationInputs
            previousHydrationInputs = current
            guard current.account.account != nil, !current.account.demo else { return }
            if current.knownFlag == false, previous.knownFlag != false || previous.account != current.account {
                hydration?.holdDeletionConflictsAfterRollback()
            }
            if previous.leaving != current.leaving, previous.account == current.account {
                hydrationHealth?.accountChanged()
            }
            if previous.dataGate != current.dataGate, current.dataGate == .gate(.consentRequired) {
                hydrationHealth?.consentGateClosed()
            }
            if previous.account != current.account || (!previous.enabled && current.enabled)
                || (previous.knownFlag != true && current.knownFlag == true)
                || (previous.dataGate != nil && current.dataGate == nil)
                || (previous.erasureGate != nil && current.erasureGate == nil) {
                hydrationHealth?.retryPending()
                Task { await hydration?.syncAfterGateChange() }
            }
        })
        // The brief is the account's (or demo data's): it goes with the account-state forgetters, and a read in flight is
        // dropped when it lands.
        let coachBrief = CoachBriefModel(state: state, onboarding: onboarding)
        self.coachBrief = coachBrief
        coachConsentEntry = CoachConsentEntry(state: state, onboarding: onboarding, brief: coachBrief)
        state.forgetsAccountState { [weak coachBrief] in coachBrief?.forget() }
        // The status (design note §1): the account's, memory only. A write stored makes the brief read again (it comes back
        // paused or not), today's scores and the 90 days (`strain_target`, `athlete_status` changed; that moves
        // `scoresUpdatedAt`, which re-keys Today's brief task too), and every cached trend stale inside its TTL
        // (`status_periods` changed).
        let athleteStatus = AthleteStatusStore(state: state)
        self.athleteStatus = athleteStatus
        state.forgetsAccountState { [weak athleteStatus] in athleteStatus?.forget() }
        athleteStatus.written = { [weak coachBrief, weak state] at in
            guard let state else { return }
            state.repository.trendsChanged(at: at)
            coachBrief?.refreshAfterStatusChange(at: at)
            Task { try? await state.refreshDays([], includeToday: true) }
        }
        // A withdrawal takes the check-in's queued answers in its own step (D8), before its DELETE leaves: no view has
        // to see the gate close, and a replay once consent is back can't come first. Hydration's queued data writes go in
        // the same step (its erasures stay). The brief's cached copy goes in the same step (one hook, so both: an
        // agreement again the same day can't show the old copy), the status's memory and the first review.
        let closeToday = { [weak firstReview, weak todayChoices] (env: AppEnvironment) in
            firstReview?.consentClosed(in: env)
            todayChoices?.consentClosed(in: env)
        }
        state.env.consent.withdrawalRecorded = { [weak recoveryCheckin, weak hydration, weak coachBrief, weak athleteStatus, weak journal, weak state] in
            if let state {
                SessionRPEOutbox.shared(in: state.env).consentClosed(in: state.env)
                ProfileOutbox.discard(in: state)
                closeToday(state.env)
            }
            journal?.consentClosed()
            recoveryCheckin?.consentClosed()
            hydration?.consentClosed()
            coachBrief?.consentWithdrawn()
            athleteStatus?.forget()
        }
        // Its habits and answers decide the journal reminder; a day answered takes it away at once.
        state.reminders.connect(journal: journal)
        today = TodayViewModel(state: state, sync: sync, coordinator: coordinator, push: push,
                               onboarding: onboarding, devices: devices, homeSync: homeSync)
        sleep = SleepViewModel(state: state)
        // Sleep → Bedtime's plan is the account's, or demo data's: the other side's goes with the account-state forgetters.
        // So do Sleep's failed night or range and its request ID.
        state.forgetsAccountState { [weak sleep] in
            sleep?.forget()
            sleep?.planner.accountChanged()
        }
        // So do Tonight's plan, schedule and planned nights (Bedtime & wake), at once; RyftApp then asks for this side's.
        bedtime = BedtimePlanner(state: state)
        state.forgetsAccountState { [weak bedtime] in bedtime?.forget() }
        strain = StrainViewModel(state: state, store: store)
        // Strain's failed day and a deep link's Train page are the side's too.
        state.forgetsAccountState { [weak strain] in strain?.forget() }
        myDay = MyDayViewModel(state: state, store: store) { [today] in TodayStates.nightGap(today.facts) != nil }
        // My Day's failed days and their request IDs are the side's.
        state.forgetsAccountState { [weak myDay] in myDay?.forget() }
        // A confirmed activity or night: into the read model, and its days rescored through the sync pipeline.
        state.env.uploader.connect(repository: state.repository, coordinator: coordinator)
        insights = InsightsViewModel(state: state, journal: journal, offerAgeConsent: { [onboarding] in onboarding.offerConsent() })
        // So is the range Insights loaded: the next side's cards wait for their own read (outlines).
        state.forgetsAccountState { [weak insights] in insights?.forget() }
        router = DeepLinkRouter(state: state, sleep: sleep, strain: strain, insights: insights,
                                onboarding: onboarding, hydration: hydrationScan)
        importer = ImportCoordinator(env: state.env, library: library, uploader: trainImport,
                                     pendingGate: { [onboarding] in onboarding.pendingGate },
                                     awaitsConfirmation: { [onboarding] in onboarding.awaitsConfirmation },
                                     // An import started in Profile → Data ends on Fitness: the Profile sheet
                                     // (`app.structure_v2`) closes, so the plan isn't pushed behind it.
                                     showStrain: { [state] in
                                         state.showsProfile = false
                                         state.selectedTab = .strain
                                     },
                                     openRoute: { [state, strain] route in
                                         state.showsProfile = false
                                         strain.requestedRoute = route
                                         state.selectedTab = .strain
                                     })
        let env = state.env
        featureFlags = (env.flags as? FlagStore).map { store in
            FeatureFlags(flags: store, clock: env.clock) {
                // Flags are evaluated per user: nothing to ask before sign-in (and nothing recorded).
                guard env.isDemo || (env.auth.isSignedIn && !env.auth.isLeaving) else { throw APIError.signedOut }
                let binding = AccountBinding(env)
                guard store.account == binding.account, store.demo == binding.demo else { throw ReadScheduler.NotSent() }
                // The one door for the config: its policy version is recorded for the gates too.
                guard let config = try await env.consent.fetchConfig(), binding.isCurrent(in: env),
                      env.isDemo || !env.auth.isLeaving else { throw ReadScheduler.NotSent() }
                return config
            }
        }
        // Analytics' gate reads the newest config, pending or shown: a kill switch acts now, not on the next screen.
        func updateHealthScope(_ env: AppEnvironment) {
            let account = (env.flags as? FlagStore)?.nutritionPilotAccount
            (env.health as? HealthKitManager)?.nutritionPilotAccount.withLock { $0 = account }
        }
        updateHealthScope(env)
        var drinks = env.hydrationEnabled
        Self.observeRollouts(in: env, importUploader: trainImport, importClosed: { [weak importer] in importer?.rolloutClosed() }) {
            [weak env, weak push, weak importer, weak hydration, weak hydrationScan, weak hydrationHealth] in
            guard let env else { return }
            env.analytics.reevaluate()
            updateHealthScope(env)
            push?.updateCategories()
            importer?.configReceived()
            hydration?.refreshDeletionLookupFlag()
            if drinks != env.hydrationEnabled {
                drinks = env.hydrationEnabled
                if !drinks {
                    hydrationScan?.clearScan()
                    hydration?.pauseForFlag()
                    hydrationHealth?.retryPending()
                }
            }
        }
        // And when the sign-in, demo data or the consent standing changes: a withdrawal drops the queue now.
        env.analytics.observeInputs()
        env.crashReporting.observeInputs()
        profile = ProfileViewModel(state: state, sync: sync, coordinator: coordinator, onboarding: onboarding, apiStatus: apiStatus,
                                   devices: devices, train: train, homeSync: homeSync)
        state.onForgetAccountState = { [weak profile] in profile?.forgetExport() }
        trainToday = TrainTodayViewModel(library: library, store: store, clock: state.env.clock)
        // Start workout's last session and plan are the account's, or demo data's: they go with the others.
        state.forgetsAccountState { [weak trainToday] in trainToday?.forget() }
        // Train's reads share the pipeline's budget and per-resource record.
        library.reads = state.env.reads
        // A gate or the import over the Profile sheet (`app.structure_v2`) keeps it open: a link waits for its Done.
        router.holdsProfile = { [onboarding, importer] in
            onboarding.sheetStep != nil || importer.flow != nil || importer.showsUnavailable
        }
        // Log out's guard (D1) also counts and sends what this model holds besides the activities and workouts: the
        // check-in's outbox, and the edits kept for later, as their owner counts and sends them (unknown keeps the
        // warning up: `verifiedPendingEditCount`).
        profile.logOutPush = push
        profile.logOutGuard.add(.checkins(recoveryCheckin, env: state.env))
        profile.logOutGuard.add(.hydration(hydration, env: state.env))
        profile.logOutGuard.add(.edits(env: state.env, count: { [weak self] in self?.verifiedPendingEditCount },
                                       send: { [weak self] in await self?.flushPendingEdits() }))
    }

    static func observeRollouts(in env: AppEnvironment, importUploader: TrainImportUploader, mealAPI: APIClient? = nil,
                                importClosed: @escaping () -> Void, updated: @escaping () -> Void) {
        var manual = env.flags.newest(.activitiesManual)
        var recording = env.flags.newest(.activitiesRecording)
        var imports = env.flags.newest(.trainImport)
        var diary = env.flags.nutritionAccess != .unavailable
        env.flags.onNewest = { [weak env, weak importUploader] in
            guard let env else { return }
            updated()
            let nextManual = env.flags.newest(.activitiesManual)
            let nextRecording = env.flags.newest(.activitiesRecording)
            if manual != nextManual || recording != nextRecording {
                manual = nextManual
                recording = nextRecording
                env.uploader.featuresChanged()
            }
            if imports != env.flags.newest(.trainImport) {
                imports = env.flags.newest(.trainImport)
                if imports {
                    Task { await importUploader?.resume() }
                } else {
                    importUploader?.pauseForFlag()
                    importClosed()
                }
            }
            let available = env.flags.nutritionAccess != .unavailable
            if !diary && available { Task { await env.mealOutbox.resume(in: env, api: mealAPI) } }
            diary = available
        }
    }

    /// Legacy logout callers use zero to authorize an automatic sign-out. Unknown must keep the warning up.
    var pendingEditCount: Int { verifiedPendingEditCount ?? 1 }

    /// Only confirmed days and habit changes can replay. Drafts and unresolved conflicts still face deletion.
    var verifiedPendingEditCount: Int? {
        let env = state.env
        guard !env.isDemo else { return 0 }
        guard let account = env.auth.accountID, env.auth.owedWipe == nil, env.consent.isProtectedDataAvailable(),
              env.persistence.isDurable || !env.consent.requiresDurableStore else { return nil }
        return try? LogOutSource.committedEdits(of: account, in: env.persistence)
    }

    func flushPendingEdits() async {
        let env = state.env
        guard env.auth.isSignedIn, !env.isDemo, !env.auth.isLeaving, !env.auth.isDeletingAccount, env.auth.owedWipe == nil else { return }
        ProfileOutbox.install(in: state)
        async let days: Void = journal.flush()
        async let effort: Void = SessionRPEModel.replay(in: env, repository: state.repository)
        async let settings = ProfileOutbox.sendFirst(in: state)
        _ = await (days, effort, settings)
    }

    func schedulePendingEdits() {
        let owner = AccountBinding(state.env)
        Task(priority: .utility) { [weak self] in
            await LaunchSignpost.afterFirstFrame()
            guard let self, owner.isCurrent(in: state.env) else { return }
            await flushPendingEdits()
        }
    }

    /// A path's data gate changed (RootView forwards each). When it opens, that path's queue goes: the activity
    /// uploader, Train's outbox, and a sync whose last run was held. A sync that wasn't held isn't rerun: that would be
    /// an extra HealthKit pass at every launch. In the background there's no view: each run asks the gate (and the
    /// policy) at its own start.
    func gateChanged(_ path: UploadPath, to gate: UploadGate?) {
        // The check-in keeps nothing behind the consent gate (D8): closed for any reason (a refusal, a new policy), its
        // queued answers go now. A withdrawal took them already (`ConsentState.withdrawalRecorded`).
        if path == .recovery, gate == .gate(.consentRequired) {
            recoveryCheckin.consentClosed()
            if state.user != nil { SessionRPEOutbox.shared(in: state.env).consentClosed(in: state.env) }
        }
        guard gate == nil else { return }
        switch path {
        case .healthKit:
            // Only a held sync, and only when none is running or queued (`agree()` starts its own): that one reads
            // the gate itself, and a rerun after it would be an extra pass.
            guard sync.pausedFor != nil else { return }
            Task { await homeSync.resumeHeldSync() }
        case .activities:
            let uploader = state.env.uploader
            Task { await uploader.flush() }
        case .train:
            guard let trainSync else { return }
            Task { await trainSync.flush() }
        case .trainImport:
            let uploader = trainImport
            Task { await uploader.resume() }
        case .recovery:
            schedulePendingEdits()
            // The check-in's outbox replays once the confirmed gate opens (never on the 204 alone).
            let recoveryCheckin = recoveryCheckin
            Task { await recoveryCheckin.load() }
        case .hydration, .mealPhoto, .nutritionDiary:
            break
        }
    }

    /// Pull to refresh on any tab returns at the spinner cap. Scoring continues in the shared run.
    func pullToRefresh() async {
        await homeSync.sync(trigger: .homescreenPullToRefresh)
    }

    /// Profile's Demo data switch, Train's part (RyftApp's `onChange(of: settings.demoMode)` calls it; here, a test sees
    /// it). Train's cache is one store for both sides (ADR 0019): what was read for the other side goes, and the plans and
    /// today's plan day are read for this one (`trainRefresh`, which tests await).
    func trainDemoModeChanged() {
        library.demoModeChanged()
        let library = library
        trainRefresh = Task { await library.refresh() }
    }

    /// The refresh the last Demo data switch started (`trainDemoModeChanged`).
    @ObservationIgnored private(set) var trainRefresh: Task<Void, Never>?
}
