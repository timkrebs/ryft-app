// The Direction prototype's stored settings (entry.md §2.2, §2.4; findings S3, S4). The only file under Ryft/Direction/
// that names UserDefaults. Every key is in the closed list `keys`, and every one starts with "direction.". Reset removes
// exactly those keys: never a prefix sweep, never a domain, never a suite.
#if DEBUG
import Foundation

struct DirectionDefaults {
    /// `false` turns the prototype off at the next launch, `true` on; absent follows `DirectionSwitch.branchDefault`.
    static let prototypeKey = "direction.prototype"
    /// The first-start rule: set when onboarding ends (slice 6). Absent means the prototype starts with onboarding.
    static let onboardedKey = "direction.onboarded"
    /// The closed list of every key the prototype reads or writes.
    static let keys: [String] = [prototypeKey, onboardedKey]

    private let store: UserDefaults

    init(store: UserDefaults) {
        self.store = store
    }

    /// The process's standard defaults, which the launcher and the root read.
    static var standard: DirectionDefaults {
        DirectionDefaults(store: .standard)
    }

    /// Which store this reads. The root re-reads the switch once per process for each store: the app has one
    /// (`.standard`), and each test brings its own.
    var storeIdentity: ObjectIdentifier {
        ObjectIdentifier(store)
    }

    /// The stored value, or nil when the key is absent (or the store can't be read yet, before the first unlock).
    func bool(forKey key: String) -> Bool? {
        guard store.object(forKey: key) != nil else { return nil }
        return store.bool(forKey: key)
    }

    /// Stores a value under one of `keys`. Only a user's action calls this, never an init or an appearance (T4).
    func set(_ value: Bool, forKey key: String) {
        precondition(Self.keys.contains(key), "Not a Direction key: \(key)")
        store.set(value, forKey: key)
    }

    /// Removes exactly the keys in `keys`, nothing else.
    func reset() {
        for key in Self.keys {
            store.removeObject(forKey: key)
        }
    }
}
#endif
