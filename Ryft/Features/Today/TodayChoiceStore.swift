import Foundation
import Observation
import SwiftData

/// A single replaceable document in the signed-in store. No score, workout, actual phone use or history.
@MainActor
@Observable
final class TodayChoiceStore {
    struct Scope: Equatable {
        let binding: AccountBinding
        let epoch: Int
        let withdrawal: Int
        let grant: String

        @MainActor init?(_ env: AppEnvironment) {
            let owner = AccountBinding(env)
            guard !owner.demo, owner.account?.isEmpty == false, env.auth.isSignedIn, !env.auth.isRestoring,
                  !env.auth.isLeaving, !env.auth.isDeletingAccount, env.auth.owedWipe == nil, env.reads.ownsRecord,
                  !env.consentWithdrawn, env.consent.withdrawalUnresolvedSince == nil, env.consent.isRecordReadable,
                  env.consent.isProtectedDataAvailable(), let consent = env.confirmedConsent(),
                  env.consent.consentIsCurrent(consent), !env.consent.refusals.contains(.consentRequired)
            else { return nil }
            binding = owner
            epoch = env.persistence.epoch.current
            withdrawal = env.consent.withdrawalRevision
            grant = consent.grant
        }
    }

    /// The account owns the training day. Like the sleep planner, the phone owns the evening.
    struct Period: Equatable {
        let day: String
        let night: Date
        let prior: Date
        let next: Date

        init(now: Date, accountZone: TimeZone, phone: Calendar) {
            var account = Calendar(identifier: .gregorian)
            account.timeZone = accountZone
            day = DayFormat.string(from: now, calendar: account)
            let tomorrow = DayFormat.shift(account.startOfDay(for: now), days: 1, calendar: account)
            let five = SleepSchedule.date("05:00", on: now, calendar: phone)
            let start = now < five ? DayFormat.shift(five, days: -1, calendar: phone) : five
            night = start
            prior = DayFormat.shift(start, days: -1, calendar: phone)
            next = min(tomorrow, DayFormat.shift(start, days: 1, calendar: phone))
        }
    }

    struct Record: Codable, Equatable {
        let account: String
        let grant: String
        var day: String?
        var effort: TodayChoices.Effort?
        var night: Date?
        var ritual: TodayChoices.Ritual?
        var automatic = false

        func matches(account: String, grant: String) -> Bool {
            self.account == account && self.grant == grant
        }

        func values(_ period: Period, save: @escaping (TodayChoices.Action) -> Bool) -> TodayChoices {
            TodayChoices(night: period.night, effort: day == period.day ? effort : nil,
                         previous: night == period.prior && ritual != .skipped ? ritual : nil,
                         ritual: night == period.night ? ritual : nil, automatic: automatic, save: save)
        }

        mutating func apply(_ action: TodayChoices.Action, in period: Period) {
            if day != period.day {
                day = nil
                effort = nil
            }
            if night != period.night, night != period.prior {
                night = nil
                ritual = nil
            }
            switch action {
            case .effort(let value):
                day = value == nil ? nil : period.day
                effort = value
            case .ritual(let value):
                night = value == nil ? nil : period.night
                ritual = value
            case .automatic(let enabled): automatic = enabled
            case .clear:
                self = Record(account: account, grant: grant)
            }
        }
    }

    private static let key = "today.choice.v1"
    @ObservationIgnored private var cached: (Scope, Record)?
    private(set) var revision = 0

    func tick() { revision += 1 }

    func forget() {
        cached = nil
        tick()
    }

    func consentClosed(in env: AppEnvironment) {
        forget()
        env.persistence.removeDocument(key: Self.key)
    }

    func current(_ scope: Scope, env: AppEnvironment) -> Record? {
        _ = revision
        guard scope == Scope(env), let account = scope.binding.account, let disk = env.accountDocuments else { return nil }
        if let cached, cached.0 == scope { return cached.1 }
        do {
            let value = try Self.read(disk, account: account, grant: scope.grant)
            cached = (scope, value)
            return value
        } catch { return nil }
    }

    func commit(_ action: TodayChoices.Action, period: Period, scope: Scope, env: AppEnvironment) -> Bool {
        guard var value = current(scope, env: env), let disk = env.accountDocuments else { return false }
        value.apply(action, in: period)
        do {
            try Self.write(action == .clear ? nil : value, to: disk, at: env.clock.now())
            cached = (scope, value)
            tick()
            return true
        } catch { return false }
    }

    static func read(_ disk: Persistence, account: String, grant: String) throws -> Record {
        if let raw = try disk.committedDocumentData(key: key),
           let saved = WireCoding.decode(Record.self, raw), saved.matches(account: account, grant: grant) { return saved }
        return Record(account: account, grant: grant)
    }

    /// Isolate the commit so a failed save can never ride a later, unrelated account write.
    static func write(_ value: Record?, to disk: Persistence, at now: Date) throws {
        let context = ModelContext(disk.container)
        context.autosaveEnabled = false
        let key = Self.key
        let query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == key })
        let rows = try context.fetch(query)
        if let value {
            let raw = try APIClient.jsonEncoder.encode(value)
            if let row = rows.first {
                row.data = raw
                row.fetchedAt = now
            } else {
                context.insert(CachedDocument(key: key, data: raw, fetchedAt: now))
            }
        } else {
            for row in rows { context.delete(row) }
        }
        try context.save()
    }
}
