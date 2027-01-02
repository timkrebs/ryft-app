import Foundation
import SwiftData
import Testing
@testable import Ryft

/// Log out's data-loss guard (D1): the confirmation counts every kind of unsent work on this iPhone for the account that
/// asked, "Send first" never logs out over data still here (the limit, a workout in progress, something saved during the
/// wait, another account's session), and "Log out anyway" discards only what the confirmation listed.
@MainActor
private struct LogOutGraph {
    static let a = UUID(uuidString: "0000000A-0000-4000-8000-0000000000D1") ?? UUID()
    static let b = UUID(uuidString: "0000000B-0000-4000-8000-0000000000D1") ?? UUID()

    let clock = TestClock()
    let api = MockPlatformAPI()
    let client = MockAuthClient(session: .preview(id: LogOutGraph.a))
    let auth: AuthService
    let env: AppEnvironment
    let state: AppState
    let profile: ProfileViewModel

    init(online: Bool = true, demo: Bool = false) {
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        auth = AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                           wipeLocalData: { _ in true },
                           deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                           postAppleAuthorization: { _ in })
        env = .test(api: api, clock: clock, auth: auth, flags: [.activitiesManual: true], online: online, demo: demo)
        // The counts read the store only while the phone is unlocked: not the test host's to decide.
        env.consent.isProtectedDataAvailable = { true }
        env.uploader.random = { $0.lowerBound }
        env.uploader.gate = { _ in nil } // consent given: what goes up, goes up
        state = AppState(env: env)
        state.bindAccountHooks(auth, apiStatus: APIStatus())
        let sync = SyncService.ungated(env: env)
        profile = ProfileViewModel(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock),
                                   apiStatus: APIStatus())
    }

    /// A run saved for the signed-in account, not sent yet.
    @discardableResult
    func saveRun(endedHoursAgo hours: Double = 1) -> UUID? {
        let end = clock.now().addingTimeInterval(-hours * 3_600)
        return env.activities.save(manual: ActivityDraft(sport: .running, start: end.addingTimeInterval(-1_800), end: end))?.id
    }

    /// B signs in over A's session, as in `SendFirstTests`.
    func switchToB() async {
        client.signInSession = .preview(id: LogOutGraph.b)
        _ = await auth.logIn(email: "b@example.com", password: "0123456789")
    }
}

/// A queue the tests fill and empty by hand, by account.
@MainActor
private final class FakeQueue {
    var items: [String: Int] = [:]
    var ready = true
    private(set) var sends = 0
    var onSend: (@MainActor () async -> Void)?

    func source(_ kind: LogOutLoss.Kind, sendable: Bool = true) -> LogOutSource {
        var source = LogOutSource(kind: kind, count: { [self] in items[$0] ?? 0 }, canSend: { [self] in ready })
        if sendable {
            source.send = { [self] _ in
                sends += 1
                await onSend?()
            }
        }
        return source
    }
}

/// Train's store with a sync service of its own, and sessions as an owner left them.
@MainActor
private struct TrainRig {
    let store = TrainStore(inMemory: true)
    let sync: TrainSyncService

    init(demo: [UUID] = []) {
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        defaults.set(demo.map(\.uuidString), forKey: TrainSyncService.demoSessionsKey)
        sync = TrainSyncService(store: store, remote: { MockPlatformAPI() }, owner: { "a" }, debounce: .seconds(3600),
                                monitorsNetwork: false, defaults: defaults)
    }

    func session(owner: String?, finished: Bool, queued: PendingTrainOp.Kind? = nil, owed: Bool = false,
                 parkedFor: String? = nil, id: UUID = UUID()) {
        let session = LocalSession(id: id, title: "Upper")
        session.owner = owner
        if finished { session.status = .completed }
        session.pendingCompletion = owed
        session.parkedFor = parkedFor
        store.context.insert(session)
        if let queued {
            store.context.insert(PendingTrainOp(seq: store.pendingOps().count + 1, kind: queued, sessionId: id, account: owner))
        }
        store.save()
    }
}

@Suite("Log out: what it would delete (D1)")
@MainActor
struct LogOutLossTests {
    @Test func everyKindIsCountedForTheAccountAskedAbout() {
        let logOut = LogOutGuard()
        let runs = FakeQueue(), checkins = FakeQueue(), edits = FakeQueue()
        runs.items = ["a": 2, "b": 5]
        checkins.items = ["a": 1]
        logOut.add(runs.source(.activities))
        logOut.add(contentsOf: [checkins.source(.checkins), edits.source(.edits)])

        let loss = logOut.loss(of: "a")

        #expect(loss[.activities] == 2 && loss[.checkins] == 1 && loss[.edits] == 0)
        #expect(loss.total == 3 && loss.kinds == [.activities, .checkins])
        #expect(logOut.loss(of: "b") == LogOutLoss([.activities: 5]), "B's count is B's, never added to A's")
        #expect(logOut.loss(of: nil).isEmpty, "nobody signed in: nothing to log out over")
    }

