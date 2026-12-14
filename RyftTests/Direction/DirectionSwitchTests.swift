#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// T1 (docs/work/2026-12-12-direction-ui/entry.md §3): the launch decision of §2.2, row by row, over a `UserDefaults` suite of the
/// test's own; that reading it never writes; and that "Reset" removes exactly `DirectionDefaults.keys`. Every test builds its own
/// suite (a name no other test shares) and removes it again, so no test sees another's keys and none touches `.standard`.
@MainActor
@Suite("T1: the Direction switch and its defaults")
struct DirectionSwitchTests {
    // MARK: a suite of the test's own

    /// Runs `body` with a fresh suite and removes its domain afterwards, whatever `body` does.
    private static func withSuite<T>(_ body: (UserDefaults, DirectionDefaults) throws -> T) throws -> T {
        let name = "ryft.test.direction.switch.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        return try body(store, DirectionDefaults(store: store))
    }

    // MARK: the decision table (entry.md §2.2)

    /// argv[0] is the executable, as in `ProcessInfo.arguments`.
    private static let exe = "/private/var/containers/Bundle/Application/RYFT.app/RYFT"

    struct Row: Sendable, CustomTestStringConvertible {
        let step: String
        let arguments: [String]
        /// The stored `direction.prototype`: nil = absent.
        let stored: Bool?
        let expected: Bool

        var testDescription: String {
            "\(step): \(arguments.dropFirst().joined(separator: " ")) stored \(stored.map { "\($0)" } ?? "absent")"
        }
    }

    /// Steps 1 to 5, in order. Every row names the step that decides it, and the rows that show a step beating a later one.
    nonisolated static let table: [Row] = {
        let exe = "RYFT"
        return [
            // 1. -RyftDirection 1|0 decides, whatever is stored and whatever else was passed.
            Row(step: "1", arguments: [exe, "-RyftDirection", "1"], stored: false, expected: true),
            Row(step: "1", arguments: [exe, "-RyftDirection", "1"], stored: nil, expected: true),
            Row(step: "1", arguments: [exe, "-RyftDirection", "1"], stored: true, expected: true),
            Row(step: "1", arguments: [exe, "-RyftDirection", "0"], stored: true, expected: false),
            Row(step: "1", arguments: [exe, "-RyftDirection", "0"], stored: nil, expected: false),
            Row(step: "1", arguments: [exe, "-RyftDirection", "0"], stored: false, expected: false),
            Row(step: "1 beats 2", arguments: [exe, "-RyftDirection", "0", "-DirectionScenario", "offline"], stored: nil, expected: false),
            Row(step: "1 beats 2", arguments: [exe, "-DirectionScenario", "offline", "-RyftDirection", "0"], stored: true, expected: false),
            Row(step: "1 beats 3", arguments: [exe, "-demoMode", "YES", "-RyftDirection", "1"], stored: false, expected: true),
            Row(step: "1 beats 3", arguments: [exe, "-demoMode", "YES", "-RyftDirection", "0"], stored: true, expected: false),
            // 2. Any -Direction… argument: on, even when a stored false says off.
            Row(step: "2", arguments: [exe, "-DirectionScenario", "offline"], stored: nil, expected: true),
            Row(step: "2", arguments: [exe, "-DirectionScenario", "offline"], stored: false, expected: true),
            Row(step: "2", arguments: [exe, "-DirectionStart", "app"], stored: false, expected: true),
            Row(step: "2", arguments: [exe, "-DirectionFont", "inter"], stored: false, expected: true),
            Row(step: "2", arguments: [exe, "-DirectionFont", "inter", "-DirectionStart", "onboarding"], stored: nil, expected: true),
            Row(step: "2 beats 3", arguments: [exe, "-demoMode", "YES", "-DirectionScenario", "offline"], stored: nil, expected: true),
            Row(step: "2 beats 3", arguments: [exe, "-DirectionScenario", "offline", "-demoMode", "YES"], stored: false, expected: true),
            // 3. Any other launch argument is a harness launch: off, even with a stored true.
            Row(step: "3", arguments: [exe, "-demoMode", "YES"], stored: true, expected: false),
            Row(step: "3", arguments: [exe, "-demoMode", "YES"], stored: nil, expected: false),
            Row(step: "3", arguments: [exe, "-demoMode", "YES"], stored: false, expected: false),
            Row(step: "3", arguments: [exe, "-RyftScreen", "today"], stored: true, expected: false),
            Row(step: "3", arguments: [exe, "-AppleLanguages", "(de)", "-demoMode", "YES"], stored: true, expected: false),
            Row(step: "4", arguments: [exe, "-AppleLanguages", "(de)"], stored: true, expected: true),
            Row(step: "4", arguments: [exe, "-com.apple.example", "-DirectionFont"], stored: false, expected: false),
            Row(step: "5", arguments: [exe, "-AppleLanguages", "(de)"], stored: nil, expected: true),
            // 4. The stored setting, when no argument decides.
            Row(step: "4", arguments: [exe], stored: false, expected: false),
            Row(step: "4", arguments: [exe], stored: true, expected: true),
            // 5. The branch default, when nothing is stored (on).
            Row(step: "5", arguments: [exe], stored: nil, expected: true),
            Row(step: "5", arguments: [], stored: nil, expected: true),
            Row(step: "4", arguments: [], stored: false, expected: false),
        ]
    }()

