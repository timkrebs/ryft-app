// The Direction prototype's scenarios (owner prompt → "Scenarios"), where it starts, its launch arguments and the store
// the controls sheet changes. Control state lives in memory; only a user's action writes a `direction.` key.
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
}

/// Where the prototype starts: the onboarding sequence or the app's tabs.
enum DirectionStart: String, CaseIterable {
    case onboarding
    case app
}

/// The prototype's launch arguments, parsed: `-DirectionScenario <name>`, `-DirectionStart onboarding|app` and
/// `-DirectionFont system|inter`. A missing argument, a missing value or an unknown value is nil. The first occurrence of
/// an argument counts. Values are matched exactly, as the raw values are spelled.
///
/// `parse` takes the whole argument vector as `ProcessInfo.processInfo.arguments` gives it, argv[0] (the executable)
/// first, as `DirectionSwitch.isOn` does; argv[0] is never read as an argument. A test passes an executable path first.
struct DirectionLaunchOptions: Equatable {
    static let scenarioArgument = "-DirectionScenario"
    static let startArgument = "-DirectionStart"
    static let fontArgument = "-DirectionFont"

    var scenario: DirectionScenario?
    var start: DirectionStart?
    var typeface: DirectionTypeface?

    static func parse(_ arguments: [String]) -> DirectionLaunchOptions {
        let launch = Array(arguments.dropFirst())
        func value(_ name: String) -> String? {
            guard let index = launch.firstIndex(of: name), index + 1 < launch.count else { return nil }
            return launch[index + 1]
        }
        return DirectionLaunchOptions(scenario: value(scenarioArgument).flatMap(DirectionScenario.init(rawValue:)),
                                      start: value(startArgument).flatMap(DirectionStart.init(rawValue:)),
                                      typeface: value(fontArgument).flatMap(DirectionTypeface.init(rawValue:)))
    }
}

/// The prototype's control state. The launch options choose the first values; the controls sheet changes them in memory.
/// It never writes in `init`.
@MainActor
@Observable
final class DirectionScenarioStore {
    var scenario: DirectionScenario {
        didSet {
            if oldValue != scenario { timing = DirectionStateTiming(clock: timing.clock) }
        }
    }

    private(set) var timing: DirectionStateTiming
    private(set) var start: DirectionStart
    var typeface: DirectionTypeface
    var noDeviceEntry = DirectionNoDeviceEntry()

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

    private(set) var onboarding: DirectionOnboardingState
    let profile: DirectionProfileStore
    private(set) var resetGeneration = 0

    @ObservationIgnored private let defaults: DirectionDefaults

    init(options: DirectionLaunchOptions, defaults: DirectionDefaults, onboardingPath: [DirectionOnboardingRoute] = [],
         clock: DirectionStateClock = .live, profile: DirectionProfileStore? = nil) {
        self.profile = profile ?? DirectionProfileStore()
        timing = DirectionStateTiming(clock: clock)
        onboarding = DirectionOnboardingState(path: options.scenario == .signInError && onboardingPath.isEmpty ? [.account] : onboardingPath)
        self.defaults = defaults
        scenario = options.scenario ?? .device
        start = options.scenario == .signInError ? .onboarding : options.start ?? Self.firstStart(defaults)
        typeface = options.typeface ?? .system
    }

    /// The first-start rule: onboarding until `direction.onboarded` is true, then the app.
    static func firstStart(_ defaults: DirectionDefaults) -> DirectionStart {
        defaults.bool(forKey: DirectionDefaults.onboardedKey) == true ? .app : .onboarding
    }

    func selectScenario(_ selection: DirectionScenario, beforeNavigationReset: () -> Void = {}) {
        guard selection != scenario else { return }
        let resetsTabs = usesNoDeviceFrames || selection == .noDevice || selection == .noDeviceCheckedIn
        let opensToday = selection == .announcement || selection == .whatsNew
        if resetsTabs || opensToday || selection == .signInError || selection == .signedOut { beforeNavigationReset() }
        if resetsTabs || opensToday { resetGeneration += 1 }
        if opensToday { start = .app }
        if selection == .signInError {
            onboarding = DirectionOnboardingState(path: [.account])
            start = .onboarding
        }
        scenario = selection
    }

    func retryLoading(_ screen: DirectionLoadingScreen) {
        scenario = .loading
        timing = DirectionStateTiming(clock: timing.clock, loadingOnly: screen)
    }

    func signInAgain() {
        scenario = .device
        start = .app
        resetGeneration += 1
    }

    func selectStart(_ selection: DirectionStart) {
        if selection == .onboarding { onboarding = DirectionOnboardingState() }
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
        noDeviceEntry = DirectionNoDeviceEntry()
        profile.settings = DirectionProfilePreferences()
        scenario = .device
        selectStart(Self.firstStart(defaults))
        typeface = .system
        DirectionLog.logger("controls").info("The prototype was reset")
    }

    /// "Open the current app": the next launch opens the current app. The user closes RYFT themselves (Close now).
    func openCurrentApp() {
        defaults.set(false, forKey: DirectionDefaults.prototypeKey)
        DirectionLog.logger("controls").info("The next launch opens the current app")
    }
}
#endif
