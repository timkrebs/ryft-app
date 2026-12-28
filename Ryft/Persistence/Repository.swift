import Foundation
import Observation
import SwiftData
import UIKit
import WidgetKit
import os

/// Offline-first access to the platform's read models.
///
/// Reads come from SwiftData only and never wait for the network. Refreshes
/// fetch from the API and write to the store:
/// - **Cache-first.** Something cached and fresh: no request.
/// - **Stale-while-revalidate.** Cached but stale: the stale copy stays readable
///   while the new one loads.
/// - **TTLs per entity** (`Policy`): today 5 min, past days 24 h, trends 1 h.
///   Browsing history never asks again for a day that is cached and fresh.
/// - **No route at rest.** Activities are cached per day without `route` and
///   `hr_samples` (`store(activities:day:)`, ADR 0006).
///
/// Offline nothing is requested. A response that arrives after the account
/// changed is dropped. Demo data lives in its own in-memory store, so it never
/// mixes with an account's.
///
/// **Writes run off the main actor** (ADR 0018). A write is submitted as a value (`ReadModelWrite`) in the same
/// main-actor step that checked the account, and `ReadModelDrain` applies it in submit order on the store's writer. The
/// returned `WriteTicket` resolves at the commit: then the store has it, its kinds' memo entries are gone and their
/// revisions bumped once per batch, and reads go through a new read context. A refresh awaits its ticket, so it returns
/// with its rows readable. `.user` is written through: the memo takes it at submit, because the upload gate reads it
/// back in that step (ADR 0008). `seed` writes at once on the main actor, for previews, tests and the legacy import.
@MainActor
@Observable
final class Repository {
    struct Policy {
        var today: TimeInterval = 5 * 60
        var pastDay: TimeInterval = 24 * 3600
        var trend: TimeInterval = 3600
        var insights: TimeInterval = 5 * 60
        var user: TimeInterval = 3600
        var sleepRange: TimeInterval = 3600
        var workout: TimeInterval = 24 * 3600
    }

    let policy: Policy
    @ObservationIgnored private let env: AppEnvironment
    @ObservationIgnored private let liveStore: Persistence
    @ObservationIgnored private var demoStoreInstance: TrainStore?
    /// Set while importing the legacy cache: writes go to the account's store even in demo mode.
    @ObservationIgnored private var forceLive = false
    /// What a write changes (`ReadModelKind`).
    typealias Kind = ReadModelKind

    /// The write queue and the stores' writers (ADR 0018).
    @ObservationIgnored private let drain: ReadModelDrain
    /// What the Repository reads through, one per store: a context of its own that nothing writes, replaced at every
    /// commit and at `invalidate()`, so no row it fetched before a write or a wipe survives them.
    @ObservationIgnored private var readContexts: [StoreID: ModelContext] = [:]
    /// `seed`s per store: the writer after one is a new one (it may hold rows the seed changed).
    @ObservationIgnored private var seeds: [StoreID: Int] = [:]
    /// The last user submitted (`store(user:)`, `seed`) and the store it went to, until `invalidate()`: the upload gate
    /// reads it back in the same step. Only reads of that store return it.
    @ObservationIgnored private var writtenThroughUser: (store: StoreID, user: User)?
    /// The last consent record written (`confirm`) and its store, until `invalidate()`.
    @ObservationIgnored private var writtenConsent: (store: StoreID, record: ConfirmedConsent)?
    /// When this phone last changed the user (`store(user:asOf:)`: a `PATCH /v1/me` answer, the withdrawal). A
    /// `GET /v1/me` asked for before it may answer with the user from before the change (`store(fetchedUser:askedAt:)`).
    @ObservationIgnored private var lastUserChange: Date?
    /// The changes of the user stored so far (`noteUserChange()`), never reset: a `UserChange` taken before the last
    /// of them began before it (`store(user:asOf:)`). A count, not a time: two changes in one tick of the clock still
    /// differ.
    @ObservationIgnored private var userChanges = 0
    /// The `GET /v1/me` answers stored so far (`store(fetchedUser:askedAt:)`), never reset: a `UserChange` taken before
    /// the last of them can't tell whether its own answer or that GET's user is newer (`store(plus:asOf:)`).
    private var fetchedUsers = 0
    /// The latest GET whose write ticket committed in its original account and store.
    @ObservationIgnored private var acceptedUserRead: (scope: UserChange, askedAt: Date)?
    /// This process's own word that the server takes sex and weight (#170): a `GET /v1/me` with the key `goal`, stored, and
    /// asked for after any answer without it (`bodyFieldsLostAt`). The cached user's `servesBodyFields` is for display only.
    @ObservationIgnored private var bodyFieldsHeard: StoreID?
    /// When this process last got an answer without the key `goal` (a rolled-back server): a read asked before it doesn't
    /// bring the capability back.
    @ObservationIgnored private var bodyFieldsLostAt: Date?
    /// A refused save of the user went again (`committed`): a second refusal in a row isn't retried.
    @ObservationIgnored private var resubmittedUser = false
    /// Stores whose cached user may not be what the platform holds (`userMayDiffer()`), until a user is stored in them.
    @ObservationIgnored private var userOutdated: Set<StoreID> = []
    /// Per store: the latest time this phone changed what `GET /v1/trends` answers (`trendsChanged(at:)`, a status write).
    /// A cached series counts only when its read was asked for at or after it (`trendAskedAt`).
    @ObservationIgnored private var trendsChangedAt: [StoreID: Date] = [:]
    /// Per store and series key: when the read whose answer was stored last was asked for (its flight's start).
    @ObservationIgnored private var trendAskedAt: [StoreID: [String: Date]] = [:]
    /// Per store: when the confirmed grant last changed (`confirm`). A series asked for before it is stored without its
    /// status marks (`store(trend:askedAt:)`): the strip ran before it was written.
    @ObservationIgnored private var grantChangedAt: [StoreID: Date] = [:]
    /// A misuse (`seed` while writes are pending, a preview setter on the live graph): Debug builds stop at it; in the
    /// unit tests' host it fails the test that made it (`Misuse.report`). A test that expects one records it here.
    @ObservationIgnored var onMisuse: (String) -> Void = { Misuse.report($0) }
    /// Tests watch and hold the writer through these.
    @ObservationIgnored var writeHooks = ReadModelDrain.Hooks() {
        didSet { drain.setHooks(writeHooks) }
    }

    // One observed revision per kind; reads touch theirs, writes bump theirs.
    private(set) var daysRevision = 0
    private(set) var trendsRevision = 0
    private(set) var insightsRevision = 0
    private(set) var userRevision = 0
    private(set) var sleepRevision = 0
    private(set) var workoutsRevision = 0
    private(set) var activitiesRevision = 0

    /// Every write so far, of any kind.
    var revision: Int {
        daysRevision + trendsRevision + insightsRevision + userRevision + sleepRevision + workoutsRevision
            + activitiesRevision
    }

    /// Decoded values per kind (decoding JSON on every read would add up), until that kind changes.
    @ObservationIgnored private var memo: [String: Any] = [:]
    private struct WorkoutRatingWrite: Equatable {
        let id = UUID()
        let value: Double?
        let load: Int?
    }
    private(set) var accountGeneration = 0
    @ObservationIgnored private var workoutRatingWrites: [UUID: WorkoutRatingWrite] = [:]
    /// Detail and range reads can overlap. A scored timestamp describes the server's calculation, rather than request order.
    @ObservationIgnored private var dayRequest = 0
    @ObservationIgnored private var acceptedDayDetails: [String: Int] = [:]
    @ObservationIgnored private var acceptedDayScores: [String: Int] = [:]

    private func nextDayRequest() -> Int {
        dayRequest += 1
        return dayRequest
    }

    /// JSON decodes behind the memo (tests and the perf notes count them).
    @ObservationIgnored private(set) var decodes = 0

    /// Longest range the history query returns (no full-table loads).
    static let maxHistoryRows = 400

    init(env: AppEnvironment, store: Persistence? = nil, policy: Policy = Policy()) {
        self.env = env
        liveStore = store ?? env.persistence
        self.policy = policy
        widgetFile = env.sharesWithWidget ? ReadinessSnapshot.sharedFile : nil
        if env.isLive { isInForeground = { UIApplication.shared.applicationState == .active } }
        let link = RepositoryLink()
        drain = ReadModelDrain { receipt, target, epoch in
            link.repository?.committed(receipt, store: target.store, current: target.epoch.current == epoch)
        }
        link.repository = self
    }

    private var store: Persistence {
        guard env.isDemo, !forceLive else { return liveStore }
        if let s = demoStoreInstance { return s }
        let s = TrainStore(inMemory: true)
        demoStoreInstance = s
        return s
    }

    /// The store reads and writes go to now (tests).
    var storeID: StoreID { store.epoch.store }

    /// The epoch of each store's cached writer (tests).
    func writerEpochs() async -> [StoreID: Int] { await drain.writerEpochs }

    /// The current store's read context (never written).
    private var context: ModelContext {
        let s = store
        let id = s.epoch.store
        if let c = readContexts[id] { return c }
        let c = ModelContext(s.container)
        c.autosaveEnabled = false
        readContexts[id] = c
        return c
    }

    private var now: Date { env.clock.now() }
    private var calendar: Calendar { .current }
    private var canFetch: Bool { env.isDemo || env.connectivity.isOnline }

    // MARK: reads

    /// `decoded: false` for a plain fetch (it isn't a JSON decode the counter is about).
    private func memoized<T>(_ kind: Kind, _ key: String, decoded: Bool = true, _ make: () -> T) -> T {
        touch(kind)
        let key = "\(kind.rawValue).\(key)"
        // Look the key up first: a missing entry cast `as? T` with an Optional `T`
        // "succeeds" as `.some(nil)` and would hide the value.
        if let entry = memo[key], let hit = entry as? T { return hit }
        if decoded { decodes += 1 }
        let value = make()
        memo[key] = value
        return value
    }

    /// Makes the caller depend on `kind` (SwiftUI re-renders it when that kind changes).
    private func touch(_ kind: Kind) {
        switch kind {
        case .days: _ = daysRevision
        case .trends: _ = trendsRevision
        case .insights: _ = insightsRevision
        case .user: _ = userRevision
        case .sleep: _ = sleepRevision
        case .workouts: _ = workoutsRevision
        case .activities: _ = activitiesRevision
        }
    }

