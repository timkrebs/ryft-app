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

    @Test func confirmedWithdrawalStopsInTheGETTurnAndALatePATCHCannotRestart() async throws {
        let rig = try Rig()
        let clock = TestClock()
        let env = rig.makeEnvironment(sdk: rig.sdk, clock: clock)
        let state = AppState(env: env)
        var granted = try Fixture.decode(User.self, "me")
        let grant = Consent(policyVersion: "2026-12-08", grantedAt: clock.now())
        granted.consent = grant
        let original = state.repository.store(fetchedUser: granted, askedAt: clock.now())
        env.crashReporting.reevaluate()
        try #require(rig.sdk.starts == [rig.configuration])
        #expect(await original.committed().saved)

        let patch = state.repository.userChange()
        var withdrawn = granted
        withdrawn.consent = nil
        clock.advance(by: .seconds(1))
        let stored = state.repository.store(fetchedUser: withdrawn, askedAt: clock.now())
        #expect(env.confirmedConsent() == nil)
        #expect(rig.sdk.stops == 1, "closure is synchronous before the write ticket is awaited")
        #expect(await stored.committed().saved)

        var patched = granted
        patched.birthYear = 1991
        #expect(await state.repository.store(user: patched, asOf: patch).committed().saved)
        #expect(state.repository.user()?.birthYear == 1991)
        #expect(state.repository.user()?.consent == grant, "the delayed profile answer was accepted")
        env.crashReporting.reevaluate()
        #expect(env.confirmedConsent() == nil)
        #expect(rig.sdk.starts == [rig.configuration])
        withExtendedLifetime(state) {}
    }

    @Test func retainedReportsArePurgedBeforeStartupOnDepartureOptOutAndGrantMismatch() throws {
        let rig = try Rig()
        let waitingSDK = RecordingSDK()
        let waiting = rig.makeEnvironment(sdk: waitingSDK, waitsForConfiguration: true)
        let state = AppState(env: waiting)
        rig.account = try #require(waiting.auth.accountID)
        rig.reporting.reevaluate()
        let original = try #require(rig.sdk.cacheDirectories.last)
        let report = original.appendingPathComponent("queued-envelope")
        try Data("queued".utf8).write(to: report)

        waiting.confirmedConsent = { Consent(policyVersion: "2026-12-08", grantedAt: rig.grantedAt) }
        waiting.crashReporting.reevaluate()
        #expect(FileManager.default.fileExists(atPath: report.path))
        #expect(waitingSDK.starts.isEmpty)
        let incoming = UUID().uuidString
        state.accountWillChange(from: rig.account, to: incoming, reason: nil)
        #expect(!FileManager.default.fileExists(atPath: report.path))
        rig.account = incoming
        let nextSDK = RecordingSDK()
        let next = rig.makeReporting(sdk: nextSDK, waitsForConfiguration: true)
        next.setConfiguration(rig.configuration)
        let replacement = try #require(nextSDK.cacheDirectories.last)
        #expect(replacement != original)
        #expect(try FileManager.default.contentsOfDirectory(atPath: replacement.path).isEmpty)

        let secondReport = replacement.appendingPathComponent("queued-crash")
        try Data("queued".utf8).write(to: secondReport)
        let optedOutSDK = RecordingSDK()
        let optedOut = rig.makeReporting(sdk: optedOutSDK, waitsForConfiguration: true)
        optedOut.setEnabled(false)
        #expect(!FileManager.default.fileExists(atPath: secondReport.path))
        optedOut.setConfiguration(rig.configuration)
        #expect(optedOutSDK.starts.isEmpty)
        optedOut.setEnabled(true)
        let previousGrant = try #require(optedOutSDK.cacheDirectories.last)
        let previousGrantReport = previousGrant.appendingPathComponent("grant-envelope")
        try Data("queued".utf8).write(to: previousGrantReport)

        let sameGrantSDK = RecordingSDK()
        rig.makeReporting(sdk: sameGrantSDK).reevaluate()
        #expect(sameGrantSDK.cacheDirectories == [previousGrant])
        #expect(FileManager.default.fileExists(atPath: previousGrantReport.path))
        rig.grantedAt = rig.grantedAt.addingTimeInterval(1)
        let renewedSDK = RecordingSDK()
        rig.makeReporting(sdk: renewedSDK).reevaluate()
        let renewed = try #require(renewedSDK.cacheDirectories.last)
        #expect(renewed != previousGrant)
        #expect(!FileManager.default.fileExists(atPath: previousGrantReport.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: renewed.path).isEmpty)

        let lastReport = renewed.appendingPathComponent("account-envelope")
        try Data("queued".utf8).write(to: lastReport)
        rig.account = UUID().uuidString
        let newAccountSDK = RecordingSDK()
        rig.makeReporting(sdk: newAccountSDK).reevaluate()
        let newAccountPath = try #require(newAccountSDK.cacheDirectories.last)
        #expect(newAccountPath != renewed)
        #expect(!FileManager.default.fileExists(atPath: lastReport.path))
    }

    private final class RecordingSDK: CrashReportingSDK {
        var starts: [CrashReportingConfiguration] = []
        var stops = 0
        var cacheDirectories: [URL] = []

        func start(_ configuration: CrashReportingConfiguration, cacheDirectory: URL?) -> Bool {
            starts.append(configuration)
            if let cacheDirectory { cacheDirectories.append(cacheDirectory) }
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
        let cacheDirectory = URL.cachesDirectory.appendingPathComponent("ryft-test-crash-reports-\(UUID())", isDirectory: true)
        var account = UUID().uuidString
        var grantedAt = Date(timeIntervalSince1970: 1_796_000_000)
        var inputs: CrashReporting.Inputs
        lazy var reporting = makeReporting(sdk: sdk)

        init(inputs: CrashReporting.Inputs = .init(signedIn: true, consentedVersion: "2026-12-08",
                                                   consentWithdrawn: false, enabled: true)) throws {
            defaults = try #require(UserDefaults(suiteName: suite))
            self.inputs = inputs
        }

        deinit {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: cacheDirectory)
        }

        func makeReporting(sdk: RecordingSDK, waitsForConfiguration: Bool = false) -> CrashReporting {
            CrashReporting(sdk: sdk, defaults: defaults, configuration: waitsForConfiguration ? nil : configuration,
                           cacheDirectory: cacheDirectory, accountID: { [unowned self] in inputs.signedIn ? account : nil },
                           confirmedConsent: { [unowned self] in
                               inputs.consentedVersion.map { Consent(policyVersion: $0, grantedAt: grantedAt) }
                           },
                           consentWithdrawn: { [unowned self] in inputs.consentWithdrawn })
        }

        func makeEnvironment(sdk: RecordingSDK, clock: TestClock = TestClock(),
                             waitsForConfiguration: Bool = false) -> AppEnvironment {
            let api = MockPlatformAPI()
            return AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api,
                                  demoAPI: api, auth: .preview(), persistence: TrainStore(inMemory: true), clock: clock,
                                  notifier: MockNotifier(), flags: StaticFlags([:]), connectivity: .preview(online: true),
                                  defaults: defaults, demoOverride: false, crashReportingSDK: sdk,
                                  crashReportingConfiguration: waitsForConfiguration ? nil : configuration,
                                  crashReportingCacheDirectory: cacheDirectory)
        }
    }
}
