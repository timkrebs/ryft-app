// The Direction prototype's root (entry.md §2.2, §2.3). It builds its store from the injected defaults and launch
// arguments, and ends with the presentation root (typeface, tint, light scheme). It shows the Debug specimen until
// slice 3, and a shake opens the controls. It handles no URLs and starts no work on a scene phase: on the process's
// first `.active` it only reads the switch again (finding S3).
#if DEBUG
import Foundation
import SwiftUI

struct DirectionRoot: View {
    private let defaults: DirectionDefaults
    private let arguments: [String]
    @State private var store: DirectionScenarioStore
    @State private var showsControls = false
    /// Bumped when the controls sheet's dismissal has ended: the shake responder claims the first responder again.
    @State private var shakeRearm = 0
    /// The switch read off on the process's first `.active`: this process started before the first unlock.
    @State private var startedBeforeUnlock: Bool
    @Environment(\.scenePhase) private var scenePhase

    /// - Parameters:
    ///   - defaults: the prototype's stored settings; `.standard` in the app, a suite of its own in a test.
    ///   - arguments: the whole argument vector as `ProcessInfo.processInfo.arguments` gives it, argv[0] (the executable)
    ///     first. `DirectionSwitch.isOn` and `DirectionLaunchOptions.parse` both skip argv[0]; a test passes an executable
    ///     path first.
    init(defaults: DirectionDefaults = .standard, arguments: [String] = ProcessInfo.processInfo.arguments) {
        self.defaults = defaults
        self.arguments = arguments
        _store = State(initialValue: DirectionScenarioStore(options: .parse(arguments), defaults: defaults))
        // A root that iOS creates again later shows what the process's first `.active` found, and never reads again.
        _startedBeforeUnlock = State(initialValue: DirectionUnlockCheck.recorded(for: defaults) == false)
    }

    var body: some View {
        content
            .onChange(of: scenePhase, initial: true) { _, phase in
                readSwitchOnFirstActive(phase)
            }
            .directionPresented(typeface: store.typeface)
    }

    @ViewBuilder private var content: some View {
        if startedBeforeUnlock {
            DirectionRelaunchNote(reason: .startedBeforeUnlock)
        } else {
            DirectionSpecimen()
                .background {
                    DirectionShakeResponder(rearm: shakeRearm) {
                        showsControls = true
                    }
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                }
                .sheet(isPresented: $showsControls, onDismiss: { shakeRearm += 1 }) {
                    DirectionControlsSheet(store: store)
                        .environment(\.directionTypeface, store.typeface)
                        .directionPresented()
                }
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
