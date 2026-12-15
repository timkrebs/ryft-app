#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct DirectionSwitchTests {
    private static let flag = FeatureFlag.designDirection
    private static let executable = ["RYFT"]
    private let store = TrainStore(inMemory: true)
    private let now = TestClock().now()

    @Test func releaseDefaultIsOffAndUnknownKeysAreIgnored() throws {
        #expect(Self.flag.rawValue == "app.design_direction")
        #expect(!Self.flag.compiledDefault)
        #expect(!StaticFlags().designDirectionLatched)
        let defaults = try makeDefaults()
        let writer = flags(defaults)
        writer.apply(.init(flags: ["app.design_directon": true], evaluatedAt: now, ttlSec: 60), fetchedAt: now)
        let reader = flags(defaults)
        #expect(reader.remoteValue(Self.flag) == nil)
        #expect(reader.source(of: Self.flag) == .compiled)
        #expect(reader.designDirectionLatched)
    }

    @Test(arguments: [
        ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-com.apple.CoreData.SQLDebug", "0"],
        ["-DirectionScenario", "offline"], ["-DirectionStart", "app"], ["-DirectionFont", "retired"],
    ])
    func directionAndSystemArgumentsKeepDebugOn(arguments: [String]) throws {
        #expect(try flags(makeDefaults(), arguments: arguments).designDirectionLatched)
    }

    @Test(arguments: [["-demoMode", "YES"], ["-RyftScreen", "consent"], ["-RyftTab", "today"], ["-UITest", "1"]])
    func nonSystemHarnessArgumentsKeepTheCurrentApp(arguments: [String]) throws {
        #expect(try !flags(makeDefaults(), arguments: arguments).designDirectionLatched)
    }

    @Test(arguments: ["1", "YES", "true", "0", "NO", "false"])
    func explicitLaunchArgumentBeatsDeveloperFlags(value: String) throws {
        let defaults = try makeDefaults()
        let expected = ["1", "YES", "true"].contains(value)
        flags(defaults).setOverride(Self.flag, !expected)
        #expect(flags(defaults, arguments: ["-RyftDirection", value, "-demoMode", "YES"]).designDirectionLatched == expected)
    }

    @Test func developerOverrideAndLaunchFlagsBeatHarnessAndCache() throws {
        let defaults = try makeDefaults()
        let writer = flags(defaults)
        writer.apply(.init(flags: [Self.flag.rawValue: true], evaluatedAt: now, ttlSec: 60), fetchedAt: now)
        writer.setOverride(Self.flag, false)
        #expect(!flags(defaults, arguments: ["-DirectionStart", "app"]).designDirectionLatched)

        defaults.set(Self.flag.rawValue, forKey: FlagStore.launchFlagsKey)
        #expect(flags(defaults, arguments: ["-RyftScreen", "consent"]).designDirectionLatched)
        defaults.set(Self.flag.rawValue, forKey: FlagStore.launchFlagsOffKey)
        #expect(!flags(defaults, arguments: ["-DirectionStart", "app"]).designDirectionLatched)
        #expect(!flags(defaults, arguments: ["-RyftDirection", "invalid"]).designDirectionLatched)
    }

    @Test func cacheAppliesOnTheNextLaunchOnly() throws {
        let defaults = try makeDefaults()
        let first = flags(defaults, account: "A")
        #expect(first.designDirectionLatched)
        first.apply(.init(flags: [Self.flag.rawValue: false], evaluatedAt: now, ttlSec: 60), fetchedAt: now)
        first.applyPending()
        #expect(first.designDirectionLatched)

        let again = flags(defaults, account: "A")
        #expect(!again.designDirectionLatched)
        flags(defaults, account: "B").apply(.init(flags: [Self.flag.rawValue: true], evaluatedAt: now, ttlSec: 60), fetchedAt: now)
        again.switchAccount("B")
        #expect(again.isOn(Self.flag) && !again.designDirectionLatched)
        again.setDemo(true)
        #expect(!again.designDirectionLatched)
        again.setOverride(Self.flag, true)
        #expect(!again.designDirectionLatched)
        #expect(flags(defaults, account: "B").designDirectionLatched)
    }

    @Test func onlyScenarioOrStartArgumentsRequestFixtureScreens() {
        #expect(DirectionSwitch.requestsFixtures(["RYFT", "-DirectionScenario", "offline"]))
        #expect(DirectionSwitch.requestsFixtures(["RYFT", "-DirectionStart", "app"]))
        #expect(!DirectionSwitch.requestsFixtures(["RYFT", "-RyftDirection", "1"]))
        #expect(!DirectionSwitch.requestsFixtures(["RYFT", "-DirectionFont", "retired"]))
    }

    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "ryft.test.direction.flags.\(UUID().uuidString)"))
    }

    private func flags(_ defaults: UserDefaults, account: String? = nil, arguments: [String] = []) -> FlagStore {
        FlagStore(store: store, defaults: defaults, account: account, arguments: Self.executable + arguments)
    }
}
#endif
