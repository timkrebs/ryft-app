import Foundation
import Observation

/// Complete local days only. Never persist glucose associations, recovery or derived scores here.
@MainActor
@Observable
final class NutritionDiaryCache {
    struct Scope: Codable, Equatable {
        let account: String
        let timezone: String
        let policy: String
        let grant: String
        let withdrawal: Int
        let generation: Int
    }

    private struct Total: Codable {
        let knownSubtotal: Double
        let unit: String
        let knownItems: Int
        let completeForLoggedItems: Bool

        init(_ value: NutritionTotal) {
            knownSubtotal = value.knownSubtotal
            unit = value.unit
            knownItems = value.knownItems
            completeForLoggedItems = value.completeForLoggedItems
        }

        var nutrient: NutritionTotal {
            NutritionTotal(knownSubtotal: knownSubtotal, unit: unit, knownItems: knownItems,
                           completeForLoggedItems: completeForLoggedItems)
        }
    }

    private struct Snapshot: Codable {
        let savedAt: Date
        let day: String
        let meals: [NutritionMeal]
        let itemCount: Int
        let totals: [String: Total]
        let version: String

        var daily: NutritionDaily? {
            guard let empty = try? JSONDecoder().decode(NutritionComponents.self, from: Data("{}".utf8)) else { return nil }
            return NutritionDaily(localDate: day, mealCount: meals.count, itemCount: itemCount, nutrients: totals.mapValues(\.nutrient),
                                  scoreVersion: version, nutritionScore: nil, qualityScore: nil, glucoseScore: nil, breakdown: empty,
                                  mealGlucoseScores: [], chrononutritionPenalty: 0, n2r: nil)
        }
    }

    private struct Document: Codable {
        let scope: Scope
        var snapshots: [Snapshot]
    }

    private var revision = 0
    @ObservationIgnored private var lastSummary: (owner: Scope, day: String, result: (NutritionDaily, Date)?)?

    /// Recheck policy and identity before every access. Keep only the last day's totals, never the meals.
    fileprivate func summary(in env: AppEnvironment, timezone: String) -> (NutritionDaily, Date)? {
        guard let account = env.auth.accountID, let owner = scope(env, account: account, timezone: timezone) else {
            lastSummary = nil
            return nil
        }
        let day = NutritionDay.key(env.clock.now(), timezone: timezone)
        if let lastSummary, lastSummary.owner == owner, lastSummary.day == day { return lastSummary.result }
        let result = read(day, for: owner, in: env).flatMap { daily, _, saved in
            daily.localDate == day && daily.itemCount > 0 ? (daily, saved) : nil
        }
        lastSummary = (owner, day, result)
        return result
    }

    private func key(_ account: String) -> String { "nutrition.diary.v1.\(account)" }

    func scope(_ env: AppEnvironment, account: String, timezone: String) -> Scope? {
        _ = revision
        guard env.auth.isSignedIn, !env.auth.isLeaving, !env.auth.isDeletingAccount, !env.auth.isRestoring,
              env.auth.accountID == account, !env.isDemo, env.accountDocuments != nil,
              env.flags.nutritionAccess != .unavailable, TimeZone(identifier: timezone) != nil,
              !env.consentWithdrawn,
              let consent = env.confirmedConsent(),
              env.consent.latestPolicyVersion.map({ $0 == consent.policyVersion }) ?? true else { return nil }
        let gate = env.nutritionDiaryGate()
        guard gate == nil || gate == .policyUnknown else { return nil }
        return Scope(account: account, timezone: timezone, policy: consent.policyVersion, grant: consent.grant,
                     withdrawal: env.consent.withdrawalRevision, generation: env.defaults.integer(forKey: key(account)))
    }

    func invalidate(_ env: AppEnvironment, account: String) {
        // Even a failed SwiftData deletion must leave a previously saved snapshot unreadable.
        let name = key(account)
        env.defaults.set(env.defaults.integer(forKey: name) + 1, forKey: name)
        lastSummary = nil
        revision += 1
        env.accountDocuments?.removeDocument(key: name)
    }

    static func matches(_ daily: NutritionDaily?, day: String, meals: [NutritionMeal], offset: Int?) -> Bool {
        guard let daily, daily.localDate == day, !day.isEmpty, offset == nil, daily.mealCount == meals.count,
              Set(meals.map(\.id)).count == meals.count, meals.allSatisfy({ $0.localDate == day }) else { return false }
        return daily.itemCount == meals.reduce(0) { $0 + $1.items.count }
    }

    func save(_ daily: NutritionDaily, meals: [NutritionMeal], day: String, offset: Int?, for owner: Scope, in env: AppEnvironment) {
        guard scope(env, account: owner.account, timezone: owner.timezone) == owner,
              let store = env.accountDocuments, Self.matches(daily, day: day, meals: meals, offset: offset) else { return }
        let name = key(owner.account)
        let old = store.document(Document.self, key: name)
        var snapshots = old?.scope == owner ? old?.snapshots ?? [] : []
        snapshots.removeAll { $0.day == day }
        snapshots.insert(Snapshot(savedAt: env.clock.now(), day: day, meals: meals, itemCount: daily.itemCount,
                                  totals: daily.nutrients.mapValues(Total.init), version: daily.scoreVersion), at: 0)
        let document = Document(scope: owner, snapshots: Array(snapshots.prefix(7)))
        store.saveDocument(document, key: name, at: env.clock.now())
        lastSummary = nil
        revision += 1
    }

    /// Reuse existing complete day snapshots. There is no second persistent search or scan history.
    func reusableFoods(for owner: Scope, in env: AppEnvironment) -> [FuelOfflineFood] {
        guard !env.connectivity.isOnline, scope(env, account: owner.account, timezone: owner.timezone) == owner,
              let document = env.accountDocuments?.document(Document.self, key: key(owner.account)),
              document.scope == owner else { return [] }
        let now = env.clock.now()
        let days = document.snapshots.filter {
            (0..<(7 * 86400.0)).contains(now.timeIntervalSince($0.savedAt))
                && Self.matches($0.daily, day: $0.day, meals: $0.meals, offset: nil)
        }
        let meals = days.flatMap(\.meals).sorted { $0.consumedAt > $1.consumedAt }
        var seen = Set<UUID>()
        var result: [FuelOfflineFood] = []
        for meal in meals {
            for item in meal.items {
                if let entry = FuelOfflineFood(item), seen.insert(entry.id).inserted {
                    result.append(entry)
                    if result.count == 60 { return result }
                }
            }
        }
        return result
    }

    func read(_ day: String, for owner: Scope, in env: AppEnvironment) -> (NutritionDaily, [NutritionMeal], Date)? {
        guard scope(env, account: owner.account, timezone: owner.timezone) == owner,
              let document = env.accountDocuments?.document(Document.self, key: key(owner.account)), document.scope == owner,
              let snapshot = document.snapshots.first(where: { $0.day == day }), let daily = snapshot.daily,
              Self.matches(daily, day: day, meals: snapshot.meals, offset: nil) else { return nil }
        return (daily, snapshot.meals, snapshot.savedAt)
    }
}

extension AppEnvironment {
    @MainActor func todayDiarySummary(timezone: String) -> (NutritionDaily, Date)? {
        mealOutbox.diaryCache.summary(in: self, timezone: timezone)
    }
}