    @Test func moreThanTheConfirmationListedIsNoticedByKind() {
        let shown = LogOutLoss([.activities: 2, .workouts: 1])
        #expect(!shown.exceeds(shown))
        #expect(!LogOutLoss([.activities: 1]).exceeds(shown), "less than was listed is still what was confirmed")
        #expect(LogOutLoss([.activities: 2, .workouts: 2]).exceeds(shown))
        #expect(LogOutLoss([.activities: 1, .checkins: 1]).exceeds(shown), "another kind, even with fewer items in all")
        #expect(LogOutLoss([.activities: 0]) == LogOutLoss() && LogOutLoss([.activities: 0]).isEmpty)
    }

    @Test func activitiesAloneKeepTheirSentence() {
        let count = 2
        let loss = LogOutLoss([.activities: count])
        #expect(loss.message(offline: false)
            == String(localized: "\(count) activities or nights haven't reached RYFT yet. Logging out deletes them from this iPhone."))
        #expect(loss.message(offline: true)
            == String(localized: "\(count) activities or nights haven't reached RYFT yet, and you're offline. Logging out deletes them from this iPhone."))
    }

    @Test func severalKindsAreListedOnePerLineInTheirOrder() {
        let loss = LogOutLoss([.edits: 3, .openWorkout: 1, .activities: 2, .workouts: 4])
        let lines = loss.message(offline: false).split(separator: "\n").map(String.init)

        #expect(lines.count == 6, "what it is, one line per kind, what logging out does")
        #expect(Array(lines.dropFirst().dropLast()) == [LogOutLoss.line(.activities, count: 2), LogOutLoss.line(.workouts, count: 4),
                                                        LogOutLoss.line(.openWorkout, count: 1), LogOutLoss.line(.edits, count: 3)])
        #expect(lines[1].contains("2") && lines[2].contains("4") && lines[3].contains("1") && lines[4].contains("3"))
        #expect(LogOutLoss.line(.workouts, count: 1) != LogOutLoss.line(.workouts, count: 4))
        let offline = loss.message(offline: true).split(separator: "\n").map(String.init)
        #expect(offline.first != lines.first && offline.dropFirst() == lines.dropFirst(), "offline changes only the first line")
    }

    @Test func aWorkoutNextToActivitiesUsesTheList() {
        // One activity and one workout: never the activities' sentence with a 2 in it.
        let message = LogOutLoss([.activities: 1, .workouts: 1]).message(offline: false)
        #expect(message.split(separator: "\n").count == 4)
    }
}

@Suite("Log out: Train's unsent and open workouts (D1)")
@MainActor
struct LogOutTrainTests {
    @Test func theAccountsUnsentAndOpenWorkoutsAreCountedAndNobodyElses() {
        let demo = UUID()
        let rig = TrainRig(demo: [demo])
        rig.session(owner: "a", finished: true, queued: .put) // unsent: a write queued
        rig.session(owner: "a", finished: true, owed: true) // unsent: its completion owed
        rig.session(owner: "a", finished: true) // at RYFT: nothing owed
        rig.session(owner: "a", finished: false, queued: .put) // being logged: open, not unsent as well
        rig.session(owner: nil, finished: true, queued: .complete) // an older build's, ownerless: the wipe takes it too
        rig.session(owner: "b", finished: true, queued: .put) // B's
        rig.session(owner: "b", finished: false) // B's open workout
        rig.session(owner: nil, finished: true, queued: .put, id: demo) // on the demo list: demo's
        rig.session(owner: "a", finished: true, owed: true, parkedFor: "a") // parked by an expiry: every wipe keeps it

        let mine = rig.sync.logOutLoss(of: "a")
        #expect(mine.unsent == 3 && mine.open == 1)

        let sources = LogOutGuard()
        sources.add(contentsOf: LogOutSource.workouts(rig.sync))
        #expect(sources.loss(of: "a") == LogOutLoss([.workouts: 3, .openWorkout: 1]))
        // B's own and the ownerless one: never A's.
        #expect(sources.loss(of: "b") == LogOutLoss([.workouts: 2, .openWorkout: 1]))
    }

    @Test func aStoreThatShowsNothingCountsNothing() {
        let rig = TrainRig()
        rig.session(owner: "a", finished: true, queued: .put)
        rig.session(owner: "a", finished: false)
        rig.store.readScope = { .nothing }

        let loss = rig.sync.logOutLoss(of: "a")

        #expect(loss.unsent == 0 && loss.open == 0, "rows the read scope keeps out aren't counted for anyone")
    }

    @Test func aWorkoutInProgressIsNothingSendFirstCanSend() {
        let rig = TrainRig()
        rig.session(owner: "a", finished: false)
        let sources = LogOutGuard()
        sources.add(contentsOf: LogOutSource.workouts(rig.sync))

        #expect(sources.loss(of: "a") == LogOutLoss([.openWorkout: 1]))
        #expect(!sources.canSend(anyOf: sources.loss(of: "a")))
    }
}

@Suite("Log out: the check-in's outbox (D1)")
@MainActor
struct LogOutCheckinTests {
    private static func answer(at now: Date) -> RecoveryCheckinPut {
        let wake = now.addingTimeInterval(-15 * 60)
        return RecoveryCheckinPut(bedtime: wake.addingTimeInterval(-8 * 3_600), wakeTime: wake,
                                 tzOffsetSec: TimeZone.current.secondsFromGMT(for: wake),
                                 perceivedSleepQuality: 7, perceivedFreshness: 7, soreness: false)
    }

