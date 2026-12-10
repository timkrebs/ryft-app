import Foundation
import SwiftData
import Testing
@testable import Ryft

/// A repository on an in-memory store of its own, so a test can read the rows as they are on disk.
@MainActor
private struct TrendRig {
    let api = MockPlatformAPI(flags: ["today.recommendation": true])
    let clock = TestClock()
    let store = TrainStore(inMemory: true)
    let env: AppEnvironment
    let repo: Repository

    init() {
        env = .test(api: api, clock: clock, persistence: store)
        repo = Repository(env: env)
    }

    /// A second repository on the same store: nothing decoded, nothing remembered.
    func freshRepository() -> Repository { Repository(env: env) }

    /// Every cached series as stored (a context of its own, never memoised), by key.
    func rows() throws -> [String: (series: TrendSeries?, fetchedAt: Date)] {
        let context = ModelContext(store.container)
        var rows: [String: (TrendSeries?, Date)] = [:]
        for row in try context.fetch(FetchDescriptor<CachedTrend>()) {
            rows[row.key] = (WireCoding.decode(TrendSeries.self, row.data), row.fetchedAt)
        }
        return rows
    }

    func day(_ shift: Int) -> String { AccountClock(accountTimeZone: nil).day(at: clock.now(), shifting: shift) }

    /// A status stored on the platform, as the sheet would send it.
    func putStatus(_ status: StatusInput, from: Int? = nil, until: Int? = nil) async throws {
        _ = try await api.putStatus(StatusPut(status: status, from: from.map(day), until: until.map(day)))
    }

    /// A `GET /v1/me` answer with `consent`, asked for now, stored as the read pipeline stores one.
    func storeMe(_ consent: Consent?, in repository: Repository? = nil) async throws {
        var user = try Fixture.decode(User.self, "me")
        user.consent = consent
        _ = await (repository ?? repo).store(fetchedUser: user, askedAt: clock.now()).committed()
    }

    /// A series with marks, stored under `metric`/`range` as a read would leave it.
    func seedMarked(_ metric: TrendMetric, _ range: TrendRange) async {
        let series = TrendSeries(metric: metric.rawValue, range: range.rawValue,
                                 points: [TrendPoint(day: day(-1), value: 50), TrendPoint(day: day(0), value: 52)],
                                 avg: 51, min: 50, max: 52, baseline: nil,
                                 statusPeriods: [StatusPeriod(status: .sick, from: day(-1), until: nil,
                                                              updatedAt: clock.now())])
        await repo.store(trend: series, metric: metric, range: range).committed()
    }

    static let grantA = Consent(policyVersion: "2026-12-01", grantedAt: Date(timeIntervalSince1970: 1_796_000_000))
    /// The same version, granted again after a withdrawal: another grant.
    static let grantA2 = Consent(policyVersion: "2026-12-01", grantedAt: Date(timeIntervalSince1970: 1_796_000_100))
}

@MainActor
private final class Started {
    var value = false
}

/// The status marks on cached trends (design note K2, §1.5, §3.3, §3.4).
@Suite("Repository: status marks on trends")
@MainActor
struct RepositoryTrendStatusTests {
    /// K2: Insights paints from the cache, so the marks must survive it, read back by a repository that decodes the row.
    @Test func statusPeriodsRoundTripTheCache() async throws {
        let rig = TrendRig()
        try await rig.putStatus(.sick, from: -2, until: 1)
        try await rig.putStatus(.travelling, from: -10, until: -5)
        let served = rig.api.storedStatus
        try #require(served.count == 2)

        try await rig.repo.refreshTrend(.hrv, .month)
        #expect(rig.repo.trend(.hrv, .month)?.statusPeriods == served)
        let onDisk = try #require(try rig.rows()["hrv-30d"]?.series)
        #expect(onDisk.statusPeriods == served, "the row itself carries them")
        #expect(rig.freshRepository().trend(.hrv, .month)?.statusPeriods == served)
        #expect(onDisk.statusPeriods?.map(\.from) == [rig.day(-2), rig.day(-10)], "newest first, as served")
    }

    /// A row written before K2 (or by an older server) has no key: it reads as no marks, `nil`, not `[]`.
    @Test func aRowWithoutTheKeyReadsAsNoMarks() async throws {
        let rig = TrendRig()
        rig.api.statusLive = false
        try await rig.repo.refreshTrend(.hrv, .week)
        #expect(try rig.rows()["hrv-7d"]?.series?.statusPeriods == nil)
        #expect(rig.repo.trend(.hrv, .week)?.statusPeriods == nil)
    }

