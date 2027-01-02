import StoreKit
import SwiftUI

/// The live Direction shell and the existing authentication, consent and workout presentations.
struct DirectionLiveRoot: View {
    @Environment(AuthService.self) private var auth
    @State private var showsAccount = false

    var body: some View {
        AppRootContent(usesProfileSheet: false, direction: true, gate: {
            DirectionLiveGate(gate: $0, returnToAccount: { showsAccount = true })
        }) {
            DirectionLiveSignIn(showsAccount: showsAccount).id(showsAccount)
        } tabs: {
            DirectionLiveTabs()
        }
        .onChange(of: auth.accountID) { _, account in
            if account != nil { showsAccount = false }
        }
        .directionPresented()
    }
}

struct DirectionLiveTabs: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.appEnvironment) private var env
    var body: some View {
        let owner = AccountBinding(env)
        DirectionLiveShell().modifier(DirectionLiveAge())
            .environment(\.knowledgeReferenceAction, KnowledgeReferenceAction { reference in
                if let destination = reference.url { openURL(destination) }
            })
            .modifier(DirectionLiveAthlete(owner: owner))
            #if DEBUG
            .modifier(ActivityFriendsDemo { owner.demo && owner.account == nil && owner.isCurrent(in: env) })
            .modifier(JourneyPilot { owner.demo && owner.account == nil && owner.isCurrent(in: env) })
            .modifier(RitualPilot { owner.isCurrent(in: env) })
            #endif
            .id(owner)
            // Outside the identity boundary so the outgoing Profile stack leaves immediately, even in an animated update.
            .transaction(value: owner) {
                $0.animation = nil
                $0.disablesAnimations = true
            }
    }
}

private struct DirectionLiveShell: View {
    @Environment(\.launchContentReady) private var launchContentReady
    @Environment(\.launchInterrupt) private var launchInterrupt
    @Environment(\.appEnvironment) private var env
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(TrainCoordinator.self) private var train
    @Environment(ConnectivityMonitor.self) private var connectivity
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview
    @Environment(\.directionLiveAge) private var age
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if DEBUG
    @Environment(\.directionSyncAnnouncementProbe) private var syncAnnouncementProbe
    #endif
    #if DEBUG
    // Scoped to the shell's AccountBinding. No pre-auth draft is copied to an unverified owner.
    @State private var demoCompanion = CompanionSample()
    #endif
    @State private var sheet: DirectionShellSheet?
    @State private var clockTick = 0
    @State private var effort = DirectionLiveEffort()
    @State private var workoutExport = DirectionLiveWorkoutExport()
    @State private var trainReads = DirectionLiveTrainReads()
    @State private var trainRetry = 0
    @State private var todayTrainLoadMounted = false
    @State private var activity = DirectionActivityPresentation()
    @Environment(\.scenePhase) private var recordingScene
    private var recordingMotion = DirectionInteractionMotion()
    @State private var refresh = DirectionLiveRefresh()
    @State private var syncPresentation = DirectionLiveSyncPresentation()
    /// The page whose pull spinner stands in for the banner's "Updating" (`DirectionLiveSyncLine.pullHide`).
    @State private var pullHide: DirectionRefreshTarget?
    @State private var followsScoring = false
    @State private var visibleDay = DirectionLiveDayPresentation()
    @State private var fuelNavigationRevision: Int?
    @State private var closedWelcome = false
    #if DEBUG
    @State private var showsDeveloperFlags = false
    #endif

    private struct TrainLoadID: Equatable {
        let read: String
        let retry: Int
    }

    private var inputs: DirectionLiveInputs {
        _ = clockTick
        return DirectionLiveInputs(state: state, screens: screens, online: connectivity.isOnline)
    }

    var body: some View {
        let inputs = inputs
        if case .tabs(let screen) = inputs.scenario {
            ProfileAccountScope(model: screens.profile) { presentation in
                let profile = DirectionLiveProfile(state: state, screens: screens, locale: locale, openToday: { select(.today) })
                let input = profile.input(prompts: presentation.prompts, appIcons: DirectionAppIconPicker.system, policy: presentation.openPolicy,
                                          signInMethods: presentation.openSignInMethods,
                                          developerFlags: actions.developerFlags, openHealth: { HealthLinks.open(with: openURL) },
                                          rate: { requestReview() }, contact: { openURL($0) }, workoutExport: workoutExport,
                                          syncLine: syncPresentation.line)
                return tabs(inputs, screen: screen, profileInput: input)
            }
        }
    }

