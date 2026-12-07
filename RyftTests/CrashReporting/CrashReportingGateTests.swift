import Foundation
import Testing
@testable import Ryft

@Suite("Crash reporting: consent and preference")
@MainActor
struct CrashReportingGateTests {
    @Test(arguments: [
        CrashReporting.Inputs(signedIn: false, consentedVersion: "2026-12-08", consentWithdrawn: false, enabled: true),
        CrashReporting.Inputs(signedIn: true, consentedVersion: nil, consentWithdrawn: false, enabled: true),
        CrashReporting.Inputs(signedIn: true, consentedVersion: "2026-12-01", consentWithdrawn: false, enabled: true),
        CrashReporting.Inputs(signedIn: true, consentedVersion: "2026-12-09", consentWithdrawn: false, enabled: true),
        CrashReporting.Inputs(signedIn: true, consentedVersion: "2026-12-08", consentWithdrawn: true, enabled: true),
    ])
    func aClosedGateNeverStartsTheSDK(inputs: CrashReporting.Inputs) throws {
        let rig = try Rig(inputs: inputs)
        #expect(!CrashReporting.shouldStart(inputs))
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts.isEmpty)
    }

    @Test func aNamingConsentStartsOnceWithTheDefaultOn() throws {
        let rig = try Rig()
        #expect(rig.reporting.isEnabled)
        #expect(CrashReporting.shouldStart(rig.inputs))
        rig.reporting.reevaluate()
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts == [rig.configuration])
        #expect(rig.sdk.stops == 0)
    }

    @Test func optingOutStopsImmediatelyAndSurvivesRelaunch() throws {
        let rig = try Rig()
        rig.reporting.reevaluate()
        rig.reporting.setEnabled(false)
        #expect(rig.sdk.stops == 1)

        let nextSDK = RecordingSDK()
        let next = rig.makeReporting(sdk: nextSDK)
        #expect(!next.isEnabled)
        next.reevaluate()
        #expect(nextSDK.starts.isEmpty)
        next.setEnabled(true)
        #expect(nextSDK.starts == [rig.configuration])
    }

    @Test func aWithdrawalStopsAStartedSDKAndPreventsRestart() throws {
        let rig = try Rig()
        rig.reporting.reevaluate()
        rig.inputs.consentWithdrawn = true
        rig.reporting.reevaluate()
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts.count == 1)
        #expect(rig.sdk.stops == 1)
    }

    @Test func signingOutStopsAStartedSDK() throws {
        let rig = try Rig()
        rig.reporting.reevaluate()
        rig.inputs.signedIn = false
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts.count == 1)
        #expect(rig.sdk.stops == 1)
    }

    private final class RecordingSDK: CrashReportingSDK {
        var starts: [CrashReportingConfiguration] = []
        var stops = 0

        func start(_ configuration: CrashReportingConfiguration) -> Bool {
            starts.append(configuration)
            return true
        }

        func stop() { stops += 1 }

        #if DEBUG
        func captureTestError(message: String) {}
        #endif
    }

    @MainActor
    private final class Rig {
        let configuration = CrashReportingConfiguration(bundleID: "dev.timkrebs.ryft", version: "1.0", build: "42",
                                                        debug: false, isTestFlight: false)
        let sdk = RecordingSDK()
        let defaults: UserDefaults
        let suite = "ryft.test.crash-reporting.\(UUID().uuidString)"
        var inputs: CrashReporting.Inputs
        lazy var reporting = makeReporting(sdk: sdk)

        init(inputs: CrashReporting.Inputs = .init(signedIn: true, consentedVersion: "2026-12-08",
                                                   consentWithdrawn: false, enabled: true)) throws {
            defaults = try #require(UserDefaults(suiteName: suite))
            self.inputs = inputs
        }

        deinit { defaults.removePersistentDomain(forName: suite) }

        func makeReporting(sdk: RecordingSDK) -> CrashReporting {
            CrashReporting(sdk: sdk, defaults: defaults, configuration: configuration,
                           signedIn: { [unowned self] in inputs.signedIn },
                           consentedVersion: { [unowned self] in inputs.consentedVersion },
                           consentWithdrawn: { [unowned self] in inputs.consentWithdrawn })
        }
    }
}
