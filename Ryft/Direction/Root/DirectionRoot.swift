// The Debug fixture root hands the screens their scenario inputs and installs the shake controls.
#if DEBUG
import SwiftUI

struct DirectionRoot: View {
    private let launch: DirectionLaunchSequence
    private let launchClock: DirectionStateClock
    @State private var store: DirectionScenarioStore
    @State private var sheet: DirectionShellSheet?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// A fixture launch from the app window owns the system icon client and the process-wide cold launch.
    init() {
        let store = DirectionScenarioStore(options: .parse(ProcessInfo.processInfo.arguments),
                                           profile: DirectionProfileStore(iconClient: DirectionSystemAppIcons()))
        self.init(store: store, launch: .process)
    }

    /// The argument vector includes the executable first. Previews and captures can open the quick sheet directly.
    init(arguments: [String], showsQuickAdd: Bool = false, onboardingPath: [DirectionOnboardingRoute] = []) {
        let store = DirectionScenarioStore(options: .parse(arguments), onboardingPath: onboardingPath, clock: DirectionStateClock.launch)
        self.init(store: store, showsQuickAdd: showsQuickAdd)
    }

    init(store: DirectionScenarioStore, showsQuickAdd: Bool = false,
         launch: DirectionLaunchSequence? = nil, launchClock: DirectionStateClock = .launch) {
        self.launch = launch ?? DirectionLaunchSequence(still: .finished)
        self.launchClock = launchClock
        _sheet = State(initialValue: showsQuickAdd ? .quickAdd : nil)
        _store = State(initialValue: store)
    }

    var body: some View {
        content
            .environment(\.directionHostControls, .debug(store: store))
            .directionPresented()
    }

    @ViewBuilder private var content: some View {
        ZStack {
            if store.scenario == .signedOut {
                DirectionSignedOut(requestID: DirectionStateFixtures.requestID, signIn: store.signInAgain)
                    .modifier(DirectionHostControlsModifier())
            } else if store.start == .onboarding {
                DirectionOnboarding(data: DirectionOnboardingFixtures.data, flow: store.onboardingFlow,
                                    signInFailed: store.scenario == .signInError, actions: store.onboardingActions())
                    .environment(\.directionComingSoon, store.comingSoon)
                    .transition(.opacity)
            } else {
                DirectionAppShell(content: store.content(), state: store.shellState, sheet: $sheet, launchFinished: launch.phase == .finished,
                                  actions: store.shellActions())
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut, value: store.start)
        .allowsHitTesting(launch.phase == .finished)
        .accessibilityHidden(true, isEnabled: launch.phase != .finished)
        .overlayPreferenceValue(DirectionQuickAddAnchor.self) { target in
            DirectionLaunchOverlay(sequence: launch, clock: launchClock, target: store.start == .app ? target : nil)
        }
        .onChange(of: store.start) { sheet = nil }
    }

}

#Preview("Direction root") {
    DirectionRoot(arguments: ["RYFT"])
}
#endif