    private func tabs(_ inputs: DirectionLiveInputs, screen: DirectionScreenState, profileInput: DirectionProfileInput) -> some View {
        let owner = AccountBinding(env)
        let dayBoundary = state.pickerDayBoundary
        let reads = DirectionLiveMeasurements(state: state, day: inputs.content.day, calendar: inputs.content.calendar, locale: locale)
        let hasTracker = inputs.hasDataSource
        let workout = hasTracker && env.recoveryCheckinEnabled ? reads.workout : nil
        let effortReads = hasTracker && env.recoveryCheckinEnabled ? (state.repository.day(reads.key)?.workouts ?? []).map {
            DirectionLiveEffort.WorkoutRead(workout: $0, fetchedAt: state.repository.detailFetchedAt(reads.key))
        } : []
        let rawLine = DirectionLiveSyncLine.current(state: state, screens: screens, online: connectivity.isOnline,
                                                    working: followsScoring, refreshing: refresh.isRunning)
        // The one banner's state: the routine line merged with a real catch-up (owner, 2026-12-15); a refresh the user
        // started (a pull or the banner's retry) shows "Updating". The presenter sees a pull's "Updating" too, so VoiceOver
        // hears it and the finished sync; only the pulled page's banner hides it.
        let bannerLine = refresh.isRunning ? rawLine : DirectionLiveSyncLine.merge(
            rawLine, catchUp: inputs.content.catchUp, hasImportWork: inputs.hasImportWork)
        let hideKey = DirectionLiveSyncLine.PullHideKey(pulling: refresh.pullTarget, raw: bannerLine?.kind,
                                                        shown: syncPresentation.line?.kind)
        let updating = reads.canRead && rawLine?.kind == .updating
        // The entered night standing in: an edit, a deletion or a morning that stops being no_night shows at once, even
        // while the sync line says updating.
        let entered = reads.standInNight(hasTracker: hasTracker)
        let health = visibleDay.resolveHealth(reads.health(hasTracker: hasTracker), key: reads.key, preserve: updating, entered: entered)
        // My Focus (K1) reads the same health the Health tab shows, so the two never disagree.
        let measured = reads.pages(today: screens.today, brief: screens.coachBrief.brief, planner: screens.bedtime,
                                   recoveryCheckin: screens.recoveryCheckin, health: health, hasTracker: hasTracker)
        let entries = DirectionLiveNoDevice(state: state, checkIn: screens.recoveryCheckin, planner: screens.bedtime, locale: locale)
        let noNight = hasTracker ? entries.noNightToday(screens.today, day: reads.key) : nil
        let day = visibleDay.resolve(measured, key: reads.key, preserve: updating && noNight == nil, entered: entered)
        let syncInput = DirectionLiveSyncPresentation.Input(line: bannerLine, key: reads.key, day: day.map(DirectionDayRevision.init))
        let journal = DirectionLiveJournal(store: screens.journal, notifications: screens.profileNotifications)
        let noDevice = hasTracker ? nil : entries.readings(day: inputs.content.day, calendar: inputs.content.calendar)
        let measurements = DirectionMeasurements(hasTracker: hasTracker, day: day,
                                                 health: health, showsEffort: env.recoveryCheckinEnabled,
                                                 effort: effort.input(for: workout, from: reads),
                                                 noDevice: noDevice, noNight: noNight, todayPending: inputs.todayPending,
                                                 closeWelcome: welcomeAction(owner: owner), entryPage: { route in
            guard owner.isCurrent(in: env), entries.canRead else { return nil }
            switch route {
            case .morningCheckIn: return AnyView(entries.checkInPage(owner: owner, screens: screens))
            case .addSleep: return AnyView(entries.sleepPage(day: inputs.content.day, owner: owner))
            case .journal: return AnyView(DirectionLiveJournalPage(adapter: journal, isCurrentAccount: { journal.isCurrent(owner) }))
            default: return nil
            }
        })
        let trainAdapter = DirectionLiveTrain(reads: reads, strain: screens.strain, library: train.library)
        let recordingAccess = trainAdapter.isCurrent ? DirectionRecordingAccess(env: env, train: train, onboarding: screens.onboarding) : nil
        let recordingPill = activity.pill(locale: locale)
        let picker = trainPages(trainAdapter, recordingAccess: recordingAccess, recordingPill: recordingPill)
        let pending: Set<DirectionLoadingScreen> = picker.status == .loading ? [.train, .trainLoad] : []
        let loading = DirectionLoading(run: 0, pending: pending, animatesPlaceholders: !pending.isEmpty, repeatsShimmer: true)
        var comingSoon: Set<DirectionComingSoonArea> = [.fuel, .nutrition, .plus]
        let fuelAvailable = env.showsNutritionTab && !env.isDemo && env.auth.accountID != nil
            && env.auth.isSignedIn && !env.auth.isRestoring && !env.auth.isLeaving && !env.auth.isDeletingAccount
        if fuelAvailable { comingSoon.remove(.fuel) }
        let diaryZone = state.user?.tz ?? TimeZone.current.identifier
        let waterAvailable = fuelAvailable && env.hydrationEnabled
            && (screens.hydration.canLogFromDiary || (env.waterWritesPaused && screens.hydration.canReadFromDiary))
            && TodaySummary.Food.matchesWaterDay(screens.hydration.today, now: env.clock.now(), zone: diaryZone)
        let fuelAccess = fuelAvailable ? DirectionFuelAccess(meals: env.diaryAccess != .unavailable,
                                                              water: waterAvailable, readOnly: env.diaryWritesPaused,
                                                              waterReadOnly: env.waterWritesPaused) { visible, request in
            AnyView(DirectionLiveFuelHost(visible: visible, request: request, refresh: refresh.fuel).padding(.horizontal, 14))
        } : nil
        // Garmin's direct connection follows its rollout (`connect.garmin`) for this account; off, it stays Coming soon.
        if !DirectionLiveDirectConnection.isEnabled(in: env) { comingSoon.insert(.garmin) }
        if age?.visibility != .available { comingSoon.insert(.ryftAge) }
        // Quick Add's Add activity opens the picker to log; with `activities.manual` off it has no sport to offer (beta, D433).
        if !(screens.myDay.isEnabled && screens.myDay.addsManually) { comingSoon.insert(.activities) }
        if picker.resume == nil, !env.flags.isOn(.trainEnabled), recordingAccess == nil {
            comingSoon.insert(.workoutStart)
        }
        let navigationRevision = screens.router.navigationRevision
        // Fuel without an app tab of its own shows over `selectedTab == .today`: Today's own reads and overlays wait.
        let onFuel = fuelNavigationRevision == navigationRevision
        let showsToday = state.selectedTab == .today && !onFuel
        // Today pushes Strain on its own stack. Both entry points share one task and the same
        // read identity, even when switching directly between the open detail and Train.
        let todayLoad = showsToday && todayTrainLoadMounted && !state.showsProfile && hasTracker && (env.isDemo || connectivity.isOnline)
        let needsTrain = (state.selectedTab == .strain || todayLoad) && state.hasDataSource && trainAdapter.isCurrent
        let trainLoad = needsTrain ? TrainLoadID(read: trainAdapter.id, retry: trainRetry) : nil
        // screens.md §2.2: once per installed build after an update, on Today only, never over Profile.
        let showsWhatsNew = env.directionWhatsNew.shouldShow() && showsToday && !state.showsProfile
        let shellState = DirectionShellState(screen: screen, loading: loading, busySecondsRemaining: inputs.busySeconds,
                                             showsAnnouncement: false, showsWhatsNew: showsWhatsNew, generation: 0, comingSoon: comingSoon)
        let runningWorkout = recordingPill ?? DirectionLiveWorkout.pill(train: train, owner: owner, env: env, locale: locale)
        let shell = DirectionAppShell(unwired: inputs.content, state: shellState, sheet: $sheet,
                                      selection: Binding(get: {
                                          onFuel ? .fuel : DirectionTab(appTab: state.selectedTab)
                                      }, set: select),
                                      profile: Binding(get: { state.showsProfile || state.selectedTab == .profile }, set: showProfile),
                                      actions: actions, liveProfile: profileInput, measurements: measurements, train: picker,
                                      workoutStart: env.flags.isOn(.trainEnabled) && activity.minimized == nil ? workoutStart : nil,
                                      runningWorkout: runningWorkout)
        let refreshPage = refreshAction(owner: owner, reads: reads, trainAdapter: trainAdapter)
        // The banner's retry is a tap, not a pull: no spinner stands in for its "Updating", so the banner keeps it.
        var syncHeader = DirectionSyncHeader(line: reads.canRead ? syncPresentation.line : nil, retry: {
            guard owner.isCurrent(in: env), !refresh.retryingPulse else { return }
            refresh.retryingPulse = true
            Task {
                defer { refresh.retryingPulse = false }
                await refreshPage(.today, .accessibility, {})
            }
        }, hasPendingBanner: reads.canRead && bannerLine?.banner?.ownsPageStatus == true, now: env.clock.now, hidesUpdatingOn: pullHide)
        syncHeader.phase = SyncSignal.Phase.live(screens.sync.phase)
        syncHeader.completedRevision = syncPresentation.completedRevision
        syncHeader.canRetry = !refresh.retryingPulse && !refresh.isRunning && !screens.homeSync.runInFlight
        if rawLine?.kind == .scoresPending, syncHeader.line?.kind == .scoresPending, syncHeader.canRetry {
            syncHeader.scoreCheck = SyncScoreCheck(state: refresh.scoreCheck) {
                Task { await refresh.checkScores(in: state, screens: screens, owner: owner) }
            }
        }
        syncHeader.claimPulse = {
            guard owner.isCurrent(in: env), !env.auth.isLeaving, !env.auth.isDeletingAccount,
                  owner.demo || env.auth.isSignedIn else { return false }
            let now = env.clock.now()
            let store = DirectionSleepIntroStore(accountID: owner.account, isDemo: owner.demo, defaults: env.defaults, sync: true)
            return store.claim(day: now, now: now, calendar: state.pickerDayBoundary.phoneCalendar)
        }
        let checkInRead = entries.statusReadID(owner: owner, hasTracker: hasTracker, today: screens.today, day: reads.key,
                                              online: connectivity.isOnline)
        let trail = DirectionLiveTrail.presentation(state: state, screens: screens, inputs: inputs, online: connectivity.isOnline,
                                                    owner: owner, line: rawLine)
        let content = shell
            .modifier(DirectionLiveChoices(inputs: inputs, displayed: day?.today, sync: bannerLine, activity: activity,
                                           activeTab: showsToday && !state.showsProfile))
            .environment(\.todayFirstName, profileInput.data.firstName)
            .environment(\.todayAgenda, trainAdapter.isCurrent
                ? TodayAgenda(source: trainAdapter.activitySource, canAdd: screens.myDay.isEnabled && screens.myDay.canAdd(on: reads.day),
                              prepareWeek: trainAdapter.prepareWeek) : nil)
            .modifier(DirectionLiveTodayFood(summary: reads.canRead && owner.isCurrent(in: env)
                ? TodaySummary(steps: trainAdapter.isCurrent ? picker.data.steps : nil, reference: picker.data.stepGoal,
                               health: health) : nil,
                enabled: fuelAvailable, zone: diaryZone))
            .environment(\.directionFuelAccess, fuelAccess)
            #if DEBUG
            .environment(\.companionDay, CompanionDayContext(
                interrupted: !owner.demo || updating || state.repository.latestScore(reads.key)?.energyPartialDay == true,
                workout: runningWorkout, loadAvailable: trainAdapter.isCurrent, bedtimeAvailable: true,
                movement: CompanionDetailGoals(steps: trainAdapter.isCurrent ? picker.data.steps : nil, target: picker.data.stepGoal)))

            #endif
            .onPreferenceChange(DirectionTodayTrainLoadMounted.self) { todayTrainLoadMounted = $0 }
            .onChange(of: state.selectedTab) { _, _ in fuelNavigationRevision = nil }
            .environment(\.directionSyncHeader, syncHeader)
            .environment(\.directionRefresh, refreshPage)
            .onChange(of: rawLine?.kind) { _, kind in
                if kind != .scoresPending { refresh.clearScoreFeedback() }
            }
            .onChange(of: hideKey) { _, key in
                let next = DirectionLiveSyncLine.pullHide(current: pullHide, key: key)
                guard next != pullHide else { return }
                withAnimation(DirectionMotion.bannerChange(reduceMotion: reduceMotion)) { pullHide = next }
            }
            .onChange(of: syncInput, initial: true) { old, input in
                visibleDay.remember(day, health: health, key: input.key, entered: entered)
                // The first call (old == input) draws the state the page opens with; only later changes slide.
                updateSyncLine(input, owner: owner, animated: old != input, importing: trail != nil)
            }
            .onChange(of: health) { _, health in visibleDay.rememberHealth(health, key: reads.key) }
            .task(id: syncPresentation.nextChange) {
                guard let deadline = syncPresentation.nextChange else { return }
                // An early wake must not strand the same task ID with no future tick.
                while !Task.isCancelled {
                    let remaining = deadline.timeIntervalSince(env.clock.now())
                    guard remaining > 0 else { break }
                    do { try await env.clock.sleep(for: .seconds(remaining)) } catch { return }
                }
                guard !Task.isCancelled, syncPresentation.nextChange == deadline else { return }
                updateSyncLine(owner: owner, importing: trail != nil)
            }
            .task(id: screens.homeSync.nextStateChange) { await screens.homeSync.updateState(at: screens.homeSync.nextStateChange) }
            .task {
                for await binding in await screens.coordinator.scoringFollowUps() {
                    guard !Task.isCancelled, owner.isCurrent(in: env) else { return }
                    followsScoring = binding == owner
                }
            }
            .safeAreaInset(edge: .top) {
                if DirectionTab(appTab: state.selectedTab) == .today, state.selectedTab != .profile, !onFuel,
                   !state.showsProfile, screens.push.showsPrePrompt, env.flags.newest(.pushEnabled) {
                    let account = AccountBinding(env)
                    DirectionLiveNotifications(push: screens.push, isCurrent: {
                        account.isCurrent(in: env) && !env.auth.isLeaving
                    }, firstRun: false)
                        .id(account)
                        .padding(.horizontal, DirectionSpacing.cardPadding)
                }
            }
            .onAppear {
                // Capture the synchronous local frame, including an honest loading or empty page.
                if showsToday && !state.showsProfile {
                    LaunchSignpost.todayAppeared(cached: day != nil, ready: launchContentReady)
                }
                DirectionAppIconPicker.system.refresh()
            }
            .task(id: dayBoundary.scheduleRevision) { await dayBoundary.followWhileVisible() }
            .task(id: reads.canRead && state.hasDataSource && (hasTracker || state.selectedTab == .insights) ? reads.key : nil) {
                guard reads.canRead, state.hasDataSource, hasTracker || state.selectedTab == .insights else { return }
                _ = try? await state.dayDetail(for: reads.day)
            }
            .task(id: checkInRead) {
                guard let checkInRead else { return }
                await entries.loadStatus(checkInRead, hasTracker: DirectionLiveInputs.hasDataSource(state: state, screens: screens),
                                         today: screens.today, online: connectivity.isOnline)
            }
            .task(id: !hasTracker && entries.canRead && connectivity.isOnline && state.selectedTab == .today ? reads.key : nil) {
                guard !hasTracker, entries.canRead, connectivity.isOnline, state.selectedTab == .today else { return }
                let yesterday = DayFormat.shift(reads.day, days: -1, calendar: reads.calendar)
                _ = try? await state.dayDetail(for: yesterday)
            }
            .task(id: !hasTracker && entries.canRead && connectivity.isOnline && state.selectedTab == .insights
                ? reads.key + (screens.recoveryCheckin.status?.checkin?.updatedAt.description ?? "") : nil) {
                guard !hasTracker, entries.canRead, connectivity.isOnline, state.selectedTab == .insights,
                      screens.recoveryCheckin.enabled else { return }
                guard owner.isCurrent(in: env), !Task.isCancelled else { return }
                _ = try? await screens.recoveryCheckin.history()
            }
            .task(id: trainLoad) {
                guard let trainLoad, !Task.isCancelled, owner.isCurrent(in: env) else { return }
                let retry = state.selectedTab == .strain && trainLoad.retry != 0 && picker.status == .failed
                await trainAdapter.load(into: trainReads, userInitiated: retry)
            }
            .task(id: healthReadKey(reads, hasTracker: hasTracker)) {
                guard healthReadKey(reads, hasTracker: hasTracker) != nil else { return }
                await loadHealth()
            }
            .onChange(of: effortReads, initial: true) { _, workouts in
                for read in workouts { effort.seed(read.workout, from: reads, fetchedAt: read.fetchedAt) }
            }
            .task(id: inputs.retryAt) { await followBackoff(until: inputs.retryAt) }
            .onChange(of: train.live != nil) { _, presenting in
                if presenting { sheet = nil }
            }
        let hosted = content.modifier(TrailHost(presentation: trail, today: showsToday && !state.showsProfile,
                                                retry: syncHeader.canRetry ? syncHeader.retry : nil))
        let reviewed = hosted.modifier(DirectionLiveFirstReview(trail: trail?.model, firstName: profileInput.data.firstName,
                                                                 today: showsToday && !state.showsProfile, hasTracker: hasTracker,
                                                                 checkSource: { showProfile(true) }))
        let canRecover = recordingAccess != nil && !activity.isPresented && activity.minimized == nil
            && sheet == nil && !(showsWhatsNew && profileInput.releaseNotes != nil)
        return appPresentations(reviewed)
            .onChange(of: canRecover, initial: true) { _, available in
                if available, let recordingAccess { activity.recoverIfNeeded(access: recordingAccess, train: train) }
            }
            .onChange(of: recordingScene) { _, phase in
                if phase == .background { (activity.recording ?? activity.minimized)?.checkpointNow() }
            }
            #if DEBUG
            .environment(\.companionSample, owner.demo && ProcessInfo.processInfo.arguments.contains("-RyftCompanions") ? $demoCompanion : nil)
            .preference(key: TrainingDemoChoice.self, value: owner.demo && ProcessInfo.processInfo.arguments.contains("-RyftCompanions")
                        ? TrainingDemoChoice.Selection(owner: owner, sample: demoCompanion) : nil)
            #endif
            .onChange(of: sheet != nil || activity.isPresented || train.showsStart || (showsWhatsNew && profileInput.releaseNotes != nil),
                      initial: true) { _, presenting in
                if presenting { launchInterrupt(.presentation) }
            }
            .coachBriefLoad(screens.coachBrief, state: state, active: hasTracker && showsToday)
    }

