import Foundation
import Observation
#if DEBUG
import OSLog
#endif

@MainActor
protocol CrashReportingSDK {
    func start(_ configuration: CrashReportingConfiguration) -> Bool
    func stop()
    #if DEBUG
    func captureTestError(message: String)
    #endif
}

struct NoopCrashReportingSDK: CrashReportingSDK {
    nonisolated init() {}
    func start(_ configuration: CrashReportingConfiguration) -> Bool { false }
    func stop() {}
    #if DEBUG
    func captureTestError(message: String) {}
    #endif
}

enum CrashReportingPolicy {
    /// Exact privacy versions that name Sentry. Each later policy that names it must add its own version here.
    nonisolated static let namingPolicyVersions: Set<String> = ["2026-12-08"]
}

/// Owns the install's preference and the lifetime of the crash-reporting SDK.
@MainActor
@Observable
final class CrashReporting {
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

    nonisolated static let enabledKey = "crashReports.enabled"

    private let sdk: CrashReportingSDK
    private let defaults: UserDefaults
    private let signedIn: @MainActor () -> Bool
    private let consentedVersion: @MainActor () -> String?
    private let consentWithdrawn: @MainActor () -> Bool
    @ObservationIgnored private var configuration: CrashReportingConfiguration?
    @ObservationIgnored private var isRunning = false
    @ObservationIgnored private var observing = false

    // UserDefaults supplies the persisted preference and this revision makes writes observable.
    private var preferenceRevision = 0
    var isEnabled: Bool {
        _ = preferenceRevision
        return defaults.object(forKey: Self.enabledKey) == nil || defaults.bool(forKey: Self.enabledKey)
    }

    #if DEBUG
    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "crash-reporting")
    #endif

    init(sdk: CrashReportingSDK = NoopCrashReportingSDK(), defaults: UserDefaults,
         configuration: CrashReportingConfiguration?, signedIn: @escaping @MainActor () -> Bool,
         consentedVersion: @escaping @MainActor () -> String?, consentWithdrawn: @escaping @MainActor () -> Bool) {
        self.sdk = sdk
        self.defaults = defaults
        self.configuration = configuration
        self.signedIn = signedIn
        self.consentedVersion = consentedVersion
        self.consentWithdrawn = consentWithdrawn
    }

    nonisolated static func shouldStart(_ inputs: Inputs) -> Bool { inputs.stopReason == nil }

    func setEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Self.enabledKey)
        preferenceRevision += 1
        reevaluate()
    }

    /// Release resolves the app's distribution through StoreKit before the SDK can start.
    func setConfiguration(_ configuration: CrashReportingConfiguration) {
        guard self.configuration == nil else { return }
        self.configuration = configuration
        reevaluate()
    }

    func reevaluate() {
        if let reason = readInputs().stopReason {
            guard isRunning else { return }
            sdk.stop()
            isRunning = false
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
        guard !isRunning, let configuration, sdk.start(configuration) else { return }
        isRunning = true
        #if DEBUG
        Self.log.debug("crash reporting started")
        if Self.hasLaunchFlag("RyftSentryTestError") {
            let message = "Sentry test error \(Int(Date().timeIntervalSince1970))"
            sdk.captureTestError(message: message)
            Self.log.debug("\(message, privacy: .public)")
        }
        #endif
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

    private func readInputs() -> Inputs {
        var inputs = Inputs(signedIn: signedIn(), consentedVersion: consentedVersion(),
                            consentWithdrawn: consentWithdrawn(), enabled: isEnabled)
        #if DEBUG
        // `-RyftCrashReportingAssumeConsent YES` (Debug only, compiled out of Release) stands in for a signed-in
        // account that agreed to the newest listed version, so a simulator without an account can prove the send.
        // A withdrawal and the switch still decide.
        if Self.hasLaunchFlag("RyftCrashReportingAssumeConsent") {
            inputs.signedIn = true
            inputs.consentedVersion = CrashReportingPolicy.namingPolicyVersions.max()
        }
        #endif
        return inputs
    }

    #if DEBUG
    private static func hasLaunchFlag(_ name: String) -> Bool {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-\(name)") else { return false }
        return arguments.dropFirst(index + 1).first == "YES"
    }
    #endif
}
