// The Debug fixture root hands the screens their scenario inputs and installs the shake controls.
#if DEBUG
import SwiftUI

struct DirectionRoot: View {
    @Environment(\.directionLaunchCovered) private var covered
    private let launch: DirectionLaunchSequence
    private let launchClock: DirectionStateClock
    @State private var store: DirectionScenarioStore
    @State private var onboarding: DirectionOnboardingFlow
    @State private var sheet: DirectionShellSheet?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The app window owns the reveal. Its fixture starts with the prototype overlay already finished.
    init() {
        let store = DirectionScenarioStore(options: .parse(ProcessInfo.processInfo.arguments),
                                           profile: DirectionProfileStore(iconClient: DirectionSystemAppIcons()))
        self.init(store: store)
    }

    /// The argument vector includes the executable first. Previews and captures can open the quick sheet directly.
    init(arguments: [String], showsQuickAdd: Bool = false, onboardingPath: [DirectionOnboardingRoute] = []) {
        let store = DirectionScenarioStore(options: .parse(arguments), clock: DirectionStateClock.launch)
        self.init(store: store, showsQuickAdd: showsQuickAdd, onboardingPath: onboardingPath)
    }

    init(store: DirectionScenarioStore, showsQuickAdd: Bool = false,
         launch: DirectionLaunchSequence? = nil, launchClock: DirectionStateClock = .launch,
         onboardingPath: [DirectionOnboardingRoute] = []) {
        self.launch = launch ?? DirectionLaunchSequence(still: .finished)
        self.launchClock = launchClock
        _sheet = State(initialValue: showsQuickAdd ? .quickAdd : nil)
        _store = State(initialValue: store)
        _onboarding = State(initialValue: .init(path: store.scenario == .signInError ? [.account] : onboardingPath))
    }

    var body: some View {
        content
            .environment(\.directionHostControls, .debug(store: store))
            .directionPresented()
    }

    @ViewBuilder private var content: some View {
        ZStack {
            if ProcessInfo.processInfo.arguments.contains("-SummitPreview") {
                SummitStudio()
            } else if store.scenario == .signedOut {
                DirectionSignedOut(requestID: DirectionStateFixtures.requestID, signIn: store.signInAgain)
                    .modifier(DirectionHostControlsModifier())
            } else if store.start == .onboarding || store.scenario == .signInError {
                DirectionOnboarding(data: DirectionOnboardingFixtures.data, flow: $onboarding, signInFailed: store.scenario == .signInError,
                                    actions: .init(finish: store.signInAgain))
                    .environment(\.directionLaunchCovered, covered || launch.phase != .finished)
                    .environment(\.directionComingSoon, store.comingSoon)
                    .transition(.opacity)
            } else {
                DirectionAppShell(content: store.content(), state: store.shellState, sheet: $sheet,
                                  launchFinished: !covered && launch.phase == .finished,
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
        .onChange(of: store.resetGeneration) { _, run in
            onboarding = .init(run: run, path: store.scenario == .signInError ? [.account] : [])
        }
    }

}

#Preview("Direction root") {
    DirectionRoot(arguments: ["RYFT"])
}
#endif