    private func welcomeAction(owner: AccountBinding) -> (() -> Void)? {
        let store = DirectionWelcomeCardStore(accountID: owner.account, isDemo: owner.demo, settings: env.settings)
        guard !closedWelcome, store.isVisible else { return nil }
        return {
            guard owner.isCurrent(in: env), !env.auth.isLeaving, !env.auth.isDeletingAccount else { return }
            store.close()
            closedWelcome = true
        }
    }

    private func appPresentations(_ content: some View) -> some View {
        content
            .sheet(isPresented: Bindable(train).showsStart) {
                DirectionWorkoutStart(data: workoutStart, close: { train.showsStart = false })
                    .directionPresented().presentedRoot()
            }
            .sheet(item: $activity.manual, onDismiss: { activity.manualDismissed() }) { model in
                DirectionAddActivity { model.form(locale: locale) }
                    .directionPresented().presentedRoot()
            }
            .fullScreenCover(item: $activity.recording) { session in
                DirectionRecordingHost(session: session, presented: $activity.recording, minimize: { activity.minimize(session) })
                    .environment(\.directionPageVisible, true)
                    .trainingCompanionSelection()
                    .directionPresented().presentedRoot()
            }
            .hydrationScanSurface()
            .environment(\.hydrationScan, screens.hydrationScan)
            #if DEBUG
            .sheet(isPresented: $showsDeveloperFlags) {
                NavigationStack { FeatureFlagsDebugView() }
                    .presentedRoot()
            }
            #endif
    }

