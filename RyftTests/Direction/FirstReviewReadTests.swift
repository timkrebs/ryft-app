#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct FirstReviewReadTests {
    @Test(arguments: ["Europe/Berlin", "America/New_York", "Pacific/Auckland"])
    func historyWindow(_ identifier: String) throws {
        let zone = try #require(TimeZone(identifier: identifier))
        let window = try #require(FirstReviewWindow(end: "2026-04-04", zone: zone))
        #expect(window.keys.count == 90 && window.keys.first == "2026-01-05" && window.keys.last == "2026-04-04")
        #expect(FirstReviewWindow(end: "2026-02-31", zone: zone) == nil)
        var series = TrendSeries(metric: "steps", range: "90d",
                                 points: [.init(day: "2026-02-31", value: 30), .init(day: "2026-04-03", value: 0),
                                          .init(day: "2026-01-05", value: nil), .init(day: "2026-04-04", value: 60)],
                                 avg: nil, min: nil, max: nil, baseline: nil)
        series.from = window.keys.first
        series.to = window.keys.last
        #expect(try window.points(series, metric: .steps) == [88: 0, 89: 60])
        #expect(throws: TrendWindowError.self) { try window.points(series, metric: .sleepMin) }
        series.to = "2026-04-05"
        #expect(throws: TrendWindowError.self) { try window.points(series, metric: .steps) }
        func exercise(_ start: Date) -> Workout {
            Workout(id: UUID(), activity: "run", start: start, end: start.addingTimeInterval(3600), avgHr: nil, maxHr: nil,
                    energyKcal: nil, distanceM: nil, source: "fixture")
        }
        let first = exercise(window.dates[30].addingTimeInterval(-1))
        let sameDay = exercise(window.dates[29])
        let outside = exercise(window.dates[0].addingTimeInterval(-60))
        #expect(window.counts([outside, first, first, sameDay]) == [29: 2])
    }

    @Test func offlineResumeAndOwnership() async throws {
        let rig = DirectionLiveHostedTests.Rig()
        try #require(await eventually { rig.auth.isSignedIn && rig.env.reads.ownsRecord })
        let owner = AccountBinding(rig.env)
        rig.env.settings.healthIntroDeclined = false
        let store = rig.screens.firstReview
        let zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let now = rig.env.clock.now()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        var engine = SyncEngineState()
        engine.backfillDone = true
        let trail = DirectionLiveTrail.snapshot(engine: engine, facts: .init(), now: now, calendar: calendar, companion: .pli)
        store.capture(owner, env: rig.env, trail: nil, zone: zone)
        #expect(store.current(owner) == nil)
        store.capture(owner, env: rig.env, trail: trail, zone: zone)
        let initial = try #require(store.current(owner))
        func key() -> DirectionLiveFirstReview.LoadKey {
            .init(eligible: true, online: true, hasWindow: store.current(owner) != nil, scoring: false)
        }
        let loading = key()
        store.capture(owner, env: rig.env, trail: nil, zone: .gmt)
        #expect(key() == loading && store.current(owner) == initial)
        #expect(initial.trail.companion == .pli && initial.workouts == nil && initial.highlight == nil)
        store.forget()
        store.capture(owner, env: rig.env, trail: nil, zone: .gmt)
        await store.prepare(owner, env: rig.env, online: false, scoring: false)
        let resumed = try #require(store.current(owner))
        #expect(initial.dates == resumed.dates && resumed.zone == zone && resumed.trail.companion == nil)
        let other = DirectionLiveHostedTests.Rig(signedIn: false)
        #expect(store.current(AccountBinding(other.env)) == nil)
        let calls = rig.api.calls
        await store.retry(.steps, binding: owner, env: rig.env)
        #expect(rig.api.calls.dropFirst(calls.count).filter { $0 == "trends" }.count == 1)
        #expect(!rig.api.calls.dropFirst(calls.count).contains("workouts"))
        store.forget()
        #expect(store.current(owner) == nil)
    }

    private func started() async throws -> DirectionLiveHostedTests.Rig {
        let rig = DirectionLiveHostedTests.Rig()
        try #require(await eventually { rig.auth.isSignedIn && rig.env.reads.ownsRecord })
        rig.env.settings.healthIntroDeclined = false
        var engine = SyncEngineState()
        engine.backfillDone = true
        let trail = DirectionLiveTrail.snapshot(engine: engine, facts: .init(), now: rig.clock.now(),
                                               calendar: .current, companion: nil)
        let store = rig.screens.firstReview
        store.capture(AccountBinding(rig.env), env: rig.env, trail: trail, zone: .current)
        try #require(store.current(AccountBinding(rig.env)) != nil)
        return rig
    }

    @Test func aReplacedGrantCannotRestoreThePreviousReview() async throws {
        let rig = try await started()
        let env = rig.env
        let store = rig.screens.firstReview
        let owner = AccountBinding(env)
        let key = "direction.firstReview.v1"
        let old = try #require(env.persistence.document(FirstReviewStore.Record.self, key: key))
        env.consent.withdrawalUnresolved(since: rig.clock.now())
        #expect(env.persistence.document(FirstReviewStore.Record.self, key: key) == nil)
        #expect(store.current(owner) == nil)
        let calls = rig.api.count("trends")
        await store.retry(.sleep, binding: owner, env: env)
        #expect(rig.api.count("trends") == calls)
        env.consent.setWithdrawalHolds(upload: nil, analytics: nil)
        #expect(store.current(owner) == nil)
        // A stale local copy is unusable even if removing it had failed.
        env.persistence.saveDocument(old, key: key, at: rig.clock.now())
        let restored = FirstReviewStore()
        restored.capture(owner, env: env, trail: nil, zone: .current)
        #expect(restored.current(owner) == nil)
    }

    @Test func aFailedRefreshStillOffersTargetedRetryAfterRestart() async throws {
        let rig = try await started()
        let env = rig.env
        let owner = AccountBinding(env)
        let key = "direction.firstReview.v1"
        var saved = try #require(env.persistence.document(FirstReviewStore.Record.self, key: key))
        saved.fetched = rig.clock.now().addingTimeInterval(-3600)
        saved.sleep = [1: 400]
        saved.steps = [0: 0, 1: 800]
        saved.workouts = [:]
        env.persistence.saveDocument(saved, key: key, at: rig.clock.now())
        let store = FirstReviewStore()
        store.capture(owner, env: env, trail: nil, zone: .current)
        rig.api.failNext = URLError(.timedOut)
        await store.retry(.steps, binding: owner, env: env)
        #expect(store.current(owner)?.failures == [.steps])
        let offline = FirstReviewStore()
        offline.capture(owner, env: env, trail: nil, zone: .current)
        await offline.prepare(owner, env: env, online: false, scoring: false)
        let snapshot = try #require(offline.current(owner))
        #expect(snapshot.failures == [.steps])
        #expect(snapshot.steps == saved.steps && snapshot.sleep == saved.sleep)
        #expect(snapshot.asOf == saved.fetched)
        #expect(rig.api.count("workouts") == 0)
    }

    @Test(arguments: [true, false])
    func aLateResponseDoesNotReviveAWipedOrWithdrawnReview(wipe: Bool) async throws {
        let rig = try await started()
        let env = rig.env
        let store = rig.screens.firstReview
        let owner = AccountBinding(env)
        let hold = RequestHold()
        rig.api.beforeTrends = { await hold.wait() }
        defer { hold.release() }
        let read = Task { await store.prepare(owner, env: env, online: true, scoring: false) }
        try #require(await eventually { hold.waiting == 1 })
        let calls = rig.api.count("workouts")
        if wipe {
            try #require(env.persistence.wipe())
        } else {
            env.consent.withdrawalUnresolved(since: rig.clock.now())
            env.consent.setWithdrawalHolds(upload: nil, analytics: nil)
        }
        hold.release()
        await read.value
        #expect(rig.api.count("workouts") == calls)
        #expect(store.current(owner) == nil)
        let restored = FirstReviewStore()
        restored.capture(owner, env: env, trail: nil, zone: .current)
        #expect(restored.current(owner) == nil)
    }

    @Test func disconnectEndsLoadingAndReconnectCanStartANewRead() async throws {
        let rig = try await started()
        let env = rig.env
        let store = rig.screens.firstReview
        let owner = AccountBinding(env)
        let hold = RequestHold()
        rig.api.beforeTrends = { await hold.wait() }
        defer { hold.release() }
        let read = Task { await store.prepare(owner, env: env, online: true, scoring: false) }
        try #require(await eventually { hold.waiting == 1 })
        env.connectivityMonitor.update(false)
        await store.prepare(owner, env: env, online: false, scoring: false)
        #expect(store.current(owner)?.refreshing.isEmpty == true)
        hold.release()
        await read.value
        let calls = rig.api.count("trends")
        await store.retry(.steps, binding: owner, env: env)
        #expect(rig.api.count("trends") == calls)
        #expect(rig.api.count("workouts") == 0)
        rig.api.beforeTrends = nil
        env.connectivityMonitor.update(true)
        await store.prepare(owner, env: env, online: true, scoring: false)
        #expect(rig.api.count("workouts") == 1)
        #expect(store.current(owner)?.refreshing.isEmpty == true)
    }

    @Test func cacheRoundTrip() throws {
        let fixture = ReviewData.fixture()
        var record = FirstReviewStore.Record(account: "example", end: "2026-12-25", zone: "Europe/Berlin", trail: fixture.trail)
        record.steps = [0: 0, 89: 500]
        record.workouts = [:]
        let copy = try #require(WireCoding.decode(FirstReviewStore.Record.self, WireCoding.encode(record)))
        let data = try #require(copy.model(kind: nil))
        #expect(data.failures == [.sleep] && data.sample(.steps).value == 250 && data.sample(.workouts).value == 0)
    }
}
#endif