    private func dayRow(_ key: String) -> CachedDay? {
        var d = FetchDescriptor<CachedDay>(predicate: #Predicate { $0.day == key })
        d.fetchLimit = 1
        return (try? context.fetch(d))?.first
    }

    func day(_ key: String) -> DayDetail? {
        memoized(.days, "day.\(key)") { WireCoding.decode(DayDetail.self, dayRow(key)?.detailData) }
    }

    /// The day's score: from its detail when opened (newer), else from the history list.
    func score(_ key: String) -> DailyScore? {
        memoized(.days, "score.\(key)") {
            let row = dayRow(key)
            return WireCoding.decode(DayDetail.self, row?.detailData)?.score
                ?? WireCoding.decode(DailyScore.self, row?.scoreData)
        }
    }

    /// The day's newest score: the row's `scoreData`, which a detail fetch writes too and a later range refresh
    /// replaces, so it is never older than the detail's; the detail's when a list replaced the row's (`replaceScores`).
    /// Fitness reads it, since its training load is computed on read and changes with a backfill of an earlier day.
    func newestScore(_ key: String) -> DailyScore? {
        memoized(.days, "newestScore.\(key)") {
            let row = dayRow(key)
            return WireCoding.decode(DailyScore.self, row?.scoreData)
                ?? WireCoding.decode(DayDetail.self, row?.detailData)?.score
        }
    }

    /// The day's score Today and the widget show (#180 r1 T5, r2): the newer by `computedAt` of the opened detail's and
    /// the range row's, so a list refresh after the detail, or a detail after the list, decides every tile, the recovery
    /// ring (wearable or estimate) and the widget alike. The detail's when either lacks a `computedAt`, or on a tie.
    func latestScore(_ key: String) -> DailyScore? {
        memoized(.days, "latestScore.\(key)") {
            let row = dayRow(key)
            return Self.newest(detail: WireCoding.decode(DayDetail.self, row?.detailData)?.score,
                               row: WireCoding.decode(DailyScore.self, row?.scoreData))
        }
    }

    nonisolated static func newest(detail: DailyScore?, row: DailyScore?) -> DailyScore? {
        guard let detail else { return row }
        guard let row, let rowAt = row.computedAt, let detailAt = detail.computedAt, rowAt > detailAt else { return detail }
        return row
    }

    /// Scored days in `[from, to]`, oldest first.
    func history(from: Date, to: Date) -> [DailyScore] {
        let lo = calendar.startOfDay(for: from), hi = calendar.startOfDay(for: to)
        return memoized(.days, "history.\(DayFormat.string(from: lo)).\(DayFormat.string(from: hi))") {
            var d = FetchDescriptor<CachedDay>(predicate: #Predicate { $0.date >= lo && $0.date <= hi },
                                               sortBy: [SortDescriptor(\.date)])
            d.fetchLimit = Self.maxHistoryRows
            return ((try? context.fetch(d)) ?? []).compactMap { row in
                // A late direct delivery or rescore can update the range while the opened night stays cached.
                // Match latestScore without issuing one query per day. Ties still prefer the detail.
                Self.newest(detail: WireCoding.decode(DayDetail.self, row.detailData)?.score,
                            row: WireCoding.decode(DailyScore.self, row.scoreData))
            }
        }
    }

    /// Range and detail can arrive in either order. Train alone can supply active minutes and muscular strain.
    func hasHealthMeasurements(from: Date, to: Date) -> Bool {
        let lo = calendar.startOfDay(for: from), hi = calendar.startOfDay(for: to)
        return memoized(.days, "hasHealthMeasurements.\(DayFormat.string(from: lo)).\(DayFormat.string(from: hi))") {
            func measured(_ score: DailyScore) -> Bool {
                // A strength contribution always sets strengthMin. Without it, strain comes from heart rate.
                if score.strain != nil && score.strengthMin == nil { return true }
                // DailyScore.recovery is wearable-only. Check-in estimates live in RecoveryStatus.
                if score.recovery != nil || score.hrvMs != nil || score.rhr != nil || score.respRate != nil || score.spo2 != nil { return true }
                if score.steps != nil || score.activeKcal != nil || score.vo2max != nil || score.hrrBpm != nil { return true }
                if score.sleepActualMin != nil || score.sleepPerformance != nil || score.sleepQuality != nil || (score.napMin ?? 0) > 0 { return true }
                return score.drivers?.contains { ["hrv", "rhr", "resp_rate", "sleep_performance"].contains($0.metric) } == true
            }
            var request = FetchDescriptor<CachedDay>(predicate: #Predicate { $0.date >= lo && $0.date <= hi })
            request.fetchLimit = Self.maxHistoryRows
            return ((try? context.fetch(request)) ?? []).contains { row in
                if let score = WireCoding.decode(DailyScore.self, row.scoreData), measured(score) { return true }
                guard let detail = WireCoding.decode(DayDetail.self, row.detailData) else { return false }
                if measured(detail.score) || detail.workouts.contains(where: { $0.source != "ryft-session" }) { return true }
                if let sleep = detail.sleep, sleep.totalMin != nil || sleep.timeInBedMin != nil || sleep.efficiency != nil
                    || !sleep.stages.isEmpty || !sleep.segments.isEmpty { return true }
                guard let strain = detail.strain else { return false }
                return strain.hrMin > 0 || strain.steps != nil || strain.activeKcal != nil
            }
        }
    }

    func trend(_ metric: TrendMetric, _ range: TrendRange) -> TrendSeries? {
        let key = Self.trendKey(metric, range)
        return memoized(.trends, key) {
            var d = FetchDescriptor<CachedTrend>(predicate: #Predicate { $0.key == key })
            d.fetchLimit = 1
            return WireCoding.decode(TrendSeries.self, (try? context.fetch(d))?.first?.data)
        }
    }

    func insights() -> [Insight] {
        memoized(.insights, "all") {
            var d = FetchDescriptor<CachedInsight>(sortBy: [SortDescriptor(\.position)])
            d.fetchLimit = 50
            return ((try? context.fetch(d)) ?? []).compactMap { WireCoding.decode(Insight.self, $0.data) }
        }
    }

    func user() -> User? {
        if let written = writtenThroughUser, written.store == store.epoch.store {
            touch(.user)
            return written.user
        }
        return memoized(.user, "current") {
            var d = FetchDescriptor<CachedUser>(sortBy: [SortDescriptor(\.fetchedAt, order: .reverse)])
            d.fetchLimit = 1
            return WireCoding.decode(User.self, (try? context.fetch(d))?.first?.data)
        }
    }

    /// The account's consent as the latest `GET /v1/me` answered it (nil: none, or this phone's withdrawal since), kept
    /// apart from the cached user: a `PATCH /v1/me` answer writes the profile, and one the platform read before a
    /// withdrawal elsewhere would bring the old grant back with it (Codex r2, 1). What the coach brief binds to
    /// (`env.confirmedConsent`). Nil until a `GET /v1/me` is stored in this store.
    func confirmedConsent() -> Consent? { confirmedConsentRecord()?.consent }

    /// `confirmedConsent()` and when its answer was asked for. Stored as a `CachedDocument`, so a sign-out wipes it.
    struct ConfirmedConsent: Codable, Equatable, Sendable {
        let consent: Consent?
        let askedAt: Date
    }

    nonisolated static let confirmedConsentKey = "me.consent"

    func confirmedConsentRecord() -> ConfirmedConsent? {
        if let written = writtenConsent, written.store == store.epoch.store {
            touch(.user)
            return written.record
        }
        return memoized(.user, "confirmedConsent") {
            store.document(ConfirmedConsent.self, key: Self.confirmedConsentKey)
        }
    }

    /// A `GET /v1/me` answer asked for at `askedAt`, or this phone's withdrawal (`consent` nil, now): kept unless an
    /// answer asked for later is already kept.
    /// A change of the grant (nil included, and a first record, whose grant before is unknown) strips the status marks
    /// from every cached series (`forgetStatusMarks()`), whether or not Insights loaded them, and a trend read asked for
    /// before now writes none back (`grantChangedAt`).
    private func confirm(_ consent: Consent?, askedAt: Date, fetchedAccount: String? = nil) {
        let kept = confirmedConsentRecord()
        if let kept, askedAt < kept.askedAt { return }
        let record = ConfirmedConsent(consent: consent, askedAt: askedAt)
        writtenConsent = (store.epoch.store, record)
        store.saveDocument(record, key: Self.confirmedConsentKey, at: now)
        forget([.user])
        if let fetchedAccount, !env.isDemo {
            env.crashReporting.confirmFetchedConsent(consent, replacing: kept?.consent, for: fetchedAccount)
        }
        if kept.map({ $0.consent != consent }) ?? true {
            if fetchedAccount == nil { env.crashReporting.reevaluate() }
            let id = store.epoch.store
            let changed = now
            if let last = grantChangedAt[id], last >= changed {} else { grantChangedAt[id] = changed }
            forgetStatusMarks()
        }
    }

    func sleepRange(_ kind: SleepRangeKind) -> SleepRange? { sleepRead(kind).range }

    func sleepRead(_ kind: SleepRangeKind) -> (range: SleepRange?, fetchedAt: Date?) {
        let k = kind.rawValue
        return memoized(.sleep, k) {
            var d = FetchDescriptor<CachedSleepRange>(predicate: #Predicate { $0.kind == k })
            d.fetchLimit = 1
            let row = (try? context.fetch(d))?.first
            return (WireCoding.decode(SleepRange.self, row?.data), row?.fetchedAt)
        }
    }

    func workout(_ id: UUID) -> WorkoutDetail? { workoutRead(id).detail }

    func workoutFetchedAt(_ id: UUID) -> Date? { workoutRead(id).fetchedAt }

    private func workoutRead(_ id: UUID) -> (detail: WorkoutDetail?, fetchedAt: Date?) {
        memoized(.workouts, id.uuidString) {
            var d = FetchDescriptor<CachedWorkout>(predicate: #Predicate { $0.id == id })
            d.fetchLimit = 1
            let row = (try? context.fetch(d))?.first
            return (WireCoding.decode(WorkoutDetail.self, row?.data), row?.fetchedAt)
        }
    }

    /// The platform's activities that start on `day` (`yyyy-MM-dd`), oldest first, as last fetched; empty until
    /// then. Never with `route` or `hr_samples`.
    func activities(day: String) -> [SportActivity] {
        memoized(.activities, day) {
            WireCoding.decode([SportActivity].self, activitiesDocument(day)?.data) ?? []
        }
    }

    /// When `day`'s activities were last fetched; nil when they never were.
    func activitiesFetchedAt(day: String) -> Date? {
        memoized(.activities, "fetchedAt.\(day)", decoded: false) { activitiesDocument(day)?.fetchedAt }
    }

    /// `CachedDocument` key of `day`'s activities: "activities.2026-10-22".
    nonisolated static func activitiesKey(_ day: String) -> String { "\(activitiesPrefix)\(day)" }
    nonisolated static let activitiesPrefix = "activities."

    /// `CachedDocument` key of the account's last coach brief (`env.accountDocuments`; Demo writes none). Like every
    /// `CachedDocument`, `TrainStore.wipe` deletes it at sign-out, account switch and deletion.
    nonisolated static let coachBriefKey = "coach.brief"

    private func activitiesDocument(_ day: String) -> CachedDocument? {
        let key = Self.activitiesKey(day)
        var d = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == key })
        d.fetchLimit = 1
        return (try? context.fetch(d))?.first
    }

    /// When the day's detail was last fetched ("Updated 07:15"). Today reads it on every body
    /// (`AppState.lastUpdated`): one SwiftData fetch per change of the days, not one per read.
    func detailFetchedAt(_ key: String) -> Date? {
        memoized(.days, "fetchedAt.\(key)", decoded: false) { dayRow(key)?.detailFetchedAt }
    }

    /// When the day's score was last written, by its detail or a history read (`GET /v1/days`): the score Today shows
    /// (`latestScore`) is never newer than this.
    func scoreFetchedAt(_ key: String) -> Date? {
        memoized(.days, "scoreFetchedAt.\(key)", decoded: false) { dayRow(key)?.scoreFetchedAt }
    }

    /// When the newest past day's score in the store was fetched: the history's age, also for a
    /// cache older than the read record (the first launch of a build with `ReadScheduler`). Today's
    /// row is left out, so a fresh today can't hide a history that keeps failing.
    func newestPastScoreFetchedAt(before todayKey: String) -> Date? {
        touch(.days)
        var d = FetchDescriptor<CachedDay>(predicate: #Predicate { $0.day != todayKey && $0.scoreFetchedAt != nil },
                                           sortBy: [SortDescriptor(\.scoreFetchedAt, order: .reverse)])
        d.fetchLimit = 1
        return (try? context.fetch(d))?.first?.scoreFetchedAt
    }

    // MARK: freshness

    private func fresh(_ fetchedAt: Date?, ttl: TimeInterval) -> Bool {
        guard let fetchedAt else { return false }
        return now.timeIntervalSince(fetchedAt) < ttl
    }

    /// Today: 5 min. A past day: 24 h, and only if it was fetched after it ended
    /// (a copy taken while it was still "today" is as stale as today's).
    func isFresh(day key: String, fetchedAt: Date?) -> Bool {
        guard let fetchedAt, let date = DayFormat.date(from: key) else { return false }
        let today = DayFormat.string(from: now)
        if key == today { return fresh(fetchedAt, ttl: policy.today) }
        let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) ?? date
        if fetchedAt < end { return fresh(fetchedAt, ttl: policy.today) }
        return fresh(fetchedAt, ttl: policy.pastDay)
    }

    func isDetailFresh(_ key: String) -> Bool { isFresh(day: key, fetchedAt: dayRow(key)?.detailFetchedAt) }

    // MARK: refresh (network → store)

    /// Runs `fetch` unless offline; drops the answer if the account or the Demo data switch changed meanwhile (it
    /// would go into the other store). For reads the pipeline doesn't schedule yet (a workout's detail).
    private func fetching<T>(_ fetch: () async throws -> T) async throws -> T? {
        guard canFetch else { return nil }
        let binding = AccountBinding(env)
        let value = try await fetch()
        guard binding.isCurrent(in: env) else { return nil }
        return value
    }

    /// `fetch` through the read pipeline (`env.reads`): coalesced, retried, budgeted and recorded per
    /// resource; offline nothing is sent. `store` runs inside the flight, once, whoever started or
    /// joined it and even if this caller is cancelled; an answer for an account that's gone
    /// meanwhile is dropped unwritten. It submits at once and awaits the commit, so the flight
    /// ends with its rows readable.
    private func scheduled<T: Sendable>(_ key: ReadKey, mode: ReadMode, userInitiated: Bool,
                                        fetch: @escaping @MainActor () async throws -> T,
                                        store: @escaping @MainActor (T) async -> Void) async throws -> T? {
        try await env.reads.run(key, mode: mode, userInitiated: userInitiated, store: store, fetch)
    }

    /// The day's detail: cached and fresh → no request (`.ifStale`). A failure with a cached
    /// copy keeps the copy (offline browsing); without one it throws.
    @discardableResult
    func refreshDay(_ date: Date, mode: ReadMode = .ifStale, userInitiated: Bool = false,
                    requireNetworkResult: Bool = false) async throws -> DayDetail? {
        let key = DayFormat.string(from: date)
        if !requireNetworkResult, mode == .ifStale, isDetailFresh(key) { return day(key) }
        let resource: ReadResource = key == DayFormat.string(from: now) ? .today : .day
        let binding = AccountBinding(env)
        do {
            // Capture the versions when the shared flight sends, including a follow-up that waited for another read.
            var ratingsAtRequest: [UUID: WorkoutRatingWrite] = [:]
            var request = 0
            let fetched = try await scheduled(ReadKey(resource, id: key), mode: mode, userInitiated: userInitiated,
                                              fetch: { [env] in
                                                  request = self.nextDayRequest()
                                                  ratingsAtRequest = self.workoutRatingWrites
                                                  return try await env.api.day(date)
                                              }, store: { [weak self] in
                                                  await self?.storeDayRead($0, request: request, ratingsAtRequest: ratingsAtRequest)
                                              })
            // The flight resolved for this account (`ReadScheduler.start`), but a sign-out or the Demo data switch may
            // have come before this caller resumed: then the answer is nobody's here.
            guard binding.isCurrent(in: env) else { return nil }
            if requireNetworkResult { return fetched }
            // What the store has; the answer itself only if the store refused the save.
            return day(key) ?? fetched
        } catch {
            if !requireNetworkResult, let cached = day(key) { return cached }
            throw error
        }
    }

    private func storeDayRead(_ detail: DayDetail, request: Int, ratingsAtRequest: [UUID: WorkoutRatingWrite]) async {
        let day = detail.score.day
        guard request >= acceptedDayDetails[day, default: 0] else { return }
        acceptedDayDetails[day] = request
        let keepsScore = request < acceptedDayScores[day, default: 0]
        if !keepsScore { acceptedDayScores[day] = request }
        var detail = detail
        for index in detail.workouts.indices {
            let id = detail.workouts[index].id
            guard let rating = workoutRatingWrites[id], rating != ratingsAtRequest[id] else { continue }
            detail.workouts[index].sessionRpe = rating.value
            detail.workouts[index].sessionRpeLoad = rating.load
        }
        await submit(.detail(detail, keepsScore: keepsScore)).committed()
    }

    @discardableResult
    func refreshDay(_ date: Date, force: Bool) async throws -> DayDetail? {
        try await refreshDay(date, mode: force ? .latest : .ifStale)
    }

    /// Scores for `[from, to]`: skipped (`.ifStale`) when every day in the range is cached and fresh.
    func refreshHistory(from: Date, to: Date, mode: ReadMode = .ifStale, userInitiated: Bool = false) async throws {
        if mode == .ifStale {
            let lo = calendar.startOfDay(for: from), hi = calendar.startOfDay(for: to)
            var d = FetchDescriptor<CachedDay>(predicate: #Predicate { $0.date >= lo && $0.date <= hi })
            d.fetchLimit = Self.maxHistoryRows
            let rows = (try? context.fetch(d)) ?? []
            let todayKey = DayFormat.string(from: now)
            // Today must be fresh; past days need a score fetched after they ended. A cache
            // with no past day never had the history: only today, cached by a screen's own
            // load (Strain, Sleep) before this ran, as the demo's instant answers always do.
            let todayFresh = rows.first { $0.day == todayKey }.map { isFresh(day: $0.day, fetchedAt: $0.scoreFetchedAt) } ?? false
            let past = rows.filter { $0.day != todayKey }
            let pastFresh = past.allSatisfy { isFresh(day: $0.day, fetchedAt: $0.scoreFetchedAt) }
            if todayFresh, pastFresh, !past.isEmpty { return }
        }
        let id = "\(DayFormat.string(from: from))…\(DayFormat.string(from: to))"
        var request = 0
        _ = try await scheduled(ReadKey(.history, id: id), mode: mode, userInitiated: userInitiated,
                                fetch: { [env] in
                                    request = self.nextDayRequest()
                                    return try await env.api.days(from: from, to: to)
                                }, store: { [weak self] in await self?.storeDayScores($0, request: request) })
    }

    private func storeDayScores(_ scores: [DailyScore], request: Int) async {
        let current = scores.filter { request >= acceptedDayScores[$0.day, default: 0] }
        for score in current { acceptedDayScores[score.day] = request }
        if !current.isEmpty { await store(scores: current).committed() }
    }

    func refreshHistory(from: Date, to: Date, force: Bool) async throws {
        try await refreshHistory(from: from, to: to, mode: force ? .latest : .ifStale)
    }

    /// Cached and fresh → no request (`.ifStale`, `Policy.trend`), unless this phone changed the trends since that copy was
    /// asked for (`trendsChanged(at:)`): then it asks, and a read in flight that was asked before the change doesn't answer
    /// it (`.changed(since:)`, one shared follow-up).
    func refreshTrend(_ metric: TrendMetric, _ range: TrendRange, mode: ReadMode = .ifStale,
                      userInitiated: Bool = false) async throws {
        let key = Self.trendKey(metric, range)
        let storeID = store.epoch.store
        let changedAt = trendsChangedAt[storeID]
        if mode == .ifStale {
            var d = FetchDescriptor<CachedTrend>(predicate: #Predicate { $0.key == key })
            d.fetchLimit = 1
            let askedAfterChange = changedAt.map { changed in trendAskedAt[storeID]?[key].map { $0 >= changed } ?? false }
            if fresh((try? context.fetch(d))?.first?.fetchedAt, ttl: policy.trend), askedAfterChange ?? true { return }
        }
        let effective: ReadMode = if mode == .ifStale, let changedAt { .changed(since: changedAt) } else { mode }
        _ = try await env.reads.run(ReadKey(.trends, id: key), mode: effective, userInitiated: userInitiated,
                                    storeAsked: { [weak self] (trend: TrendSeries, asked: Date) in
                                        await self?.store(trend: trend, metric: metric, range: range, askedAt: asked)
                                            .committed()
                                    }, { [env] in try await env.api.trends(metric: metric, range: range) })
    }

    func refreshTrend(_ metric: TrendMetric, _ range: TrendRange, force: Bool) async throws {
        try await refreshTrend(metric, range, mode: force ? .latest : .ifStale)
    }

    func refreshInsights(mode: ReadMode = .ifStale, userInitiated: Bool = false) async throws {
        if mode == .ifStale {
            var d = FetchDescriptor<CachedInsight>()
            d.fetchLimit = 1
            if let row = (try? context.fetch(d))?.first, fresh(row.fetchedAt, ttl: policy.insights) { return }
        }
        _ = try await scheduled(ReadKey(.insights), mode: mode, userInitiated: userInitiated,
                                fetch: { [env] in try await env.api.insights() },
                                store: { [weak self] in await self?.store(insights: $0).committed() })
    }

    func refreshInsights(force: Bool) async throws {
        try await refreshInsights(mode: force ? .latest : .ifStale)
    }

    func refreshUser(mode: ReadMode = .ifStale, userInitiated: Bool = false) async throws {
        if mode == .ifStale, !userOutdated.contains(store.epoch.store) {
            var d = FetchDescriptor<CachedUser>()
            d.fetchLimit = 1
            if fresh((try? context.fetch(d))?.first?.fetchedAt, ttl: policy.user) { return }
        }
        _ = try await env.reads.run(ReadKey(.me), mode: mode, userInitiated: userInitiated,
                                    storeAsked: { [weak self] (user: User, asked: Date) in
                                        await self?.acceptFetchedUser(user, askedAt: asked)
                                    }, { [env] in try await env.api.me() })
    }

    func refreshUser(force: Bool) async throws {
        try await refreshUser(mode: force ? .latest : .ifStale)
    }

    /// One refresh for a consent decision. A skipped read or an answer superseded before storage confirms nothing.
    func refreshUser(since: Date, userInitiated: Bool = false) async throws -> Bool {
        let scope = userChange()
        let previous = acceptedUserRead?.scope.fetched
        try await refreshUser(mode: .changed(since: since), userInitiated: userInitiated)
        guard let accepted = acceptedUserRead, isCurrent(scope), isCurrent(accepted.scope) else { return false }
        return accepted.scope.fetched != previous && accepted.askedAt >= since
    }

    /// Confirms a save only when a `GET /v1/me` asked at or after `since` is accepted into the original, still-current
    /// account, store and epoch. A superseded or discarded answer cannot confirm it. If an answer came back without an
    /// accepted read, ask once more. Returns false if nothing was sent or no read was accepted, and propagates read errors.
    /// `settles` controls whether this caller's store callback may settle a consent agreement (`ConsentState.heard`).
    func readUserBack(since: Date, settles: Bool = true) async throws -> Bool {
        let scope = userChange()
        let generation = accountGeneration
        // A previously accepted GET can share the timestamp of this save on the app clock.
        let previous = acceptedUserRead?.scope.fetched
        for _ in 0..<2 {
            let answer = try await env.reads.run(ReadKey(.me), mode: .changed(since: since),
                                                 storeAsked: { [weak self] (user: User, asked: Date) in
                                                     await self?.acceptFetchedUser(user, askedAt: asked, settles: settles)
                                                 }, { [env] in try await env.api.me() })
            guard answer != nil, generation == accountGeneration, isCurrent(scope) else { return false }
            if let accepted = acceptedUserRead, accepted.scope.fetched != previous,
               accepted.askedAt >= since, isCurrent(accepted.scope) { return true }
        }
        return false
    }

    func refreshSleepRange(_ kind: SleepRangeKind, mode: ReadMode = .ifStale) async throws {
        let k = kind.rawValue
        if mode == .ifStale {
            var d = FetchDescriptor<CachedSleepRange>(predicate: #Predicate { $0.kind == k })
            d.fetchLimit = 1
            if fresh((try? context.fetch(d))?.first?.fetchedAt, ttl: policy.sleepRange) { return }
        }
        _ = try await scheduled(ReadKey(.sleepRange, id: k), mode: mode, userInitiated: false,
                                fetch: { [env] in try await env.api.sleep(range: kind) },
                                store: { [weak self] in await self?.store(sleepRange: $0).committed() })
    }

    func refreshSleepRange(_ kind: SleepRangeKind, force: Bool) async throws {
        try await refreshSleepRange(kind, mode: force ? .latest : .ifStale)
    }

    /// `day`'s activities (`GET /v1/activities?from&to`, the local day): cached and fresh → no request
    /// (`.ifStale`; the day's TTLs: 5 min today, 24 h for a past day). A failure with a cached copy keeps the
    /// copy; without one it throws. Before the contract is published (`publishesActivities`) nothing is asked,
    /// recorded or budgeted: the cache is returned.
    @discardableResult
    func refreshActivities(_ day: String, mode: ReadMode = .ifStale, userInitiated: Bool = false) async throws
        -> [SportActivity] {
        guard let start = DayFormat.date(from: day) else { return [] }
        guard env.api.publishesActivities else { return activities(day: day) }
        if mode == .ifStale, isFresh(day: day, fetchedAt: activitiesFetchedAt(day: day)) { return activities(day: day) }
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        do {
            _ = try await scheduled(ReadKey(.activities, id: day), mode: mode, userInitiated: userInitiated,
                                    fetch: { [env] in try await env.api.activities(from: start, to: end) },
                                    store: { [weak self] in await self?.store(activities: $0, day: day).committed() })
            // What was stored (stripped), not the answer itself: no caller holds a route from a list read.
            return activities(day: day)
        } catch {
            if activitiesFetchedAt(day: day) != nil { return activities(day: day) }
            throw error
        }
    }

    func refreshWorkout(_ id: UUID, force: Bool = false) async throws {
        if !force {
            var d = FetchDescriptor<CachedWorkout>(predicate: #Predicate { $0.id == id })
            d.fetchLimit = 1
            if fresh((try? context.fetch(d))?.first?.fetchedAt, ttl: policy.workout) { return }
        }
        let ratingBeforeRead = workoutRatingWrites[id]
        guard var w = try await fetching({ try await env.api.workout(id: id) }) else { return }
        // A rating acknowledged during this read is newer than the response can be assumed to be.
        if let rating = workoutRatingWrites[id], rating != ratingBeforeRead {
            w.workout.sessionRpe = rating.value
            w.workout.sessionRpeLoad = rating.load
        }
        await store(workout: w).committed()
    }

    // MARK: writes

    /// The days changed (a score or a day's detail stored, the cache cleared): AppState recomputes
    /// what Today's card and stale line read from them.
    @ObservationIgnored var onDaysChanged: (() -> Void)?

    private func forget(_ kinds: [Kind]) {
        for kind in kinds {
            let prefix = kind.rawValue + "."
            memo = memo.filter { !$0.key.hasPrefix(prefix) }
            switch kind {
            case .days: daysRevision += 1
            case .trends: trendsRevision += 1
            case .insights: insightsRevision += 1
            case .user: userRevision += 1
            case .sleep: sleepRevision += 1
            case .workouts: workoutsRevision += 1
            case .activities: activitiesRevision += 1
            }
        }
        if kinds.contains(.days) { onDaysChanged?() }
    }

    /// Queues `op` for the current store, at `epoch` (its current one when nil). Never awaits: the caller's account
    /// check and this are one step.
    private func submit(_ op: ReadModelWrite, at epoch: Int? = nil) -> WriteTicket {
        let s = store
        return drain.submit(op, to: ReadModelDrain.Target(container: s.container, epoch: s.epoch,
                                                          generation: seeds[s.epoch.store, default: 0]),
                            at: epoch, now: now)
    }

    /// A batch landed in `store` (the drain, on the main actor; `seed`): reads see it from here on. `current`: no wipe
    /// since its save (one after it deleted what it saved, and the widget isn't published from that).
    fileprivate func committed(_ receipt: WriteReceipt, store id: StoreID, current: Bool = true) {
        // A wipe came first: `invalidate()` already replaced the contexts and forgot everything.
        guard !receipt.dropped else { return }
        readContexts[id] = nil
        if receipt.kinds.contains(.user) { resubmitUserIfRefused(receipt, store: id, current: current) }
        let kinds = Kind.allCases.filter(receipt.kinds.contains)
        guard !kinds.isEmpty else { return }
        forget(kinds)
        if receipt.publishesWidget, current { publishWidget() }
    }

    /// A refused save of the user: the store keeps the one before it (a withdrawal's consent with it), and a relaunch
    /// would read that. The user written through is the newest, so it goes again, once; not after a wipe (`current`
    /// false), whose account it was.
    private func resubmitUserIfRefused(_ receipt: WriteReceipt, store id: StoreID, current: Bool) {
        guard !receipt.saved, current, !resubmittedUser, let written = writtenThroughUser, written.store == id,
              store.epoch.store == id else {
            resubmittedUser = false
            return
        }
        resubmittedUser = true
        _ = submit(.user(written.user))
    }

    /// Every write submitted so far has committed or was dropped.
    func settled() async {
        await drain.lastSubmitted?.committed()
    }

    /// The longest `settledBeforeCompletion()` waits: iOS may end the app's background time soon after.
    static let completionWait: Duration = .seconds(2)
    /// How long writes stay paused after a completion whose wait ran out, unless the app comes to the foreground first
    /// (`resumeWrites()`). Suspended, the app doesn't run, so they resume when it runs next (its clock's sleep is over
    /// by then); kept running in the background (a workout, another task), they resume after this.
    static let pauseAfterCompletion: Duration = .seconds(10)

    /// Whether the app is in the foreground, where iOS doesn't suspend it after a completion: no pause there. The live
    /// graph asks `UIApplication`; every other graph is in the background unless its test says otherwise.
    @ObservationIgnored var isInForeground: @MainActor () -> Bool = { false }
    /// Until when the writes stay paused (a later pause moves it on); nil when they aren't.
    @ObservationIgnored private var pausedUntil: Date?

    /// `settled()` before a system completion (a background task, a silent push, the app's background time): for at
    /// most `completionWait`, and not at all once the caller is cancelled (the system's time ran out). If that ends it
    /// in the background, the writes pause (`ReadModelDrain.pause()`): the batch in progress is awaited (a save takes
    /// milliseconds), no new one starts, so no save into the App Group's store is open when iOS suspends the app
    /// (0xdead10cc). What's still queued is written when the app runs again (`resumeWrites()`, `pauseAfterCompletion`).
    func settledBeforeCompletion() async {
        guard let last = drain.lastSubmitted else { return }
        let clock = env.clock, limit = Self.completionWait
        let settled = await withTaskGroup(of: Bool.self) { group in
            group.addTask { await last.committedUnlessCancelled() != nil }
            group.addTask {
                try? await clock.sleep(for: limit)
                return false
            }
            let first = await group.next() ?? false
            group.cancelAll()
            return first
        }
        guard !settled, !isInForeground() else { return }
        let inProgress = drain.pause()
        let resumes = pausedUntil != nil
        pausedUntil = now.addingTimeInterval(Self.pauseAfterCompletion.timeInterval)
        if !resumes { resumeAtTheEndOfThePause() }
        // Not cancellable: a save in progress can't be stopped, and the completion must come after it.
        await inProgress?.committed()
    }

    /// Sleeps until `pausedUntil` (moved on by a later pause meanwhile), then resumes the writes; nothing once they
    /// resumed otherwise (the foreground).
    private func resumeAtTheEndOfThePause() {
        let clock = env.clock
        Task { [weak self] in
            while true {
                guard let until = self?.pausedUntil else { return }
                let left = until.timeIntervalSince(clock.now())
                if left <= 0 { break }
                do { try await clock.sleep(for: .seconds(left)) } catch { return }
            }
            self?.resumeWrites()
        }
    }

    /// The writes paused at a completion go on: the app came to the foreground (RyftApp), or the pause is over.
    func resumeWrites() {
        pausedUntil = nil
        drain.resume()
    }

    /// Writes wait for `resumeWrites()` (tests).
    var writesPaused: Bool { drain.isPaused }

    /// A batch is being written (tests).
    var writeInProgress: Bool { drain.batchInProgress != nil }

    /// `ops` written at once on a context of their own, then committed as one batch: previews, tests and the legacy
    /// import, never the app's own writes. Only while no write is pending (two contexts must not write one row).
    func seed(_ ops: ReadModelWrite...) {
        seed(ops)
    }

    func seed(_ ops: [ReadModelWrite]) {
        if !drain.isIdle { onMisuse("Repository.seed while read-model writes are pending: await settled() first") }
        let s = store
        let id = s.epoch.store
        let context = ModelContext(s.container)
        context.autosaveEnabled = false
        var receipt = WriteReceipt()
        let at = now
        for op in ops { ReadModelWrites.apply(op, in: context, now: at, into: &receipt) }
        do {
            try context.save()
            receipt.saved = true
        } catch {
            let e = error as NSError
            TrainStore.log.error("Read-model seed failed: \(e.domain, privacy: .public) \(e.code, privacy: .public)")
        }
        // The writer may hold rows this context changed: the next write gets a new one.
        seeds[id, default: 0] += 1
        // The seeded user is the newest, written through as `store(user:)` writes it (a user written before is older).
        for case .user(let user) in ops { writtenThroughUser = (id, user) }
        committed(receipt, store: id)
    }

    @discardableResult
    func store(detail: DayDetail) -> WriteTicket { submit(.detail(detail)) }

    @discardableResult
    func store(scores: [DailyScore]) -> WriteTicket { submit(.scores(scores)) }

    // MARK: widget

    /// Today's scoring state from `GET /v1/me/sync` (AppState sets it): fresher than the
    /// cached score's while a night is being scored.
    var todayStatus: TodayState? {
        didSet { if todayStatus != oldValue { publishWidget() } }
    }

    /// The phone's word about the days being scored, read from its one store (`SyncService.scoringLedger`;
    /// `LiveSyncSteps` connects it, and SyncService republishes the widget when it changes): today's adjusts
    /// `todayStatus` as on Today (`ScoringWord.state`). None in tests and previews that don't connect it.
    @ObservationIgnored var scoringLedger: @MainActor () -> [String: ScoringWord] = { [:] }

    /// Tonight's bedtime from Bedtime & wake (`BedtimePlanner`): "Bed by 22:41" on the widget
    /// in the evening.
    var tonightBedtime: Date? {
        didSet { if tonightBedtime != oldValue { publishWidget() } }
    }

    /// Where the readiness widget reads from; tests point it elsewhere. `nil` without the
    /// App Group capability: nothing is written.
    @ObservationIgnored var widgetFile: URL?
    @ObservationIgnored var reloadWidget: () -> Void = { WidgetCenter.shared.reloadTimelines(ofKind: ReadinessSnapshot.widgetKind) }

    /// What Today shows, for the home- and lock-screen widget: written when it changed, and
    /// only then is the widget reloaded (a new score, a night pending, the next day).
    func publishWidget() {
        guard let file = widgetFile else { return }
        let snapshot = ReadinessSnapshot.make(day: DayFormat.string(from: now), presentation: .decide(widgetFacts),
                                              now: now, bedtime: tonightBedtime)
        if ReadinessSnapshot.publish(snapshot, to: file) { reloadWidget() }
    }

    /// The tracker ids chosen in the setup (`TrackerSelectionStore.trackers`; `ScreenModels` connects it). None in
    /// tests and previews that don't.
    @ObservationIgnored var chosenTrackers: @MainActor () -> [String] = { [] }

    /// The facts Today decides from (`TodayViewModel.facts.scores`), read from the store: today's
    /// row, `GET /v1/me/sync`'s word when it's about today, the same history window, and, for a row whose
    /// calibration note may name it, the tracker setup (a counter on the widget only where Today has one, F3).
    var widgetFacts: TodayScoreFacts {
        let key = DayFormat.string(from: now)
        // The day's newest score, as Today reads it: the widget never shows another number.
        let today = latestScore(key)
        var facts = TodayScoreFacts(day: key, today: today,
                                    scoringState: ScoringWord.state(day: key, word: scoringLedger()[key], status: todayStatus,
                                                                    row: today),
                                    prior: history(from: DayFormat.shift(now, days: -(AppState.historyDays - 1)), to: now)
                                        .filter { $0.day < key })
        facts.devicesSetup = env.flags.isOn(.devicesSetup)
        if facts.devicesSetup, today?.calibrationNamesTracker == true {
            let ids = chosenTrackers()
            if !ids.isEmpty {
                let catalog = env.trackerCatalog
                facts.trackers = ids.compactMap(catalog.tracker)
            }
        }
        return facts
    }

    @discardableResult
    func store(trend: TrendSeries, metric: TrendMetric, range: TrendRange) -> WriteTicket {
        submit(.trend(trend, key: Self.trendKey(metric, range)))
    }

    /// The same for a read asked for at `askedAt` (its flight's start): whether it answers `trendsChanged(at:)`. One asked
    /// for before the confirmed grant last changed (`grantChangedAt`) keeps its series but not its status marks (§3.4):
    /// they were served under the old grant, and the strip has already run.
    @discardableResult
    func store(trend: TrendSeries, metric: TrendMetric, range: TrendRange, askedAt: Date) -> WriteTicket {
        let key = Self.trendKey(metric, range)
        let id = store.epoch.store
        if let kept = trendAskedAt[id]?[key], kept > askedAt {} else { trendAskedAt[id, default: [:]][key] = askedAt }
        var trend = trend
        if let changed = grantChangedAt[id], askedAt < changed { trend.statusPeriods = nil }
        return submit(.trend(trend, key: key))
    }

    /// Replaces the cards (the platform's list is the whole truth).
    @discardableResult
    func store(insights: [Insight]) -> WriteTicket { submit(.insights(insights)) }

    /// Written through (ADR 0018 decision 5): `user()` returns it from this step on, before the commit, because the
    /// upload gate decides from it in the same step (ADR 0008). A commit never replaces it; `invalidate()` does.
    @discardableResult
    func store(user: User) -> WriteTicket {
        userOutdated.remove(store.epoch.store)
        writtenThroughUser = (store.epoch.store, user)
        forget([.user])
        return submit(.user(user))
    }

    /// Where this phone's own change of the user began, before its request's first await: whose it was, what the
    /// store held then, how many changes of the user were stored before it (`userChange()`, `store(user:asOf:)`), and how
    /// many fetched users (`store(plus:asOf:)`).
    struct UserChange: Sendable {
        fileprivate let binding: AccountBinding
        fileprivate let store: StoreID
        fileprivate let epoch: Int
        fileprivate let began: Int
        fileprivate let fetched: Int
    }

    /// Taken before a request that changes the user (`PATCH /v1/me`, the withdrawal): its answer is stored `asOf` it.
    func userChange() -> UserChange {
        let s = store
        return UserChange(binding: AccountBinding(env), store: s.epoch.store, epoch: s.epoch.current, began: userChanges,
                          fetched: fetchedUsers)
    }

    /// The change is stored: a `GET /v1/me` asked for before now (`lastUserChange`) and a change begun before it
    /// (`userChanges`) may answer with the user from before it.
    private func noteUserChange() {
        userChanges += 1
        lastUserChange = now
    }

    /// The change for `change` is current: the same account, Demo data switch position and store contents. Demo data
    /// switched on and off again while the request was out passes (the same account's store, its epoch unchanged).
    func isCurrent(_ change: UserChange) -> Bool {
        let s = store
        return change.binding.isCurrent(in: env) && change.store == s.epoch.store && change.epoch == s.epoch.current
    }

    var userFetchRevision: Int { fetchedUsers }

    /// The PATCH confirmed settings before a GET still in flight could publish its snapshot.
    /// Superseding also handles a GET started in the same clock tick.
    func noteNotificationsSaved() -> Bool {
        // The preferences reply is not a full User snapshot and does not invalidate other writes.
        lastUserChange = now
        return env.reads.supersede(ReadKey(.me))
    }

    /// What became of a `PATCH /v1/me` answer (`storePatchedUser`).
    enum PatchedUser: Equatable, Sendable {
        /// The account holds the change: its answer is stored, or a read of the user after it holds it.
        case stored
        /// A read of the user after the PATCH was accepted and holds other values than the change sent (another change
        /// came after it on the platform): that user is what's stored and shown; the change isn't the account's.
        case differs
        /// Dropped unstored (another account or store, a change begun meanwhile), or no read after it was accepted.
        case dropped
    }

    /// A GET accepted while the PATCH was out owns the current snapshot. Ask again after the PATCH
    /// answers to learn whether the GET saw the write: the read-back's user is the account's, and only when it `holds`
    /// the change is it stored (`differs` otherwise). A goal detail needs no second read: its answer is merged
    /// into the fetched user field by field (`store(user:asOf:changesGoalDetail:)`). A learning change counts every GET
    /// since `change` began, also one stored before the PATCH left: the store would keep that GET's setting.
    func storePatchedUser(_ user: User, asOf change: UserChange, sentAtFetchRevision: Int,
                          changesRecognitionMemory: Bool = false, changesGoalDetail: Bool = false,
                          holds: (User) -> Bool = { _ in true }) async -> PatchedUser {
        // Before any early return, whoever's answer it is (#170), as in `store(user:asOf:)`.
        if !user.servesBodyFields { loseBodyFields() }
        guard isCurrent(change) else { return .dropped }
        let newerRead = fetchedUsers != (changesRecognitionMemory ? change.fetched : sentAtFetchRevision)
        if changesGoalDetail || !newerRead || change.began != userChanges {
            let dropped = (await store(user: user, asOf: change, changesGoalDetail: changesGoalDetail).committed()).dropped
            return dropped ? .dropped : .stored
        }
        let since = now
        env.reads.supersede(ReadKey(.me))
        // In a task of its own: the page that sent the PATCH may have stopped waiting and cancelled it (`SettingsWrite`),
        // and its late answer still counts.
        let confirmed = await Task { (try? await self.readUserBack(since: since)) == true }.value
        guard isCurrent(change) else { return .dropped }
        guard confirmed else {
            userMayDiffer()
            return .dropped
        }
        // An accepted read isn't the change saved: it may show a value set after this PATCH (PR #255 review, 1).
        guard let read = self.user(), holds(read) else { return .differs }
        return .stored
    }

    /// The platform's answer to this phone's change of the user, begun at `change`: written through as `store(user:)`
    /// writes it, and newer than any `GET /v1/me` asked for before now (`store(fetchedUser:askedAt:)`). Dropped, unwritten:
    /// - when the account, demo data or the store's contents changed since `change` (`isCurrent`): a sign-out (another
    ///   account) while the request was out makes the answer someone else's;
    /// - when another change of the user was stored since `change` began (the withdrawal, another `PATCH`): the platform
    ///   may have read the user before that one, a withdrawn consent with it. It's no change of its own then (a `/v1/me`
    ///   asked after the newer one still counts), and the user is asked again, so what the request changed shows.
    @discardableResult
    func store(user: User, asOf change: UserChange, changesGoalDetail: Bool = false) -> WriteTicket {
        // A PATCH answer without the key `goal` is a server without the body fields, whoever's answer it is (#170).
        if !user.servesBodyFields { loseBodyFields() }
        guard isCurrent(change) else { return .dropped }
        guard change.began == userChanges else {
            let since = now
            Task { [weak self] in try? await self?.refreshUser(mode: .changed(since: since)) }
            return .dropped
        }
        // The last GET (a cached one included) decides whether this server has the body fields: a PATCH answer doesn't.
        var user = user
        let cached = self.user()
        // A goal answer merged into the cached user settles only the goal: a refresh that was owing stays owed.
        let settlesUser = !(changesGoalDetail && cached != nil)
        if changesGoalDetail, let cached {
            // This edit owns only the fields the platform derives together.
            let patched = user
            user = cached
            user.goal = patched.goal
            user.goalDetail = patched.goalDetail
            user.focusMetrics = patched.focusMetrics
        } else if change.fetched != fetchedUsers || !user.servesGoalDetail {
            user.goalDetail = cached?.goalDetail
            user.focusMetrics = cached?.focusMetrics
            if change.fetched != fetchedUsers, cached?.servesGoalDetail == true { user.goal = cached?.goal }
        }
        user.servesGoalDetail = cached?.servesGoalDetail == true
        user.servesBodyFields = cached?.servesBodyFields == true
        // The last GET decides availability, and its setting wins over a PATCH that was already out.
        if cached?.recognitionMemory == nil || change.fetched != fetchedUsers {
            user.recognitionMemory = cached?.recognitionMemory
        }
        user.plus = user.plus ?? cached?.plus
        noteUserChange()
        if settlesUser { userOutdated.remove(change.store) }
        writtenThroughUser = (change.store, user)
        forget([.user])
        return submit(.user(user), at: change.epoch)
    }

    /// Stores the server's entitlement on the current user, preserving other fields changed during the POST.
    /// A running GET's store is dropped even when both have the same timestamp, and the user is asked again after it: the
    /// platform's answer then carries this Plus with whatever else changed (body fields, consent). With no user cached,
    /// nothing is written and that GET lands as it is. A GET that was stored while the POST was out may have read the
    /// user before or after the platform took the transaction: neither is known to be newer, so nothing is written and the
    /// user is asked again by a GET that starts after this answer; one in flight is superseded (ADR 0027).
    func store(plus: Plus, asOf change: UserChange) -> WriteTicket {
        guard isCurrent(change) else { return .dropped }
        guard change.fetched == fetchedUsers else {
            // Asked after this answer: a GET in flight may have read the user before the platform took the transaction,
            // so it's neither joined nor stored.
            env.reads.supersede(ReadKey(.me))
            let since = now
            Task { [weak self] in try? await self?.refreshUser(mode: .changed(since: since)) }
            return .dropped
        }
        guard var user = user(), change.binding.account == "apikey" || user.id.uuidString == change.binding.account
        else { return .dropped }
        noteUserChange()
        if env.reads.supersede(ReadKey(.me)) {
            let since = now
            Task { [weak self] in try? await self?.refreshUser(mode: .changed(since: since)) }
        }
        user.plus = plus
        writtenThroughUser = (change.store, user)
        forget([.user])
        return submit(.user(user), at: change.epoch)
    }

    /// Sex and weight may be written (`AppState.patchUser`): this process's own `GET /v1/me` for this store said so, and
    /// no answer without the key `goal` came after it was asked (#170). A cached user never does.
    var takesBodyFields: Bool { bodyFieldsHeard != nil && bodyFieldsHeard == store.epoch.store }

    private func loseBodyFields() {
        bodyFieldsHeard = nil
        bodyFieldsLostAt = now
    }

    /// A change of the user may have gone through without its answer reaching this phone (none came, or the store dropped
    /// it), and RYFT couldn't be asked again (offline, or the question failed): the cached user may not be what the platform
    /// holds. The next `refreshUser(mode: .ifStale)` asks, fresh or not; the next whole user stored in this store ends it
    /// (a goal answer merged into the cached one doesn't).
    func userMayDiffer() {
        userOutdated.insert(store.epoch.store)
    }

    /// The withdrawal (`DELETE /v1/me/consent` answered), begun at `change`: the user as this phone has it, without the
    /// consent, written through, so every upload gate closes in this step (ADR 0008). A change of the user of its own:
    /// an answer begun or asked for before it is dropped (`store(user:asOf:)`, `store(fetchedUser:askedAt:)`). Dropped
    /// when the account, demo data or the store changed since `change`; with no user cached, nothing is written (the
    /// consent's own record holds the gate: `ConsentState.withdrew`).
    @discardableResult
    func storeConsentWithdrawn(asOf change: UserChange) -> WriteTicket {
        guard isCurrent(change) else { return .dropped }
        noteUserChange()
        confirm(nil, askedAt: now)
        guard var user = user() else { return .dropped }
        user.consent = nil
        writtenThroughUser = (change.store, user)
        forget([.user])
        return submit(.user(user), at: change.epoch)
    }

    /// A `GET /v1/me` answer, asked for at `askedAt` (its flight's start). Dropped, unwritten, when this phone changed
    /// the user after that (`lastUserChange`): the platform may have read the user before the change, and a withdrawn
    /// consent would come back with it. One that's written may end this phone's withdrawal, and settle its agreement
    /// unless `settles` is false (`ConsentState.heard`).
    @discardableResult
    func store(fetchedUser user: User, askedAt: Date, settles: Bool = true) -> WriteTicket {
        if !user.servesBodyFields { loseBodyFields() }
        if let changed = lastUserChange, askedAt < changed { return .dropped }
        if user.servesBodyFields, bodyFieldsLostAt.map({ askedAt >= $0 }) ?? true { bodyFieldsHeard = store.epoch.store }
        confirm(user.consent, askedAt: askedAt, fetchedAccount: user.id.uuidString)
        let ticket = store(user: user)
        fetchedUsers += 1
        env.consent.heard(user, askedAt: askedAt, settles: settles)
        return ticket
    }

    /// The scheduler uses the first caller's store callback, so each GET that stores a user records its acceptance.
    /// Returns whether the answer was committed to the account, store and epoch it was asked for: false when it was
    /// dropped (a change of the user since it was asked, `store(fetchedUser:askedAt:)`) or the scope changed meanwhile.
    @discardableResult
    func acceptFetchedUser(_ user: User, askedAt: Date, settles: Bool = true) async -> Bool {
        let scope = userChange()
        let generation = accountGeneration
        let ticket = store(fetchedUser: user, askedAt: askedAt, settles: settles)
        guard !(await ticket.committed()).dropped, generation == accountGeneration, isCurrent(scope) else { return false }
        if let accepted = acceptedUserRead, accepted.scope.fetched > scope.fetched { return true }
        acceptedUserRead = (scope, askedAt)
        return true
    }

    @discardableResult
    func store(sleepRange: SleepRange) -> WriteTicket { submit(.sleepRange(sleepRange)) }

    @discardableResult
    func store(workout: WorkoutDetail) -> WriteTicket { submit(.workout(workout)) }

    func storeWorkoutRating(id: UUID, value: Double?, load: Int?, day: String? = nil) {
        workoutRatingWrites[id] = WorkoutRatingWrite(value: value, load: load)
        _ = submit(.workoutRating(id: id, value: value, load: load, day: day))
    }

    /// `day`'s activities as the platform listed them, replacing the cached ones. `route` and `hr_samples`
    /// are dropped first: list reads are expected without them (R16), and none is kept at rest if one
    /// arrives anyway (ADR 0006).
    @discardableResult
    func store(activities: [SportActivity], day: String) -> WriteTicket { submit(.activities(activities, day: day)) }

    /// One activity the platform answered (a confirmed `PUT`, a detail read), into the list of the day it
    /// starts on, without `route` and `hr_samples`. A copy cached under another day (its start was edited)
    /// is removed there. `cachedUnder[activity.id]`: the day whose list held it before, its own day first, then My
    /// Day's strip (the day an edit moved it from, rescored too).
    @discardableResult
    func store(activity: SportActivity) -> WriteTicket {
        submit(.activity(activity, strip: DayFormat.days(endingAt: now, count: DateStrip.length)))
    }

    /// A deleted activity (the platform confirmed the `DELETE`): out of every cached day. `cachedUnder[id]`: the day
    /// whose list held it, `hint` first, then My Day's strip.
    @discardableResult
    func forget(activity id: UUID, hint: String? = nil) -> WriteTicket {
        submit(.forgetActivity(id, strip: DayFormat.days(endingAt: now, count: DateStrip.length), hint: hint))
    }

    /// Every cached series refetches the next time it's shown (new scores came in).
    @discardableResult
    func markTrendsStale() -> WriteTicket { submit(.markTrendsStale) }

    /// This phone changed what `GET /v1/trends` answers at `at` (a status write: `status_periods`, design note §1.5):
    /// every cached series counts as stale even inside its TTL, so the next `refreshTrend(.ifStale)` asks (Insights'
    /// `load()`, Today's readiness week), and a read in flight asked before `at` doesn't answer it. On disk too
    /// (`markTrendsStale`), so a relaunch asks as well. The precedent is `userMayDiffer()`. `at` is on `env.clock`.
    @discardableResult
    func trendsChanged(at: Date) -> WriteTicket {
        let id = store.epoch.store
        if let kept = trendsChangedAt[id], kept >= at {} else { trendsChangedAt[id] = at }
        return submit(.markTrendsStale)
    }

    /// Strips `status_periods` from every cached series, loaded or not, and marks them stale (design note §3.4): the
    /// confirmed grant changed (`confirm`, a remote or this phone's withdrawal, a new grant to a version that may not name
    /// the status), so no mark read under the old grant stays on disk. A wipe removes the series anyway.
    @discardableResult
    func forgetStatusMarks() -> WriteTicket { submit(.forgetTrendStatusMarks) }

    /// Nightly (`BGProcessingTask`): days beyond a year, workouts and Train
    /// documents nobody opened for 30 days, series older than a week. What's
    /// gone is fetched again when needed. Returns once it's committed, after `completionWait` at most, and at once when
    /// cancelled (the task's time ran out); the count is then what was removed so far.
    @discardableResult
    func compact() async -> Int {
        let cutoffDay = calendar.startOfDay(for: DayFormat.shift(now, days: -365))
        let month = now.addingTimeInterval(-30 * 86_400)
        let week = now.addingTimeInterval(-7 * 86_400)
        // Train's exercise histories are the main context's documents (design.md §5.1).
        let s = store
        let prefix = "train.history."
        let oldDocs = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key.starts(with: prefix) && $0.fetchedAt < month })
        let removed = (try? s.context.fetchCount(oldDocs)) ?? 0
        try? s.context.delete(model: CachedDocument.self, where: #Predicate { $0.key.starts(with: prefix) && $0.fetchedAt < month })
        if removed > 0 { s.save() }
        // Waited for as a completion waits (`completionWait`), and not once the task is cancelled (its time ran out):
        // the rows go when the write commits, whoever waits.
        let ticket = submit(.compact(dayCutoff: cutoffDay, month: month, week: week))
        let clock = env.clock, limit = Self.completionWait
        let receipt = await withTaskGroup(of: WriteReceipt?.self) { group in
            group.addTask { await ticket.committedUnlessCancelled() }
            group.addTask {
                try? await clock.sleep(for: limit)
                return nil
            }
            // The first child to end: the receipt, or nil (the bound, or cancelled).
            let first = await group.next().flatMap { $0 }
            group.cancelAll()
            return first
        }
        return removed + (receipt?.removed ?? 0)
    }

    /// The store changed underneath (sign-out wiped it): forget decoded values, the read contexts and the user
    /// written through.
    func invalidate() {
        accountGeneration += 1
        readContexts = [:]
        writtenThroughUser = nil
        writtenConsent = nil
        lastUserChange = nil
        acceptedUserRead = nil
        bodyFieldsHeard = nil
        resubmittedUser = false
        trendsChangedAt = [:]
        trendAskedAt = [:]
        grantChangedAt = [:]
        workoutRatingWrites = [:]
        acceptedDayDetails.removeAll()
        acceptedDayScores.removeAll()
        forget(Kind.allCases)
        // A wipe's writer goes now, not at the next write: its context registered the account's rows.
        drain.retireWiped()
    }

    /// `AppState.reset` (another account, the Demo data switch): demo data's store starts over, empty at once, so no
    /// read decides from (or shows) its old rows; its next use makes a new one, and the old one is retired
    /// (`ReadModelDrain.retire`). Then everything is read again (`invalidate()`).
    func reset() {
        if let demo = demoStoreInstance {
            demoStoreInstance = nil
            readContexts[demo.epoch.store] = nil
            seeds[demo.epoch.store] = nil
            drain.retire(demo.epoch)
        }
        invalidate()
    }

    /// Runs `body` against the account's store, whatever the Demo data switch says (its `seed`s land there).
    func writingToAccountStore(_ body: () -> Void) {
        forceLive = true
        defer { forceLive = false; forget(Kind.allCases) }
        body()
    }

    static func trendKey(_ metric: TrendMetric, _ range: TrendRange) -> String {
        "\(metric.rawValue)-\(range.rawValue)"
    }
}

/// The drain's way back to its Repository (weak: the Repository owns the drain).
@MainActor
private final class RepositoryLink {
    weak var repository: Repository?
}

// MARK: - widget snapshot

/// The app's half of the widget's snapshot (`Shared/ReadinessSnapshot.swift`): what Today decided, written into the
/// App Group container when it changed.
extension ReadinessSnapshot {
    /// Today's gauge as `TodayPresentation.decide` picked it, in the widget's kinds: today's readiness; a night
    /// pending or awaited, or another day's readiness, dimmed; the baselines; `nil` with nothing scored at all. The
    /// latest readiness before today goes along in every kind: tomorrow shows it dimmed until its night is scored
    /// (`asOf`). The orbit is `OrbitGaugeMode(p)`'s: the tiles' scores and what a baselines count counts.
    static func make(day: String, presentation p: TodayPresentation, now: Date,
                     bedtime: Date? = nil) -> ReadinessSnapshot? {
        let mode = OrbitGaugeMode(p)
        var s = ReadinessSnapshot(day: day, kind: .waitingForSleep, readiness: nil, previousReadiness: p.previousReadiness,
                                  baselineNights: nil, updatedAt: now, bedtime: bedtime.flatMap { $0 > now ? $0 : nil },
                                  orbit: Orbit(recovery: p.tiles.recovery, sleepPerformance: p.tiles.source?.sleepPerformance,
                                               strain: p.tiles.source?.strain, counted: mode.calibration?.signal))
        switch p.gauge {
        case .readiness(let readiness?) where !p.tiles.isEarlierDay:
            s.kind = .score
            s.readiness = readiness
            // S2: the baselines still learning beside the readiness.
            s.baselineNights = mode.calibration?.nights
        case .readiness:
            // Row D from an earlier day (the widget has no note; its readiness is the latest one), or no readiness:
            // the last one, dimmed. The orbit only when the tiles show that day (D); otherwise they show today's
            // unscored night, not the dimmed readiness's day.
            if !p.tiles.isEarlierDay { s.orbit = nil }
        case .baselines(let nights):
            s.kind = .calibrating
            s.baselineNights = nights
            // The counter draws no scores (and Recovery is withheld beside it): only what it counts, so a strain
            // synced while calibrating doesn't reload the widget.
            s.orbit = Orbit(counted: mode.calibration?.signal)
        case .pending(let night):
            s.kind = night.waitingForSleep ? .waitingForSleep : .pending
        case .firstImport:
            return nil
        }
        return s
    }

    /// Writes `snapshot` (or removes the file for `nil`) when what it shows changed; `true`
    /// when it did, so the caller reloads the widget.
    @discardableResult
    static func publish(_ snapshot: ReadinessSnapshot?, to file: URL) -> Bool {
        let current = (try? Data(contentsOf: file)).flatMap { try? decoder.decode(ReadinessSnapshot.self, from: $0) }
        guard current?.shown != snapshot?.shown else { return false }
        guard let snapshot else {
            try? FileManager.default.removeItem(at: file)
            return true
        }
        guard let data = try? encoder.encode(snapshot),
              (try? data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])) != nil
        else { return false }
        // Health scores: readable by the widget after the first unlock, never in a device backup.
        var url = file
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
        return true
    }

    /// Sign-out: the next account's readiness, or none, never this one's on the lock screen.
    static func clear(_ file: URL? = sharedFile) {
        guard let file, publish(nil, to: file) else { return }
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
    }

    /// Everything but `updatedAt`: every field counts, so a file written before a new field (the orbit) is
    /// rewritten by the first publish after the update.
    private var shown: ReadinessSnapshot {
        var s = self
        s.updatedAt = .distantPast
        return s
    }

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}

// MARK: - read pipeline

/// What the app reads from the platform, as the read pipeline (`ReadScheduler`) tracks it.
enum ReadResource: String, Codable, CaseIterable, Sendable {
    case today        // GET /v1/days/{today}
    case day          // GET /v1/days/{day}, a past day (Sleep, Strain, touched days)
    case history      // GET /v1/days?from&to (AppState.historyDays)
    case me           // GET /v1/me
    case syncStatus   // GET /v1/me/sync
    case trends       // GET /v1/trends (Today's readiness week, Insights' series)
    case insights     // GET /v1/insights
    case recovery     // GET /v1/recovery/status
    case journal      // GET /v1/behaviors, /v1/journal/{day}, /v1/behaviors/impact
    case config       // GET /v1/config
    case train        // TrainLibrary: exercises, plans, plans/today, a plan, the session list, a session, an exercise's
                      // history; one key per owner (`TrainLibrary.readKey`), one record (and `Retry-After` hold) for all
    case sleepRange   // GET /v1/sleep
    case activities   // GET /v1/activities?from&to, one local day (My Day)
    case coachBrief   // GET /v1/coach/brief (Today's brief card, behind today.recommendation); one key per owner
    case athleteStatus // GET /v1/me/status (the coach's status sheet, behind today.recommendation); one key per owner

    var priority: RequestBudget.Priority { self == .today || self == .syncStatus ? .high : .normal }

    /// Sync details → Loaded data; nil for `day` and `sleepRange`, which appear in Copy diagnostics only.
    var displayName: String? {
        switch self {
        case .today: return String(localized: "Today")
        case .history: return String(localized: "History")
        case .me: return String(localized: "Profile")
        case .syncStatus: return String(localized: "Sync status")
        case .trends: return String(localized: "Trends")
        case .insights: return String(localized: "Insights")
        case .journal: return String(localized: "Journal")
        case .config: return String(localized: "Remote settings")
        case .train: return String(localized: "Train")
        case .activities: return String(localized: "Activities")
        case .coachBrief: return String(localized: "sync.resource.coach_brief", defaultValue: "Coach brief",
                                        comment: "Profile → Sync details → Loaded data: the coach's daily brief on Today.")
        // The resource only: never the status itself, its dates or whether one is set.
        case .athleteStatus: return String(localized: "sync.resource.athlete_status", defaultValue: "Status",
                                           comment: "Profile → Sync details → Loaded data: the read of the status the user sets for the coach (sick, injured, travelling, on a break).")
        case .day, .sleepRange, .recovery: return nil
        }
    }
}

/// One request's identity for coalescing: `ReadKey(.trends, id: "readiness-7d")`, `ReadKey(.day, id: "2026-10-19")`.
struct ReadKey: Hashable, Sendable {
    let resource: ReadResource
    var id = ""

    init(_ resource: ReadResource, id: String = "") {
        self.resource = resource
        self.id = id
    }
}

/// How fresh the caller needs it.
enum ReadMode: Equatable, Sendable {
    /// `Repository.Policy` TTLs: nothing is sent while fresh.
    case ifStale
    /// Pull to refresh: fetch now, or join a fetch already in flight.
    case latest
    /// The server's data changed at `since` (scores landed, a push): only a fetch started at or after
    /// `since` counts; an older one in flight gets one shared follow-up.
    case changed(since: Date)
}

/// A read's last failure, after its retries. No health values: statuses, codes, IDs and times.
struct ResourceError: Codable, Equatable, Sendable {
    let kind: FailureKind
    /// HTTP status; nil without a response.
    let status: Int?
    /// The error body's `code` as sent.
    let code: String?
    /// Exactly as received.
    let requestID: String?
    /// `URLError` code name ("timedOut") when there was no response.
    let transport: String?
    /// 1 + retries.
    let attempts: Int
    /// The last failed attempt.
    let at: Date
    /// A 429 or 503 response may explicitly ask the caller to wait.
    let retryAfter: Int?

    /// Persisted through `WireCoding` (snake_case both ways): `requestID` must round-trip as `request_id`.
    private enum CodingKeys: String, CodingKey {
        case kind, status, code, requestID = "requestId", transport, attempts, at, retryAfter
    }

    init(kind: FailureKind, status: Int?, code: String?, requestID: String?, transport: String?, attempts: Int,
         at: Date, retryAfter: Int? = nil) {
        self.kind = kind
        self.status = status
        self.code = code
        self.requestID = requestID
        self.transport = transport
        self.attempts = attempts
        self.at = at
        self.retryAfter = retryAfter
    }

    init(_ error: Error, kind: FailureKind, attempts: Int, at: Date) {
        let api = error as? APIError
        var transport: String?
        if case .transport(let inner)? = api { transport = (inner as? URLError)?.code.name ?? "transport" }
        if let url = error as? URLError { transport = url.code.name }
        self.init(kind: kind, status: api?.status, code: api?.code?.rawValue, requestID: api?.requestID,
                  transport: transport, attempts: attempts, at: at, retryAfter: api?.retryAfter)
    }

    /// "503", "timedOut", or the kind: what the status column shows.
    var statusText: String { status.map(String.init) ?? transport ?? kind.rawValue }
}

/// What the read pipeline knows about one resource.
struct ResourceState: Codable, Equatable, Sendable {
    /// The last successful fetch. AppState's snapshot replaces it for `.today` with the row's
    /// `detailFetchedAt` (exact for the current day, also across midnight).
    var fetchedAt: Date?
    var lastError: ResourceError?
    /// Failed fetches in a row, after retries. A success resets it. Cancellation and gates never count.
    var consecutiveFailures = 0
    /// Retry-After beyond what a refresh waits: automatic refreshes send nothing before this.
    var retryNotBefore: Date?

    init(fetchedAt: Date? = nil, lastError: ResourceError? = nil, consecutiveFailures: Int = 0,
         retryNotBefore: Date? = nil) {
        self.fetchedAt = fetchedAt
        self.lastError = lastError
        self.consecutiveFailures = consecutiveFailures
        self.retryNotBefore = retryNotBefore
    }

    /// Copy diagnostics (`resource | fetched_at | last_error status code request_id at | consecutive_failures`):
    /// "today | 2026-10-21T14:05:12Z | 503 - 01a14ffa-… 2026-10-21T16:11:02Z | 3". Never a health value.
    func diagnosticLine(_ resource: ReadResource) -> String {
        let fetched = fetchedAt.map { $0.ISO8601Format() } ?? "-"
        let error = lastError.map { e in
            "\(e.statusText) \(e.code ?? "-") \(e.requestID ?? "-") \(e.at.ISO8601Format())"
        } ?? "-"
        return "\(resource.rawValue) | \(fetched) | \(error) | \(consecutiveFailures)"
    }
}

/// The one retry layer for reads (ADR 0001), one per `AppEnvironment` (`env.reads`):
///
/// - **Coalesces** by `ReadKey`: a second read of a key in flight joins it (`ReadMode`).
/// - **Retries** transient failures (`FailureKind`) by `RetryPolicy` (foreground, or background
///   while `APIClient.runsInBackground`), honouring `Retry-After` up to the cap. `APIClient` makes
///   one attempt per try (`singleAttempt`), so no request sees two retry layers.
/// - **Budgets** every try through `RequestBudget` (3 in flight, 5 starts a second), releasing
///   the slot during a backoff.
/// - **Records** per resource: last success, last error, failures in a row (`ResourceState`),
///   persisted for the signed-in account (`CachedDocument` "reads.state", with its account ID).
/// - **Owns** each fetch in an unstructured task. Every caller waits through its own continuation:
///   a caller's cancellation (`.refreshable`, `.task(id:)`, a deadline) releases that caller at once
///   with `CancellationError`, while the fetch goes on for the others and stores its answer
///   (the flight's `store`, whoever started it). Only `cancelAll()` stops a fetch.
///
/// Offline or signed out (not demo) nothing is sent and nothing is recorded. Cancellation is never
/// a failure.
@MainActor
@Observable
final class ReadScheduler {
    /// Scoring polls wait for their next interval before retrying a failed status read.
    @TaskLocal static var automaticRetries = true
    /// Pushed days retain their admitted session through fan-out, the request budget and retries.
    @TaskLocal static var requiredBinding: AccountBinding?

    private var bindingIsCurrent: Bool {
        guard let binding = Self.requiredBinding else { return true }
        guard let env else { return false }
        return binding.isCurrent(in: env)
    }
    /// Not observed: every read changes these (a journal's, config's or Train's too). Screens read
    /// what they need through `onChange` (AppState's stored summary) or `revision` (Sync details).
    @ObservationIgnored private(set) var states: [ReadResource: ResourceState] = [:]
    @ObservationIgnored private(set) var inFlight: Set<ReadKey> = []
    /// Whether a status read failed or was held back since launch or account change.
    private(set) var hasFailedSyncStatusRead = false
    /// Bumped when the record changes (a read landed, a reset): what Sync details observes.
    private(set) var revision = 0
    /// What changed: `.inFlight` when a read started, `.record` when one landed or the record was
    /// replaced. AppState recomputes Today's inputs from it.
    enum Change { case inFlight, record }
    @ObservationIgnored var onChange: ((Change) -> Void)?
    /// The record waits this long for more changes before it's saved: one save per pull, not six.
    static let persistDelay: Duration = .milliseconds(1500)
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    /// Jitter source; tests set a fixed one.
    @ObservationIgnored var random: @Sendable (ClosedRange<Double>) -> Double = { .random(in: $0) }
    /// Admission for every try; tests may swap in their own limits.
    @ObservationIgnored var budget: RequestBudget

    /// Nothing was sent: offline, or the platform asked to wait longer than a refresh waits.
    struct NotSent: Error {}

    static let documentKey = "reads.state"
    /// `Retry-After` beyond the policy's cap holds automatic refreshes back for at most this long.
    static let maxHoldBack: TimeInterval = 300

    /// Weak: the environment owns its scheduler.
    @ObservationIgnored private weak var env: AppEnvironment?
    /// The record belongs to the scope that loaded it, including between the auth change and the scene's reset.
    @ObservationIgnored private var recordOwner: AccountBinding

    var ownsRecord: Bool {
        _ = revision
        return env.map { recordOwner.isCurrent(in: $0) } ?? false
    }
    @ObservationIgnored private let clock: AppClock
    @ObservationIgnored private var flights: [ReadKey: Flight] = [:]
    /// Bumped by `cancelAll()`: a follow-up queued before it doesn't start after it.
    @ObservationIgnored private var generation = 0

    /// A result many callers wait for. Each waiter has its own continuation: its cancellation
    /// releases only that waiter (`CancellationError`); the work behind it goes on.
    @MainActor
    private final class Outcome {
        private var result: Result<(any Sendable)?, Error>?
        private var waiters: [UUID: CheckedContinuation<(any Sendable)?, Error>] = [:]
        /// When the flight that brought `result` was started (`runAsked`); set with it.
        private(set) var started: Date?

        func value() async throws -> (any Sendable)? {
            if let result { return try result.get() }
            let id = UUID()
            return try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    if let result {
                        continuation.resume(with: result)
                    } else if Task.isCancelled {
                        continuation.resume(throwing: CancellationError())
                    } else {
                        waiters[id] = continuation
                    }
                }
            } onCancel: {
                Task { @MainActor in self.release(id) }
            }
        }

        /// The first result wins; every waiter gets it. `started`: the start of the flight that brought it.
        func resolve(_ result: Result<(any Sendable)?, Error>, started: Date? = nil) {
            guard self.result == nil else { return }
            self.result = result
            self.started = started
            let pending = waiters
            waiters = [:]
            for continuation in pending.values { continuation.resume(with: result) }
        }

        private func release(_ id: UUID) {
            waiters.removeValue(forKey: id)?.resume(throwing: CancellationError())
        }
    }

    /// Writes an answer into the read models; any caller's, since every store for one key is the same. With the
    /// flight's start: when the answer was asked for, on this phone's clock (retries only ask later). It submits
    /// before its first await (the account was checked in that step) and returns once the write is readable.
    typealias Store = @MainActor (any Sendable, Date) async -> Void

    @MainActor
    private final class Flight {
        let id = UUID()
        let started: Date
        let outcome = Outcome()
        var task: Task<Void, Never>?
        /// Run once on success, whoever started or joined the flight (the first store given wins).
        var store: Store?
        var superseded = false
        /// One shared rerun for `.changed` callers that need data newer than this flight, and its store.
        var followUp: Outcome?
        var followUpStore: Store?
        /// Callers that joined it in progress (`joiners(for:)`).
        var joiners = 0

        init(started: Date) {
            self.started = started
        }
    }

    /// What's persisted: the record and whose it is (a mismatch on load is ignored).
    private struct Saved: Codable {
        let account: String
        let states: [String: ResourceState]
    }

    init(env: AppEnvironment) {
        self.env = env
        recordOwner = AccountBinding(env)
        clock = env.clock
        budget = RequestBudget(clock: env.clock)
        states = load()
    }

    /// Runs `fetch` for `key`, or joins the fetch in flight (see `ReadMode`). Offline or signed out
    /// (not demo): nothing is sent, returns nil, nothing is recorded. Retries per `RetryPolicy`
    /// (`.background` while `APIClient.runsInBackground`). Records the outcome for `key.resource`;
    /// `store` writes the answer inside the flight, so it lands even if this caller is cancelled or
    /// joined a flight another caller started without one. Throws the last error when it failed,
    /// `CancellationError` when this caller (or the flight) was cancelled. `userInitiated` (pull,
    /// Try again) ignores `retryNotBefore`.
    @discardableResult
    func run<T: Sendable>(_ key: ReadKey, mode: ReadMode = .latest, userInitiated: Bool = false,
                          store: (@MainActor (T) async -> Void)? = nil,
                          _ fetch: @escaping @MainActor () async throws -> T) async throws -> T? {
        // Cancelled already (a screen that went away, a deadline that passed): no flight for it.
        try Task.checkCancellation()
        guard let outcome = enter(key, mode: mode, userInitiated: userInitiated, store: Self.erase(store), fetch) else {
            return nil
        }
        return try await outcome.value() as? T
    }

    /// The same, and `store` learns when the flight that answered was started: a caller that joined a flight gets
    /// that flight's start, not its own (`SyncService.receive(_:requestedAt:)`).
    @discardableResult
    func run<T: Sendable>(_ key: ReadKey, mode: ReadMode = .latest, userInitiated: Bool = false,
                          storeAsked: @escaping @MainActor (T, Date) async -> Void,
                          _ fetch: @escaping @MainActor () async throws -> T) async throws -> T? {
        try Task.checkCancellation()
        let store: Store = { value, started in if let value = value as? T { await storeAsked(value, started) } }
        guard let outcome = enter(key, mode: mode, userInitiated: userInitiated, store: store, fetch) else { return nil }
        return try await outcome.value() as? T
    }

    /// The answer, and when the flight that brought it was asked for (a joined flight's start, a `.changed` caller's
    /// follow-up's), without giving the flight a store: one of its own would keep another caller's from running (the first
    /// store given wins), and a caller that only decides by the start needs none. `OnboardingCoordinator.check()`'s status
    /// read: a `consent_required` asked within the platform's cache time of this phone's consent `204` doesn't count
    /// (`ConsentState.statusSpeaksForConsent`), and the sync's poll may have started the flight with its own store. Nil when
    /// nothing was sent.
    func runAsked<T: Sendable>(_ key: ReadKey, mode: ReadMode = .latest, userInitiated: Bool = false,
                               _ fetch: @escaping @MainActor () async throws -> T) async throws -> (value: T, asked: Date)? {
        try Task.checkCancellation()
        guard let outcome = enter(key, mode: mode, userInitiated: userInitiated, store: nil, fetch) else { return nil }
        guard let value = try await outcome.value() as? T, let asked = outcome.started else { return nil }
        return (value, asked)
    }

    /// How many callers joined `key`'s flight in progress (none when nothing is in flight). For tests that need a read
    /// to have joined an earlier flight, not started its own; nothing in the app decides by it.
    func joiners(for key: ReadKey) -> Int { flights[key]?.joiners ?? 0 }

    /// Cancels every read in flight (sign-out, account change): their callers are released with
    /// `CancellationError`, nothing is recorded or stored for them.
    func cancelAll() {
        generation += 1
        let stopped = Array(flights.values)
        flights = [:]
        inFlight = []
        for flight in stopped {
            flight.task?.cancel()
            flight.outcome.resolve(.failure(CancellationError()))
            flight.followUp?.resolve(.failure(CancellationError()))
        }
        changed(.record)
    }

    /// Another account, a sign-in or demo data: reads in flight stop, and what's known is the
    /// signed-in account's own record (none for demo data). A save still pending is the old one's.
    func reset() {
        pendingSave?.cancel()
        pendingSave = nil
        cancelAll()
        states = load()
        hasFailedSyncStatusRead = false
        if let env { recordOwner = AccountBinding(env) }
        changed(.record)
    }

    /// Replaces what's known (previews, tests); nothing is sent or persisted.
    func seed(_ states: [ReadResource: ResourceState]) {
        self.states = states
        changed(.record)
    }

    private func changed(_ change: Change) {
        if change == .record { revision += 1 }
        onChange?(change)
    }

    /// Copy diagnostics: one line per resource, no health values.
    var diagnosticLines: [String] {
        ReadResource.allCases.map { (states[$0] ?? ResourceState()).diagnosticLine($0) }
    }

    // MARK: flights

    /// Why `run` would send nothing for `key` now; nil when it would send. A caller that shows the reason asks first (Train's
    /// pages: offline is not the same as held back while online).
    enum Hold: Equatable {
        /// Offline, or signed out (not demo).
        case offline
        /// Online, but a `Retry-After` beyond what a refresh waits holds automatic reads of the resource back
        /// (`retryNotBefore`): a user's own read (`userInitiated`, Try again) goes through.
        case heldBack
    }

    func hold(_ key: ReadKey, userInitiated: Bool) -> Hold? {
        guard let env, env.isDemo || (env.connectivity.isOnline && env.auth.accountID != nil) else { return .offline }
        if !userInitiated, let notBefore = states[key.resource]?.retryNotBefore, clock.now() < notBefore {
            if key.resource == .syncStatus, bindingIsCurrent, ownsRecord, !Task.isCancelled { hasFailedSyncStatusRead = true }
            return .heldBack
        }
        return nil
    }

    /// A confirmed write superseded this read. Let its callers finish and give new callers a fresh read. `true` when a
    /// flight was in progress: its answer won't be stored, so the caller asks again if it needs what else it carried.
    @discardableResult
    func supersede(_ key: ReadKey) -> Bool {
        guard let flight = flights[key] else { return false }
        flight.superseded = true
        flight.store = nil
        return true
    }

    /// The outcome to wait on: the flight for `key` (joined), its follow-up, or a new flight; nil
    /// when nothing is sent (offline, signed out, held back: `hold`). No await: two callers can't both start one.
    private func enter<T: Sendable>(_ key: ReadKey, mode: ReadMode, userInitiated: Bool, store: Store?,
                                    _ fetch: @escaping @MainActor () async throws -> T) -> Outcome? {
        guard bindingIsCurrent, hold(key, userInitiated: userInitiated) == nil else { return nil }
        if let flight = flights[key] {
            let needsFollowUp: Bool
            if case .changed(let since) = mode {
                needsFollowUp = flight.started < since
            } else {
                needsFollowUp = false
            }
            if flight.superseded || needsFollowUp {
                if flight.followUpStore == nil { flight.followUpStore = store }
                return flight.followUp ?? followUp(after: flight, key, userInitiated: userInitiated, fetch)
            }
            if flight.store == nil { flight.store = store }
            flight.joiners += 1
            return flight.outcome
        }
        return start(key, store: store, fetch).outcome
    }

    private func start<T: Sendable>(_ key: ReadKey, store: Store?,
                                    _ fetch: @escaping @MainActor () async throws -> T) -> Flight {
        let flight = Flight(started: clock.now())
        flight.store = store
        let account = env?.auth.accountID
        flights[key] = flight
        inFlight.insert(key)
        changed(.inFlight)
        // Inherits the task-locals (`runsInBackground`); never detached.
        flight.task = Task { [weak self] in
            let result: Result<(any Sendable)?, Error>
            do {
                guard let self else { throw CancellationError() }
                let value = try await self.attempts(key, account: account, fetch)
                // `attempts` checked the account and cancellation; no await since. The store submits before its
                // first await, then waits for the commit.
                if let store = flight.store {
                    let signposts = Signposts.reads
                    let interval = signposts.beginInterval("store", id: signposts.makeSignpostID(),
                                                           "\(key.resource.rawValue, privacy: .public)")
                    await store(value, flight.started)
                    signposts.endInterval("store", interval)
                    // The commit was awaited: signed out, another account or a reset meanwhile, and the answer (its
                    // write dropped by the wipe) isn't for whoever waits now.
                    guard self.env?.auth.accountID == account, !Task.isCancelled else { throw CancellationError() }
                }
                result = .success(value)
            } catch {
                result = .failure(error)
            }
            self?.landed(key, flight.id)
            flight.outcome.resolve(result, started: flight.started)
        }
        return flight
    }

    /// One shared rerun after `flight`, for `.changed` callers that need data newer than it.
    private func followUp<T: Sendable>(after flight: Flight, _ key: ReadKey, userInitiated: Bool,
                                       _ fetch: @escaping @MainActor () async throws -> T) -> Outcome {
        let outcome = Outcome()
        flight.followUp = outcome
        let generation = generation
        Task { [weak self] in
            _ = try? await flight.outcome.value()
            guard let self, self.generation == generation else {
                outcome.resolve(.failure(CancellationError()))
                return
            }
            guard let next = self.enter(key, mode: .latest, userInitiated: userInitiated, store: flight.followUpStore, fetch)
            else {
                outcome.resolve(.success(nil))
                return
            }
            do {
                let value = try await next.value()
                outcome.resolve(.success(value), started: next.started)
            } catch {
                outcome.resolve(.failure(error))
            }
        }
        return outcome
    }

    private func landed(_ key: ReadKey, _ id: UUID) {
        guard flights[key]?.id == id else { return }
        flights[key] = nil
        inFlight.remove(key)
        changed(.record)
    }

    private static func erase<T: Sendable>(_ store: (@MainActor (T) async -> Void)?) -> Store? {
        guard let store else { return nil }
        return { value, _ in if let value = value as? T { await store(value) } }
    }

    /// The tries for one flight: single attempts through the budget, backoff between them.
    private func attempts<T: Sendable>(_ key: ReadKey, account: String?,
                                       _ fetch: @escaping @MainActor () async throws -> T) async throws -> T {
        var policy: RetryPolicy = APIClient.runsInBackground ? .background : .foreground
        if !Self.automaticRetries { policy.maxRetries = 0 }
        var attempt = 0
        while true {
            try Task.checkCancellation()
            // Instruments: how long a try queued for the budget, and how long its request took.
            let signposts = Signposts.reads
            let queued = signposts.beginInterval("budget", id: signposts.makeSignpostID(),
                                                 "\(key.resource.rawValue, privacy: .public)")
            do {
                try await budget.acquire(key.resource.priority, maxHold: policy.retryAfterCap)
            } catch let held as RequestBudget.HeldBack {
                signposts.endInterval("budget", queued)
                guard bindingIsCurrent, env?.auth.accountID == account, !Task.isCancelled else { throw CancellationError() }
                // The rate limit holds every start back longer than this read may wait: it fails as the
                // 429 behind the hold would (the busy card, `retryNotBefore` for automatic reads).
                let error = APIError.http(429, "", retryAfter: held.seconds)
                failed(key.resource, error, kind: .transient, attempts: attempt + 1, cap: policy.retryAfterCap)
                throw error
            } catch {
                signposts.endInterval("budget", queued)
                throw error
            }
            signposts.endInterval("budget", queued)
            let request = signposts.beginInterval("fetch", id: signposts.makeSignpostID(),
                                                  "\(key.resource.rawValue, privacy: .public) try \(attempt + 1)")
            let outcome: Result<T, Error>
            do {
                outcome = .success(try await APIClient.$singleAttempt.withValue(true) {
                    guard bindingIsCurrent else { throw CancellationError() }
                    if let binding = Self.requiredBinding, !binding.demo, binding.account != nil, let env {
                        return try await env.auth.withBoundAccount(binding, operation: fetch)
                    }
                    return try await fetch()
                })
            } catch {
                outcome = .failure(error)
            }
            signposts.endInterval("fetch", request)
            // The rate limits are per user and per IP, not per resource: a 429 holds every start back,
            // set together with this slot's release so a parked read can't slip through.
            var holdBack: Int?
            if case .failure(let error) = outcome, (error as? APIError)?.status == 429 {
                holdBack = RetryPolicy.retryAfter(error) ?? 1
            }
            await budget.release(holdBack: holdBack)
            // Signed out or another account meanwhile: the answer isn't theirs, and neither is its outcome.
            // Stopped by `cancelAll()` (a reset): nothing is recorded or stored.
            guard bindingIsCurrent, env?.auth.accountID == account, !Task.isCancelled else { throw CancellationError() }
            switch outcome {
            case .success(let value):
                succeeded(key.resource)
                return value
            case .failure(let error):
                let kind = FailureKind.of(error)
                if kind == .cancelled || Task.isCancelled { throw CancellationError() }
                attempt += 1
                if let wait = policy.delay(before: attempt, after: error, random: random) {
                    // The slot is free while waiting; the retry takes a new one.
                    try await clock.sleep(for: wait)
                    continue
                }
                failed(key.resource, error, kind: kind, attempts: attempt, cap: policy.retryAfterCap)
                throw error
            }
        }
    }

    // MARK: outcomes

    private func succeeded(_ resource: ReadResource) {
        let now = clock.now()
        var s = states[resource] ?? ResourceState()
        // Today's and history's times live in their SwiftData rows (AppState.resourceStates): only a
        // change of failures is worth a save for them.
        let moved = !Self.storeOwnsFetchedAt.contains(resource)
            && (s.fetchedAt.map { now.timeIntervalSince($0) > 60 } ?? true)
        let changed = s.consecutiveFailures != 0 || s.retryNotBefore != nil
        s.fetchedAt = now
        s.consecutiveFailures = 0
        s.retryNotBefore = nil
        states[resource] = s
        if moved || changed { persist() }
    }

    private func failed(_ resource: ReadResource, _ error: Error, kind: FailureKind, attempts: Int, cap: Duration) {
        if resource == .syncStatus { hasFailedSyncStatusRead = true }
        let now = clock.now()
        var s = states[resource] ?? ResourceState()
        s.lastError = ResourceError(error, kind: kind, attempts: attempts, at: now)
        if kind != .gate { s.consecutiveFailures += 1 }
        if let seconds = RetryPolicy.retryAfter(error), Duration.seconds(seconds) > cap {
            s.retryNotBefore = now.addingTimeInterval(min(TimeInterval(seconds), Self.maxHoldBack))
        }
        states[resource] = s
        persist()
    }

    /// Resources whose `fetchedAt` the store already keeps (`detailFetchedAt`, `scoreFetchedAt`).
    private static let storeOwnsFetchedAt: Set<ReadResource> = [.today, .history]

    /// The signed-in account's record survives a force-quit (a report sent afterwards still says
    /// what failed); demo data and a signed-out record never persist. One save per `persistDelay`
    /// (real time, not the app clock: it's housekeeping, not behaviour).
    private func persist() {
        guard let env, !env.isDemo, env.auth.accountID != nil, pendingSave == nil else { return }
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: Self.persistDelay)
            guard !Task.isCancelled else { return }
            await self?.savePending()
        }
    }

    /// Saves the record now (the pending save fires this; tests call it). Encoded off the main actor.
    func savePending() async {
        pendingSave?.cancel()
        pendingSave = nil
        guard let env, !env.isDemo, let account = env.auth.accountID else { return }
        guard let data = await Self.encode(saved(account)), env.auth.accountID == account else { return }
        env.persistence.saveDocumentData(data, key: Self.documentKey, at: clock.now())
    }

    /// A save is waiting and the app may be suspended next (going to the background, the end of a
    /// silent push): it's written at once, on the main actor, with no await before it's done.
    func savePendingNow() {
        guard pendingSave != nil else { return }
        pendingSave?.cancel()
        pendingSave = nil
        guard let env, !env.isDemo, let account = env.auth.accountID else { return }
        env.persistence.saveDocument(saved(account), key: Self.documentKey, at: clock.now())
    }

    private func saved(_ account: String) -> Saved {
        Saved(account: account, states: Dictionary(uniqueKeysWithValues: states.map { ($0.key.rawValue, $0.value) }))
    }

    @concurrent
    private static func encode(_ saved: Saved) async -> Data? {
        WireCoding.encode(saved)
    }

    /// The signed-in account's own record; another account's (or an older format) is ignored. A
    /// "signed out" from before is over: whoever loads this is signed in again.
    private func load() -> [ReadResource: ResourceState] {
        guard let env, !env.isDemo, let account = env.auth.accountID,
              let saved = env.persistence.document(Saved.self, key: Self.documentKey), saved.account == account
        else { return [:] }
        var states: [ReadResource: ResourceState] = [:]
        for (key, value) in saved.states {
            guard let resource = ReadResource(rawValue: key) else { continue }
            var state = value
            if state.lastError?.kind == .signedOut {
                state.lastError = nil
                state.consecutiveFailures = 0
            }
            states[resource] = state
        }
        return states
    }
}
