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
    @State private var trainReads = DirectionLiveTrainReads()
    @State private var trainRetry = 0
    @State private var activity: AddActivityModel?
    @State private var checkInHistory: [RecoveryCheckin] = []
    #if DEBUG
    @State private var showsDeveloperFlags = false
    #endif

    private struct TrainLoadID: Equatable {
        let read: String
        let retry: Int
    }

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
        let day = reads.pages(today: screens.today, brief: screens.coachBrief.brief, planner: screens.bedtime,
                              recoveryCheckin: screens.recoveryCheckin)
        let owner = AccountBinding(env)
        let entries = DirectionLiveNoDevice(state: state, checkIn: screens.recoveryCheckin, planner: screens.bedtime, locale: locale)
        let journal = DirectionLiveJournal(store: screens.journal, notifications: screens.profileNotifications)
        let noDevice = hasTracker ? nil : entries.readings(day: inputs.content.day, calendar: inputs.content.calendar, history: checkInHistory)
        let noNightData = reads.canRead && screens.today.content(recovery: nil).noNightData
        let measurements = DirectionMeasurements(hasTracker: hasTracker, day: day,
                                                 health: reads.health, showsEffort: env.recoveryCheckinEnabled,
                                                 effort: effort.input(for: workout, from: reads),
                                                 noDevice: noDevice, noNightData: noNightData, entryPage: { route in
            guard owner.isCurrent(in: env), entries.canRead else { return nil }
            switch route {
            case .morningCheckIn: return AnyView(entries.checkInPage(owner: owner))
            case .addSleep: return AnyView(entries.sleepPage(day: inputs.content.day, owner: owner))
            case .journal: return AnyView(DirectionLiveJournalPage(adapter: journal, isCurrentAccount: { journal.isCurrent(owner) }))
            default: return nil
            }
        })
        let trainAdapter = DirectionLiveTrain(reads: reads, strain: screens.strain, library: train.library)
        let picker = trainPages(trainAdapter, opensEffort: measurements.effort != nil)
        let trainLoad = trainAdapter.isCurrent && state.selectedTab == .strain ? TrainLoadID(read: trainAdapter.id, retry: trainRetry) : nil
        let pending: Set<DirectionLoadingScreen> = picker.status == .loading ? [.train, .trainLoad] : []
        let loading = DirectionLoading(run: 0, pending: pending, animatesPlaceholders: !pending.isEmpty, repeatsShimmer: true)
        let shellState = DirectionShellState(screen: screen, loading: loading, busySecondsRemaining: inputs.busySeconds,
                                             showsAnnouncement: false, showsWhatsNew: false, generation: 0,
                                             comingSoon: [.fuel, .nutrition, .plus, .ryftAge, .garmin])
        let shell = DirectionAppShell(unwired: inputs.content, state: shellState, sheet: $sheet,
                                      selection: Binding(get: { DirectionTab(appTab: state.selectedTab) }, set: select),
                                      profile: Binding(get: { state.showsProfile || state.selectedTab == .profile }, set: showProfile),
                                      actions: actions, liveProfile: profileInput, measurements: measurements, train: picker,
                                      workoutStart: env.flags.isOn(.trainEnabled) ? workoutStart : nil)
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
            .task(id: !hasTracker && entries.canRead && connectivity.isOnline && env.recoveryCheckinEnabled ? reads.key : nil) {
                guard !hasTracker, entries.canRead, owner.isCurrent(in: env) else { return }
                await screens.recoveryCheckin.load()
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
                if let history = try? await screens.recoveryCheckin.history(), owner.isCurrent(in: env), entries.canRead, !Task.isCancelled {
                    checkInHistory = history
                }
            }
            .task(id: trainLoad) {
                guard let trainLoad else { return }
                await trainAdapter.load(into: trainReads, userInitiated: trainLoad.retry != 0 && picker.status == .failed)
            }
            .task(id: state.selectedTab == .insights && reads.canRead && state.hasDataSource ? reads.key : nil) {
                guard state.selectedTab == .insights, reads.canRead, state.hasDataSource else { return }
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
                DirectionWorkoutStart(data: workoutStart, close: { train.showsStart = false })
                    .directionPresented().presentedRoot()
            }
            .sheet(item: $activity) { model in
                AddActivitySheet(model: model).presentedRoot()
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
        return actions
    }

    private var workoutStart: DirectionWorkoutStartData {
        let binding = AccountBinding(env)
        return DirectionLiveWorkoutStart(coordinator: train, locale: locale, now: env.clock.now(), calendar: state.pickerDayBoundary.phoneCalendar) {
            binding.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount && env.flags.isOn(.trainEnabled)
        }.data
    }

    private func trainPages(_ adapter: DirectionLiveTrain, opensEffort: Bool) -> DirectionTrainInput {
        let resume: (() -> Void)? = if train.active != nil {
            { if adapter.isCurrent { train.resume() } }
        } else { nil }
        return adapter.pages(readState: trainReads, opensEffort: opensEffort, catalog: { query, filter, log in
            guard adapter.isCurrent else { return nil }
            let canLog = screens.myDay.isEnabled && screens.myDay.canAdd(on: adapter.reads.day)
            let canStart = !log && env.flags.isOn(.trainEnabled)
            let sports = canLog ? Sport.allCases : canStart ? [.strength] : []
            return DirectionLiveTrain.catalog(recents: ActivityPreferences(env: env).recentSports, query: query, filter: filter,
                                              locale: locale, sports: sports)
        }, choose: { id, log in
            guard adapter.isCurrent, let sport = Sport(rawValue: id) else { return }
            if sport == .strength, !log, env.flags.isOn(.trainEnabled) {
                train.refreshActive()
                if train.active != nil {
                    train.resume()
                } else {
                    train.startEmpty()
                    ActivityPreferences(env: env).noteUsed(sport)
                }
            } else if screens.myDay.isEnabled, screens.myDay.canAdd(on: adapter.reads.day) {
                let model = screens.myDay.addActivityModel(on: adapter.reads.day)
                model.sport = sport
                activity = model
            }
        }, resume: resume, retry: { if adapter.isCurrent { trainRetry += 1 } })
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