    /// §3.4: a remote withdrawal (`GET /v1/me` → `consent: null`) strips every cached mark, with nothing loaded (no
    /// repository decoded them), and makes the stripped series stale; a series without marks keeps its fetch time.
    @Test func aGrantChangeStripsStatusMarks() async throws {
        let rig = TrendRig()
        try await rig.storeMe(TrendRig.grantA)
        await rig.seedMarked(.hrv, .month)
        await rig.seedMarked(.readiness, .week)
        try await rig.repo.refreshTrend(.rhr, .week) // no status stored: served `[]`
        let before = try rig.rows()
        try #require(before.count == 3)
        try #require(before["hrv-30d"]?.series?.statusPeriods?.count == 1)
        try #require(before["rhr-7d"]?.series?.statusPeriods == [])
        let rhrFetched = try #require(before["rhr-7d"]?.fetchedAt)

        rig.clock.advance(by: .seconds(60))
        let other = rig.freshRepository()
        try await rig.storeMe(nil, in: other)
        await other.settled()

        let after = try rig.rows()
        #expect(after.count == 3, "the series stay; only the marks go")
        #expect(after["hrv-30d"]?.series?.statusPeriods == nil)
        #expect(after["readiness-7d"]?.series?.statusPeriods == nil)
        #expect(after["hrv-30d"]?.series?.points.count == 2, "the values stay")
        #expect(after["hrv-30d"]?.fetchedAt == .distantPast, "stale: the next read asks again")
        #expect(after["rhr-7d"]?.series?.statusPeriods == [], "nothing to strip: untouched")
        #expect(after["rhr-7d"]?.fetchedAt == rhrFetched)
        #expect(other.trend(.hrv, .month)?.statusPeriods == nil)
    }

    /// The same grant heard again keeps the marks; another grant of the same version strips them.
    @Test func onlyAChangeOfTheGrantStrips() async throws {
        let rig = TrendRig()
        try await rig.storeMe(TrendRig.grantA)
        await rig.seedMarked(.hrv, .month)

        rig.clock.advance(by: .seconds(60))
        try await rig.storeMe(TrendRig.grantA)
        await rig.repo.settled()
        #expect(try rig.rows()["hrv-30d"]?.series?.statusPeriods?.count == 1, "the same grant: kept")
        #expect(rig.repo.trend(.hrv, .month)?.statusPeriods?.count == 1)

        rig.clock.advance(by: .seconds(60))
        try await rig.storeMe(TrendRig.grantA2)
        await rig.repo.settled()
        #expect(try rig.rows()["hrv-30d"]?.series?.statusPeriods == nil, "a new grant: stripped")
        #expect(rig.repo.trend(.hrv, .month)?.statusPeriods == nil, "and the memo forgets them")
    }

    /// The first consent record in a store (the grant before it unknown, an upgrade from a build before it) strips too.
    @Test func theFirstRecordStrips() async throws {
        let rig = TrendRig()
        await rig.seedMarked(.hrv, .month)
        try await rig.storeMe(TrendRig.grantA)
        await rig.repo.settled()
        #expect(try rig.rows()["hrv-30d"]?.series?.statusPeriods == nil)
    }

    /// This phone's withdrawal records `nil` too: stripped in the same way.
    @Test func thisPhonesWithdrawalStrips() async throws {
        let rig = TrendRig()
        try await rig.storeMe(TrendRig.grantA)
        await rig.seedMarked(.hrv, .month)
        rig.clock.advance(by: .seconds(60))
        _ = await rig.repo.storeConsentWithdrawn(asOf: rig.repo.userChange()).committed()
        await rig.repo.settled()
        #expect(try rig.rows()["hrv-30d"]?.series?.statusPeriods == nil)
    }

    /// An answer asked before the kept one is dropped (`confirm`): no strip on its account either.
    @Test func anOlderAnswerStripsNothing() async throws {
        let rig = TrendRig()
        try await rig.storeMe(TrendRig.grantA)
        await rig.seedMarked(.hrv, .month)
        var user = try Fixture.decode(User.self, "me")
        user.consent = nil
        _ = await rig.repo.store(fetchedUser: user, askedAt: rig.clock.now().addingTimeInterval(-60)).committed()
        await rig.repo.settled()
        #expect(try rig.rows()["hrv-30d"]?.series?.statusPeriods?.count == 1)
    }

    /// §1.5 step 3: after a status write, the cached series are stale inside their 1 h TTL; once asked again they're fresh.
    @Test func trendsChangedRefetchesInsideTTL() async throws {
        let rig = TrendRig()
        try await rig.repo.refreshTrend(.hrv, .month)
        try await rig.repo.refreshTrend(.readiness, .week)
        rig.clock.advance(by: .seconds(60))
        try await rig.repo.refreshTrend(.hrv, .month)
        #expect(rig.api.count("trends") == 2, "fresh: nothing asked")
        #expect(rig.repo.trend(.hrv, .month)?.statusPeriods == [])

        try await rig.putStatus(.sick)
        await rig.repo.trendsChanged(at: rig.clock.now()).committed()
        try await rig.repo.refreshTrend(.hrv, .month)
        #expect(rig.api.count("trends") == 3, "inside the TTL, asked again")
        #expect(rig.repo.trend(.hrv, .month)?.statusPeriods?.map(\.status) == [.sick])
        try await rig.repo.refreshTrend(.hrv, .month)
        #expect(rig.api.count("trends") == 3, "asked after the change: fresh again")
        try await rig.repo.refreshTrend(.readiness, .week)
        #expect(rig.api.count("trends") == 4, "every series, not only the one on screen")

        // On disk too: a relaunch (a new repository, nothing in memory) asks as well.
        await rig.repo.trendsChanged(at: rig.clock.now()).committed()
        try await rig.freshRepository().refreshTrend(.hrv, .month)
        #expect(rig.api.count("trends") == 5)
    }