    @Test("Each row of the decision table", arguments: table)
    func decides(_ row: Row) throws {
        try Self.withSuite { store, defaults in
            if let stored = row.stored { store.set(stored, forKey: DirectionDefaults.prototypeKey) }
            #expect(DirectionSwitch.isOn(arguments: row.arguments, defaults: defaults) == row.expected, "\(row.testDescription)")
        }
    }

    @Test("The branch default is on, and an absent value follows it")
    func branchDefaultIsOn() throws {
        #expect(DirectionSwitch.branchDefault == true)
        try Self.withSuite { _, defaults in
            #expect(defaults.bool(forKey: DirectionDefaults.prototypeKey) == nil)
            #expect(DirectionSwitch.isOn(arguments: [Self.exe], defaults: defaults) == DirectionSwitch.branchDefault)
        }
    }

    @Test("A stored false is read as false, a stored true as true, and absent as nil")
    func readsWhatIsStored() throws {
        try Self.withSuite { store, defaults in
            #expect(defaults.bool(forKey: DirectionDefaults.prototypeKey) == nil)
            store.set(false, forKey: DirectionDefaults.prototypeKey)
            #expect(defaults.bool(forKey: DirectionDefaults.prototypeKey) == false)
            store.set(true, forKey: DirectionDefaults.prototypeKey)
            #expect(defaults.bool(forKey: DirectionDefaults.prototypeKey) == true)
        }
    }

    @Test("A malformed override never traps (the value is missing)")
    func aMalformedOverrideDoesNotTrap() throws {
        // entry.md doesn't say what `-RyftDirection` with no value, or with any other value, decides; only that reading the
        // arguments is total. The result isn't pinned, so the writer may choose; a trap would be a bug.
        try Self.withSuite { _, defaults in
            for arguments in [[Self.exe, "-RyftDirection"], [Self.exe, "-RyftDirection", "maybe"], [Self.exe, "-RyftDirection", ""]] {
                _ = DirectionSwitch.isOn(arguments: arguments, defaults: defaults)
            }
        }
    }

    // MARK: reading never writes

    @Test("Deciding writes nothing, whatever the arguments and the stored value")
    func decidingNeverWrites() throws {
        let name = "ryft.test.direction.switch.reads.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        let defaults = DirectionDefaults(store: store)
        for stored in [nil, false, true] as [Bool?] {
            store.removePersistentDomain(forName: name)
            if let stored { store.set(stored, forKey: DirectionDefaults.prototypeKey) }
            let before = store.persistentDomain(forName: name) ?? [:]
            for row in Self.table {
                _ = DirectionSwitch.isOn(arguments: row.arguments, defaults: defaults)
            }
            _ = defaults.bool(forKey: DirectionDefaults.prototypeKey)
            _ = defaults.bool(forKey: DirectionDefaults.onboardedKey)
            let after = store.persistentDomain(forName: name) ?? [:]
            #expect(Set(after.keys) == Set(before.keys), "keys changed: \(Set(before.keys)) → \(Set(after.keys))")
            #expect(NSDictionary(dictionary: after).isEqual(to: before), "a value changed while only reading")
        }
    }

