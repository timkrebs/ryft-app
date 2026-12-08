import CryptoKit
import Foundation
import Observation
#if DEBUG
import OSLog
#endif

@MainActor
protocol CrashReportingSDK {
    var canSend: Bool { get }
    func start(_ configuration: CrashReportingConfiguration, cacheDirectory: URL?) -> Bool
    func stop()
    #if DEBUG
    func captureTestError(message: String)
    #endif
}

struct NoopCrashReportingSDK: CrashReportingSDK {
    nonisolated init() {}
    var canSend: Bool { false }
    func start(_ configuration: CrashReportingConfiguration, cacheDirectory: URL?) -> Bool { false }
    func stop() {}
    #if DEBUG
    func captureTestError(message: String) {}
    #endif
}

enum CrashReportingPolicy {
    /// Exact privacy versions that name Sentry. Each later policy that names it must add its own version here.
    nonisolated static let namingPolicyVersions: Set<String> = ["2026-12-08", "2026-12-17"]
}

/// Owns each account's answer on this device and the lifetime of the crash-reporting SDK.
@MainActor
@Observable
final class CrashReporting {
    enum OptIn: String, Sendable {
        case optedIn = "in"
        case optedOut = "out"
    }

    struct Inputs: Sendable {
        var signedIn: Bool
        var consentedVersion: String?
        var consentWithdrawn: Bool
        var enabled: Bool

        fileprivate var stopReason: StopReason? {
            if !signedIn { return .signedOut }
            if consentWithdrawn { return .consentWithdrawn }
            if !enabled { return .disabled }
            guard let consentedVersion, CrashReportingPolicy.namingPolicyVersions.contains(consentedVersion) else {
                return .privacyVersion
            }
            return nil
        }
    }

    fileprivate enum StopReason {
        case signedOut, consentWithdrawn, disabled, privacyVersion
    }

    nonisolated static func answerKey(_ account: String) -> String { "crashReports.answer.\(account)" }

    private let sdk: CrashReportingSDK
    private let defaults: UserDefaults
    private let cache: CrashReportCache?
    private let accountID: @MainActor () -> String?
    private let isDemo: @MainActor () -> Bool
    private let isRestoringAccount: @MainActor () -> Bool
    private let confirmedConsent: @MainActor () -> Consent?
    private let consentWithdrawn: @MainActor () -> Bool
    @ObservationIgnored private var configuration: CrashReportingConfiguration?
    @ObservationIgnored private var verifiedGrant: (account: String, consent: Consent)?
    @ObservationIgnored private var runningOwner: String?
    @ObservationIgnored private var observing = false

    private var currentAccount: String? { isDemo() ? nil : accountID() }

    // UserDefaults supplies the answer and this revision makes writes observable.
    private var answerRevision = 0
    var answer: OptIn? {
        _ = answerRevision
        guard let account = currentAccount else { return nil }
        return defaults.string(forKey: Self.answerKey(account)).flatMap(OptIn.init(rawValue:))
    }

    var isEnabled: Bool { answer == .optedIn }

    /// The SDK and DSN are known at launch, even when StoreKit is still resolving the distribution.
    var showsPrompt: Bool {
        sdk.canSend && CrashReportingConfiguration.hasConfiguredDSN && currentAccount != nil && answer == nil
    }

