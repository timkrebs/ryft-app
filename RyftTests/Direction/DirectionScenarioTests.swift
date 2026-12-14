#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// Plan criterion 7 (docs/work/2026-12-12-direction-ui/plan.md, Slice 1): the 14 scenarios of the owner prompt, the launch
/// arguments `-DirectionScenario`, `-DirectionStart` and `-DirectionFont` (parsing, unknown values → nil), the store's defaults
/// (the device scenario; onboarding until `direction.onboarded` is true, then the app; the system typeface) and its reset. Every
/// store runs over a `UserDefaults` suite of its own, removed afterwards. Nothing here reads `.standard`.
@MainActor
@Suite("Direction scenarios")
struct DirectionScenarioTests {
    private static func withSuite<T>(_ body: (UserDefaults, DirectionDefaults) throws -> T) throws -> T {
        let name = "ryft.test.direction.scenario.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        return try body(store, DirectionDefaults(store: store))
    }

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

    @Test("Where the app starts, and the typeface: the names the launch arguments take")
    func startAndTypefaceNames() {
        #expect(DirectionStart.allCases.map(\.rawValue) == ["onboarding", "app"])
        #expect(DirectionTypeface.allCases.map(\.rawValue) == ["system", "inter"])
    }

    // MARK: parsing

    private static let exe = "RYFT"

    @Test("Every scenario name parses", arguments: scenarioNames)
    func scenarioParses(_ name: String) {
        let options = DirectionLaunchOptions.parse([Self.exe, "-DirectionScenario", name])
        #expect(options.scenario?.rawValue == name)
        #expect(options.start == nil && options.typeface == nil)
    }

    @Test("Both starts parse", arguments: ["onboarding", "app"])
    func startParses(_ name: String) {
        let options = DirectionLaunchOptions.parse([Self.exe, "-DirectionStart", name])
        #expect(options.start?.rawValue == name)
        #expect(options.scenario == nil && options.typeface == nil)
    }

    @Test("Both typefaces parse", arguments: ["system", "inter"])
    func typefaceParses(_ name: String) {
        let options = DirectionLaunchOptions.parse([Self.exe, "-DirectionFont", name])
        #expect(options.typeface?.rawValue == name)
        #expect(options.scenario == nil && options.start == nil)
    }

    @Test("All three flags together, in any order, among other arguments")
    func allFlags() {
        let one = DirectionLaunchOptions.parse([Self.exe, "-DirectionScenario", "offline", "-DirectionStart", "app", "-DirectionFont", "inter"])
        let two = DirectionLaunchOptions.parse([Self.exe, "-demoMode", "YES", "-DirectionFont", "inter", "-RyftDirection", "1",
                                                "-DirectionStart", "app", "-AppleLanguages", "(de)", "-DirectionScenario", "offline"])
        let expected = DirectionLaunchOptions(scenario: .offline, start: .app, typeface: .inter)
        #expect(one == expected)
        #expect(two == expected)
    }

    @Test("Unknown values and a missing value are nil; arguments that aren't Direction's change nothing")
    func unknownValuesAreNil() {
        let cases: [[String]] = [
            [Self.exe, "-DirectionScenario", "nonsense"], [Self.exe, "-DirectionScenario", ""], [Self.exe, "-DirectionScenario"],
            [Self.exe, "-DirectionScenario", "1"], [Self.exe, "-DirectionStart", "tabs"], [Self.exe, "-DirectionStart"],
            [Self.exe, "-DirectionFont", "helvetica"], [Self.exe, "-DirectionFont", "Inter "], [Self.exe, "-DirectionFont"],
            [Self.exe, "-RyftDirection", "1"], [Self.exe, "-demoMode", "YES"], [Self.exe], [],
        ]
        for arguments in cases {
            #expect(DirectionLaunchOptions.parse(arguments) == DirectionLaunchOptions(), "\(arguments)")
        }
    }

    @Test("A bad value in one flag leaves the others alone")
    func aBadValueIsLocal() {
        let options = DirectionLaunchOptions.parse([Self.exe, "-DirectionScenario", "nonsense", "-DirectionStart", "app", "-DirectionFont", "x"])
        #expect(options == DirectionLaunchOptions(scenario: nil, start: .app, typeface: nil))
    }

    @Test("The options start empty")
    func emptyOptions() {
        let options = DirectionLaunchOptions()
        #expect(options.scenario == nil && options.start == nil && options.typeface == nil)
    }

    // MARK: the store's defaults

