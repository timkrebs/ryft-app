// The inputs of the Direction app shell: every screen's values, the state it renders, and what its actions do. The
// shell and the screens take only these; a producer builds them (the Debug scenarios today, the live app in F2). Each keeps
// an explicit init, since other files build it (ci-quality trap 12: memberwise inits differ across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import SwiftUI

/// Every screen's values.
struct DirectionAppData {
    let today: DirectionTodayData
    let train: DirectionTrainData
    let fuel: DirectionFuelData
    let health: DirectionHealthData
    let quickAdd: DirectionQuickAddData
    let recovery: DirectionRecoveryData
    let sleep: DirectionSleepDetailData
    let load: DirectionLoadData
    let age: DirectionAgeData
    let nutrition: DirectionNutritionData
    let muscles: DirectionMuscleData
    let activities: DirectionActivityData
    let effort: DirectionEffortData
    let noDevice: DirectionNoDeviceData
    let profile: DirectionProfileData
    let states: DirectionStateData

    init(today: DirectionTodayData, train: DirectionTrainData, fuel: DirectionFuelData, health: DirectionHealthData,
         quickAdd: DirectionQuickAddData, recovery: DirectionRecoveryData, sleep: DirectionSleepDetailData, load: DirectionLoadData,
         age: DirectionAgeData, nutrition: DirectionNutritionData, muscles: DirectionMuscleData, activities: DirectionActivityData,
         effort: DirectionEffortData, noDevice: DirectionNoDeviceData, profile: DirectionProfileData, states: DirectionStateData) {
        self.today = today
        self.train = train
        self.fuel = fuel
        self.health = health
        self.quickAdd = quickAdd
        self.recovery = recovery
        self.sleep = sleep
        self.load = load
        self.age = age
        self.nutrition = nutrition
        self.muscles = muscles
        self.activities = activities
        self.effort = effort
        self.noDevice = noDevice
        self.profile = profile
        self.states = states
    }
}

/// The values a pushed or presented page needs, with the two things a page edits: the profile's preferences and a
/// no-device entry.
struct DirectionContent {
    let data: DirectionAppData
    let profile: DirectionProfileInput
    let entry: Binding<DirectionNoDeviceEntry>

    init(data: DirectionAppData, profile: DirectionProfileInput, entry: Binding<DirectionNoDeviceEntry>) {
        self.data = data
        self.profile = profile
        self.entry = entry
    }
}

/// The state the shell renders.
struct DirectionShellState {
    let screen: DirectionScreenState
    let loading: DirectionLoading
    /// The seconds left before a busy wait tries again.
    let busySecondsRemaining: Int
    let showsAnnouncement: Bool
    let showsWhatsNew: Bool
    let comingSoon: Set<DirectionComingSoonArea>
    /// A new value starts the tabs again at their roots.
    let generation: Int

    init(screen: DirectionScreenState, loading: DirectionLoading, busySecondsRemaining: Int, showsAnnouncement: Bool, showsWhatsNew: Bool,
         generation: Int, comingSoon: Set<DirectionComingSoonArea> = []) {
        self.screen = screen
        self.loading = loading
        self.busySecondsRemaining = busySecondsRemaining
        self.showsAnnouncement = showsAnnouncement
        self.showsWhatsNew = showsWhatsNew
        self.generation = generation
        self.comingSoon = comingSoon
    }
}

enum DirectionShellSettlement {
    case state, whatsNew
}

/// What the shell's actions do. The defaults do nothing.
struct DirectionShellActions {
    /// Load a screen again (Try again, Sync now, an error's retry).
    var retry: (DirectionLoadingScreen) -> Void
    /// Wait out a busy answer, then try again.
    var countDown: () async -> Void
    /// The person left a state's screen (an empty journal, an error, the What's new sheet): show the plain screens.
    var settle: (DirectionShellSettlement) -> Void
    /// Today was opened again after the morning without a device: show the checked-in Today.
    var checkIn: () -> Void
    /// A no-device entry closed; `true` when it was saved.
    var finishEntry: (Bool) -> Void
    var dismissAnnouncement: () -> Void
    var claimSleepIntro: (Date) -> Bool
    var logOut: () -> Void
    var startWorkout: (() -> Void)?
    var developerFlags: (() -> Void)?

    init(retry: @escaping (DirectionLoadingScreen) -> Void = { _ in }, countDown: @escaping () async -> Void = {},
         settle: @escaping (DirectionShellSettlement) -> Void = { _ in }, checkIn: @escaping () -> Void = {},
         finishEntry: @escaping (Bool) -> Void = { _ in },
         dismissAnnouncement: @escaping () -> Void = {}, logOut: @escaping () -> Void = {},
         startWorkout: (() -> Void)? = nil, developerFlags: (() -> Void)? = nil,
         claimSleepIntro: @escaping (Date) -> Bool = { _ in false }) {
        self.retry = retry
        self.countDown = countDown
        self.settle = settle
        self.checkIn = checkIn
        self.finishEntry = finishEntry
        self.dismissAnnouncement = dismissAnnouncement
        self.claimSleepIntro = claimSleepIntro
        self.logOut = logOut
        self.startWorkout = startWorkout
        self.developerFlags = developerFlags
    }
}

/// A host's own controls, opened by a shake (the Debug prototype's scenario sheet). The view layer draws the host's
/// shake detector behind each presented hierarchy and presents the host's sheet; with no host (Release, previews)
/// there's neither.
struct DirectionHostControls {
    /// The detector: `rearm` changes when a sheet closed, so the detector listens again; `open` presents the sheet.
    let detector: (_ rearm: Int, _ open: @escaping () -> Void) -> AnyView
    /// What the sheet shows.
    let content: () -> AnyView

    init(detector: @escaping (_ rearm: Int, _ open: @escaping () -> Void) -> AnyView, content: @escaping () -> AnyView) {
        self.detector = detector
        self.content = content
    }
}

private enum DirectionHostControlsKey: EnvironmentKey {
    static let defaultValue: DirectionHostControls? = nil
}

extension EnvironmentValues {
    var directionHostControls: DirectionHostControls? {
        get { self[DirectionHostControlsKey.self] }
        set { self[DirectionHostControlsKey.self] = newValue }
    }
}

/// Each presented hierarchy owns its controls sheet and listens for the shake again when that sheet closes.
struct DirectionHostControlsModifier: ViewModifier {
    @Environment(\.directionHostControls) private var controls
    @State private var showsControls = false
    @State private var rearm = 0

    func body(content: Content) -> some View {
        if let controls {
            content
                .background {
                    controls.detector(rearm) { showsControls = true }
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
                .sheet(isPresented: $showsControls, onDismiss: { rearm += 1 }) {
                    controls.content()
                        .environment(\.directionHostControls, controls)
                        .directionPresented()
                }
        } else {
            content
        }
    }
}

// swiftlint:enable unneeded_synthesized_initializer
