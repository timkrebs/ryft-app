// The Direction prototype's scenarios (owner prompt → "Scenarios"), where it starts, its launch arguments and the store
// the controls sheet changes. Control state lives in memory; only a user's action writes a `direction.` key. The store
// is the Debug host's: the screens get values and closures from it (`DirectionScenarioInputs.swift`), never the store.
#if DEBUG
import Foundation
import Observation

/// The 14 scenarios of the owner prompt. The raw value is the name `-DirectionScenario` takes.
enum DirectionScenario: String, CaseIterable {
    case device
    case noDevice
    case noDeviceCheckedIn
    case loading
    case calibrating
    case offline
    case empty
    case syncError
    case pageError
    case busy
    case signedOut
    case signInError
    case announcement
    case whatsNew

    /// The state the shell renders. Signed out and the failed sign-in are the root's and the onboarding's; the
    /// announcement and What's new are the device screens with a card or a sheet on top.
    var screenState: DirectionScreenState {
        switch self {
        case .device, .signedOut, .signInError, .announcement, .whatsNew: .device
        case .noDevice: .noDevice
        case .noDeviceCheckedIn: .noDeviceCheckedIn
        case .loading: .loading
        case .calibrating: .calibrating
        case .offline: .offline
        case .empty: .empty
        case .syncError: .syncError
        case .pageError: .pageError
        case .busy: .busy
        }
    }
}

/// Where the prototype starts: the onboarding sequence or the app's tabs.
enum DirectionStart: String, CaseIterable {
    case onboarding
    case app
}

/// The prototype's launch arguments, parsed: `-DirectionScenario <name>` and `-DirectionStart onboarding|app`. A missing
/// argument, a missing value or an unknown value is nil. The first occurrence of an argument counts. Values are matched
/// exactly, as the raw values are spelled.
///
/// `parse` takes the whole argument vector as `ProcessInfo.processInfo.arguments` gives it, argv[0] (the executable)
/// first, as `DirectionSwitch.isOn` does; argv[0] is never read as an argument. A test passes an executable path first.
struct DirectionLaunchOptions: Equatable {
    static let scenarioArgument = "-DirectionScenario"
    static let startArgument = "-DirectionStart"

    var scenario: DirectionScenario?
    var start: DirectionStart?

    static func parse(_ arguments: [String]) -> DirectionLaunchOptions {
        let launch = Array(arguments.dropFirst())
        func value(_ name: String) -> String? {
            guard let index = launch.firstIndex(of: name), index + 1 < launch.count else { return nil }
            return launch[index + 1]
        }
        return DirectionLaunchOptions(scenario: value(scenarioArgument).flatMap(DirectionScenario.init(rawValue:)),
                                      start: value(startArgument).flatMap(DirectionStart.init(rawValue:)))
    }
}

/// The prototype's control state. The launch options choose the first values; the controls sheet changes them in memory.
/// It never writes in `init`.
@MainActor
@Observable
final class DirectionScenarioStore {
    var scenario: DirectionScenario {
        didSet {
            if oldValue != scenario { replaceTiming(DirectionStateTiming(clock: timing.clock)) }
        }
    }

    private(set) var timing: DirectionStateTiming
    /// Names the current timing: a screen's wait starts again when it changes.
    private(set) var timingRun = 0
    private(set) var start: DirectionStart
    var noDeviceEntry = DirectionNoDeviceFixtures.entry
    var comingSoon: Set<DirectionComingSoonArea>

    private var announcementDismissed = false
    var showsAnnouncement: Bool { scenario == .announcement && !announcementDismissed }
    var showsWhatsNew: Bool { scenario == .whatsNew }

    func dismissAnnouncement() {
        guard showsAnnouncement else { return }
        announcementDismissed = true
        scenario = .device
    }

    var usesNoDeviceFrames: Bool { scenario == .noDevice || scenario == .noDeviceCheckedIn }

