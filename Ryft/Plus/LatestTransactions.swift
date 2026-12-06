/// The live adapter's transactions to finish: the newest version read per ID. StoreKit finishes per ID, so finishing
/// the object read for an older version (a purchase whose `200` came after its revocation arrived) would acknowledge the
/// newer one before the platform decided it. Generic so it's tested without StoreKit.
struct LatestTransactions<Value> {
    private var latest: [UInt64: (version: PlusTransactionVersion, value: Value)] = [:]

    /// `value` was read as `version`: the newest of its ID now.
    mutating func read(_ value: Value, as version: PlusTransactionVersion) {
        latest[version.id] = (version, value)
    }

    /// What to finish for `version`, taken out: nil when a newer version of its ID was read since, or none was read.
    mutating func take(_ version: PlusTransactionVersion) -> Value? {
        guard let entry = latest[version.id], entry.version == version else { return nil }
        latest[version.id] = nil
        return entry.value
    }
}
