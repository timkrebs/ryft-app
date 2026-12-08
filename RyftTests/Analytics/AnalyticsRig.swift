import Foundation
@testable import Ryft

/// Demo mode as a switch the test flips (`Analytics` asks `isDemo` on every gate run).
@MainActor
final class DemoSwitch {
    var on = false
}

/// Signed in or not, as a switch the test flips.
@MainActor
final class SignedInSwitch {
    nonisolated static let account = "test-account"
    var on = true
    var accountID: String? { on ? Self.account : nil }
}

/// The privacy-version gate's input, as a switch the test flips. Open by default (a consent to, and a policy in force
/// of, a version that names every event), so suites about other gates never meet it.
@MainActor
final class PolicySwitch {
    nonisolated static let naming = "2026-11-28"
    var standing = Analytics.PolicyStanding(consented: naming, inForce: naming)
}

/// Synthetic keys: they pass `AnalyticsDestination`'s check and are nobody's. Not main-actor, so parameterized
/// arguments can use them.
enum AnalyticsFixture {
    static let key = "phc_testKEY1234567890" // gitleaks:allow (synthetic)
    static let config = AnalyticsConfig(host: "https://eu.i.posthog.com", projectKey: key)
    static let otherKey = "phc_otherKEY0987654321" // gitleaks:allow (synthetic)
    /// Same host (the only one a destination accepts), another project: "the newest host and key" differ by the key.
    static let otherConfig = AnalyticsConfig(host: "https://eu.i.posthog.com", projectKey: otherKey)
}

/// One `Analytics` with a fake sink, flags of the test's choosing and defaults of its own (never shared, never
/// `.standard`). `wired` connects `flags.onNewest` to `reevaluate()` the way `ScreenModels` does.
@MainActor
final class AnalyticsRig {
    static func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "ryft.test.analytics.\(UUID().uuidString)") ?? .standard
    }

    /// A signed-in `AuthService` whose sign-out and deletion touch nothing shared: defaults and settings of its own, a
    /// wipe that only answers, a deletion the "platform" confirms.
    static func signedInAuth() -> AuthService {
        let defaults = freshDefaults()
        return AuthService(client: MockAuthClient(session: .preview(id: UUID())), settings: Settings(defaults: defaults),
                           defaults: defaults, wipeLocalData: { _ in true },
                           deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                           postAppleAuthorization: { _ in })
    }

    let sink: FakeAnalyticsSink
    let flags: FeatureFlagProvider
    let defaults: UserDefaults
    let demo = DemoSwitch()
    /// Whether anybody is signed in (`on`, the default). Off, the gate is closed.
    let signedIn = SignedInSwitch()
    /// The consent and the policy in force (`PolicySwitch.naming` for both, the default).
    let policy = PolicySwitch()
    let analytics: Analytics
    private let refusalLog = RefusalLog()

    /// What `Analytics` refused to hand to the sink (`onRefused`), in order. A test run never hits `assertionFailure`.
    var refusals: [AnalyticsCatalog.Refusal] { refusalLog.all }

    /// `sink` and `defaults`: nil makes a fresh one (default arguments run outside the main actor).
    init(flags: FeatureFlagProvider, sink: FakeAnalyticsSink? = nil, defaults: UserDefaults? = nil, wired: Bool = true) {
        let sink = sink ?? FakeAnalyticsSink()
        let defaults = defaults ?? Self.freshDefaults()
        self.flags = flags
        self.sink = sink
        self.defaults = defaults
        let demo = demo
        let signedIn = signedIn
        let policy = policy
        let refusalLog = refusalLog
        analytics = Analytics(sink: sink, flags: flags, defaults: defaults, isDemo: { demo.on },
                              accountID: { signedIn.accountID }, policy: { policy.standing },
                              onRefused: { refusalLog.record($0) })
        if wired { flags.onNewest = { [weak analytics] in analytics?.reevaluate() } }
    }

    /// Static flags: `analytics.enabled` = `flag`, `analytics` = `config`.
    convenience init(flag: Bool = true, config: AnalyticsConfig? = AnalyticsFixture.config,
                     sink: FakeAnalyticsSink? = nil, defaults: UserDefaults? = nil, wired: Bool = true) {
        self.init(flags: StaticFlags([.analyticsEnabled: flag], analytics: config), sink: sink, defaults: defaults,
                  wired: wired)
    }

    /// The static flags of the convenience initialiser; a test using it never has a `FlagStore`.
    var staticFlags: StaticFlags {
        guard let flags = flags as? StaticFlags else { preconditionFailure("this rig runs on a FlagStore") }
        return flags
    }

    /// The prompt's "Share usage data", then the first gate run.
    func optIn() {
        analytics.setOptIn(true)
    }
}