    @Test func theAccountsQueuedAnswersAreCountedFromTheFileTheWipeEmpties() throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let body = Self.answer(at: g.clock.now())
        let queued = [RecoveryCheckinStore.Pending(date: "2026-12-20", body: body, account: account),
                      // An older build's draft carries no account: it is this session's.
                      RecoveryCheckinStore.Pending(date: "2026-12-21", body: body),
                      RecoveryCheckinStore.Pending(date: "2026-12-19", body: body, account: LogOutGraph.b.uuidString)]
        g.env.persistence.saveDocument(queued, key: RecoveryCheckinStore.pendingKey, at: g.clock.now())
        // A store that hasn't read its queue yet: the file is what the wipe deletes.
        let source = LogOutSource.checkins(RecoveryCheckinStore(env: g.env), env: g.env)

        #expect(source.count(account) == 2, "B's answer is never counted for A")

        g.profile.logOutGuard.add(source)
        #expect(g.profile.logOutLoss == LogOutLoss([.checkins: 2]))
    }

    /// Behind a closed gate the store's own read drops the queued answers (D8). "Send first" must not be what asks for
    /// that read: it would delete what the confirmation listed and then log out as if it had been sent.
    @Test func sendFirstNeverReadsAQueueItsGateHolds() async throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        g.env.recoveryGate = { _ in .gate(.consentRequired) }
        let queued = [RecoveryCheckinStore.Pending(date: "2026-12-20", body: Self.answer(at: g.clock.now()), account: account)]
        g.env.persistence.saveDocument(queued, key: RecoveryCheckinStore.pendingKey, at: g.clock.now())
        g.profile.logOutGuard.add(.checkins(RecoveryCheckinStore(env: g.env), env: g.env))
        #expect(g.profile.logOutLoss == LogOutLoss([.checkins: 1]))
        #expect(g.profile.sendFirst == .unavailable, "nothing listed can be sent: it isn't offered")
        // With a run that can go up, Send first is offered, and still leaves the check-in alone.
        try #require(g.saveRun() != nil)
        #expect(g.profile.sendFirst == .available)

        #expect(await g.profile.sendFirstThenLogOut() == .unsent(1))

        #expect(g.auth.isSignedIn && g.profile.unconfirmedActivities == 0)
        let kept = g.env.persistence.document([RecoveryCheckinStore.Pending].self, key: RecoveryCheckinStore.pendingKey)
        #expect(kept?.count == 1, "listed, not sent, and still on this iPhone")
    }
}

@Suite("Log out: hydration changes")
@MainActor
struct LogOutWaterTests {
    @Test func aDrinkSavedAfterThePromptNeedsFreshConfirmationEvenAfterRelaunch() async throws {
        let rig = DirectionProfileTestRig(flags: [.hydrationEnabled: true], ownTrain: true)
        rig.env.connectivityMonitor.update(false)
        rig.env.consent.isProtectedDataAvailable = { true }
        let model = rig.screens.profile
        let prompts = ProfilePrompts()
        prompts.confirmLogOut(model)
        try #require(prompts.unsentAtLogOut == 0)
        let entry = rig.screens.hydration.logDrink(tag: nil, volumeMl: 250, drinkType: "water", caffeineMg: nil, source: .manual)
        try #require(entry.durable)
        #expect(model.logOutLoss.verifiedTotal == 1)
        let reopened = DirectionProfileTestRig(flags: [.hydrationEnabled: false], relaunching: rig)
        reopened.env.consent.isProtectedDataAvailable = { true }
        #expect(reopened.screens.profile.logOutLoss.verifiedTotal == 1)
        prompts.showLogOutConfirm = false
        await prompts.logOutAsConfirmed(model, isCurrent: { true })
        #expect(rig.auth.isSignedIn && prompts.showLogOutConfirm && prompts.unsentAtLogOut == 1)
        #expect(prompts.lossAtLogOut == LogOutLoss([.hydration: 1]))
        let account = try #require(rig.auth.accountID)
        let key = HydrationStore.stateKey(account)
        #expect(try rig.store.committedDocumentData(key: key) != nil)
        await prompts.logOutAsConfirmed(model, isCurrent: { true })
        #expect(!rig.auth.isSignedIn)
        #expect(try rig.store.committedDocumentData(key: key) == nil)
    }

    @Test func aFailedLocalSaveAndADurableStickerAreCountedOnceEach() throws {
        let disk = HydrationDocumentStore()
        let rig = HydrationRig(online: false, persistence: disk)
        rig.env.consent.isProtectedDataAvailable = { true }
        let account = try #require(rig.env.auth.accountID)
        let source = LogOutSource.hydration(rig.store, env: rig.env)
        try #require(rig.store.setUpTag(UUID(), input: rig.tagInput) != nil)
        #expect(source.count(account) == 1)
        disk.refusesWrites = true
        let id = rig.drink()
        #expect(rig.store.hasUnsavedWrites && source.count(account) == 2)
        #expect(source.count(UUID().uuidString) == 0)
        disk.refusesWrites = false
        try #require(rig.store.retryDrinkSave(id))
        #expect(source.count(account) == 2)
        try #require(rig.store.undo(id))
        #expect(source.count(account) == 1)
    }