    @Test("Without options or stored keys: the device scenario, onboarding, the system typeface")
    func defaults() throws {
        try Self.withSuite { _, defaults in
            let store = DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: defaults)
            #expect(store.scenario == .device)
            #expect(store.start == .onboarding)
            #expect(store.typeface == .system)
        }
    }

    @Test("The first start is onboarding until direction.onboarded is true, then the app")
    func firstStartRule() throws {
        try Self.withSuite { _, defaults in
            #expect(DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: defaults).start == .onboarding)
            defaults.set(false, forKey: DirectionDefaults.onboardedKey)
            #expect(DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: defaults).start == .onboarding, "a stored false is not done")
            defaults.set(true, forKey: DirectionDefaults.onboardedKey)
            #expect(DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: defaults).start == .app)
        }
    }

    @Test("Launch options win over the stored first-start rule, and over each default")
    func optionsWin() throws {
        try Self.withSuite { _, defaults in
            defaults.set(true, forKey: DirectionDefaults.onboardedKey)
            let options = DirectionLaunchOptions(scenario: .whatsNew, start: .onboarding, typeface: .inter)
            let store = DirectionScenarioStore(options: options, defaults: defaults)
            #expect(store.scenario == .whatsNew)
            #expect(store.start == .onboarding)
            #expect(store.typeface == .inter)
        }
    }

    @Test("Every scenario can be the store's, one option at a time", arguments: DirectionScenario.allCases)
    func everyScenario(_ scenario: DirectionScenario) throws {
        try Self.withSuite { _, defaults in
            let store = DirectionScenarioStore(options: DirectionLaunchOptions(scenario: scenario), defaults: defaults)
            #expect(store.scenario == scenario)
            #expect(store.start == .onboarding)
            #expect(store.typeface == .system)
        }
    }

    @Test("Creating a store writes nothing, whatever the options and the stored keys (findings S3 and S4)")
    func creatingWritesNothing() throws {
        let name = "ryft.test.direction.scenario.init.\(UUID().uuidString)"
        let suite = try #require(UserDefaults(suiteName: name))
        defer { suite.removePersistentDomain(forName: name) }
        let defaults = DirectionDefaults(store: suite)
        for stored in [nil, false, true] as [Bool?] {
            suite.removePersistentDomain(forName: name)
            if let stored { suite.set(stored, forKey: DirectionDefaults.onboardedKey) }
            let before = suite.persistentDomain(forName: name) ?? [:]
            for options in [DirectionLaunchOptions(), DirectionLaunchOptions(scenario: .busy, start: .app, typeface: .inter)] {
                _ = DirectionScenarioStore(options: options, defaults: defaults)
            }
            let after = suite.persistentDomain(forName: name) ?? [:]
            #expect(NSDictionary(dictionary: after).isEqual(to: before), "creating a store changed the defaults: \(before) → \(after)")
        }
    }

    @Test("Changing the store in memory writes nothing")
    func changingIsInMemory() throws {
        let name = "ryft.test.direction.scenario.memory.\(UUID().uuidString)"
        let suite = try #require(UserDefaults(suiteName: name))
        defer { suite.removePersistentDomain(forName: name) }
        let store = DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: DirectionDefaults(store: suite))
        store.scenario = .offline
        store.selectStart(.app)
        store.typeface = .inter
        #expect((suite.persistentDomain(forName: name) ?? [:]).isEmpty, "the controls' choices lasted past the process")
    }

    // MARK: reset

    @Test("Reset returns to the defaults: the launch options no longer apply, the stored keys are gone")
    func resetReturnsToTheDefaults() throws {
        try Self.withSuite { suite, defaults in
            defaults.set(true, forKey: DirectionDefaults.onboardedKey)
            defaults.set(false, forKey: DirectionDefaults.prototypeKey)
            suite.set("kept", forKey: "planted.other")
            let options = DirectionLaunchOptions(scenario: .syncError, start: .app, typeface: .inter)
            let store = DirectionScenarioStore(options: options, defaults: defaults)
            store.scenario = .busy
            #expect(store.start == .app)

            store.reset()

            #expect(store.scenario == .device)
            #expect(store.start == .onboarding, "the first-start rule: onboarded was removed")
            #expect(store.typeface == .system)
            #expect(defaults.bool(forKey: DirectionDefaults.onboardedKey) == nil)
            #expect(defaults.bool(forKey: DirectionDefaults.prototypeKey) == nil)
            #expect(suite.string(forKey: "planted.other") == "kept", "reset removed a key that is not the prototype's")
        }
    }

    @Test("Reset on a fresh store changes nothing it can see")
    func resetOnAFreshStore() throws {
        try Self.withSuite { _, defaults in
            let store = DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: defaults)
            store.reset()
            #expect(store.scenario == .device && store.start == .onboarding && store.typeface == .system)
        }
    }

    @Test("A store built after a reset starts as a first start")
    func afterAResetItIsAFirstStart() throws {
        try Self.withSuite { _, defaults in
            defaults.set(true, forKey: DirectionDefaults.onboardedKey)
            #expect(DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: defaults).start == .app)
            DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: defaults).reset()
            #expect(DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: defaults).start == .onboarding)
        }
    }
}
#endif