    private var actions: DirectionShellActions {
        let owner = AccountBinding(env)
        var actions = DirectionShellActions(retry: { screen in
            Task {
                guard owner.isCurrent(in: env), !env.auth.isLeaving else { return }
                await state.pullToRefresh(coordinator: screens.coordinator)
                if owner.isCurrent(in: env), screen == .health || screen == .sleepDetail {
                    await loadHealth()
                }
            }
        })
        #if DEBUG
        actions.developerFlags = { showsDeveloperFlags = true }
        #endif
        actions.claimSleepIntro = { day in
            guard owner.isCurrent(in: env), !env.auth.isLeaving, !env.auth.isDeletingAccount,
                  owner.demo || env.auth.isSignedIn else { return false }
            let store = DirectionSleepIntroStore(accountID: owner.account, isDemo: owner.demo, defaults: env.defaults)
            return store.claim(day: day, now: env.clock.now(), calendar: state.pickerDayBoundary.phoneCalendar)
        }
        // Close, Continue and the dimmed ground all settle What's new; the shell wraps this in the Reduce Motion transaction.
        actions.settle = { if $0 == .whatsNew { env.directionWhatsNew.markSeen() } }
        return actions
    }

    private var workoutStart: DirectionWorkoutStartData {
        let binding = AccountBinding(env)
        return DirectionLiveWorkoutStart(coordinator: train, locale: locale, now: env.clock.now(), calendar: state.pickerDayBoundary.phoneCalendar) {
            binding.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount && env.flags.isOn(.trainEnabled)
                && activity.minimized == nil && activity.recording == nil
        }.data
    }

