import Foundation

enum PlusFailure: Equatable, Sendable {
    case couldNotActivate(requestID: String?)
    case notConfirmed, otherAccount, unlinked, unavailable, storeUnavailable, unverified
}

enum PlusActivity: Equatable, Sendable {
    case idle, activating, pending, failed(PlusFailure)
}

/// What Restore purchases came to (`PlusStore.restore()`), so its caller doesn't guess from the state before and after.
enum PlusRestoreOutcome: Equatable, Sendable {
    /// Plus is active for this account now.
    case found
    /// The App Store answered and nothing here is Plus.
    case nothingFound
    /// The App Store couldn't be reached, or what it found failed to activate: the state shows the failure.
    case failed(PlusFailure)
    /// The Apple Account sheet was dismissed, the account changed, or another purchase or restore was running: no result.
    case cancelled
}

enum PlusState: Equatable, Sendable {
    case unknown, none, active(Plus), stale(Plus, asOf: Date), activating, pending, failed(PlusFailure)

    static func derive(plus: Plus?, userKnown: Bool, activity: PlusActivity, now: Date) -> Self {
        if let plus, plus.isFreshAndActive(at: now) { return .active(plus) }
        switch activity {
        case .activating: return .activating
        case .pending: return .pending
        case .failed(let failure): return .failed(failure)
        case .idle: break
        }
        if let plus, plus.active, let date = plus.expiresAt { return .stale(plus, asOf: date) }
        return userKnown ? .none : .unknown
    }
}

extension Plus {
    func isFreshAndActive(at now: Date) -> Bool {
        active && (expiresAt.map { now < $0 } ?? true)
    }
}
