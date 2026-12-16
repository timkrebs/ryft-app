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
        DirectionLiveShell().id(AccountBinding(env))
    }
}

private struct DirectionLiveShell: View {
    @Environment(\.appEnvironment) private var env
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(TrainCoordinator.self) private var train
    @Environment(ConnectivityMonitor.self) private var connectivity
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @State private var sheet: DirectionShellSheet?
    @State private var clockTick = 0
    @State private var effort = DirectionLiveEffort()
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
                                          developerFlags: actions.developerFlags, openHealth: { HealthLinks.open(with: openURL) })
                return tabs(inputs, screen: screen, profileInput: input)
            }
        }
    }

    private func tabs(_ inputs: DirectionLiveInputs, screen: DirectionScreenState, profileInput: DirectionProfileInput) -> some View {
        let dayBoundary = state.pickerDayBoundary
        let reads = DirectionLiveMeasurements(state: state, day: inputs.content.day, calendar: inputs.content.calendar, locale: locale)
        let hasTracker = DirectionLiveInputs.hasTracker(screens.devices.trackers)
        let workout = hasTracker && env.recoveryCheckinEnabled ? reads.workout : nil
        let effortRead = workout.map {
            DirectionLiveEffort.WorkoutRead(workout: $0, fetchedAt: state.repository.detailFetchedAt(reads.key))
        }
        let health = reads.health
        let day = reads.pages(today: screens.today, brief: screens.coachBrief.brief, planner: screens.bedtime,
                              recoveryCheckin: screens.recoveryCheckin, health: health)
        let measurements = DirectionMeasurements(hasTracker: hasTracker, day: day,
                                                 health: health, showsEffort: env.recoveryCheckinEnabled,
                                                 effort: effort.input(for: workout, from: reads))
        let shellState = DirectionShellState(screen: screen, loading: .none, busySecondsRemaining: inputs.busySeconds,
                                             showsAnnouncement: false, showsWhatsNew: false, generation: 0,
                                             comingSoon: [.fuel, .nutrition, .plus, .ryftAge, .garmin])
        let shell = DirectionAppShell(unwired: inputs.content, state: shellState, sheet: $sheet,
                                      selection: Binding(get: { DirectionTab(appTab: state.selectedTab) }, set: select),
                                      profile: Binding(get: { state.showsProfile || state.selectedTab == .profile }, set: showProfile),
                                      actions: actions, liveProfile: profileInput, measurements: measurements)
        let content = shell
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
        return actions
    }

    private func healthReadKey(_ reads: DirectionLiveMeasurements, hasTracker: Bool) -> String? {
        let showsHealth = state.selectedTab == .insights || (state.selectedTab == .today && hasTracker)
        return showsHealth && reads.canRead && state.hasDataSource ? reads.key : nil
    }

    private func loadHealth() async {
        async let hrv = state.trend(.hrv, range: .week)
        async let rest = state.trend(.rhr, range: .week)
        async let sleep = state.sleepRange(.week)
        _ = await (hrv, rest, sleep)
    }

    private func select(_ tab: DirectionTab) {
        let destination = tab.appTab
        // The current app's feature visibility still owns selection, including the hidden Nutrition tab.
        guard AppTab.visible(destination, structureV2: state.structureV2, nutrition: env.showsNutritionTab) == destination else { return }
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