    /// A read asked before the write that lands after it doesn't answer it: the next read asks again.
    @Test(.timeLimit(.minutes(1)))
    func aReadInFlightAcrossTheChangeDoesntCount() async throws {
        let rig = TrendRig()
        let hold = RequestHold()
        let api = rig.api
        api.beforeTrends = { [api] in if api.count("trends") == 1 { await hold.wait() } }
        let repo = rig.repo
        let reading = Task { try await repo.refreshTrend(.hrv, .month) }
        #expect(await eventually { hold.waiting == 1 }, "the read is out")

        rig.clock.advance(by: .seconds(1))
        try await rig.putStatus(.injured)
        await rig.repo.trendsChanged(at: rig.clock.now()).committed()
        hold.release()
        try await reading.value
        #expect(rig.api.count("trends") == 1)

        try await rig.repo.refreshTrend(.hrv, .month)
        #expect(rig.api.count("trends") == 2, "the copy asked before the change is stale")
        #expect(rig.repo.trend(.hrv, .month)?.statusPeriods?.map(\.status) == [.injured])
    }

    /// §3.4: a read asked under the old grant that answers after a change of the grant keeps its series but not its marks
    /// (the strip ran before it was written), on disk and in memory.
    @Test(.timeLimit(.minutes(1)))
    func aTrendReadInFlightAcrossAGrantChangeKeepsNoMarks() async throws {
        let rig = TrendRig()
        try await rig.storeMe(TrendRig.grantA)
        try await rig.putStatus(.sick, from: -1)
        let hold = RequestHold()
        let api = rig.api
        api.beforeTrends = { [api] in if api.count("trends") == 1 { await hold.wait() } }
        let repo = rig.repo
        let reading = Task { try await repo.refreshTrend(.hrv, .month) }
        #expect(await eventually { hold.waiting == 1 }, "the read is out")

        rig.clock.advance(by: .seconds(60))
        try await rig.storeMe(nil)
        await rig.repo.settled()
        hold.release()
        try await reading.value
        await rig.repo.settled()

        let onDisk = try #require(try rig.rows()["hrv-30d"]?.series)
        #expect(onDisk.statusPeriods == nil, "asked before the change: no marks written")
        #expect(!onDisk.points.isEmpty, "the values stay")
        #expect(rig.repo.trend(.hrv, .month)?.statusPeriods == nil)

        // A read asked after the change keeps what it is served.
        rig.clock.advance(by: .seconds(60))
        try await rig.repo.refreshTrend(.hrv, .month, mode: .latest)
        #expect(rig.api.count("trends") == 2)
        #expect(try rig.rows()["hrv-30d"]?.series?.statusPeriods?.map(\.status) == [.sick])
    }

    /// A read that joins the flight asked before the change gets one shared follow-up, not the old answer.
    @Test(.timeLimit(.minutes(1)))
    func aReadDuringTheOldFlightGetsAFollowUp() async throws {
        let rig = TrendRig()
        let hold = RequestHold()
        let api = rig.api
        api.beforeTrends = { [api] in if api.count("trends") == 1 { await hold.wait() } }
        let repo = rig.repo
        let first = Task { try await repo.refreshTrend(.hrv, .month) }
        #expect(await eventually { hold.waiting == 1 })

        rig.clock.advance(by: .seconds(1))
        try await rig.putStatus(.travelling)
        await rig.repo.trendsChanged(at: rig.clock.now()).committed()
        // `refreshTrend` reaches the scheduler without an await: once the flag is seen, the read has entered.
        let started = Started()
        let second = Task {
            started.value = true
            try await repo.refreshTrend(.hrv, .month)
        }
        #expect(await eventually { started.value })
        await Task.yield()
        hold.release()
        try await first.value
        try await second.value
        #expect(rig.api.count("trends") == 2)
        #expect(rig.repo.trend(.hrv, .month)?.statusPeriods?.map(\.status) == [.travelling])
    }

    /// Sync details names the read, never the status.
    @Test func theResourceIsNamedWithoutAValue() {
        #expect(ReadResource.athleteStatus.rawValue == "athleteStatus")
        #expect(ReadResource.athleteStatus.displayName == "Status")
        #expect(ReadResource.athleteStatus.priority == .normal)
    }
}