    @Test func aDeletionSurvivesSignOutAndIsNotListedAsLoss() async throws {
        let rig = HydrationRig()
        let account = try #require(rig.env.auth.accountID)
        rig.env.consent.isProtectedDataAvailable = { true }
        let log = rig.log()
        await rig.seed(logs: [log])
        rig.env.connectivityMonitor.update(false)
        try #require(rig.store.undo(log.clientLogId))
        try #require(rig.defaultsHaveDeletes)
        let source = LogOutSource.hydration(rig.store, env: rig.env)
        #expect(source.count(account) == 0 && !source.canSend())
    }

    @Test func demoIgnoresSampleDrinksButKeepsTheOwnersWarning() throws {
        let rig = HydrationRig(online: false, demo: true)
        let account = try #require(rig.env.auth.accountID)
        rig.env.consent.isProtectedDataAvailable = { true }
        let source = LogOutSource.hydration(rig.store, env: rig.env)
        _ = rig.drink()
        #expect(source.count(account) == 0 && !source.canSend())
        var saved = HydrationStoreState()
        saved.queue = [.init(queuedAt: rig.clock.now(), write: .putTag(UUID(), rig.tagInput))]
        rig.env.persistence.saveDocument(saved, key: HydrationStore.stateKey(account), at: rig.clock.now())
        #expect(source.count(account) == 1)
        rig.env.consent.isProtectedDataAvailable = { false }
        #expect(source.count(account) == nil)
        rig.env.consent.isProtectedDataAvailable = { true }
        rig.env.persistence.saveDocumentData(Data([0xff]), key: HydrationStore.stateKey(account), at: rig.clock.now())
        #expect(source.count(account) == nil)
    }

    @Test(arguments: [false, true])
    func sendFirstUsesTheHydrationGateAndRecountsAfterTheReply(fails: Bool) async throws {
        let rig = HydrationRig(online: false)
        rig.env.consent.isProtectedDataAvailable = { true }
        let account = try #require(rig.env.auth.accountID)
        let id = rig.drink()
        if fails { rig.api.create = { _ in throw APIError.http(503, "") } }
        let guardModel = LogOutGuard()
        guardModel.add(.hydration(rig.store, env: rig.env))
        let loss = guardModel.loss(of: account)
        #expect(loss == LogOutLoss([.hydration: 1]) && !guardModel.canSend(anyOf: loss))
        rig.env.hydrationGate = { _ in .policyUnknown }
        rig.env.connectivityMonitor.update(true)
        #expect(!guardModel.canSend(anyOf: loss))
        rig.env.hydrationGate = { _ in nil }
        #expect(guardModel.canSend(anyOf: loss))
        _ = await guardModel.send(of: account, upTo: .seconds(10)) { false }
        #expect(rig.api.calls.isEmpty)
        _ = await guardModel.send(of: account, upTo: .seconds(10)) { true }
        #expect(rig.api.creates.map(\.clientLogId) == [id])
        #expect(guardModel.loss(of: account).verifiedTotal == (fails ? 1 : 0))
    }

