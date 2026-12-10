import Foundation
import Observation

/// One pending meal per account, shared by the editor and automatic retries. Older installs use the same document key.
@MainActor
@Observable
final class NutritionMealOutbox {
    private var revision = 0
    private struct Cache {
        let account: String
        let owner: AccountBinding
        let store: ObjectIdentifier
        let epoch: Int
        let revision: Int
        let meal: NutritionMealWrite?
    }
    @ObservationIgnored private var cache: Cache?
    private var sending: [AccountBinding: Set<UUID>] = [:]

    func pending(_ account: String, in env: AppEnvironment) -> NutritionMealWrite? {
        guard let store = env.accountDocuments else { return nil }
        let owner = AccountBinding(env)
        let epoch = store.epoch.current
        let identity = ObjectIdentifier(store)
        if let cache, cache.revision == revision, cache.store == identity, cache.epoch == epoch,
           cache.account == account, cache.owner == owner { return cache.meal }
        let meal = store.document(NutritionMealWrite.self, key: "nutrition.pending.\(account)")
        cache = Cache(account: account, owner: owner, store: identity, epoch: epoch, revision: revision, meal: meal)
        return meal
    }

    /// `account`: the diary's document key, as the editor has it (Demo data has its own; its binding has no account).
    func save(_ meal: NutritionMealWrite, account: String, api: APIClient, env: AppEnvironment,
              owner: AccountBinding) async throws -> NutritionMeal {
        guard owner.isCurrent(in: env), let store = env.accountDocuments,
              env.flags.nutritionAccess != .unavailable, sending[owner]?.contains(meal.clientRequestId) != true else { throw CancellationError() }
        guard !meal.items.isEmpty else { throw NutritionInputError.invalidMeal }
        if let prior = pending(account, in: env), prior != meal { throw NutritionInputError.pendingMeal }
        store.saveDocument(meal, key: "nutrition.pending.\(account)", at: env.clock.now())
        revision += 1
        guard pending(account, in: env) == meal else { throw NutritionInputError.storage }
        guard env.connectivity.isOnline else { throw NutritionInputError.offline }
        sending[owner, default: []].insert(meal.clientRequestId)
        defer {
            sending[owner]?.remove(meal.clientRequestId)
            if sending[owner]?.isEmpty == true { sending[owner] = nil }
        }
        let saved = try await env.auth.withBoundAccount(owner) {
            try await api.createNutritionMeal(meal) { @MainActor in
                guard owner.isCurrent(in: env), env.flags.nutritionAccess != .unavailable,
                      env.nutritionDiaryGate() == nil else { throw CancellationError() }
            }
        }
        guard owner.isCurrent(in: env), env.flags.nutritionAccess != .unavailable else { throw CancellationError() }
        remove(meal, account: account, in: env)
        return saved
    }

    func remove(_ meal: NutritionMealWrite, account: String, in env: AppEnvironment) {
        guard pending(account, in: env) == meal else { return }
        env.accountDocuments?.removeDocument(key: "nutrition.pending.\(account)")
        revision += 1
    }

    func resume(in env: AppEnvironment, api: APIClient? = nil) async {
        let owner = AccountBinding(env)
        guard !owner.demo, let account = owner.account, env.flags.nutritionAccess != .unavailable, env.nutritionDiaryGate() == nil,
              env.connectivity.isOnline, let api = api ?? (env.api as? APIClient), let meal = pending(account, in: env) else { return }
        _ = try? await save(meal, account: account, api: api, env: env, owner: owner)
    }
}
