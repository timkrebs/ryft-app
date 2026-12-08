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
        rig.reporting.setEnabled(true)
        rig.deliverFreshGET(to: rig.reporting)
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts.isEmpty)
    }

    @Test func anOptedInSDKRunsUnderBothNamingVersions() throws {
        #expect(CrashReportingPolicy.namingPolicyVersions == ["2026-12-08", "2026-12-17"])
        let rig = try Rig()
        let previous = Consent(policyVersion: "2026-12-08", grantedAt: rig.grantedAt)
        rig.deliverFreshGET(to: rig.reporting)
        rig.reporting.setEnabled(true)
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts == [rig.configuration])
        #expect(rig.sdk.stops == 0)

        rig.inputs.consentedVersion = "2026-12-17"
        let current = Consent(policyVersion: "2026-12-17", grantedAt: rig.grantedAt)
        rig.reporting.confirmFetchedConsent(current, replacing: previous, for: rig.account)
        rig.reporting.reevaluate()
        // The new grant gets its own queue. The SDK starts again immediately under that grant.
        #expect(rig.sdk.starts == [rig.configuration, rig.configuration])
        #expect(rig.sdk.stops == 1)
        #expect(rig.reporting.answer == .optedIn)
    }

    @Test(arguments: [false, true])
    func unansweredAccountsAreOffAndTheLegacyKeyIsDiscarded(legacyOn: Bool) throws {
        let rig = try Rig()
        if legacyOn { rig.defaults.set(true, forKey: "crashReports.enabled") }

        #expect(!rig.reporting.isEnabled)
        #expect(rig.reporting.answer == nil)
        #expect(rig.defaults.object(forKey: "crashReports.enabled") == nil)
    }

    @Test func freshNamingConsentDoesNotStartWithoutOptIn() throws {
        let rig = try Rig()
        rig.deliverFreshGET(to: rig.reporting)
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts.isEmpty)

        rig.reporting.setAnswer(.optedOut)
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts.isEmpty)

        rig.reporting.setAnswer(.optedIn)
        #expect(rig.sdk.starts == [rig.configuration])
    }

    @Test func answersBelongToTheirAccounts() throws {
        let rig = try Rig()
        let first = rig.account
        rig.reporting.setAnswer(.optedIn)
        #expect(rig.reporting.isEnabled)

        rig.account = UUID().uuidString
        rig.deliverFreshGET(to: rig.reporting)
        #expect(!rig.reporting.isEnabled)
        #expect(rig.reporting.answer == nil)
        #expect(rig.sdk.starts.isEmpty)

        rig.account = first
        #expect(rig.reporting.answer == .optedIn)
        #expect(rig.reporting.isEnabled)
        rig.inputs.signedIn = false
        #expect(!rig.reporting.isEnabled)
        #expect(!rig.reporting.showsPrompt)
    }

    @Test func promptAvailabilityIsKnownBeforeStoreKitResolvesDistribution() throws {
        let rig = try Rig()
        let waiting = rig.makeReporting(sdk: rig.sdk, waitsForConfiguration: true)
        #expect(waiting.showsPrompt)
        #expect(!rig.makeReporting(sdk: NoopCrashReportingSDK()).showsPrompt)
        waiting.setAnswer(.optedIn)
        rig.deliverFreshGET(to: waiting)
        #expect(!waiting.showsPrompt)
        #expect(rig.sdk.starts.isEmpty)

        waiting.setConfiguration(rig.configuration)
        #expect(rig.sdk.starts == [rig.configuration])
    }

    @Test func demoIgnoresTheAccountAnswerAndNeverStarts() throws {
        let rig = try Rig()
        rig.reporting.setAnswer(.optedIn)
        rig.demo = true
        rig.deliverFreshGET(to: rig.reporting)
        rig.reporting.setAnswer(.optedOut)
        #expect(!rig.reporting.isEnabled)
        #expect(!rig.reporting.showsPrompt)
        #expect(rig.sdk.starts.isEmpty)
        rig.demo = false
        #expect(rig.reporting.answer == .optedIn)
    }

    @Test func profileSwitchStoresBothAnswersAndPurgesOnOptOut() throws {
        let rig = try Rig()
        rig.deliverFreshGET(to: rig.reporting)
        let key = CrashReporting.answerKey(rig.account)

        rig.reporting.setEnabled(true)
        #expect(rig.reporting.answer == .optedIn)
        #expect(rig.reporting.isEnabled)
        #expect(rig.defaults.string(forKey: key) == "in")
        #expect(rig.sdk.starts == [rig.configuration])
        let cache = try #require(rig.sdk.cacheDirectories.last)
        try Data("queued".utf8).write(to: cache.appendingPathComponent("queued-envelope"))

        rig.reporting.setEnabled(false)
        #expect(rig.reporting.answer == .optedOut)
        #expect(!rig.reporting.isEnabled)
        #expect(rig.defaults.string(forKey: key) == "out")
        #expect(rig.sdk.stops == 1)
        #expect(!FileManager.default.fileExists(atPath: rig.cacheDirectory.path))
    }

    @Test func decliningPurgesEvenBeforeTheSDKStarts() throws {
        let rig = try Rig()
        try FileManager.default.createDirectory(at: rig.cacheDirectory, withIntermediateDirectories: true)
        try Data("queued".utf8).write(to: rig.cacheDirectory.appendingPathComponent("queued-envelope"))

        rig.reporting.setAnswer(.optedOut)
        #expect(rig.reporting.answer == .optedOut)
        #expect(!rig.reporting.showsPrompt)
        #expect(rig.sdk.starts.isEmpty)
        #expect(rig.sdk.stops == 0)
        #expect(!FileManager.default.fileExists(atPath: rig.cacheDirectory.path))
    }

    @Test func optingInDiscardsReportsRetainedBeforeTheAnswer() throws {
        let rig = try Rig()
        rig.reporting.setEnabled(true)
        rig.deliverFreshGET(to: rig.reporting)
        let legacyCache = try #require(rig.sdk.cacheDirectories.last)
        let report = legacyCache.appendingPathComponent("queued-envelope")
        try Data("queued".utf8).write(to: report)
        rig.defaults.removeObject(forKey: CrashReporting.answerKey(rig.account))

        let nextSDK = RecordingSDK()
        let next = rig.makeReporting(sdk: nextSDK)
        next.setEnabled(true)
        #expect(!FileManager.default.fileExists(atPath: report.path))
        rig.deliverFreshGET(to: next)
        #expect(nextSDK.starts == [rig.configuration])
        #expect(nextSDK.cacheDirectories.last != legacyCache)
    }

    @Test func restoringAnOptedInAccountKeepsItsQueueUntilFreshConsent() throws {
        let rig = try Rig()
        rig.reporting.setEnabled(true)
        rig.deliverFreshGET(to: rig.reporting)
        let cache = try #require(rig.sdk.cacheDirectories.last)
        let report = cache.appendingPathComponent("queued-envelope")
        try Data("queued".utf8).write(to: report)

        let nextSDK = RecordingSDK()
        let next = rig.makeReporting(sdk: nextSDK)
        rig.inputs.signedIn = false
        rig.restoring = true
        next.reevaluate()
        #expect(nextSDK.starts.isEmpty)
        #expect(FileManager.default.fileExists(atPath: report.path))

        rig.inputs.signedIn = true
        rig.restoring = false
        rig.deliverFreshGET(to: next)
        #expect(nextSDK.cacheDirectories == [cache])
        #expect(FileManager.default.fileExists(atPath: report.path))
    }

    @Test func aNamingConsentStartsOnceWithExplicitOptIn() throws {
        let rig = try Rig()
        rig.reporting.setEnabled(true)
        #expect(rig.reporting.isEnabled)
        #expect(CrashReporting.shouldStart(rig.inputs))
        rig.deliverFreshGET(to: rig.reporting)
        rig.reporting.reevaluate()
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts == [rig.configuration])
        #expect(rig.sdk.stops == 0)
    }

    @Test func optingOutStopsImmediatelyAndSurvivesRelaunch() throws {
        let rig = try Rig()
        rig.reporting.setEnabled(true)
        rig.deliverFreshGET(to: rig.reporting)
        rig.reporting.reevaluate()
        rig.reporting.setEnabled(false)
        #expect(rig.sdk.stops == 1)

        let nextSDK = RecordingSDK()
        let next = rig.makeReporting(sdk: nextSDK)
        #expect(!next.isEnabled)
        rig.deliverFreshGET(to: next)
        next.reevaluate()
        #expect(nextSDK.starts.isEmpty)
        next.setEnabled(true)
        #expect(nextSDK.starts == [rig.configuration])
    }

    @Test func aWithdrawalStopsAStartedSDKAndPreventsRestart() throws {
        let rig = try Rig()
        rig.reporting.setEnabled(true)
        rig.deliverFreshGET(to: rig.reporting)
        rig.reporting.reevaluate()
        rig.inputs.consentWithdrawn = true
        rig.reporting.reevaluate()
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts.count == 1)
        #expect(rig.sdk.stops == 1)
    }

    @Test func signingOutStopsAStartedSDK() throws {
        let rig = try Rig()
        rig.reporting.setEnabled(true)
        rig.deliverFreshGET(to: rig.reporting)
        rig.reporting.reevaluate()
        rig.inputs.signedIn = false
        rig.reporting.reevaluate()
        #expect(rig.sdk.starts.count == 1)
        #expect(rig.sdk.stops == 1)
    }

    @Test func confirmedWithdrawalStopsInTheGETTurnAndALatePATCHCannotRestart() async throws {
        let rig = try Rig()
        let clock = TestClock()
        var granted = try Fixture.decode(User.self, "me")
        let env = rig.makeEnvironment(sdk: rig.sdk, clock: clock, account: granted.id)
        let state = AppState(env: env)
        env.crashReporting.setEnabled(true)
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

    enum FreshConsent: CaseIterable {
        case withdrawn, sameGrant, renewedGrant
    }

    @Test(arguments: FreshConsent.allCases)
    func coldLaunchKeepsQueuedEnvelopePendingUntilDelayedGETConfirmsOrWithdrawsConsent(answer: FreshConsent) async throws {
        let rig = try Rig()
        let clock = TestClock()
        var user = try Fixture.decode(User.self, "me")
        let grant = Consent(policyVersion: "2026-12-08", grantedAt: clock.now())
        user.consent = grant

        try FileManager.default.createDirectory(at: rig.directory, withIntermediateDirectories: true)
        let storeURL = rig.directory.appendingPathComponent("test.store")
        do {
            let env = rig.makeEnvironment(sdk: rig.sdk, clock: clock, account: user.id, store: TrainStore(url: storeURL))
            let state = AppState(env: env)
            env.crashReporting.setEnabled(true)
            #expect(await state.repository.store(fetchedUser: user, askedAt: clock.now()).committed().saved)
        }
        let original = try #require(rig.sdk.cacheDirectories.last)
        let report = original.appendingPathComponent("queued-envelope")
        try Data("queued".utf8).write(to: report)

        let coldSDK = RecordingSDK()
        let env = rig.makeEnvironment(sdk: coldSDK, clock: clock, account: user.id, store: TrainStore(url: storeURL))
        let state = AppState(env: env)
        try #require(env.confirmedConsent() == grant)
        env.crashReporting.reevaluate()
        #expect(coldSDK.starts.isEmpty)
        #expect(FileManager.default.fileExists(atPath: report.path))

        let askedAt = clock.now()
        clock.advance(by: .seconds(1))
        switch answer {
        case .withdrawn: user.consent = nil
        case .sameGrant: break
        case .renewedGrant: user.consent = Consent(policyVersion: grant.policyVersion, grantedAt: clock.now())
        }
        coldSDK.onStart = {
            #expect(FileManager.default.fileExists(atPath: report.path) == (answer == .sameGrant))
        }
        let ticket = state.repository.store(fetchedUser: user, askedAt: askedAt)
        #expect(env.confirmedConsent() == user.consent)
        switch answer {
        case .withdrawn:
            #expect(coldSDK.starts.isEmpty)
            #expect(!FileManager.default.fileExists(atPath: report.path))
        case .sameGrant:
            #expect(coldSDK.starts == [rig.configuration])
            #expect(coldSDK.cacheDirectories == [original])
            #expect(FileManager.default.fileExists(atPath: report.path))
        case .renewedGrant:
            #expect(coldSDK.starts == [rig.configuration])
            let replacement = try #require(coldSDK.cacheDirectories.last)
            #expect(replacement != original)
            #expect(!FileManager.default.fileExists(atPath: report.path))
        }
        #expect(await ticket.committed().saved)
    }

    @Test func retainedReportsArePurgedBeforeStartupOnDepartureOptOutAndGrantMismatch() throws {
        let rig = try Rig()
        let waitingSDK = RecordingSDK()
        let waiting = rig.makeEnvironment(sdk: waitingSDK, waitsForConfiguration: true)
        let state = AppState(env: waiting)
        rig.account = try #require(waiting.auth.accountID)
        rig.reporting.setEnabled(true)
        rig.deliverFreshGET(to: rig.reporting)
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
        next.setEnabled(true)
        rig.deliverFreshGET(to: next)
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
        rig.deliverFreshGET(to: optedOut)
        optedOut.setEnabled(true)
        let previousGrant = try #require(optedOutSDK.cacheDirectories.last)
        let previousGrantReport = previousGrant.appendingPathComponent("grant-envelope")
        try Data("queued".utf8).write(to: previousGrantReport)

        let sameGrantSDK = RecordingSDK()
        rig.deliverFreshGET(to: rig.makeReporting(sdk: sameGrantSDK))
        #expect(sameGrantSDK.cacheDirectories == [previousGrant])
        #expect(FileManager.default.fileExists(atPath: previousGrantReport.path))
        rig.grantedAt = rig.grantedAt.addingTimeInterval(1)
        let renewedSDK = RecordingSDK()
        rig.deliverFreshGET(to: rig.makeReporting(sdk: renewedSDK))
        let renewed = try #require(renewedSDK.cacheDirectories.last)
        #expect(renewed != previousGrant)
        #expect(!FileManager.default.fileExists(atPath: previousGrantReport.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: renewed.path).isEmpty)

        let lastReport = renewed.appendingPathComponent("account-envelope")
        try Data("queued".utf8).write(to: lastReport)
        rig.account = UUID().uuidString
        rig.defaults.set("in", forKey: CrashReporting.answerKey(rig.account))
        let newAccountSDK = RecordingSDK()
        rig.deliverFreshGET(to: rig.makeReporting(sdk: newAccountSDK))
        let newAccountPath = try #require(newAccountSDK.cacheDirectories.last)
        #expect(newAccountPath != renewed)
        #expect(!FileManager.default.fileExists(atPath: lastReport.path))
    }

    final class RecordingSDK: CrashReportingSDK {
        let canSend = true
        var starts: [CrashReportingConfiguration] = []
        var stops = 0
        var cacheDirectories: [URL] = []
        var onStart: (() -> Void)?

        func start(_ configuration: CrashReportingConfiguration, cacheDirectory: URL?) -> Bool {
            onStart?()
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
        let directory = URL.cachesDirectory.appendingPathComponent("ryft-test-crash-reports-\(UUID())", isDirectory: true)
        var cacheDirectory: URL { directory.appendingPathComponent("crash-reports", isDirectory: true) }
        var account = UUID().uuidString
        var grantedAt = Date(timeIntervalSince1970: 1_796_000_000)
        var demo = false
        var restoring = false
        var inputs: CrashReporting.Inputs
        lazy var reporting = makeReporting(sdk: sdk)

        init(inputs: CrashReporting.Inputs = .init(signedIn: true, consentedVersion: "2026-12-08",
                                                   consentWithdrawn: false, enabled: true)) throws {
            defaults = try #require(UserDefaults(suiteName: suite))
            self.inputs = inputs
        }

        deinit {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: directory)
        }

        private var consent: Consent? { inputs.consentedVersion.map { Consent(policyVersion: $0, grantedAt: grantedAt) } }

        func deliverFreshGET(to reporting: CrashReporting) {
            reporting.confirmFetchedConsent(consent, replacing: consent, for: account)
        }

        func makeReporting(sdk: CrashReportingSDK, waitsForConfiguration: Bool = false) -> CrashReporting {
            CrashReporting(sdk: sdk, defaults: defaults, configuration: waitsForConfiguration ? nil : configuration,
                           cacheDirectory: cacheDirectory, accountID: { [unowned self] in inputs.signedIn ? account : nil },
                           isDemo: { [unowned self] in demo },
                           isRestoringAccount: { [unowned self] in restoring },
                           confirmedConsent: { [unowned self] in consent },
                           consentWithdrawn: { [unowned self] in inputs.consentWithdrawn })
        }

        func makeEnvironment(sdk: RecordingSDK, clock: TestClock = TestClock(),
                             waitsForConfiguration: Bool = false, account: UUID? = nil,
                             store: TrainStore? = nil) -> AppEnvironment {
            let api = MockPlatformAPI()
            let settings = Settings(defaults: defaults)
            let auth = account.map {
                AuthService(client: MockAuthClient(session: .preview(id: $0)), settings: settings, defaults: defaults,
                            wipeLocalData: { _ in true })
            } ?? .preview()
            return AppEnvironment(settings: settings, health: MockHealthStore(), liveAPI: api,
                                  demoAPI: api, auth: auth, persistence: store ?? TrainStore(inMemory: true), clock: clock,
                                  notifier: MockNotifier(), flags: StaticFlags([:]), connectivity: .preview(online: true),
                                  defaults: defaults, demoOverride: false, crashReportingSDK: sdk,
                                  crashReportingConfiguration: waitsForConfiguration ? nil : configuration,
                                  crashReportingCacheDirectory: cacheDirectory)
        }
    }
}