    @Test(arguments: [false, true])
    func anEmptyQueueAfterServerRejectionCannotAutoSignOut(rejected: Bool) async throws {
        let g = LogOutGraph(online: false)
        let flags = try #require(g.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        g.env.hydrationGate = { _ in nil }
        let api = HydrationAPIFake()
        api.create = { input in
            if rejected { throw APIError.http(422, "") }
            return HydrationRig.confirm(input, day: DayFormat.string(from: g.clock.now()))
        }
        let store = HydrationStore(env: g.env, api: api, refreshConsent: { _ in true })
        let entry = store.logDrink(tag: nil, volumeMl: 250, drinkType: "water", caffeineMg: nil, source: .manual)
        try #require(entry.durable)
        g.profile.logOutGuard.add(.hydration(store, env: g.env))
        g.env.connectivityMonitor.update(true)
        let result = await g.profile.sendFirstThenLogOut()
        #expect(api.creates.map(\.clientLogId) == [entry.id])
        #expect(g.profile.logOutLoss.isEmpty)
        #expect(result == (rejected ? .held : .loggedOut))
        #expect(g.auth.isSignedIn == rejected)
        if rejected { #expect(g.profile.accountError != nil) }
    }

    @Test(arguments: [false, true])
    func aSecondStickerReplyIsCheckedEvenAfterAnIdenticalProblem(rejectAgain: Bool) async throws {
        let g = LogOutGraph(online: false)
        let flags = try #require(g.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        g.env.hydrationGate = { _ in nil }
        let api = HydrationAPIFake()
        let store = HydrationStore(env: g.env, api: api, refreshConsent: { _ in true })
        let first = UUID(), second = UUID()
        let input = HydrationTagInput(revision: 0, name: "Bottle", volumeMl: 500, drinkType: "water", defaultMode: .instant, caffeineMg: nil)
        try #require(store.setUpTag(first, input: input) != nil)
        try #require(store.setUpTag(second, input: input) != nil)
        g.profile.logOutGuard.add(.hydration(store, env: g.env))
        api.put = { id, _ in
            if id == first { throw APIError.http(409, "", code: .hydrationTagLimit) }
            throw APIError.http(503, "")
        }
        g.env.connectivityMonitor.update(true)
        await store.sync()
        try #require(store.lastProblem == .tagLimit && g.profile.logOutLoss[.hydration] == 1)
        api.put = nil
        if rejectAgain { api.put = { _, _ in throw APIError.http(409, "", code: .hydrationTagLimit) } }
        let result = await g.profile.sendFirstThenLogOut()
        #expect(api.calls.filter { $0 == .put(second, 0) }.count == 2)
        #expect(g.profile.logOutLoss.isEmpty)
        #expect(result == (rejectAgain ? .held : .loggedOut))
        #expect(g.auth.isSignedIn == rejectAgain)
    }

    @Test func aReplacedGrantCannotLookLikeSuccessfulDelivery() async throws {
        let g = LogOutGraph(online: false)
        let flags = try #require(g.env.flags as? StaticFlags)
        flags.overrides[.hydrationEnabled] = true
        g.env.hydrationGate = { _ in nil }
        let original = Consent(policyVersion: "2026-12-08", grantedAt: g.clock.now())
        let replacement = Consent(policyVersion: "2026-12-08", grantedAt: g.clock.now().addingTimeInterval(60))
        g.env.confirmedConsent = { original }
        let api = HydrationAPIFake()
        let store = HydrationStore(env: g.env, api: api, refreshConsent: { [env = g.env] _ in
            env.confirmedConsent = { replacement }
            return true
        })
        let entry = store.logDrink(tag: nil, volumeMl: 250, drinkType: "water", caffeineMg: nil, source: .manual)
        try #require(entry.durable)
        g.profile.logOutGuard.add(.hydration(store, env: g.env))
        g.env.connectivityMonitor.update(true)
        #expect(await g.profile.sendFirstThenLogOut() == .held)
        #expect(g.auth.isSignedIn && api.creates.isEmpty && g.profile.logOutLoss.isEmpty)
    }
}

@Suite("Log out: pending meal drafts")
@MainActor
struct LogOutMealTests {
    private func meal(_ env: AppEnvironment) -> NutritionMealWrite {
        NutritionMealWrite(clientRequestId: UUID(), consumedAt: env.clock.now(), timezone: "UTC", mealType: "dinner",
                           inputMethod: "manual_search", name: "Private meal", notes: "",
                           items: [.init(foodId: NutritionDiaryFixtures.foodID, quantity: 150, unit: "g")])
    }

    @Test(arguments: [false, true])
    func legacyMealWarnsEvenWithoutDiaryAccess(demo: Bool) throws {
        let g = LogOutGraph(demo: demo)
        let account = try #require(g.env.auth.accountID)
        let draft = meal(g.env)
        let disk = g.env.persistence
        disk.saveDocument(draft, key: "nutrition.pending." + LogOutGraph.b.uuidString, at: g.clock.now())
        try #require(g.profile.logOutLoss.isEmpty)
        disk.saveDocument(draft, key: "nutrition.pending." + account, at: g.clock.now())
        let loss = g.profile.logOutLoss
        #expect(loss.verifiedTotal == 1)
        #expect(loss.kinds == [.meals])
        #expect(g.profile.sendFirst == .unavailable)
        #expect(!loss.message(offline: false).contains(draft.name))
        #expect(!loss.message(offline: true).contains(draft.clientRequestId.uuidString))
    }

