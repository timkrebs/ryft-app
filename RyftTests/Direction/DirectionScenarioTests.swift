#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// Plan criterion 7 (docs/work/2026-12-12-direction-ui/plan.md, Slice 1): the 14 scenarios of the owner prompt, the launch
/// arguments `-DirectionScenario` and `-DirectionStart` (parsing, unknown values → nil; the retired `-DirectionFont` is read by
/// nothing, Direction F1), the store's defaults (the device scenario; onboarding until `direction.onboarded` is true, then the
/// app) and its reset. Every store runs over a `UserDefaults` suite of its own, removed afterwards. Nothing here reads `.standard`.
@MainActor
@Suite("Direction scenarios")
struct DirectionScenarioTests {

    // MARK: the names

    /// The owner prompt's table, in its order (owner-prompt.md → Scenarios).
    nonisolated static let scenarioNames = [
        "device", "noDevice", "noDeviceCheckedIn", "loading", "calibrating", "offline", "empty", "syncError", "pageError", "busy",
        "signedOut", "signInError", "announcement", "whatsNew",
    ]

    @Test("There are 14 scenarios, spelled as the owner prompt names them")
    func fourteenScenarios() {
        #expect(DirectionScenario.allCases.map(\.rawValue) == Self.scenarioNames)
        #expect(DirectionScenario.allCases.count == 14)
    }

    @Test("Where the app starts: the names the launch argument takes")
    func startNames() {
        #expect(DirectionStart.allCases.map(\.rawValue) == ["onboarding", "app"])
    }

    @Test("Each scenario renders one screen state: the plain device screens unless it is a state of its own")
    func screenStates() {
        let device: [DirectionScenario] = [.device, .signedOut, .signInError, .announcement, .whatsNew]
        for scenario in DirectionScenario.allCases {
            let state = scenario.screenState
            if device.contains(scenario) {
                #expect(state == .device, "\(scenario)")
            } else {
                #expect("\(state)" == scenario.rawValue, "\(scenario) → \(state)")
            }
        }
    }

    // MARK: parsing

    private static let exe = "RYFT"

    @Test("Every scenario name parses", arguments: scenarioNames)
    func scenarioParses(_ name: String) {
        let options = DirectionLaunchOptions.parse([Self.exe, "-DirectionScenario", name])
        #expect(options.scenario?.rawValue == name)
        #expect(options.start == nil)
    }

    @Test("Both starts parse", arguments: ["onboarding", "app"])
    func startParses(_ name: String) {
        let options = DirectionLaunchOptions.parse([Self.exe, "-DirectionStart", name])
        #expect(options.start?.rawValue == name)
        #expect(options.scenario == nil)
    }

    @Test("Both flags together, in any order, among other arguments, the retired font flag among them")
    func allFlags() {
        let one = DirectionLaunchOptions.parse([Self.exe, "-DirectionScenario", "offline", "-DirectionStart", "app", "-DirectionFont", "inter"])
        let two = DirectionLaunchOptions.parse([Self.exe, "-demoMode", "YES", "-DirectionFont", "inter", "-RyftDirection", "1",
                                                "-DirectionStart", "app", "-AppleLanguages", "(de)", "-DirectionScenario", "offline"])
        let expected = DirectionLaunchOptions(scenario: .offline, start: .app)
        #expect(one == expected)
        #expect(two == expected)
    }

    @Test("Unknown values and a missing value are nil; arguments that aren't Direction's, and the retired font flag, change nothing")
    func unknownValuesAreNil() {
        let cases: [[String]] = [
            [Self.exe, "-DirectionScenario", "nonsense"], [Self.exe, "-DirectionScenario", ""], [Self.exe, "-DirectionScenario"],
            [Self.exe, "-DirectionScenario", "1"], [Self.exe, "-DirectionStart", "tabs"], [Self.exe, "-DirectionStart"],
            [Self.exe, "-DirectionFont", "inter"], [Self.exe, "-DirectionFont", "system"], [Self.exe, "-DirectionFont"],
            [Self.exe, "-RyftDirection", "1"], [Self.exe, "-demoMode", "YES"], [Self.exe], [],
        ]
        for arguments in cases {
            #expect(DirectionLaunchOptions.parse(arguments) == DirectionLaunchOptions(), "\(arguments)")
        }
    }

    @Test("A bad value in one flag leaves the other alone")
    func aBadValueIsLocal() {
        let options = DirectionLaunchOptions.parse([Self.exe, "-DirectionScenario", "nonsense", "-DirectionStart", "app", "-DirectionFont", "x"])
        #expect(options == DirectionLaunchOptions(scenario: nil, start: .app))
    }

    @Test("The options start empty")
    func emptyOptions() {
        let options = DirectionLaunchOptions()
        #expect(options.scenario == nil && options.start == nil)
    }

    @Test("Fixture launches start at onboarding unless a start is supplied")
    func fixtureStart() {
        let store = DirectionScenarioStore(options: DirectionLaunchOptions())
        #expect(store.start == .onboarding)
        #expect(store.scenario == .device)
        let app = DirectionScenarioStore(options: .init(scenario: .whatsNew, start: .app))
        #expect(app.start == .app)
        #expect(app.scenario == .whatsNew)
    }

    @Test("Every scenario can be rendered by the fixture store", arguments: DirectionScenario.allCases)
    func everyScenario(_ scenario: DirectionScenario) {
        let store = DirectionScenarioStore(options: DirectionLaunchOptions(scenario: scenario))
        #expect(store.scenario == scenario)
        #expect(store.start == .onboarding)
        #expect(store.shellState.screen == scenario.screenState)
    }

    @Test("Reset restores onboarding and the default fixture scenario")
    func resetReturnsToTheDefaults() {
        let store = DirectionScenarioStore(options: .init(scenario: .syncError, start: .app))
        store.reset()
        #expect(store.scenario == .device)
        #expect(store.start == .onboarding)
        #expect(store.onboarding.path.isEmpty)
    }
}
#endif