    private func trainPages(_ adapter: DirectionLiveTrain, recordingAccess: DirectionRecordingAccess?,
                            recordingPill: DirectionWorkoutPill.Input?) -> DirectionTrainInput {
        let resume: (() -> Void)? = if let recordingPill {
            recordingPill.resume
        } else if train.active != nil {
            { if adapter.isCurrent { train.resume() } }
        } else { nil }
        return adapter.pages(readState: trainReads, startDay: { day in
            guard adapter.isCurrent, env.flags.isOn(.trainEnabled), !activity.isPresented, activity.minimized == nil else { return false }
            train.refreshActive()
            guard train.active == nil else { return false }
            train.start(day: day)
            return true
        }, plus: screens.plus, catalog: { query, filter, log in
            guard adapter.isCurrent else { return nil }
            let canLog = screens.myDay.isEnabled && screens.myDay.canAdd(on: adapter.reads.day)
            let sports = DirectionRecordingAccess.sports(log: log, manual: canLog, strength: env.flags.isOn(.trainEnabled),
                                                         recording: recordingAccess != nil)
            let preferences = ActivityPreferences(env: env)
            _ = activity.favoriteRevision
            let favorites = preferences.favoriteSports
            var data = DirectionLiveTrain.catalog(recents: preferences.recentSports, query: query, filter: filter,
                                                  locale: locale, sports: sports, purpose: log ? .log(favorites) : .start(favorites),
                                                  gpsSports: recordingAccess?.gpsSports ?? [])
            data.setFavorite = { id, selected in
                guard adapter.isCurrent, preferences.account == env.activities.account,
                      let sport = Sport(rawValue: id), sports.contains(sport) else { return }
                preferences.setFavorite(sport, selected: selected)
                activity.favoriteRevision += 1
            }
            return data
        }, choose: { id, log in
            guard adapter.isCurrent, !activity.isPresented, let sport = Sport(rawValue: id) else { return }
            if !log, let current = activity.minimized {
                activity.restore(current.id)
                return
            }
            if sport == .strength, !log, env.flags.isOn(.trainEnabled) {
                train.refreshActive()
                if train.active != nil {
                    train.resume()
                } else if recordingAccess != nil {
                    train.showsStart = true
                } else {
                    train.startEmpty()
                    ActivityPreferences(env: env).noteUsed(sport)
                }
            } else if !log, let recordingAccess {
                // The picker dismisses before this callback. Recheck the captured grant and any
                // workout started in the meantime, without falling through to manual logging.
                train.refreshActive()
                guard let session = DirectionLiveRecording(sport: sport, access: recordingAccess) else { return }
                withTransaction(\.disablesAnimations, recordingMotion.reduceMotion) { activity.present(session, train: train) }
            } else if log, screens.myDay.isEnabled, screens.myDay.canAdd(on: adapter.reads.day) {
                let model = screens.myDay.addActivityModel(on: adapter.reads.day)
                model.sport = sport
                let slot = activity
                let coordinator = train
                let minimizedID = slot.minimized?.id
                slot.manual = DirectionLiveActivity(model: model, env: env) { [weak slot] in
                    guard let slot else { return }
                    if let minimizedID {
                        slot.restoreAfterManual(minimizedID)
                    } else if slot.minimized == nil && slot.recording == nil {
                        await coordinator.quickStart(.auto)
                    }
                }
            }
        }, resume: resume, retry: { if adapter.isCurrent { trainRetry += 1 } })
    }