    @Test func aMealSavedAfterThePromptPreventsSilentLogOut() async throws {
        let g = LogOutGraph(online: false)
        let account = try #require(g.env.auth.accountID)
        let prompts = ProfilePrompts()
        prompts.confirmLogOut(g.profile)
        try #require(prompts.lossAtLogOut.isEmpty)
        g.env.persistence.saveDocument(meal(g.env), key: "nutrition.pending." + account, at: g.clock.now())
        prompts.showLogOutConfirm = false
        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })
        #expect(g.auth.isSignedIn && g.client.signOutCount == 0)
        #expect(prompts.showLogOutConfirm && prompts.unsentAtLogOut == 1)
        prompts.showLogOutConfirm = false
        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })
        #expect(!g.auth.isSignedIn && g.client.signOutCount == 1)
    }

    @Test(arguments: [false, true])
    func aDraftOnlyInTheWriterIsNeverAnEmptyQueue(unreadable: Bool) throws {
        let g = LogOutGraph()
        let account = try #require(g.env.auth.accountID)
        let disk = g.env.persistence
        let key = "nutrition.pending." + account
        let encoded = try #require(WireCoding.encode(meal(g.env)))
        disk.context.insert(CachedDocument(key: key, data: unreadable ? Data([0xff]) : encoded, fetchedAt: g.clock.now()))
        try #require(try disk.committedDocumentData(key: key) == nil)
        let loss = g.profile.logOutLoss
        #expect(!loss.isEmpty && g.profile.sendFirst == .unavailable)
        if unreadable {
            #expect(loss.unreadable == [.meals] && loss.verifiedTotal == nil)
        } else {
            #expect(loss == LogOutLoss([.meals: 1]))
        }
    }

    @Test func unreadableMealIsNotAnEmptyQueue() throws {
        let g = LogOutGraph()
        let account = try #require(g.env.auth.accountID)
        let key = "nutrition.pending." + account
        g.env.persistence.saveDocumentData(Data([0xff]), key: key, at: g.clock.now())
        let loss = g.profile.logOutLoss
        #expect(loss.unreadable == [.meals] && loss.verifiedTotal == nil)
        #expect(!loss.isEmpty && g.profile.sendFirst == .unavailable)
        g.env.persistence.removeDocument(key: key)
        #expect(g.profile.logOutLoss.isEmpty)
    }

    @Test func sendingAnotherQueueLeavesARefusedMealForReview() async throws {
        let g = LogOutGraph()
        let account = try #require(g.env.auth.accountID)
        let draft = meal(g.env)
        struct Held: Encodable {
            let meal: NutritionMealWrite
            let withdrawalGeneration: Int
        }
        g.env.persistence.saveDocument(Held(meal: draft, withdrawalGeneration: 1),
                                       key: "nutrition.pending." + account, at: g.clock.now())
        try #require(g.env.mealOutbox.needsResubmission(account, in: g.env))
        let queue = FakeQueue()
        queue.items[account] = 1
        queue.onSend = { [weak queue] in queue?.items[account] = 0 }
        g.profile.logOutGuard.add(queue.source(.edits))
        #expect(g.profile.logOutLoss == LogOutLoss([.meals: 1, .edits: 1]))
        #expect(await g.profile.sendFirstThenLogOut() == .unsent(1))
        #expect(queue.sends == 1 && g.auth.isSignedIn && g.profile.sendFirst == .unavailable)
        #expect(g.env.mealOutbox.pending(account, in: g.env) == draft)
        g.env.mealOutbox.discard(draft, account: account, in: g.env)
        #expect(g.profile.logOutLoss.isEmpty)
    }
}

@Suite("Log out: the edits kept for later (D1)")
@MainActor
struct LogOutEditsTests {
    @Test func theOwnersCountIsOnlyClaimedForTheSignedInAccount() throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let source = LogOutSource.edits(env: g.env, count: { 3 }, send: {})

        #expect(source.count(account) == 3)
        #expect(source.count(LogOutGraph.b.uuidString) == 0, "asked about another account, nothing is claimed")
    }

    /// With Demo data on the queues rest and their owner counts nothing, but the account's outbox is still in the file
    /// the log-out wipes.
    @Test func withDemoDataOnTheAccountsOutboxIsCountedFromTheFile() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        await rig.ready()
        let account = try #require(rig.auth.accountID)
        rig.env.connectivityMonitor.update(false)
        rig.env.consent.isProtectedDataAvailable = { true }
        let demo = AppEnvironment.test(auth: rig.auth, persistence: rig.store, demo: true)
        demo.consent.isProtectedDataAvailable = { true }
        let state = AppState(env: demo)
        let sync = SyncService.ungated(env: demo)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: demo.clock)
        let profile = ProfileViewModel(state: state, sync: sync, coordinator: coordinator, apiStatus: APIStatus())
        let source = LogOutSource.edits(env: demo, count: { 0 }, send: {})
        #expect(source.count(account) == 0)
        // The account writer uses its production queue format. The demo graph only sees the committed file.
        try #require(ProfileOutbox.box(in: rig.state).enqueue(.year(1983)))
        #expect(source.count(account) == 1)
        profile.logOutGuard.add(source)
        #expect(profile.logOutLoss == LogOutLoss([.edits: 1]))
        #expect(profile.sendFirst == .unavailable, "Demo data's client is in use: nothing of the account's can go up")
        await SessionRPEModel(env: rig.env, workoutID: UUID()).save(6)
        await SessionRPEModel(env: rig.env, workoutID: UUID()).save(7)
        #expect(rig.screens.verifiedPendingEditCount == 3)
        #expect(profile.logOutLoss == LogOutLoss([.edits: 3]))
    }

    @Test func unknownOwnerCountRemainsUnknown() throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let source = LogOutSource.edits(env: g.env, count: { nil }, send: {})
        #expect(source.count(account) == nil)
        g.profile.logOutGuard.add(source)
        #expect(g.profile.logOutLoss.unreadable == [.edits])
    }
}

@Suite("Log out: Send first never logs out over data still here (D1)")
@MainActor
struct LogOutSendFirstTests {
    @Test func storageBecomingUnreadableDuringPushUnregisterStopsLogout() async throws {
        let g = LogOutGraph()
        let shown = g.profile.logOutLoss
        try #require(shown.isEmpty)
        g.auth.beforeSignOut = { g.env.consent.isProtectedDataAvailable = { false } }
        defer { g.auth.beforeSignOut = nil }
        let result = await g.profile.logOut(discarding: shown, confirmedFor: g.profile.logOutOwner)
        let warning = try #require(result)
        #expect(warning.unreadable == [.activities, .meals])
        #expect(g.auth.isSignedIn && !g.auth.isLeaving && g.auth.owedWipe == nil)
        #expect(g.client.signOutCount == 0)
    }