    func returnFromNoDeviceEntry(saved: Bool) {
        scenario = saved ? .noDeviceCheckedIn : .noDevice
    }

    /// Where the onboarding is. A new pass gets a new `run`, so the onboarding starts at its first page again.
    var onboarding: DirectionOnboardingFlow
    let profile: DirectionProfileStore
    private(set) var resetGeneration = 0

    @ObservationIgnored private let defaults: DirectionDefaults

    init(options: DirectionLaunchOptions, defaults: DirectionDefaults, onboardingPath: [DirectionOnboardingRoute] = [],
         clock: DirectionStateClock = .live, profile: DirectionProfileStore? = nil,
         comingSoon: Set<DirectionComingSoonArea> = [.fuel, .nutrition, .plus, .ryftAge, .garmin]) {
        self.comingSoon = comingSoon
        self.profile = profile ?? DirectionProfileStore()
        timing = DirectionStateTiming(clock: clock)
        onboarding = DirectionOnboardingFlow(path: options.scenario == .signInError && onboardingPath.isEmpty ? [.account] : onboardingPath)
        self.defaults = defaults
        scenario = options.scenario ?? .device
        start = options.scenario == .signInError ? .onboarding : options.start ?? Self.firstStart(defaults)
    }

    /// The first-start rule: onboarding until `direction.onboarded` is true, then the app.
    static func firstStart(_ defaults: DirectionDefaults) -> DirectionStart {
        defaults.bool(forKey: DirectionDefaults.onboardedKey) == true ? .app : .onboarding
    }

    private func replaceTiming(_ next: DirectionStateTiming) {
        timing = next
        timingRun += 1
    }

    /// A new pass through the onboarding, at `path`.
    private func restartOnboarding(at path: [DirectionOnboardingRoute] = []) {
        onboarding = DirectionOnboardingFlow(run: onboarding.run + 1, path: path)
    }

    func selectScenario(_ selection: DirectionScenario, beforeNavigationReset: () -> Void = {}) {
        guard selection != scenario else { return }
        let resetsTabs = usesNoDeviceFrames || selection == .noDevice || selection == .noDeviceCheckedIn
        let opensToday = selection == .announcement || selection == .whatsNew
        if resetsTabs || opensToday || selection == .signInError || selection == .signedOut { beforeNavigationReset() }
        if resetsTabs || opensToday { resetGeneration += 1 }
        if opensToday { start = .app }
        if selection == .signInError {
            restartOnboarding(at: [.account])
            start = .onboarding
        }
        scenario = selection
    }

    func retryLoading(_ screen: DirectionLoadingScreen) {
        scenario = .loading
        replaceTiming(DirectionStateTiming(clock: timing.clock, loadingOnly: screen))
    }

    func signInAgain() {
        scenario = .device
        start = .app
        resetGeneration += 1
    }

    func selectStart(_ selection: DirectionStart) {
        if selection == .onboarding { restartOnboarding() }
        start = selection
    }

    func finishOnboarding() {
        guard start == .onboarding, onboarding.path.last == .allSet else { return }
        scenario = onboarding.path.contains(.noDevice) ? .noDevice : .device
        defaults.set(true, forKey: DirectionDefaults.onboardedKey)
        start = .app
    }

    /// "Reset the prototype": removes the `direction.` keys, then returns to the defaults. The launch options no longer
    /// apply.
    func reset() {
        defaults.reset()
        resetGeneration += 1
        announcementDismissed = false
        noDeviceEntry = DirectionNoDeviceFixtures.entry
        profile.settings = DirectionProfileFixtures.preferences
        scenario = .device
        selectStart(Self.firstStart(defaults))
        DirectionLog.logger("controls").info("The prototype was reset")
    }

    /// "Open the current app": the next launch opens the current app. The user closes RYFT themselves (Close now).
    func openCurrentApp() {
        defaults.set(false, forKey: DirectionDefaults.prototypeKey)
        DirectionLog.logger("controls").info("The next launch opens the current app")
    }
}
#endif