    private func healthReadKey(_ reads: DirectionLiveMeasurements, hasTracker: Bool) -> String? {
        let showsHealth = state.selectedTab == .insights || (state.selectedTab == .today && hasTracker)
        return showsHealth && reads.canRead && state.hasDataSource ? reads.key : nil
    }

    private func updateSyncLine(_ input: DirectionLiveSyncPresentation.Input? = nil, owner: AccountBinding, animated: Bool = true, importing: Bool) {
        guard owner.isCurrent(in: env), env.reads.ownsRecord, !env.auth.isLeaving, !env.auth.isDeletingAccount else { return }
        let now = env.clock.now()
        // The banner's motion is for this owner only: an account switch replaces the shell without animating it.
        var next = syncPresentation
        let announcement = if let input { next.update(input, at: now) } else { next.tick(at: now) }
        // The banner appearing or leaving moves the cards below it: one `banner` slide (§0.5) in this transaction only;
        // under Reduce Motion nothing moves (§0.5 rule 2: state.swap or nothing). A change inside a shown banner stays put.
        // The pulled page counts too: there a hidden "Updating" turning offline is a banner appearing.
        let slides = animated && [nil, pullHide].contains { page in
            let header = { (line: DirectionSyncLine?) in DirectionSyncHeader(line: line, hidesUpdatingOn: pullHide).banner(on: page) }
            return (header(next.line) == nil) != (header(syncPresentation.line) == nil)
        }
        withAnimation(slides ? DirectionMotion.bannerChange(reduceMotion: reduceMotion) : nil) { syncPresentation = next }
        guard let announcement else { return }
        if state.selectedTab == .today && importing { return }
        let text = announcement.banner == nil ? announcement.text(locale: locale, timeZone: timeZone)
            : DirectionCatchUpBanner.spokenLabel(announcement, locale: locale, timeZone: timeZone, now: now)
        #if DEBUG
        syncAnnouncementProbe?(text)
        #endif
        AccessibilityNotification.Announcement(text).post()
    }

