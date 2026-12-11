import Foundation
import Testing
@testable import Ryft

// RFT-171, coach A4 PR A (design note §1, §8.2): the status store on the demo platform. Synthetic data only.

/// `today.recommendation` as the live `FlagStore` has it: observable, so the store sees the gate move.
@MainActor
@Observable
private final class GateFlags: FeatureFlagProvider {
    var on = true
    @ObservationIgnored var onNewest: (@MainActor () -> Void)?
    var newestAnalytics: AnalyticsConfig? { nil }
    var plusConfig: PlusConfig? { nil }
    var newestPlus: PlusConfig? { nil }
    func isOn(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation && on }
    func source(of flag: FeatureFlag) -> FlagSource { .override }
    func newest(_ flag: FeatureFlag) -> Bool { isOn(flag) }
    func known(_ flag: FeatureFlag) -> Bool? { isOn(flag) }
}

@MainActor
private struct StatusRig {
    let api = MockPlatformAPI(flags: ["today.recommendation": true])
    let clock = TestClock()
    let sink = FakeAnalyticsSink()
    let env: AppEnvironment
    let store: AthleteStatusStore

    init(flags: [FeatureFlag: Bool] = [.todayRecommendation: true, .analyticsEnabled: true], online: Bool = true,
         provider: GateFlags? = nil, auth: AuthService? = nil) {
        if let provider {
            let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
            api.now = { [clock] in clock.now() }
            env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api,
                                 demoAPI: api, auth: .preview(), persistence: TrainStore(inMemory: true), clock: clock,
                                 notifier: MockNotifier(), flags: provider, connectivity: .preview(online: online),
                                 defaults: defaults, demoOverride: false)
            env.reads.random = { $0.lowerBound }
            env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
        } else {
            env = .test(api: api, clock: clock, auth: auth, flags: flags, online: online, analyticsSink: sink)
        }
        env.confirmedConsent = { StatusRig.grant }
        store = AthleteStatusStore(env: env)
    }

    nonisolated static let grant = Consent(policyVersion: "2026-12-01", grantedAt: Date(timeIntervalSince1970: 1_796_000_000))
    nonisolated static let otherGrant = Consent(policyVersion: "2026-12-01",
                                                grantedAt: Date(timeIntervalSince1970: 1_796_000_100))

    func day(_ shift: Int = 0) -> String { AccountClock(accountTimeZone: nil).day(at: clock.now(), shifting: shift) }

    var reads: Int { api.count("status") }
    var writes: Int { api.count("putStatus") }

    /// A status stored on the platform, as another device would have set it.
    func stored(_ status: StatusInput, until: Int? = nil) async throws {
        _ = try await api.putStatus(StatusPut(status: status, until: until.map(day)))
    }

    /// `today.recommendation` off for the account on the server: a status other than `normal` is `404` without a code.
    func serverFlagOff() {
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 21_600,
                                        privacyPolicyVersion: MockData.policyVersion)
    }
}

@MainActor
private final class Written {
    var at: [Date] = []
}

/// A value a task sets when it finishes.
@MainActor
private final class Box<T> {
    var value: T?
}

