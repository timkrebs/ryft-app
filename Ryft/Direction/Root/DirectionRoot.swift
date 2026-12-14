// The Direction prototype's root (entry.md §2.2, §2.3). It builds its store from the injected defaults and launch
// arguments, hands the screens their inputs from it, and ends with the presentation root (tint, light scheme). A shake
// opens the controls. The first active scene phase only reads the switch again (finding S3).
#if DEBUG
import Foundation
import SwiftUI

struct DirectionRoot: View {
    private let defaults: DirectionDefaults
    private let launch: DirectionLaunchSequence
    private let launchClock: DirectionStateClock
    private let arguments: [String]
    @State private var store: DirectionScenarioStore
    @State private var sheet: DirectionShellSheet?
    /// The switch read off on the process's first `.active`: this process started before the first unlock.
    @State private var startedBeforeUnlock: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    /// The app window owns the system icon client and the process-wide cold launch.
    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let store = DirectionScenarioStore(options: .parse(arguments), defaults: .standard,
                                           profile: DirectionProfileStore(iconClient: DirectionSystemAppIcons()))
        self.init(defaults: .standard, arguments: arguments, store: store, launch: .process)
    }

    /// - Parameters:
    ///   - defaults: the prototype's stored settings; `.standard` in the app, a suite of its own in a test.
    ///   - arguments: the whole argument vector as `ProcessInfo.processInfo.arguments` gives it, argv[0] (the executable)
    ///     first. `DirectionSwitch.isOn` and `DirectionLaunchOptions.parse` both skip argv[0]; a test passes an executable
    ///     path first.
    ///   - showsQuickAdd: opens the sheet on first appearance for previews and captures.
    init(defaults: DirectionDefaults = .standard, arguments: [String], showsQuickAdd: Bool = false,
         onboardingPath: [DirectionOnboardingRoute] = []) {
        let store = DirectionScenarioStore(options: .parse(arguments), defaults: defaults, onboardingPath: onboardingPath, clock: DirectionStateClock.launch)
        self.init(defaults: defaults, arguments: arguments, store: store, showsQuickAdd: showsQuickAdd)
    }

    init(defaults: DirectionDefaults, arguments: [String], store: DirectionScenarioStore, showsQuickAdd: Bool = false,
         launch: DirectionLaunchSequence? = nil, launchClock: DirectionStateClock = .launch) {
        self.launch = launch ?? DirectionLaunchSequence(still: .finished)
        self.launchClock = launchClock
        self.defaults = defaults
        self.arguments = arguments
        _sheet = State(initialValue: showsQuickAdd ? .quickAdd : nil)
        _store = State(initialValue: store)
        // A root that iOS creates again later shows what the process's first `.active` found, and never reads again.
        _startedBeforeUnlock = State(initialValue: DirectionUnlockCheck.recorded(for: defaults) == false)
    }

    var body: some View {
        content
            .environment(\.directionHostControls, .debug(store: store))
            .onChange(of: scenePhase, initial: true) { _, phase in
                readSwitchOnFirstActive(phase)
            }
            .directionPresented()
    }

    @ViewBuilder private var content: some View {
        if startedBeforeUnlock {
            DirectionRelaunchNote(reason: .startedBeforeUnlock)
        } else {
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

    /// Before the first unlock a stored `direction.prototype = false` reads as absent, so the launcher may have chosen the
    /// prototype. Once the scene is active the iPhone is unlocked and the switch reads true. Reads only; writes nothing.
    private func readSwitchOnFirstActive(_ phase: ScenePhase) {
        guard phase == .active else { return }
        let on = DirectionUnlockCheck.switchWhenFirstActive(arguments: arguments, defaults: defaults)
        if !on, !startedBeforeUnlock {
            startedBeforeUnlock = true
            DirectionLog.logger("root").notice("The switch reads off once active: started before the first unlock")
        }
    }
}

/// The switch as read on the first `.active`, once per process for each defaults store. A scene that reconnects later
/// (the root created again) gets the first answer, so "Open the current app" without closing never turns into the
/// "started before unlock" note. The app has one store (`.standard`); each test brings its own, so tests stay apart.
@MainActor
enum DirectionUnlockCheck {
    /// Each entry keeps its store alive, so a store freed by a test can't hand its identity to a new one.
    private static var readings: [(defaults: DirectionDefaults, on: Bool)] = []

    /// The first reading for this store, or nil before the first `.active`.
    static func recorded(for defaults: DirectionDefaults) -> Bool? {
        readings.first { $0.defaults.storeIdentity == defaults.storeIdentity }?.on
    }

    /// Reads the switch the first time for this store, and returns that first reading ever after.
    static func switchWhenFirstActive(arguments: [String], defaults: DirectionDefaults) -> Bool {
        if let reading = recorded(for: defaults) {
            return reading
        }
        let reading = DirectionSwitch.isOn(arguments: arguments, defaults: defaults)
        readings.append((defaults, reading))
        return reading
    }
}

#Preview("Direction root") {
    DirectionRoot(arguments: ["RYFT"])
}
#endif