    private func refreshAction(owner: AccountBinding, reads: DirectionLiveMeasurements, trainAdapter: DirectionLiveTrain) -> DirectionRefreshAction {
        { target, source, started in
            let diary = target == .fuel ? refresh.fuel.action() : nil
            guard target == .fuel ? diary != nil : state.hasDataSource else { return }
            await refresh.run(in: env, owner: owner, source: source, target: target, sync: {
                if target != .fuel { await screens.pullToRefresh() }
            }, read: {
                switch target {
                case .today, .recovery, .sleep, .effort:
                    _ = try? await state.dayDetail(for: reads.day)
                case .fuel:
                    await diary?()
                case .health:
                    await loadHealth(userInitiated: true)
                case .train:
                    // Train reads its own state (package C): reload exactly what the page shows.
                    await trainAdapter.load(into: trainReads, userInitiated: true)
                case .profile, .profileBody, .devices, .appleHealth:
                    try? await state.repository.refreshUser(mode: .latest, userInitiated: true)
                }
            }, started: started)
        }
    }

    private func loadHealth(userInitiated: Bool = false) async {
        let mode: ReadMode = userInitiated ? .latest : .ifStale
        async let hrv: Void? = try? state.repository.refreshTrend(.hrv, .week, mode: mode, userInitiated: userInitiated)
        async let rest: Void? = try? state.repository.refreshTrend(.rhr, .week, mode: mode, userInitiated: userInitiated)
        async let sleep: Void? = try? state.repository.refreshSleepRange(.week, mode: mode)
        _ = await (hrv, rest, sleep)
    }