/// Answers every request with one scripted reply and records it (its own state: other suites' stubs run in parallel).
private final class BoundStatusURLProtocol: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var reply: (status: Int, body: Data) = (200, Data())
    nonisolated(unsafe) private static var seen: [URLRequest] = []

    static func script(status: Int, body: Data) {
        lock.withLock { reply = (status, body); seen = [] }
    }

    static var requests: [URLRequest] { lock.withLock { seen } }

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let reply = Self.lock.withLock { () -> (status: Int, body: Data) in
            Self.seen.append(request)
            return Self.reply
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

/// The account's bearer, handed out only once the test lets it: the window in which another account can be published.
private final class HeldTokens: AccessTokenProvider, @unchecked Sendable {
    let auth: AuthService
    let hold = RequestHold()

    init(auth: AuthService) { self.auth = auth }

    func accessToken() async throws -> String {
        await hold.wait()
        return try await auth.accessToken()
    }

    func refreshedAccessToken() async throws -> String { try await auth.refreshedAccessToken() }
    func rejectedAfterRefresh() async { await auth.rejectedAfterRefresh() }
}

/// A write that may have saved, with an older read out: who stored what, what the write sends, what RYFT holds after it.
struct LostAnswerCase: Sendable, CustomTestStringConvertible {
    let before: StatusInput?
    let sent: StatusInput
    var testDescription: String { "\(before.map(\.rawValue) ?? "none") → \(sent.rawValue)" }
}

@Suite("Athlete status store")
@MainActor
struct AthleteStatusStoreTests {
    @Test func aConfirmedStatusWriteTracksTheActionWithoutTheStatusOrDates() async {
        let rig = StatusRig()
        var tracked: [AnalyticsEvent] = []
        rig.env.analytics.onTrack = { tracked.append($0) }

        #expect(await rig.store.set(.sick, until: rig.day(1)) == .saved)
        #expect(tracked == [.coachAction(.statusSet)])
        #expect(tracked.first?.properties == ["action": "status_set"])
    }

    // MARK: the gate

    @Test func gateOffSendsNothing() async {
        let rig = StatusRig(flags: [.todayRecommendation: false])
        #expect(!rig.store.canSetStatus)
        await rig.store.open()
        #expect(await rig.store.set(.sick, until: nil) == .dropped)
        #expect(rig.reads == 0 && rig.writes == 0)
        #expect(rig.store.state == nil)
    }

    // MARK: the read

    @Test func openReadsTheStateOnce() async throws {
        let rig = StatusRig()
        try await rig.stored(.travelling, until: 3)
        await rig.store.open()
        #expect(rig.reads == 1)
        #expect(rig.store.current?.status == .travelling)
        #expect(rig.store.current?.until == rig.day(3))
        #expect(rig.store.availability == .live)
        #expect(rig.store.fetchedAt == rig.clock.now())
        #expect(rig.store.canSetStatus)
    }

    /// `404` without a code on `GET` (an older server): the control goes, and a second open asks nothing.
    @Test func readNotServedHidesTheControl() async {
        let rig = StatusRig()
        rig.api.statusLive = false
        await rig.store.open()
        #expect(rig.store.availability == .notServed)
        #expect(!rig.store.canSetStatus)
        await rig.store.open()
        #expect(rig.reads == 1)
    }

    // MARK: the write

    @Test func setSickStoresTheAnswerAndRereadsTheBrief() async {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        #expect(await rig.store.set(.sick, until: nil) == .saved)
        #expect(rig.writes == 1)
        #expect(rig.api.storedStatus.map(\.status) == [.sick])
        #expect(rig.api.storedStatus.first?.from == rig.day(), "from today: nothing back-dated")
        #expect(rig.store.current?.status == .sick)
        #expect(rig.store.current?.until == nil)
        #expect(!rig.store.writing)
        #expect(written.at == [rig.clock.now()], "the brief, today and the trends are told, at the env clock's time")
    }

    @Test func untilIsSentForAStatusAndDroppedForNormal() async {
        let rig = StatusRig()
        #expect(await rig.store.set(.travelling, until: rig.day(4)) == .saved)
        #expect(rig.store.current?.until == rig.day(4))
        rig.clock.advance(by: .seconds(60))
        #expect(await rig.store.set(.normal, until: rig.day(4)) == .saved)
        #expect(rig.store.current == nil || rig.store.state?.status.isNormal == true)
    }

    /// `404` on a status other than `normal`: the flag is off for the account. The control goes; nothing is dropped; a
    /// change of the gate, the account or the confirmed grant starts over.
    @Test func nonNormal404HidesTheControlAndDropsNothing() async throws {
        let rig = StatusRig()
        try await rig.stored(.sick)
        await rig.store.open()
        let before = rig.store.state
        rig.serverFlagOff()

        #expect(await rig.store.set(.injured, until: nil) == .notAvailable)
        #expect(rig.store.availability == .notWritable)
        #expect(!rig.store.canSetStatus)
        #expect(rig.store.state == before, "what RYFT answered stays")
        #expect(rig.api.storedStatus.map(\.status) == [.sick])
        #expect(await rig.store.set(.injured, until: nil) == .notAvailable)
        #expect(rig.writes == 2, "the other device's and the refused one: nothing more is sent")

        // Another confirmed grant: the verdict was reached under the old one.
        rig.env.confirmedConsent = { StatusRig.otherGrant }
        #expect(rig.store.availability == .unknown)
        #expect(rig.store.canSetStatus)

        // An account change (`forget`, as `ScreenModels` wires it): memory goes.
        #expect(await rig.store.set(.injured, until: nil) == .notAvailable)
        rig.store.forget()
        #expect(rig.store.availability == .unknown && rig.store.state == nil)
        #expect(rig.store.canSetStatus)
    }

    @Test func theGateMovingStartsOver() async throws {
        let flags = GateFlags()
        let rig = StatusRig(provider: flags)
        rig.serverFlagOff()
        #expect(await rig.store.set(.sick, until: nil) == .notAvailable)
        #expect(rig.store.availability == .notWritable)

        flags.on = false
        #expect(await eventually { rig.store.availability == .unknown }, "the gate went off: the verdict goes")
        #expect(!rig.store.canSetStatus)
        flags.on = true
        #expect(rig.store.canSetStatus)
    }

    /// `normal` refused with `404` is an older server (`notServed`), not the flag.
    @Test func normal404IsNotServed() async {
        let rig = StatusRig()
        rig.api.faults["putStatus"] = .init(.notFound)
        #expect(await rig.store.set(.normal, until: nil) == .notAvailable)
        #expect(rig.store.availability == .notServed)
    }

    // MARK: consent

    @Test func consentRequiredStoresNothingAndMovesNoGate() async {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        rig.api.statusConsentNamed = false
        let revision = rig.env.consent.revision
        #expect(await rig.store.set(.sick, until: nil) == .consentRequired(canHelp: false))
        #expect(rig.api.storedStatus.isEmpty)
        #expect(rig.store.state == nil)
        #expect(written.at.isEmpty)
        #expect(rig.env.consent.refusals.isEmpty, "no app-wide consent gate")
        #expect(rig.env.consent.revision == revision)
        #expect(rig.store.canSetStatus, "the control stays")
        #expect(await rig.store.set(.normal, until: nil) == .saved, "No status still goes through")
    }

    @Test func consentRequiredOffersTheScreenOnlyWhenItCanHelp() async {
        let january = "2027-01-15"
        let rig = StatusRig()
        rig.api.statusConsentNamed = false
        rig.env.consent.namedStatusVersions = [january]
        rig.env.consent.received(RemoteConfig(flags: [:], evaluatedAt: rig.clock.now(), ttlSec: 21_600,
                                              privacyPolicyVersion: january),
                                 at: rig.clock.now(), binding: AccountBinding(rig.env))
        #expect(await rig.store.set(.sick, until: nil) == .consentRequired(canHelp: true))

        var opened = 0
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"), openConsent: { opened += 1 })
        await model.load()
        model.select(.injured)
        #expect(await model.save() == false)
        #expect(model.notice == .consent(canHelp: true))
        model.reviewConsent()
        #expect(opened == 1)

        // Already agreed to the version in force: the screen can't add anything, so it isn't offered.
        rig.env.confirmedConsent = { Consent(policyVersion: january, grantedAt: Date(timeIntervalSince1970: 1_800_000_000)) }
        #expect(await model.save() == false)
        #expect(model.notice == .consent(canHelp: false))
        model.reviewConsent()
        #expect(opened == 1)
    }

    /// Review A17 (PR C): while the consent notice is up for a status other than "No status", Save is disabled (a save
    /// would be refused again); "No status" stays saveable; a new grant (an agreement on the consent screen) lets it go.
    @Test func consentNoticeDisablesSaveButNotNoStatus() async throws {
        let rig = StatusRig()
        // A stored status, so that both another status and "No status" are changes the sheet can save.
        try await rig.stored(.travelling)
        rig.api.statusConsentNamed = false
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"))
        await model.load()
        model.select(.sick)
        #expect(model.canSave)
        #expect(await model.save() == false)
        #expect(model.notice == .consent(canHelp: false))
        #expect(!model.canSave, "a save would be refused again")
        model.select(.injured)
        #expect(!model.canSave, "any status but No status: still refused")
        #expect(await model.save() == false)
        #expect(rig.writes == 2, "the stored status and one refused save: nothing more is sent")

        model.select(.normal)
        #expect(model.canSave, "No status is never refused for consent")
        model.select(.sick)
        #expect(!model.canSave)

        rig.env.confirmedConsent = { StatusRig.otherGrant }
        #expect(model.canSave, "a new grant: Save can go again")
    }

    // MARK: failures

    @Test func fieldErrorKeepsTheSheet() async {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        if case .invalidDate = await rig.store.set(.travelling, until: "2026-13-45") {} else {
            Issue.record("a 400 is a date that can't be used")
        }
        rig.api.faults["putStatus"] = .init(.status(422, retryAfter: nil), times: 1)
        if case .invalidDate = await rig.store.set(.travelling, until: rig.day(2)) {} else {
            Issue.record("a 422 is a date that can't be used")
        }
        #expect(rig.store.canSetStatus && written.at.isEmpty && rig.api.storedStatus.isEmpty)

        rig.api.faults["putStatus"] = .init(.status(422, retryAfter: nil), times: 1)
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"))
        await model.load()
        model.select(.travelling)
        model.setEndsOnDate(true)
        #expect(await model.save() == false, "the sheet stays open")
        if case .invalidDate = model.notice {} else { Issue.record("the date notice shows") }
        #expect(model.selection == .travelling && model.endsOnDate, "the draft is kept")
        #expect(model.canSave, "and can be sent again")
    }

    /// No answer in time (it may have saved): `GET` is asked again before the sheet answers. It shows what was sent, so the
    /// write counts as saved, and the brief, today's scores and the trends are told (review A1).
    @Test func noAnswerRereads() async {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        rig.api.losesNextStatusAnswer = APIError.transport(URLError(.timedOut))
        let result = await rig.store.set(.travelling, until: rig.day(3))
        #expect(result == .saved, "the re-read shows the sent status: \(result)")
        #expect(rig.writes == 1, "Try again isn't needed")
        #expect(rig.reads == 1, "read again")
        #expect(rig.store.current?.status == .travelling && rig.store.current?.until == rig.day(3))
        #expect(rig.store.availability == .live)
        #expect(!rig.store.writing)
        #expect(written.at == [rig.clock.now()], "the brief reads again, trends go stale, Today revalidates")
    }

    /// No answer, and the re-read shows nothing was stored and nothing else changed: not saved, and nothing is told.
    @Test func noAnswerNotStoredTellsNothing() async {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        await rig.store.open()
        rig.api.faults["putStatus"] = .init(.timeout, times: 1)
        let result = await rig.store.set(.sick, until: nil)
        if case .failed(.noAnswer, _) = result {} else { Issue.record("no answer: \(result)") }
        #expect(rig.reads == 2, "read again")
        #expect(rig.store.state == .empty)
        #expect(written.at.isEmpty, "the state is as it was: nothing to read again")
    }

    /// The re-read shows a state other than before the write (another device's): not this write's, so it failed, but the
    /// brief and the trends are told all the same.
    @Test func rereadShowingAnotherChangeTellsTheBrief() async throws {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        await rig.store.open()
        try await rig.stored(.injured)
        rig.api.faults["putStatus"] = .init(.status(500, retryAfter: nil), times: 1)
        let result = await rig.store.set(.sick, until: nil)
        if case .failed(.serverError, _) = result {} else { Issue.record("server error: \(result)") }
        #expect(rig.store.current?.status == .injured)
        #expect(written.at == [rig.clock.now()])
    }

    /// A `5xx` after the write went through: the re-read shows it stored, so it is saved and told (review A1, A2).
    @Test func serverErrorThatSavedIsSaved() async {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        rig.api.losesNextStatusAnswer = APIError.http(503, "unavailable")
        #expect(await rig.store.set(.sick, until: nil) == .saved)
        #expect(rig.reads == 1)
        #expect(rig.store.current?.status == .sick)
        #expect(written.at == [rig.clock.now()])

        // No status, the same way: the re-read shows none.
        rig.clock.advance(by: .seconds(60))
        rig.api.losesNextStatusAnswer = APIError.http(502, "bad gateway")
        #expect(await rig.store.set(.normal, until: nil) == .saved)
        #expect(rig.store.state?.status.isNormal == true)
        #expect(written.at.count == 2)
    }

    /// `5xx` reads again as well (`SettingsWriteFailure.rereads`); `429` changed nothing, so nothing is asked.
    @Test func serverErrorRereadsBusyDoesnt() async {
        let rig = StatusRig()
        rig.api.faults["putStatus"] = .init(.status(500, retryAfter: nil), times: 1)
        let result = await rig.store.set(.sick, until: nil)
        if case .failed(.serverError, _) = result {} else { Issue.record("server error: \(result)") }
        #expect(rig.reads == 1)
        rig.api.faults["putStatus"] = .init(.tooManyRequests, times: 1)
        let busy = await rig.store.set(.sick, until: nil)
        if case .failed(.busy, _) = busy {} else { Issue.record("busy: \(busy)") }
        #expect(rig.reads == 1)
    }

    /// The sheet: a write whose answer was lost but whose re-read shows the draft stored closes as saved, with the
    /// announcement (review A2).
    @Test func sheetTakesARereadShowingTheDraftAsSaved() async {
        let rig = StatusRig()
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"))
        await model.load()
        model.select(.sick)
        rig.api.losesNextStatusAnswer = APIError.http(500, "internal")
        #expect(await model.save(), "the sheet closes")
        #expect(model.announcement == model.setAnnouncement)
        #expect(model.notice == nil)
    }

    /// The sheet's words for a write that failed: "Nothing was changed" only where it's true (`429`, a refusal); a `5xx` or
    /// no answer may have saved, and Try again stays live after the re-read (review A2).
    @Test func sheetSaysNothingChangedOnlyWhereItsTrue() async {
        let rig = StatusRig()
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"))
        await model.load()
        model.select(.sick)

        rig.api.faults["putStatus"] = .init(.status(503, retryAfter: nil), times: 1)
        #expect(await model.save() == false)
        guard case .failed(let failure, _) = model.notice else { Issue.record("a failure shows"); return }
        #expect(failure == .serverError)
        let unsure = model.failureMessage(failure)
        #expect(!unsure.contains("Nothing was changed"), "a 5xx may have saved: \(unsure)")
        #expect(unsure.contains("may not have saved"))
        #expect(model.canSave, "Try again can go")
        #expect(!model.failureMessage(.noAnswer).contains("Nothing was changed"))

        for failure in [SettingsWriteFailure.busy, .refused] {
            #expect(model.failureMessage(failure).contains("Nothing was changed"), "\(failure)")
        }
    }

    // MARK: reads and writes in flight

    /// A `GET` answered before a write landed comes back after it: it doesn't overwrite the write's answer (review A3).
    @Test(.timeLimit(.minutes(1)))
    func aReadAskedBeforeAWriteDoesntOverwriteIt() async {
        let rig = StatusRig()
        let hold = RequestHold()
        rig.api.beforeStatus = { await hold.wait() }
        let store = rig.store
        let reading = Task { await store.open() }
        #expect(await eventually { hold.waiting == 1 }, "the read has answered no status; the answer is on its way")
        rig.api.beforeStatus = nil

        rig.clock.advance(by: .seconds(1))
        #expect(await store.set(.sick, until: nil) == .saved)
        hold.release()
        #expect(await reading.value == nil)
        #expect(store.current?.status == .sick, "the older answer doesn't overwrite the write's")

        // The next opening reads again, and takes its answer.
        rig.clock.advance(by: .seconds(1))
        await store.open()
        #expect(rig.reads == 2)
        #expect(store.current?.status == .sick)
    }

    @Test func offlineSendsNothing() async {
        let rig = StatusRig(online: false)
        #expect(await rig.store.set(.sick, until: nil) == .offline)
        #expect(rig.writes == 0)
        let model = AthleteStatusSheetModel(store: rig.store)
        model.select(.sick)
        #expect(model.isOffline && !model.canSave)
    }

    @Test func oneWriteAtATime() async throws {
        let rig = StatusRig()
        let hold = RequestHold()
        rig.api.beforePutStatus = { await hold.wait() }
        let store = rig.store
        let first = Task { await store.set(.sick, until: nil) }
        #expect(await eventually { hold.waiting == 1 })
        #expect(store.writing)
        #expect(await store.set(.injured, until: nil) == .busy)
        hold.release()
        #expect(await first.value == .saved)
        #expect(rig.writes == 1)
    }

    // MARK: the account

    @Test(.timeLimit(.minutes(1)))
    func lateAnswerAfterAccountSwitchIsDropped() async throws {
        let a = UUID(), b = UUID()
        let client = MockAuthClient(session: .preview(id: a))
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                               wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let rig = StatusRig(auth: auth)
        try #require(await eventually { auth.accountID == a.uuidString })
        let written = Written()
        rig.store.written = { written.at.append($0) }
        let hold = RequestHold()
        rig.api.beforePutStatus = { await hold.wait() }
        let store = rig.store
        let writing = Task { await store.set(.sick, until: nil) }
        #expect(await eventually { hold.waiting == 1 }, "the write is out")

        client.signInSession = .preview(id: b)
        _ = await auth.logIn(email: "alex@example.com", password: "0123456789")
        try #require(auth.accountID == b.uuidString)
        hold.release()

        #expect(await writing.value == .dropped)
        #expect(store.state == nil, "A's answer never shows for B")
        #expect(written.at.isEmpty, "and nothing is read again for B")
        #expect(store.availability == .unknown)
    }

    /// A failed read leaves the current status unknown, even with an older answer in memory.
    @Test func aStatusNotReadCantBeOverwritten() async throws {
        let rig = StatusRig()
        await rig.store.open()
        try await rig.stored(.injured)
        rig.api.faults["status"] = .init(.status(400, retryAfter: nil), times: 1)
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"))
        #expect(model.readState == .loading && model.selection == nil)
        await model.load()
        #expect(model.readState == .unavailable && model.selection == nil && model.stored == nil)
        model.select(.sick)
        #expect(!model.canSave)
        #expect(await model.save() == false)
        #expect(rig.writes == 1)

        await model.load(userInitiated: true)
        #expect(model.readState == .available && model.stored?.status == .injured)
        #expect(model.selection == .sick && model.canSave, "retry keeps the draft")
    }

    /// Reconnecting loads the status into a sheet opened offline.
    @Test(.timeLimit(.minutes(1)))
    func reconnectingReadsTheStatus() async throws {
        let rig = StatusRig(online: false)
        try await rig.stored(.injured)
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"))
        await model.load()
        #expect(rig.reads == 0 && model.readState == .unavailable && model.selection == nil)
        rig.env.connectivityMonitor.update(true)
        #expect(await eventually(timeout: .seconds(5)) { model.stored?.status == .injured }, "read on reconnecting")
        #expect(model.selection == .injured)
        #expect(rig.reads == 1)
        withExtendedLifetime(model) {}
    }

    @Test(.timeLimit(.minutes(1)), arguments: [true, false])
    func reconnect_194_1_resolvesAnUncertainWrite(_ matches: Bool) async throws {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"))
        await model.load()
        model.select(.sick)

        let monitor = rig.env.connectivityMonitor
        rig.api.beforePutStatus = { await MainActor.run { monitor.update(false) } }
        rig.api.losesNextStatusAnswer = APIError.transport(URLError(.networkConnectionLost))
        #expect(await model.save() == false)
        try #require(await eventually { model.readState == .unavailable && rig.api.storedStatus.first?.status == .sick })
        #expect(rig.reads == 1 && written.at.isEmpty, "the write committed, but no reconciliation read left")
        guard case .failed(.noAnswer, _) = model.notice else { Issue.record("the save is uncertain"); return }

        if !matches { try await rig.api.deleteStatus() }
        monitor.update(true)
        try #require(await eventually { model.readState == .available && model.notice == nil })
        #expect(model.stored?.status == (matches ? .sick : .normal))
        #expect(model.announcement == (matches ? model.setAnnouncement : nil))
        #expect(written.at == (matches ? [rig.clock.now()] : []), "a match refreshes the brief, scores and trends once")
        #expect(rig.writes == 1 && rig.reads == 2)
        await rig.store.open()
        #expect(written.at.count == (matches ? 1 : 0), "the next read cannot reconcile the write again")
    }

    /// A switch between entering the API client and obtaining a bearer cancels the write before transport.
    @Test(.timeLimit(.minutes(1)))
    func aWriteNeverLeavesWithTheNextAccountsBearer() async throws {
        let a = UUID(), b = UUID()
        let client = MockAuthClient(session: .preview(id: a, accessToken: "token-a"))
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let auth = AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                               wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let tokens = HeldTokens(auth: auth)
        BoundStatusURLProtocol.script(status: 200, body: try Fixture.data("status-state"))
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [BoundStatusURLProtocol.self]
        let live = APIClient(session: URLSession(configuration: config), tokens: tokens, sleep: { _ in },
                             baseURL: URL(string: "https://api.test")!, status: APIStatus(),
                             settings: Settings(defaults: defaults))
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: live,
                                 demoAPI: MockPlatformAPI(), auth: auth, persistence: TrainStore(inMemory: true),
                                 clock: TestClock(), notifier: MockNotifier(),
                                 flags: StaticFlags([.todayRecommendation: true]), connectivity: .preview(online: true),
                                 defaults: defaults, demoOverride: false)
        env.confirmedConsent = { StatusRig.grant }
        let store = AthleteStatusStore(env: env)
        try #require(await eventually { auth.accountID == a.uuidString })

        let writing = Task { await store.set(.sick, until: nil) }
        let waiting = await eventually(timeout: .seconds(5)) { tokens.hold.waiting == 1 }
        defer { tokens.hold.release() }
        try #require(waiting, "the write waits for its bearer")
        client.signInSession = .preview(id: b, accessToken: "token-b")
        _ = await auth.logIn(email: "alex@example.com", password: "0123456789")
        try #require(auth.accountID == b.uuidString)
        tokens.hold.release()

        #expect(await writing.value == .dropped)
        #expect(BoundStatusURLProtocol.requests.isEmpty, "A's write never reaches transport")
        #expect(store.state == nil)
    }

    /// The post-write read decides even when the earlier request started at the same clock instant.
    @Test(.timeLimit(.minutes(1)), arguments: [LostAnswerCase(before: nil, sent: .sick),
                                               LostAnswerCase(before: .sick, sent: .normal)])
    func aLostAnswerIsJudgedByAReadAfterTheWrite(_ c: LostAnswerCase) async throws {
        let rig = StatusRig()
        if let before = c.before { try await rig.stored(before) }
        await rig.store.open()
        let readsBefore = rig.reads

        // A read asked before the write: it has answered the old state, and the answer is on its way.
        let hold = RequestHold()
        rig.api.beforeStatus = { await hold.wait() }
        let store = rig.store
        let earlier = Task { await store.open() }
        #expect(await eventually { hold.waiting == 1 })
        rig.api.beforeStatus = nil

        rig.api.losesNextStatusAnswer = APIError.transport(URLError(.timedOut))
        let result = Box<AthleteStatusWriteResult>()
        let writing = Task { result.value = await store.set(c.sent, until: nil) }
        let answered = await eventually(timeout: .seconds(5)) { result.value != nil }
        hold.release()
        await writing.value
        #expect(await earlier.value == nil)

        #expect(answered, "the write doesn't wait for the read asked before it")
        #expect(result.value == .saved, "RYFT stored it, as a read after the write shows: \(String(describing: result.value))")
        #expect(rig.reads == readsBefore + 2, "the earlier read and one after the write")
        #expect(store.state?.shows(StatusPut(status: c.sent, from: rig.day())) == true, "the earlier answer doesn't show over it")
    }

    /// A failed reconciliation leaves the outcome uncertain even when the old status matches the draft.
    @Test func noReadAfterTheWriteKeepsItUncertain() async throws {
        let rig = StatusRig()
        let written = Written()
        rig.store.written = { written.at.append($0) }
        try await rig.stored(.sick)
        await rig.store.open()
        try #require(rig.store.current?.status == .sick)

        rig.api.faults["putStatus"] = .init(.timeout, times: 1)
        rig.api.faults["status"] = .init(.status(400, retryAfter: nil), times: 1)
        let result = await rig.store.set(.sick, until: nil)
        guard case .failed(let failure, _) = result else {
            Issue.record("no fresh answer: not saved, not refused: \(result)")
            return
        }
        #expect(failure.rereads, "it may have saved: never \"Nothing was changed\"")
        #expect(written.at.isEmpty, "nothing is told on the strength of an old answer")
    }

    @Test func lastDayChipAndSaveUseTheAccountDate() async throws {
        let rig = StatusRig()
        let accountZone = "America/Los_Angeles"
        let accountClock = AccountClock(accountTimeZone: accountZone)
        var accountCalendar = Calendar(identifier: .gregorian)
        accountCalendar.timeZone = accountClock.timeZone
        let accountNoon = try #require(accountCalendar.date(from: DateComponents(year: 2027, month: 1, day: 18, hour: 12)))
        rig.clock.set(accountNoon)
        rig.api.recoveryTimeZone = accountZone
        let store = AthleteStatusStore(env: rig.env, accountClock: { accountClock })
        let locale = Locale(identifier: "en_US")
        let model = AthleteStatusSheetModel(store: store, locale: locale)
        await model.load()
        model.select(.travelling)
        model.setEndsOnDate(true)
        model.setLastDay(accountNoon)

        var phoneCalendar = Calendar(identifier: .gregorian)
        phoneCalendar.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))
        #expect(ValueChip.format(model.lastDay, components: .date, locale: locale,
                                 calendar: phoneCalendar, timeZone: phoneCalendar.timeZone) == "Jan 19, 2027")
        #expect(ValueChip.format(model.lastDay, components: .date, locale: locale,
                                 calendar: model.calendar, timeZone: model.calendar.timeZone) == "Jan 18, 2027")
        #expect(await model.save())
        #expect(rig.api.storedStatus.first?.until == "2027-01-18")
    }

    @Test func staleSheet_194_2_cannotSaveAfterAccountMidnight() async throws {
        let rig = StatusRig()
        let zone = "Europe/Berlin"
        rig.api.recoveryTimeZone = zone
        rig.clock.set(CoachBriefTestSupport.date(year: 2027, month: 1, day: 18, hour: 23, minute: 59))
        let store = AthleteStatusStore(env: rig.env, accountClock: { AccountClock(accountTimeZone: zone) })
        let model = AthleteStatusSheetModel(store: store)
        await model.load()
        model.select(.sick)
        try #require(model.canSave)

        rig.clock.advance(by: .seconds(60))

        // Even a fresh snapshot from another caller cannot make yesterday's sheet eligible to write.
        let today = try #require(await store.open())
        #expect(today == .empty && store.accountToday == "2027-01-19")
        #expect(!model.canSave)
        #expect(await model.save(), "an old sheet closes without saving")
        #expect(rig.writes == 0)
    }

    @Test(.timeLimit(.minutes(1)))
    func dispatchedWrite_194_2_keepsTheConfirmedDayAcrossMidnight() async throws {
        let rig = StatusRig()
        let zone = "Europe/Berlin"
        rig.api.recoveryTimeZone = zone
        // 10 s before midnight; the write is answered 20 s later, inside `SettingsWrite.deadline` (25 s), so only the
        // account day changes while it is out, never the write's outcome.
        let beforeMidnight = CoachBriefTestSupport.date(year: 2027, month: 1, day: 18, hour: 23, minute: 59)
            .addingTimeInterval(50)
        rig.clock.set(beforeMidnight)
        let store = AthleteStatusStore(env: rig.env, accountClock: { AccountClock(accountTimeZone: zone) })
        let model = AthleteStatusSheetModel(store: store)
        await model.load()
        model.select(.sick)
        model.setEndsOnDate(true)
        model.setLastDay(beforeMidnight)
        let hold = RequestHold()
        rig.api.beforePutStatus = { await hold.wait() }
        defer { hold.release() }
        let saving = Task { await model.save() }
        try #require(await eventually { hold.waiting == 1 })
        rig.clock.advance(by: .seconds(20))
        hold.release()

        #expect(await saving.value)
        #expect(rig.api.storedStatus.first?.from == "2027-01-18")
        #expect(rig.api.storedStatus.first?.until == "2027-01-18")
        #expect(store.state?.status == .normal, "the next day is outside the saved period")
    }

    /// After clearing, Today's refreshes keep requesting the explicit account day.
    @Test(.timeLimit(.minutes(1)))
    func aWriteReadsTheBriefOfTheAccountsToday() async throws {
        let rig = StatusRig()
        rig.api.coachBriefScenario = .stale
        // The platform's day in the account's zone (the fixture user's), whatever the simulator's.
        rig.api.recoveryTimeZone = "Europe/Berlin"
        rig.clock.set(CoachBriefTestSupport.date(year: 2027, month: 1, day: 18, hour: 0, minute: 15))
        try await rig.stored(.sick)
        let state = AppState(env: rig.env)
        var user = try Fixture.decode(User.self, "me")
        user.consent = StatusRig.grant
        _ = await state.repository.store(fetchedUser: user, askedAt: rig.clock.now()).committed()
        let sync = SyncService.ungated(env: state.env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: state.env.clock)
        let screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: TrainPreview.store,
                                   library: TrainPreview.library, apiStatus: APIStatus())
        let today = screens.coachBrief.accountToday
        #expect(today == "2027-01-18")
        await screens.coachBrief.load()
        try #require(screens.coachBrief.brief?.day == today && screens.coachBrief.brief?.stance.resolved == .paused,
                     "today's brief, paused")

        rig.clock.advance(by: .seconds(5))
        #expect(await screens.athleteStatus.set(.normal, until: nil) == .saved)
        #expect(await eventually(timeout: .seconds(5)) { rig.api.coachBriefDays.count == 2 }, "the brief is read again")
        #expect(rig.api.coachBriefDays == [nil, today])
        #expect(await eventually(timeout: .seconds(5)) {
            screens.coachBrief.brief?.day == today && screens.coachBrief.brief?.stance.resolved != .paused
        }, "today's brief, no longer paused; never yesterday's")

        rig.clock.advance(by: .seconds(5))
        await screens.coachBrief.load(userInitiated: true)
        #expect(rig.api.coachBriefDays == [nil, today, today])
        #expect(screens.coachBrief.brief?.day == today)
        withExtendedLifetime(screens) {}
    }

    @Test func forgetAndWithdrawalClearMemory() async throws {
        let rig = StatusRig()
        try await rig.stored(.injured)
        await rig.store.open()
        try #require(rig.store.current != nil)
        rig.store.forget()
        #expect(rig.store.state == nil && rig.store.fetchedAt == nil && rig.store.availability == .unknown)

        // A withdrawal, as `ScreenModels` wires it.
        let state = AppState(env: rig.env)
        let sync = SyncService.ungated(env: state.env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: state.env.clock)
        let screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: TrainPreview.store,
                                   library: TrainPreview.library, apiStatus: APIStatus())
        await screens.athleteStatus.open()
        try #require(screens.athleteStatus.current != nil)
        state.env.consent.withdrawalRecorded?()
        #expect(screens.athleteStatus.state == nil)
        #expect(screens.athleteStatus.availability == .unknown)
    }

    // MARK: what follows a write

    @Test func writeMarksTrendsStaleAndRevalidatesToday() async throws {
        let rig = StatusRig()
        let state = AppState(env: rig.env)
        var user = try Fixture.decode(User.self, "me")
        user.consent = StatusRig.grant
        _ = await state.repository.store(fetchedUser: user, askedAt: rig.clock.now()).committed()
        let sync = SyncService.ungated(env: state.env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: state.env.clock)
        let screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: TrainPreview.store,
                                   library: TrainPreview.library, apiStatus: APIStatus())

        try await state.repository.refreshTrend(.hrv, .month)
        try await state.repository.refreshTrend(.hrv, .month)
        #expect(rig.api.count("trends") == 1, "within the TTL nothing is asked")
        let briefs = rig.api.count("coachBrief")
        let days = rig.api.count("day")

        rig.clock.advance(by: .seconds(5))
        #expect(await screens.athleteStatus.set(.sick, until: nil) == .saved)
        try await state.repository.refreshTrend(.hrv, .month)
        #expect(rig.api.count("trends") == 2, "the status marks changed: the series is stale inside its TTL")
        #expect(await eventually { rig.api.count("coachBrief") > briefs }, "the brief reads again")
        #expect(await eventually { rig.api.count("day") > days }, "today's scores read again")
        withExtendedLifetime(screens) {}
    }

    @Test func writeTracksNoAnalytics() async throws {
        let rig = StatusRig()
        rig.env.analytics.setOptIn(true)
        await rig.store.open()
        #expect(await rig.store.set(.sick, until: rig.day(3)) == .saved)
        #expect(await rig.store.set(.normal, until: nil) == .saved)
        rig.api.statusConsentNamed = false
        _ = await rig.store.set(.injured, until: nil)
        rig.api.faults["putStatus"] = .init(.status(500, retryAfter: nil), times: 1)
        _ = await rig.store.set(.injured, until: nil)
        #expect(rig.sink.captures.isEmpty, "no status event, no failure event")
    }
}