    @Test("Building DirectionDefaults over a store writes nothing")
    func buildingWritesNothing() throws {
        let name = "ryft.test.direction.switch.build.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        _ = DirectionDefaults(store: store)
        #expect((store.persistentDomain(forName: name) ?? [:]).isEmpty)
    }

    // MARK: the closed list of keys

    @Test("The keys are a closed list: every one prefixed `direction.`, no duplicates, the two known keys among them")
    func theKeyList() {
        let keys = DirectionDefaults.keys
        #expect(!keys.isEmpty)
        #expect(Set(keys).count == keys.count, "duplicate keys in \(keys)")
        #expect(keys.allSatisfy { $0.hasPrefix("direction.") && $0.count > "direction.".count }, "keys: \(keys)")
        #expect(DirectionDefaults.prototypeKey == "direction.prototype")
        #expect(DirectionDefaults.onboardedKey == "direction.onboarded")
        #expect(keys.contains(DirectionDefaults.prototypeKey))
        #expect(keys.contains(DirectionDefaults.onboardedKey))
    }

    @Test("set stores a value under a listed key, and nothing else")
    func setWritesOnlyTheKey() throws {
        let name = "ryft.test.direction.switch.set.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        let defaults = DirectionDefaults(store: store)
        defaults.set(false, forKey: DirectionDefaults.prototypeKey)
        #expect(defaults.bool(forKey: DirectionDefaults.prototypeKey) == false)
        #expect(defaults.bool(forKey: DirectionDefaults.onboardedKey) == nil)
        #expect(Set((store.persistentDomain(forName: name) ?? [:]).keys) == [DirectionDefaults.prototypeKey])
    }

    // MARK: reset (finding S4)

    /// Keys a prefix sweep would take, or that look like ours: all of them must survive a reset.
    private static let planted: [String] = [
        "planted.other", "directionality", "Direction.prototype", "direction", "dev.timkrebs.ryft.direction.prototype",
        "direction.unlisted", "direction.prototype.copy",
    ]

    @Test("Reset removes exactly DirectionDefaults.keys; a planted key outside the list survives, a `direction.`-prefixed one too")
    func resetRemovesExactlyTheKeys() throws {
        let name = "ryft.test.direction.switch.reset.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        let defaults = DirectionDefaults(store: store)
        for key in DirectionDefaults.keys { store.set(true, forKey: key) }
        for key in Self.planted { store.set("kept", forKey: key) }
        try #require(Set(Self.planted).isDisjoint(with: DirectionDefaults.keys), "a planted key is one of the real keys")

        defaults.reset()

        let left = Set((store.persistentDomain(forName: name) ?? [:]).keys)
        #expect(left == Set(Self.planted), "after reset the suite holds \(left.sorted())")
        for key in DirectionDefaults.keys { #expect(store.object(forKey: key) == nil, "\(key) is still stored") }
        for key in Self.planted { #expect(store.string(forKey: key) == "kept", "\(key) was removed or changed") }
    }

    @Test("Reset on an empty store, and twice, changes nothing")
    func resetIsIdempotent() throws {
        let name = "ryft.test.direction.switch.reset.twice.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        let defaults = DirectionDefaults(store: store)
        store.set("kept", forKey: "planted.other")
        defaults.reset()
        defaults.reset()
        #expect(Set((store.persistentDomain(forName: name) ?? [:]).keys) == ["planted.other"])
    }

    @Test("After a reset the switch follows the branch default again")
    func resetBringsBackTheDefault() throws {
        try Self.withSuite { _, defaults in
            defaults.set(false, forKey: DirectionDefaults.prototypeKey)
            #expect(!DirectionSwitch.isOn(arguments: [Self.exe], defaults: defaults))
            defaults.reset()
            #expect(DirectionSwitch.isOn(arguments: [Self.exe], defaults: defaults) == DirectionSwitch.branchDefault)
        }
    }
}
#endif