    @Test func aSaveDuringPushUnregisterStopsAutomaticLogout() async throws {
        let g = LogOutGraph()
        try #require(g.saveRun() != nil)
        g.auth.beforeSignOut = { _ = g.saveRun(endedHoursAgo: 3) }
        defer { g.auth.beforeSignOut = nil }

        #expect(await g.profile.sendFirstThenLogOut() == .unsent(1))
        #expect(g.auth.isSignedIn && !g.auth.isLeaving && !g.profile.loggingOut)
        #expect(g.auth.owedWipe == nil && g.profile.unconfirmedActivities == 1)
        #expect(g.client.signOutCount == 0)
    }

    @Test func everyQueueWithSomethingIsSentThenTheAccountIsLoggedOut() async throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let workouts = FakeQueue(), checkins = FakeQueue(), edits = FakeQueue()
        workouts.items[account] = 2
        checkins.items[account] = 1
        workouts.onSend = { workouts.items[account] = 0 }
        checkins.onSend = { checkins.items[account] = 0 }
        g.profile.logOutGuard.add(contentsOf: [workouts.source(.workouts), checkins.source(.checkins), edits.source(.edits)])
        try #require(g.saveRun() != nil)
        #expect(g.profile.logOutLoss == LogOutLoss([.activities: 1, .workouts: 2, .checkins: 1]))

        #expect(await g.profile.sendFirstThenLogOut() == .loggedOut)

        #expect(!g.auth.isSignedIn)
        #expect(workouts.sends == 1 && checkins.sends == 1 && edits.sends == 0, "an empty queue isn't asked to send")
    }

    @Test func aWorkoutInProgressKeepsTheAccountSignedIn() async throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let open = FakeQueue()
        open.items[account] = 1
        g.profile.logOutGuard.add(open.source(.openWorkout, sendable: false))
        try #require(g.saveRun() != nil)
        #expect(g.profile.sendFirst == .available)

        #expect(await g.profile.sendFirstThenLogOut() == .unsent(1))

        #expect(g.auth.isSignedIn && g.profile.unconfirmedActivities == 0, "the run went up; the workout is still only here")
        #expect(g.profile.logOutLoss == LogOutLoss([.openWorkout: 1]))
        #expect(g.profile.sendFirst == .unavailable, "nothing left a queue can send: Send first isn't offered again")
    }

    @Test func whatTheLimitCutShortKeepsTheAccountSignedIn() async throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let checkins = FakeQueue(), hold = RequestHold()
        checkins.items[account] = 2
        // A queue with no limit of its own, bounded by the guard's wait as the app's are.
        var source = checkins.source(.checkins)
        source.send = { limit in
            await LogOutGuard.wait(upTo: limit, on: g.clock) { await hold.wait() }
        }
        g.profile.logOutGuard.add(source)
        let start = g.clock.now()
        let sending = Task { await g.profile.sendFirstThenLogOut() }
        // The guard's own wait registered, not just some wait on this clock: its ten seconds count from `start`.
        #expect(await eventually { hold.waiting == 1 && g.clock.pendingDeadlines.contains(start.addingTimeInterval(10)) })
        g.clock.advance(by: .seconds(9))
        #expect(g.clock.pendingDeadlines.contains(start.addingTimeInterval(10)) && g.auth.isSignedIn)
        g.clock.advance(by: .seconds(1))

        #expect(await sending.value == .unsent(2))

        #expect(g.auth.isSignedIn, "ten seconds were up with two check-ins still here")
        hold.release()
    }

    @Test func somethingSavedDuringTheWaitIsAskedAboutNotDeleted() async throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let workouts = FakeQueue(), checkins = FakeQueue()
        workouts.items[account] = 1
        workouts.onSend = {
            workouts.items[account] = 0 // it went up
            checkins.items[account] = 1 // and a check-in was saved meanwhile
        }
        g.profile.logOutGuard.add(contentsOf: [workouts.source(.workouts), checkins.source(.checkins)])

        #expect(await g.profile.sendFirstThenLogOut() == .unsent(1))

        #expect(g.auth.isSignedIn && checkins.sends == 0)
        #expect(g.profile.logOutLoss == LogOutLoss([.checkins: 1]))
    }

    @Test func anotherAccountsSessionIsNotLoggedOutByASendFirstThatBeganBeforeIt() async throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let checkins = FakeQueue(), hold = RequestHold()
        checkins.items[account] = 1
        checkins.onSend = { await hold.wait() }
        g.profile.logOutGuard.add(checkins.source(.checkins))
        let sending = Task { await g.profile.sendFirstThenLogOut() }
        #expect(await eventually { hold.waiting == 1 })
        // A's session ends while its check-in is out, and B signs in.
        await g.auth.rejectedAfterRefresh()
        await g.switchToB()
        hold.release()

        #expect(await sending.value == .accountChanged)

        #expect(g.auth.accountID == LogOutGraph.b.uuidString, "B isn't logged out by A's Send first")
    }

    @Test func sendFirstIsOfferedOnlyForSomethingAQueueCanSendNow() throws {
        let g = LogOutGraph()
        let account = try #require(g.auth.accountID)
        let open = FakeQueue(), held = FakeQueue()
        open.items[account] = 1
        held.items[account] = 1
        held.ready = false
        g.profile.logOutGuard.add(contentsOf: [open.source(.openWorkout, sendable: false), held.source(.checkins)])

        #expect(g.profile.sendFirst == .unavailable, "a workout in progress, and a queue something holds")
        held.ready = true
        #expect(g.profile.sendFirst == .available)
        #expect(g.profile.sendFirst(for: LogOutLoss([.openWorkout: 1])) == .unavailable)
        #expect(g.profile.sendFirst(for: LogOutLoss()) == .unavailable)
    }

    @Test func offlineIsSaidWhateverIsListed() {
        let g = LogOutGraph(online: false)
        #expect(g.profile.sendFirst(for: LogOutLoss([.checkins: 1])) == .offline)
    }
}