    private func select(_ tab: DirectionTab) {
        let destination = tab.appTab
        // The Coming soon page is available even when the legacy Nutrition tab is hidden.
        let visible = AppTab.visible(destination, structureV2: state.structureV2, nutrition: env.showsNutritionTab)
        fuelNavigationRevision = tab == .fuel && destination != visible ? screens.router.navigationRevision : nil
        guard destination == visible else { return }
        state.selectedTab = destination
    }

    private func showProfile(_ show: Bool) {
        if show {
            state.openProfile()
        } else {
            state.showsProfile = false
            if state.selectedTab == .profile { state.selectedTab = .today }
        }
    }

    private func followBackoff(until deadline: Date?) async {
        guard let deadline else { return }
        while !Task.isCancelled {
            let wait = deadline.timeIntervalSince(env.clock.now())
            guard wait > 0 else { return }
            do { try await env.clock.sleep(for: .seconds(min(1, wait))) } catch { return }
            clockTick += 1
        }
    }
}

#if DEBUG
extension EnvironmentValues {
    /// Tests: every sync announcement the live shell posts to VoiceOver, as spoken.
    typealias DirectionSyncAnnouncementProbe = @MainActor (String) -> Void
    @Entry var directionSyncAnnouncementProbe: DirectionSyncAnnouncementProbe?
}
#endif
