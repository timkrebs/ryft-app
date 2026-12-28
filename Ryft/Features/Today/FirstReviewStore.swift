import Foundation
import Observation

/// An immutable import window. Dates are compared by their canonical local day keys, never by elapsed hours.
struct FirstReviewWindow {
    let dates: [Date]
    let keys: [String]
    let calendar: Calendar

    init?(end: String, zone: TimeZone) {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = zone
        guard let last = DayFormat.date(from: end, calendar: local) else { return nil }
        let days = (-89...0).compactMap { local.date(byAdding: .day, value: $0, to: last) }
        guard days.count == 90 else { return nil }
        dates = days
        calendar = local
        keys = days.map { DayFormat.string(from: $0, calendar: local) }
    }

    func points(_ series: TrendSeries, metric: TrendMetric) throws -> [Int: Double] {
        guard series.metric == metric.rawValue, series.range == TrendRange.quarter.rawValue,
              series.from == keys.first, series.to == keys.last else { throw TrendWindowError.inconsistentResponse }
        var values: [Int: Double] = [:]
        for point in series.points {
            guard let index = keys.firstIndex(of: point.day), let value = point.value,
                  value.isFinite, value >= 0, metric != .sleepMin || value <= 1440 else { continue }
            if let other = values[index], other != value { throw TrendWindowError.inconsistentResponse }
            values[index] = value
        }
        return values
    }

    func counts(_ list: [Workout]) -> [Int: Int] {
        var ids = Set<UUID>()
        var result: [Int: Int] = [:]
        for workout in list {
            let key = DayFormat.string(from: workout.start, calendar: calendar)
            if let index = keys.firstIndex(of: key), ids.insert(workout.id).inserted { result[index, default: 0] += 1 }
        }
        return result
    }
}

@Observable @MainActor
final class FirstReviewStore {
    /// Stored with the existing, wiped-on-logout read models. No conversation, task, name, or raw workout is cached.
    struct Record: Codable {
        let account: String
        let withdrawal: Int?
        let end: String
        let zone: String
        let covered: [String]
        let nights: Int?
        let sent: Int?
        let readings: Int?
        var sleep: [Int: Double]?
        var steps: [Int: Double]?
        var workouts: [Int: Int]?
        var fetched: Date?
        var failedMetrics: [Int]?

        init(account: String, end: String, zone: String, trail: TrailSnapshot, withdrawal: Int = 0) {
            self.withdrawal = withdrawal
            self.account = account
            self.end = end
            self.zone = zone
            covered = trail.days.filter { $0.status == .filled }.map(\.id)
            nights = trail.nights
            sent = trail.workouts
            readings = trail.readings
        }

        func model(kind: CompanionKind?) -> ReviewData? {
            guard let zone = TimeZone(identifier: zone), let window = FirstReviewWindow(end: end, zone: zone) else { return nil }
            let days = window.keys.reversed().map { TrailSnapshot.Day(id: $0, status: covered.contains($0) ? .filled : .empty) }
            let trail = TrailSnapshot(phase: .complete, days: days, nights: nights, workouts: sent, readings: readings,
                                      companion: kind, level: nil, step: 2)
            return ReviewData(trail: trail, dates: window.dates, zone: zone, sleep: sleep ?? [:], steps: steps ?? [:],
                              workouts: workouts,
                              failures: missing.union((failedMetrics ?? []).compactMap(ReviewMetric.init(rawValue:))), asOf: fetched)
        }

        var missing: Set<ReviewMetric> {
            var result = Set<ReviewMetric>()
            if sleep == nil { result.insert(.sleep) }
            if steps == nil { result.insert(.steps) }
            if workouts == nil { result.insert(.workouts) }
            return result
        }
    }

    private static let key = "direction.firstReview.v1"
    /// A signed-in session can outlive a disk wipe or a withdrawal followed immediately by a new grant.
    struct Scope: Equatable {
        let binding: AccountBinding
        let epoch: Int
        let withdrawal: Int

        @MainActor init(_ env: AppEnvironment) {
            binding = AccountBinding(env)
            epoch = env.persistence.epoch.current
            withdrawal = env.consent.withdrawalRevision
        }
    }

    @ObservationIgnored private weak var environment: AppEnvironment?
    private var scope: Scope?
    private var record: Record?
    private var generation = 0
    private var attempted = false
    private var data: ReviewData?
    private(set) var revision = 0

    func forget() {
        generation += 1
        data = nil
        record = nil
        environment = nil
        scope = nil
        attempted = false
        revision += 1
    }

    func consentClosed(in env: AppEnvironment) {
        forget()
        env.persistence.removeDocument(key: Self.key)
    }

    func current(_ binding: AccountBinding) -> ReviewData? {
        guard scope?.binding == binding, let environment, owns(binding, environment) else { return nil }
        return data
    }

    private func owns(_ binding: AccountBinding, _ env: AppEnvironment) -> Bool {
        environment === env && scope == Scope(env) && valid(binding, env)
    }