    #if DEBUG
    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "crash-reporting")
    #endif

    init(sdk: CrashReportingSDK = NoopCrashReportingSDK(), defaults: UserDefaults,
         configuration: CrashReportingConfiguration?, cacheDirectory: URL? = nil, accountID: @escaping @MainActor () -> String?,
         isDemo: @escaping @MainActor () -> Bool = { false },
         isRestoringAccount: @escaping @MainActor () -> Bool = { false },
         confirmedConsent: @escaping @MainActor () -> Consent?, consentWithdrawn: @escaping @MainActor () -> Bool) {
        self.sdk = sdk
        self.defaults = defaults
        self.configuration = configuration
        cache = cacheDirectory.map { CrashReportCache(directory: $0, defaults: defaults) }
        self.accountID = accountID
        self.isDemo = isDemo
        self.isRestoringAccount = isRestoringAccount
        self.confirmedConsent = confirmedConsent
        self.consentWithdrawn = consentWithdrawn
        defaults.removeObject(forKey: "crashReports.enabled")
    }

    nonisolated static func shouldStart(_ inputs: Inputs) -> Bool { inputs.stopReason == nil }

    func setEnabled(_ enabled: Bool) {
        setAnswer(enabled ? .optedIn : .optedOut)
    }

    func setAnswer(_ answer: OptIn) {
        guard let account = currentAccount else { return }
        // A new opt-in only covers reports collected after the answer.
        if answer == .optedIn, !isEnabled { stopAndPurge() }
        defaults.set(answer.rawValue, forKey: Self.answerKey(account))
        answerRevision += 1
        if answer == .optedOut {
            stopAndPurge()
        } else {
            reevaluate()
        }
    }

    /// Release resolves the app's distribution through StoreKit before the SDK can start.
    func setConfiguration(_ configuration: CrashReportingConfiguration) {
        guard self.configuration == nil else { return }
        self.configuration = configuration
        reevaluate()
    }

    /// Called in the same turn that the repository accepts a live account's GET /v1/me answer.
    func confirmFetchedConsent(_ consent: Consent?, replacing previousConsent: Consent?, for account: String) {
        guard currentAccount == account else { return }
        verifiedGrant = consent.map { (account, $0) }
        if consent == nil || consent != previousConsent { stopAndPurge() }
        reevaluate()
    }

    func reevaluate() {
        let (inputs, account, consent, restoring, verified) = readInputs()
        if let verifiedGrant, verifiedGrant.account != account { self.verifiedGrant = nil }
        // Wait for auth to identify whose answer and queue this is.
        if restoring, !inputs.signedIn, !inputs.consentWithdrawn { return }
        if let reason = inputs.stopReason {
            let wasRunning = runningOwner != nil
            stopAndPurge()
            guard wasRunning else { return }
            #if DEBUG
            switch reason {
            case .signedOut: Self.log.debug("crash reporting stopped: signed-out")
            case .consentWithdrawn: Self.log.debug("crash reporting stopped: consent-withdrawn")
            case .disabled: Self.log.debug("crash reporting stopped: disabled")
            case .privacyVersion: Self.log.debug("crash reporting stopped: privacy-version")
            }
            #else
            _ = reason
            #endif
            return
        }
        // Sentry drains the on-disk queue as it opens its transport.
        guard verified, let account, let consent else { return }
        let binding = Data("\(account)\n\(consent.policyVersion)\n\(consent.grant)".utf8)
        let owner = Data(SHA256.hash(data: binding)).base64EncodedString()
        guard runningOwner != owner else { return }
        if runningOwner != nil { stopAndPurge() }
        guard sdk.canSend, let configuration, !configuration.dsn.isEmpty else { return }
        let cacheDirectory: URL?
        do {
            cacheDirectory = try cache?.prepare(owner: owner)
        } catch {
            return
        }
        guard sdk.start(configuration, cacheDirectory: cacheDirectory) else { return }
        runningOwner = owner
        #if DEBUG
        Self.log.debug("crash reporting started")
        if Self.hasLaunchFlag("RyftSentryTestError") {
            let message = "Sentry test error \(Int(Date().timeIntervalSince1970))"
            sdk.captureTestError(message: message)
            Self.log.debug("\(message, privacy: .public)")
        }
        #endif
    }

    /// The old session may still be visible until the account hooks return.
    func accountWillLeave() {
        verifiedGrant = nil
        stopAndPurge()
    }

    private func stopAndPurge() {
        if runningOwner != nil {
            sdk.stop()
            runningOwner = nil
        }
        try? cache?.purge()
    }

    func observeInputs() {
        guard !observing else { return }
        observing = true
        armObservation()
    }

    private func armObservation() {
        withObservationTracking {
            _ = readInputs()
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.reevaluate()
                self?.armObservation()
            }
        }
    }

    private func readInputs() -> (Inputs, String?, Consent?, restoring: Bool, verified: Bool) {
        let account = currentAccount
        var consent = confirmedConsent()
        let restoring = !isDemo() && isRestoringAccount()
        #if DEBUG
        // Debug can stand in for a fresh grant to the newest named policy. It still needs an opted-in account.
        let assumedVersion = account != nil && Self.hasLaunchFlag("RyftCrashReportingAssumeConsent")
            ? CrashReportingPolicy.namingPolicyVersions.max() : nil
        if let version = assumedVersion, consent?.policyVersion != version {
            consent = Consent(policyVersion: version, grantedAt: .distantPast)
        }
        let assumesConsent = assumedVersion != nil
        #else
        let assumesConsent = false
        #endif
        let verified = assumesConsent || (verifiedGrant.map { $0.account == account && $0.consent == consent } ?? false)
        let inputs = Inputs(signedIn: account != nil, consentedVersion: consent?.policyVersion,
                            consentWithdrawn: consentWithdrawn(), enabled: isEnabled)
        return (inputs, account, consent, restoring, verified)
    }

    #if DEBUG
    private static func hasLaunchFlag(_ name: String) -> Bool {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-\(name)") else { return false }
        return arguments.dropFirst(index + 1).first == "YES"
    }
    #endif
}