@Suite("Log out: the confirmation discards only what it listed (D1)")
@MainActor
struct LogOutDiscardTests {
    @Test func logOutAnywayAsksAgainWhenMoreIsHereThanItListed() async throws {
        let g = LogOutGraph()
        try #require(g.saveRun() != nil)
        let prompts = ProfilePrompts()
        prompts.confirmLogOut(g.profile)
        #expect(prompts.showLogOutConfirm && prompts.lossAtLogOut == LogOutLoss([.activities: 1]))
        // Another run is saved while the confirmation is up; its button closes it.
        try #require(g.saveRun(endedHoursAgo: 4) != nil)
        prompts.showLogOutConfirm = false

        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })

        #expect(g.auth.isSignedIn && g.profile.unconfirmedActivities == 2, "nobody is logged out over a run it never listed")
        #expect(prompts.showLogOutConfirm && prompts.lossAtLogOut == LogOutLoss([.activities: 2]))

        // Confirmed again with both listed: that is the discard.
        prompts.showLogOutConfirm = false
        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })

        #expect(!g.auth.isSignedIn && !prompts.showLogOutConfirm)
    }

    @Test func aPlainLogOutAsksFirstAboutWorkSavedSinceItOpened() async throws {
        let g = LogOutGraph()
        let prompts = ProfilePrompts()
        prompts.confirmLogOut(g.profile)
        #expect(prompts.unsentAtLogOut == 0)
        try #require(g.saveRun() != nil)
        prompts.showLogOutConfirm = false

        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })

        #expect(g.auth.isSignedIn && prompts.showLogOutConfirm && prompts.unsentAtLogOut == 1)
    }

    @Test func withNothingNewTheConfirmationLogsOut() async throws {
        let g = LogOutGraph()
        try #require(g.saveRun() != nil)
        let prompts = ProfilePrompts()
        prompts.confirmLogOut(g.profile)
        prompts.showLogOutConfirm = false

        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })

        #expect(!g.auth.isSignedIn && !prompts.showLogOutConfirm, "the explicit discard still discards")
    }

    @Test func aConfirmationOpenedForAnotherSessionLogsNobodyOut() async {
        let g = LogOutGraph()
        let prompts = ProfilePrompts()
        prompts.confirmLogOut(g.profile) // A's confirmation
        await g.switchToB()
        #expect(g.auth.accountID == LogOutGraph.b.uuidString)

        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })

        #expect(g.auth.accountID == LogOutGraph.b.uuidString && g.auth.isSignedIn, "B's data was never listed")
        #expect(!prompts.showLogOutConfirm)
    }

    @Test func aSaveDuringPushUnregisterNeedsFreshDiscardConfirmation() async throws {
        let g = LogOutGraph()
        try #require(g.saveRun() != nil)
        let prompts = ProfilePrompts()
        prompts.confirmLogOut(g.profile)
        prompts.showLogOutConfirm = false
        g.auth.beforeSignOut = { _ = g.saveRun(endedHoursAgo: 3) }
        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })
        g.auth.beforeSignOut = nil

        #expect(g.auth.isSignedIn && !g.auth.isLeaving && g.auth.owedWipe == nil)
        #expect(g.client.signOutCount == 0)
        #expect(prompts.showLogOutConfirm && prompts.lossAtLogOut == LogOutLoss([.activities: 2]))
        prompts.showLogOutConfirm = false
        await prompts.logOutAsConfirmed(g.profile, isCurrent: { true })
        #expect(!g.auth.isSignedIn && g.client.signOutCount == 1)
    }

    @Test func aSessionSwitchDuringPushUnregisterDoesNotWipeTheNewAccount() async {
        let g = LogOutGraph()
        let owner = g.profile.logOutOwner
        g.auth.beforeSignOut = { await g.switchToB() }
        defer { g.auth.beforeSignOut = nil }
        let more = await g.profile.logOut(discarding: LogOutLoss(), confirmedFor: owner)
        #expect(more == nil && g.auth.accountID == LogOutGraph.b.uuidString)
        #expect(g.auth.isSignedIn && !g.auth.isLeaving && g.auth.owedWipe == nil)
    }

    @Test func withoutAConfirmationNothingIsLoggedOut() async {
        let g = LogOutGraph()
        #expect(await g.profile.logOut(discarding: LogOutLoss(), confirmedFor: nil) == nil)
        #expect(g.auth.isSignedIn)
    }
}
