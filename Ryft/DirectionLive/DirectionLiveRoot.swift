import SwiftUI

/// The live Direction shell and the existing authentication, consent and workout presentations.
struct DirectionLiveRoot: View {
    @Environment(AuthService.self) private var auth
    @State private var showsWelcome = false

    var body: some View {
        AppRootContent(usesProfileSheet: false) {
            let requestID = APIStatus.shared.failures.first { $0.status == 401 }?.requestID
            DirectionSignedOut(requestID: requestID, usesWelcome: true, notice: auth.signOutNotice) {
                showsWelcome = true
            }
            .sheet(isPresented: $showsWelcome) {
                WelcomeView()
                    .presentationBackground(Theme.background)
                    .presentedRoot()
            }
        } tabs: {
            DirectionLiveTabs()
        }
        .onChange(of: auth.state) { _, _ in showsWelcome = false }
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
    @State private var sheet: DirectionShellSheet?
    @State private var clockTick = 0
    #if DEBUG
    @State private var showsDeveloperFlags = false
    #endif

    private var inputs: DirectionLiveInputs {
        _ = clockTick
        return DirectionLiveInputs(state: state, trackers: screens.devices.trackers, online: connectivity.isOnline)
    }

    var body: some View {
        let inputs = inputs
        if case .tabs(let screen) = inputs.scenario {
            tabs(inputs, screen: screen)
        }
    }

    private func tabs(_ inputs: DirectionLiveInputs, screen: DirectionScreenState) -> some View {
        let dayBoundary = state.pickerDayBoundary
        let shellState = DirectionShellState(screen: screen, loading: .none, busySecondsRemaining: inputs.busySeconds,
                                             showsAnnouncement: false, showsWhatsNew: false, generation: 0,
                                             comingSoon: [.fuel, .nutrition, .plus, .ryftAge, .garmin])
        let shell = DirectionAppShell(unwired: inputs.content, state: shellState, sheet: $sheet,
                                      selection: Binding(get: { DirectionTab(appTab: state.selectedTab) }, set: select),
                                      profile: Binding(get: { state.showsProfile || state.selectedTab == .profile }, set: showProfile),
                                      actions: actions)
        return shell
            .safeAreaInset(edge: .top) {
                if DirectionTab(appTab: state.selectedTab) == .today, state.selectedTab != .profile,
                   !state.showsProfile, screens.push.showsPrePrompt {
                    NotificationPrimer(style: .card, push: screens.push)
                        .padding(.horizontal, DirectionSpacing.cardPadding)
                }
            }
            .task(id: dayBoundary.scheduleRevision) { await dayBoundary.followWhileVisible() }
            .task(id: inputs.retryAt) { await followBackoff(until: inputs.retryAt) }
            .onChange(of: train.live != nil) { _, presenting in
                if presenting { sheet = nil }
            }
            .sheet(isPresented: Bindable(train).showsStart) {
                StartWorkoutSheet().hydrationScanSurface().presentedRoot()
            }
            #if DEBUG
            .sheet(isPresented: $showsDeveloperFlags) {
                NavigationStack { FeatureFlagsDebugView() }
                    .presentedRoot()
            }
            #endif
    }

    private var actions: DirectionShellActions {
        var actions = DirectionShellActions(retry: { _ in
            Task { await state.pullToRefresh(coordinator: screens.coordinator) }
        }, logOut: {
            Task { await env.auth.signOut() }
        }, startWorkout: {
            if train.active != nil { train.resume() } else { train.showsStart = true }
        })
        #if DEBUG
        actions.developerFlags = { showsDeveloperFlags = true }
        #endif
        return actions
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
