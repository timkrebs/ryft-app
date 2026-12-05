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
    func isOn(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation && on }
    func source(of flag: FeatureFlag) -> FlagSource { .override }
    func newest(_ flag: FeatureFlag) -> Bool { isOn(flag) }
    func known(_ flag: FeatureFlag) -> Bool? { isOn(flag) }
}

@MainActor
private struct StatusRig {
    let api = MockPlatformAPI()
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

@Suite("Athlete status store")
@MainActor
struct AthleteStatusStoreTests {
    // MARK: the gate

    @Test func gateOffSendsNothing() async {
        let rig = StatusRig(flags: [:])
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
    @Test func consentNoticeDisablesSaveButNotNoStatus() async {
        let rig = StatusRig()
        rig.api.statusConsentNamed = false
        let model = AthleteStatusSheetModel(store: rig.store, locale: Locale(identifier: "en_GB"))
        model.select(.sick)
        #expect(model.canSave)
        #expect(await model.save() == false)
        #expect(model.notice == .consent(canHelp: false))
        #expect(!model.canSave, "a save would be refused again")
        model.select(.injured)
        #expect(!model.canSave, "any status but No status: still refused")
        #expect(await model.save() == false)
        #expect(rig.writes == 1, "nothing more is sent")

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
        await reading.value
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