    func capture(_ binding: AccountBinding, env: AppEnvironment, trail: TrailSnapshot?, zone: TimeZone) {
        guard valid(binding, env), let account = binding.account else { return }
        let currentScope = Scope(env)
        if scope != currentScope || environment !== env {
            forget()
            environment = env
            scope = currentScope
        }
        if record == nil {
            if let saved = env.persistence.document(Record.self, key: Self.key), saved.account == account,
               (saved.withdrawal ?? 0) == currentScope.withdrawal {
                record = saved
            } else if let trail, trail.complete || trail.phase == .analyzing, let end = trail.days.first?.id {
                let initial = Record(account: account, end: end, zone: zone.identifier, trail: trail,
                                     withdrawal: currentScope.withdrawal)
                record = initial
                env.persistence.saveDocument(initial, key: Self.key, at: env.clock.now())
            }
            data = record?.model(kind: trail?.companion)
        }
    }

    func prepare(_ binding: AccountBinding, env: AppEnvironment, online: Bool, scoring: Bool) async {
        guard owns(binding, env), let record else { return }
        if !online || !env.connectivity.isOnline || scoring {
            generation += 1
            data?.refreshing = []
            attempted = false
            data?.asOf = record.fetched
            return
        }
        guard !attempted, !Task.isCancelled, data?.refreshing.isEmpty == true else { return }
        attempted = true
        await load(Set(ReviewMetric.allCases), binding: binding, env: env, manual: false)
    }

    func retry(_ metric: ReviewMetric?, binding: AccountBinding, env: AppEnvironment) async {
        await load(metric.map { [$0] } ?? Set(ReviewMetric.allCases), binding: binding, env: env, manual: true)
    }

    private func valid(_ binding: AccountBinding, _ env: AppEnvironment) -> Bool {
        !env.consentWithdrawn && env.consent.withdrawalUnresolvedSince == nil &&
            binding.isCurrent(in: env) && !binding.demo && env.reads.ownsRecord && env.auth.isSignedIn &&
            !env.auth.isLeaving && !env.auth.isDeletingAccount && env.settings.healthIntroDone && !env.settings.healthIntroDeclined
    }

    private func load(_ metrics: Set<ReviewMetric>, binding: AccountBinding, env: AppEnvironment, manual: Bool) async {
        guard owns(binding, env), env.connectivity.isOnline, let scope, let saved = record, let zone = TimeZone(identifier: saved.zone),
              let window = FirstReviewWindow(end: saved.end, zone: zone), data?.refreshing.isEmpty == true,
              let from = DayFormat.date(from: window.keys[0]), let to = DayFormat.date(from: saved.end),
              DayFormat.string(from: from) == window.keys[0], DayFormat.string(from: to) == saved.end else { return }
        let request = generation
        // A retry after a wipe or a reconnect must not join an invalidated read still in flight.
        let token = "\(scope.epoch)-\(scope.withdrawal)-\(request)"
        // The repository can queue a read or retry it after the grant has changed.
        let canRead: @MainActor () -> Bool = {
            !Task.isCancelled && request == self.generation && self.owns(binding, env) && env.connectivity.isOnline
        }
        data?.refreshing = metrics
        var next = saved
        var failed = Set<ReviewMetric>()
        for choice in ReviewMetric.allCases where metrics.contains(choice) {
            guard canRead() else { break }
            let id = "first-review-\(token)-\(choice.rawValue)-\(window.keys[0])-\(saved.end)-\(saved.zone)"
            do {
                if choice == .workouts {
                    let rows = try await env.reads.run(ReadKey(.history, id: id), userInitiated: manual) {
                        guard canRead() else { throw CancellationError() }
                        return try await env.api.workouts(from: from, to: to)
                    }
                    guard let rows else { throw TrendWindowError.inconsistentResponse }
                    next.workouts = window.counts(rows)
                } else {
                    let metric: TrendMetric = choice == .sleep ? .sleepMin : .steps
                    let result = try await env.reads.run(ReadKey(.trends, id: id), userInitiated: manual) {
                        guard canRead() else { throw CancellationError() }
                        let series = try await env.api.trends(metric: metric, range: .quarter, ending: to)
                        return try window.points(series, metric: metric)
                    }
                    guard let values = result else { throw TrendWindowError.inconsistentResponse }
                    if choice == .sleep { next.sleep = values } else { next.steps = values }
                }
            } catch {
                failed.insert(choice)
            }
        }
        guard request == generation else { return }
        data?.refreshing = []
        guard canRead() else {
            attempted = false
            data?.asOf = saved.fetched
            return
        }
        let errors = failed.union(data?.failures.subtracting(metrics) ?? [])
        if errors.isEmpty || (saved.fetched == nil && !metrics.isSubset(of: failed)) { next.fetched = env.clock.now() }
        next.failedMetrics = errors.map(\.rawValue).sorted()
        var updated = next.model(kind: data?.trail.companion)
        updated?.asOf = errors.isEmpty ? nil : next.fetched
        if data?.steps != updated?.steps || data?.sleep != updated?.sleep || data?.workouts != updated?.workouts { revision += 1 }
        record = next
        data = updated
        env.persistence.saveDocument(next, key: Self.key, at: env.clock.now())
    }
}
