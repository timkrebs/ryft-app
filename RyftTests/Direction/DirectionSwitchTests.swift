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
        #expect(!reader.designDirectionResolved)
        #expect(reader.cachedDesignDirection(for: nil) == nil)
    }

    @Test func systemArgumentsLeaveTheLaunchChoiceOpen() throws {
        let arguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-com.apple.CoreData.SQLDebug", "0"]
        #expect(try !flags(makeDefaults(), arguments: arguments).designDirectionResolved)
    }

    @Test(arguments: [["-DirectionScenario", "offline"], ["-DirectionStart", "app"], ["-DirectionFont", "retired"]])
    func directionHarnessArgumentsResolveOn(arguments: [String]) throws {
        let flags = try flags(makeDefaults(), arguments: arguments)
        #expect(flags.designDirectionResolved && flags.designDirectionLatched)
    }

    @Test(arguments: [["-demoMode", "YES"], ["-RyftScreen", "consent"], ["-RyftTab", "today"], ["-UITest", "1"]])
    func nonSystemHarnessArgumentsKeepTheCurrentApp(arguments: [String]) throws {
        let flags = try flags(makeDefaults(), arguments: arguments)
        #expect(flags.designDirectionResolved && !flags.designDirectionLatched)
    }

    @Test(arguments: ["1", "YES", "true", "0", "NO", "false"])
    func explicitLaunchArgumentBeatsDeveloperFlags(value: String) throws {
        let defaults = try makeDefaults()
        let expected = ["1", "YES", "true"].contains(value)
        flags(defaults).setOverride(Self.flag, !expected)
        #expect(flags(defaults, arguments: ["-RyftDirection", value, "-demoMode", "YES"]).designDirectionLatched == expected)
    }

    /// Launch flags beat the harness; the harness beats a saved Developer flags override (the UI-test leak, #265); the
    /// override beats the cache, and decides an argument-less launch.
    @Test func launchFlagsBeatHarnessAndHarnessBeatsDeveloperOverride() throws {
        let defaults = try makeDefaults()
        let writer = flags(defaults)
        writer.apply(.init(flags: [Self.flag.rawValue: true], evaluatedAt: now, ttlSec: 60), fetchedAt: now)
        writer.setOverride(Self.flag, false)
        #expect(!flags(defaults).designDirectionLatched)
        #expect(flags(defaults, arguments: ["-DirectionStart", "app"]).designDirectionLatched)
        writer.setOverride(Self.flag, true)
        #expect(!flags(defaults, arguments: ["-RyftScreen", "consent"]).designDirectionLatched)
        writer.setOverride(Self.flag, false)

        defaults.set(Self.flag.rawValue, forKey: FlagStore.launchFlagsKey)
        #expect(flags(defaults, arguments: ["-RyftScreen", "consent"]).designDirectionLatched)
        defaults.set(Self.flag.rawValue, forKey: FlagStore.launchFlagsOffKey)
        #expect(!flags(defaults, arguments: ["-DirectionStart", "app"]).designDirectionLatched)
        #expect(!flags(defaults, arguments: ["-RyftDirection", "invalid"]).designDirectionLatched)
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
