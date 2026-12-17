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
    @Environment(\.appEnvironment) private var env
    var body: some View {
        DirectionLiveShell().modifier(DirectionLiveAge()).id(AccountBinding(env))
    }
}

private struct DirectionLiveShell: View {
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
    @State private var sheet: DirectionShellSheet?
    @State private var clockTick = 0
    @State private var effort = DirectionLiveEffort()
    @State private var workoutExport = DirectionLiveWorkoutExport()
    @State private var refresh = DirectionLiveRefresh()
    @State private var syncPresentation = DirectionLiveSyncPresentation()
    @State private var followsScoring = false
    @State private var visibleDay = DirectionLiveDayPresentation()
    @State private var fuelNavigationRevision: Int?
    @State private var closedWelcome = false
    #if DEBUG
    @State private var showsDeveloperFlags = false
    #endif

    private var inputs: DirectionLiveInputs {
        _ = clockTick
        return DirectionLiveInputs(state: state, trackers: screens.devices.trackers, online: connectivity.isOnline,
                                   sync: screens.sync, importProgress: screens.today.importRow)
    }

    var body: some View {
        let inputs = inputs
        if case .tabs(let screen) = inputs.scenario {
            ProfileAccountScope(model: screens.profile) { presentation in
                let profile = DirectionLiveProfile(state: state, screens: screens, locale: locale)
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
        let hasTracker = DirectionLiveInputs.hasTracker(screens.devices.trackers)
        let loadsCheckInOffer = reads.canRead && hasTracker && reads.checkInOfferConfigured && screens.recoveryCheckin.enabled
        let workout = hasTracker && env.recoveryCheckinEnabled ? reads.workout : nil
        let effortRead = workout.map {
            DirectionLiveEffort.WorkoutRead(workout: $0, fetchedAt: state.repository.detailFetchedAt(reads.key))
        }
        let rawLine = DirectionLiveSyncLine.current(state: state, screens: screens, online: connectivity.isOnline,
                                                    working: refresh.isRunning || followsScoring)
        // The one banner's state: the routine line merged with a real catch-up (owner, 2026-12-15).
        let bannerLine = DirectionLiveSyncLine.merge(rawLine, catchUp: inputs.content.catchUp)
        let preserve = reads.canRead && rawLine?.kind == .updating
        let health = visibleDay.resolveHealth(reads.health, key: reads.key, preserve: preserve)
        // My Focus (K1) reads the same health the Health tab shows, so the two never disagree.
        let measured = reads.pages(today: screens.today, brief: screens.coachBrief.brief, planner: screens.bedtime,
                                   recoveryCheckin: screens.recoveryCheckin, health: health, hasTracker: hasTracker)
        let day = visibleDay.resolve(measured, key: reads.key, preserve: preserve)
        let syncInput = DirectionLiveSyncPresentation.Input(line: bannerLine, key: reads.key, day: day.map(DirectionDayRevision.init))
        let measurements = DirectionMeasurements(hasTracker: hasTracker, day: day,
                                                 health: health, showsEffort: env.recoveryCheckinEnabled,
                                                 effort: effort.input(for: workout, from: reads), closeWelcome: welcomeAction(owner: owner))
        var comingSoon: Set<DirectionComingSoonArea> = [.fuel, .nutrition, .plus, .garmin]
        if age?.visibility != .available { comingSoon.insert(.ryftAge) }
        // screens.md §2.2: once per installed build after an update, on Today only, never over Profile.
        let showsWhatsNew = env.directionWhatsNew.shouldShow() && state.selectedTab == .today && !state.showsProfile
        let shellState = DirectionShellState(screen: screen, loading: .none, busySecondsRemaining: inputs.busySeconds,
                                             showsAnnouncement: false, showsWhatsNew: showsWhatsNew, generation: 0, comingSoon: comingSoon)
        let navigationRevision = screens.router.navigationRevision
        let shell = DirectionAppShell(unwired: inputs.content, state: shellState, sheet: $sheet,
                                      selection: Binding(get: {
                                          fuelNavigationRevision == navigationRevision ? .fuel : DirectionTab(appTab: state.selectedTab)
                                      }, set: select),
                                      profile: Binding(get: { state.showsProfile || state.selectedTab == .profile }, set: showProfile),
                                      actions: actions, liveProfile: profileInput, measurements: measurements)
        let content = shell
            .onChange(of: state.selectedTab) { _, _ in fuelNavigationRevision = nil }
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: reads.canRead ? syncPresentation.line : nil, now: env.clock.now))
            .environment(\.directionRefresh, refreshAction(owner: owner, reads: reads))
            .onChange(of: syncInput, initial: true) { _, input in
                visibleDay.remember(day, health: health, key: input.key)
                updateSyncLine(input, owner: owner)
            }
            .onChange(of: health) { _, health in visibleDay.rememberHealth(health, key: reads.key) }
            .task(id: syncPresentation.nextChange) {
                guard let deadline = syncPresentation.nextChange else { return }
                do { try await env.clock.sleep(for: .seconds(deadline.timeIntervalSince(env.clock.now()))) } catch { return }
                guard !Task.isCancelled else { return }
                updateSyncLine(owner: owner)
            }
            .task(id: screens.homeSync.nextStateChange) { await screens.homeSync.updateState(at: screens.homeSync.nextStateChange) }
            .task {
                for await binding in await screens.coordinator.scoringFollowUps() {
                    guard !Task.isCancelled, owner.isCurrent(in: env) else { return }
                    followsScoring = binding == owner
                }
            }
            .safeAreaInset(edge: .top) {
                if DirectionTab(appTab: state.selectedTab) == .today, state.selectedTab != .profile,
                   !state.showsProfile, screens.push.showsPrePrompt {
                    let account = AccountBinding(env)
                    DirectionLiveNotifications(push: screens.push, isCurrent: {
                        account.isCurrent(in: env) && !env.auth.isLeaving
                    }, firstRun: false)
                        .id(account)
                        .padding(.horizontal, DirectionSpacing.cardPadding)
                }
            }
            .onAppear { DirectionAppIconPicker.system.refresh() }
            .task(id: dayBoundary.scheduleRevision) { await dayBoundary.followWhileVisible() }
            .task(id: reads.canRead && state.hasDataSource && (hasTracker || state.selectedTab == .insights) ? reads.key : nil) {
                guard reads.canRead, state.hasDataSource, hasTracker || state.selectedTab == .insights else { return }
                _ = try? await state.dayDetail(for: reads.day)
            }
            .task(id: healthReadKey(reads, hasTracker: hasTracker)) {
                guard healthReadKey(reads, hasTracker: hasTracker) != nil else { return }
                await loadHealth()
            }
            .onChange(of: effortRead, initial: true) { _, read in
                effort.seed(read?.workout, from: reads, fetchedAt: read?.fetchedAt)
            }
            .task(id: inputs.retryAt) { await followBackoff(until: inputs.retryAt) }
            .onChange(of: train.live != nil) { _, presenting in
                if presenting { sheet = nil }
            }
        return appPresentations(content)
            .coachBriefLoad(screens.coachBrief, state: state, active: hasTracker && state.selectedTab == .today)
            .task(id: loadsCheckInOffer ? screens.recoveryCheckin.today : nil) {
                guard loadsCheckInOffer else { return }
                await screens.recoveryCheckin.load()
            }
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
                StartWorkoutSheet().hydrationScanSurface().presentedRoot()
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
        }, startWorkout: {
            if train.active != nil { train.resume() } else { train.showsStart = true }
        })
        #if DEBUG
        actions.developerFlags = { showsDeveloperFlags = true }
        #endif
        // Close, Continue and the dimmed ground all settle What's new; the shell wraps this in the Reduce Motion transaction.
        actions.settle = { if $0 == .whatsNew { env.directionWhatsNew.markSeen() } }
        return actions
    }

    private func healthReadKey(_ reads: DirectionLiveMeasurements, hasTracker: Bool) -> String? {
        let showsHealth = state.selectedTab == .insights || (state.selectedTab == .today && hasTracker)
        return showsHealth && reads.canRead && state.hasDataSource ? reads.key : nil
    }

    private func updateSyncLine(_ input: DirectionLiveSyncPresentation.Input? = nil, owner: AccountBinding) {
        guard owner.isCurrent(in: env), env.reads.ownsRecord, !env.auth.isLeaving, !env.auth.isDeletingAccount else { return }
        let now = env.clock.now()
        let announcement = if let input { syncPresentation.update(input, at: now) } else { syncPresentation.tick(at: now) }
        guard let announcement else { return }
        let text = announcement.banner == nil ? announcement.text(locale: locale, timeZone: timeZone)
            : DirectionCatchUpBanner.spokenLabel(announcement, locale: locale, timeZone: timeZone, now: now)
        AccessibilityNotification.Announcement(text).post()
    }

    private func refreshAction(owner: AccountBinding, reads: DirectionLiveMeasurements) -> DirectionRefreshAction {
        { target, started in
            guard state.hasDataSource else { return }
            await refresh.run(in: env, owner: owner, sync: { await screens.pullToRefresh() }, read: {
                switch target {
                case .today, .recovery, .sleep, .effort:
                    _ = try? await state.dayDetail(for: reads.day)
                case .health:
                    await loadHealth(userInitiated: true)
                case .train:
                    await screens.library.refresh(userInitiated: true)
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
