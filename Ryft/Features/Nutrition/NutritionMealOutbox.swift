import Foundation
import Observation

/// One pending meal per account, shared by the editor and automatic retries. Older installs use the same document key.
@MainActor
@Observable
final class NutritionMealOutbox {
    let diaryCache = NutritionDiaryCache()

    private struct Entry: Codable, Equatable {
        let meal: NutritionMealWrite
        let grant: Consent?
        let withdrawalGeneration: Int?

        init(meal: NutritionMealWrite, grant: Consent?, withdrawalGeneration: Int) {
            self.meal = meal
            self.grant = grant
            self.withdrawalGeneration = withdrawalGeneration
        }

        init(from decoder: Decoder) throws {
            let fields = try decoder.container(keyedBy: CodingKeys.self)
            withdrawalGeneration = try fields.decodeIfPresent(Int.self, forKey: .withdrawalGeneration)
            if fields.contains(.meal) {
                meal = try fields.decode(NutritionMealWrite.self, forKey: .meal)
                grant = try fields.decodeIfPresent(Consent.self, forKey: .grant)
            } else {
                // Older builds stored the meal itself at this key.
                meal = try NutritionMealWrite(from: decoder)
                grant = nil
            }
        }
    }

    private var revision = 0
    private struct Cache {
        let account: String
        let owner: AccountBinding
        let store: ObjectIdentifier
        let epoch: Int
        let revision: Int
        let entry: Entry?
    }
    @ObservationIgnored private var cache: Cache?
    private var sending: [AccountBinding: Set<UUID>] = [:]
    private var dispatched: [AccountBinding: UUID] = [:]

    func pending(_ account: String, in env: AppEnvironment) -> NutritionMealWrite? {
        entry(account, in: env)?.meal
    }

    /// The wipe removes this document even when the diary is closed or the account is in demo mode.
    /// Use the committed row, including legacy and refused drafts. A failed read must reach the logout guard.
    static func logOutCount(in disk: Persistence, account: String) throws -> Int {
        let key = "nutrition.pending.\(account)"
        guard let data = try disk.committedDocumentData(key: key) else {
            // A failed save can leave the only copy in the current context.
            return disk.document(Entry.self, key: key) == nil ? 0 : 1
        }
        _ = try APIClient.jsonDecoder.decode(Entry.self, from: data)
        return 1
    }

    func needsResubmission(_ account: String, in env: AppEnvironment) -> Bool {
        guard let entry = entry(account, in: env) else { return false }
        return !isBound(entry, in: env)
    }

    private func isBound(_ entry: Entry, in env: AppEnvironment) -> Bool {
        guard let account = env.auth.accountID,
              env.defaults.string(forKey: reviewKey(account)) != entry.meal.clientRequestId.uuidString else { return false }
        return entry.grant != nil && entry.grant == env.confirmedConsent() && (entry.withdrawalGeneration ?? 0) == env.consent.withdrawalRevision
    }

    func isSending(_ meal: NutritionMealWrite, owner: AccountBinding) -> Bool {
        sending[owner]?.contains(meal.clientRequestId) == true
    }

    func isDispatched(_ meal: NutritionMealWrite, owner: AccountBinding) -> Bool {
        dispatched[owner] == meal.clientRequestId
    }

    private func entry(_ account: String, in env: AppEnvironment) -> Entry? {
        guard let store = env.accountDocuments else { return nil }
        let owner = AccountBinding(env)
        let epoch = store.epoch.current
        let identity = ObjectIdentifier(store)
        if let cache, cache.revision == revision, cache.store == identity, cache.epoch == epoch,
           cache.account == account, cache.owner == owner { return cache.entry }
        let entry = store.document(Entry.self, key: "nutrition.pending.\(account)")
        cache = Cache(account: account, owner: owner, store: identity, epoch: epoch, revision: revision, entry: entry)
        return entry
    }

    private func persist(_ entry: Entry, account: String, in env: AppEnvironment) {
        env.accountDocuments?.saveDocument(entry, key: "nutrition.pending.\(account)", at: env.clock.now())
        revision += 1
    }

    private func reviewKey(_ account: String) -> String { "nutrition.review.\(account)" }

    private func committed(_ draft: Entry, account: String, in env: AppEnvironment) -> Bool {
        guard let store = env.accountDocuments, !env.isLive || store.isDurable,
              let data = try? store.committedDocumentData(key: "nutrition.pending.\(account)") else { return false }
        return WireCoding.decode(Entry.self, data) == draft
    }

    private func requireReview(_ meal: NutritionMealWrite, account: String, in env: AppEnvironment) {
        // A refused document update can leave the old grant on disk. As with discard, keep only
        // the request ID outside SwiftData until the unbound draft itself is committed.
        let key = reviewKey(account)
        env.defaults.set(meal.clientRequestId.uuidString, forKey: key)
        let draft = Entry(meal: meal, grant: nil, withdrawalGeneration: env.consent.withdrawalRevision)
        persist(draft, account: account, in: env)
        if committed(draft, account: account, in: env) { env.defaults.removeObject(forKey: key) }
    }

    func consentWithdrawn(in env: AppEnvironment) {
        guard let account = env.auth.accountID, let entry = entry(account, in: env), entry.grant != nil else { return }
        requireReview(entry.meal, account: account, in: env)
    }

    /// An explicit Save binds the draft to the current grant. Automatic replay never changes that binding.
    func save(_ meal: NutritionMealWrite, account: String, api: APIClient, env: AppEnvironment,
              owner: AccountBinding) async throws -> NutritionMeal {
        guard owner.isCurrent(in: env), owner.account == account, env.accountDocuments != nil,
              env.flags.nutritionAccess != .unavailable, !isSending(meal, owner: owner) else { throw CancellationError() }
        guard !discardFailed(account, in: env) else { throw NutritionInputError.discardFailed }
        guard !meal.items.isEmpty else { throw NutritionInputError.invalidMeal }
        if let prior = pending(account, in: env), prior != meal { throw NutritionInputError.pendingMeal }
        guard !env.diaryWritesPaused else { throw NutritionInputError.diaryReadOnly }
        let gate = env.nutritionDiaryGate()
        let withdrawn = env.consentWithdrawn || gate == .gate(.consentRequired)
        let draft = Entry(meal: meal, grant: withdrawn ? nil : env.confirmedConsent(), withdrawalGeneration: env.consent.withdrawalRevision)
        persist(draft, account: account, in: env)
        guard entry(account, in: env) == draft, committed(draft, account: account, in: env) else {
            env.defaults.set(meal.clientRequestId.uuidString, forKey: reviewKey(account))
            throw NutritionInputError.storage
        }
        env.defaults.removeObject(forKey: reviewKey(account))
        guard env.connectivity.isOnline else { throw NutritionInputError.offline }
        guard draft.grant != nil else { throw NutritionInputError.mealConsent }
        return try await send(draft, account: account, api: api, env: env, owner: owner)
    }

    private func send(_ draft: Entry, account: String, api: APIClient, env: AppEnvironment, owner: AccountBinding) async throws -> NutritionMeal {
        let meal = draft.meal
        guard sending[owner, default: []].insert(meal.clientRequestId).inserted else { throw CancellationError() }
        defer {
            sending[owner]?.remove(meal.clientRequestId)
            if sending[owner]?.isEmpty == true { sending[owner] = nil }
            if isDispatched(meal, owner: owner) { dispatched[owner] = nil }
        }
        // An expired config is not a refusal. Refresh it once while holding the same request's sending lock.
        // Never substitute a later grant or a different account for the one that saved this draft.
        if env.nutritionDiaryGate() == .policyUnknown {
            do {
                try await env.consent.revalidate()
            } catch {
                if error.isCancellation { throw error }
                throw NutritionInputError.mealPolicyUnavailable
            }
            try Task.checkCancellation()
            guard owner.isCurrent(in: env), entry(account, in: env) == draft else { throw CancellationError() }
            guard !env.diaryWritesPaused else { throw NutritionInputError.diaryReadOnly }
            guard env.nutritionDiaryGate() != .policyUnknown else { throw NutritionInputError.mealPolicyUnavailable }
            guard env.nutritionDiaryGate() == nil, !env.consentWithdrawn, isBound(draft, in: env) else {
                throw NutritionInputError.mealConsent
            }
        }
        let saved: NutritionMeal
        do {
            saved = try await env.auth.withBoundAccount(owner) {
                try await api.createNutritionMeal(meal) { @MainActor in
                    try Task.checkCancellation()
                    self.cache = nil
                    guard owner.isCurrent(in: env), !env.auth.isLeaving, !env.auth.isDeletingAccount, env.flags.nutritionAccess != .unavailable,
                          !env.diaryWritesPaused, env.nutritionDiaryGate() == nil, self.isBound(draft, in: env),
                          !self.discardFailed(account, in: env),
                          self.entry(account, in: env) == draft else { throw CancellationError() }
                    self.dispatched[owner] = meal.clientRequestId
                }
            }
        } catch let error as APIError {
            if (error.gate == .consentRequired || error.status == 404 || error.status == 409), owner.isCurrent(in: env),
               entry(account, in: env) == draft {
                requireReview(meal, account: account, in: env)
            }
            throw error
        }
        guard owner.isCurrent(in: env) else { throw CancellationError() }
        diaryCache.invalidate(env, account: account)
        // A reopened diary can have a different pending document by the time the server acknowledges this one.
        cache = nil
        if pending(account, in: env)?.clientRequestId == meal.clientRequestId {
            remove(account, in: env)
        }
        return saved
    }

    private func discardKey(_ account: String) -> String { "nutrition.discard.\(account)" }

    func discardFailed(_ account: String, in env: AppEnvironment) -> Bool {
        _ = revision
        return env.defaults.string(forKey: discardKey(account)) != nil
    }

    func discard(_ meal: NutritionMealWrite, account: String, in env: AppEnvironment) {
        cache = nil
        guard pending(account, in: env) == meal, !isDispatched(meal, owner: AccountBinding(env)) else { return }
        // Store only the request ID, before touching SwiftData. Even a failed removal followed by a relaunch cancels replay.
        env.defaults.set(meal.clientRequestId.uuidString, forKey: discardKey(account))
        retryDiscard(account, in: env)
    }

    func retryDiscard(_ account: String, in env: AppEnvironment) {
        guard let id = env.defaults.string(forKey: discardKey(account)), let store = env.accountDocuments else { return }
        let key = "nutrition.pending.\(account)"
        cache = nil
        revision += 1
        do {
            // A retry can find a replacement draft. Only remove the request that was discarded.
            let live = store.document(Entry.self, key: key)
            // A row that doesn't decode can never be sent: remove it rather than keep the marker (and block Save) forever.
            let committed = try store.committedDocumentData(key: key).flatMap { try? APIClient.jsonDecoder.decode(Entry.self, from: $0) }
            if [live, committed].compactMap({ $0 }).allSatisfy({ $0.meal.clientRequestId.uuidString == id }) {
                store.removeDocument(key: key)
                guard store.document(Entry.self, key: key) == nil, try store.committedDocumentData(key: key) == nil else { return }
            } else if live?.meal.clientRequestId.uuidString == id || committed?.meal.clientRequestId.uuidString == id {
                return
            }
            if env.defaults.string(forKey: reviewKey(account)) == id {
                env.defaults.removeObject(forKey: reviewKey(account))
            }
            env.defaults.removeObject(forKey: discardKey(account))
        } catch {
            // Couldn't verify durable removal. The marker keeps the retry visible and the draft unsendable.
        }
    }

    private func remove(_ account: String, in env: AppEnvironment) {
        env.accountDocuments?.removeDocument(key: "nutrition.pending.\(account)")
        revision += 1
    }

    func resume(in env: AppEnvironment, api: APIClient? = nil) async {
        let owner = AccountBinding(env)
        guard !owner.demo, !env.diaryWritesPaused, let account = owner.account, env.flags.nutritionAccess != .unavailable, env.nutritionDiaryGate() == nil,
              env.connectivity.isOnline, let api = api ?? (env.api as? APIClient), let draft = entry(account, in: env),
              !discardFailed(account, in: env), isBound(draft, in: env) else { return }
        _ = try? await send(draft, account: account, api: api, env: env, owner: owner)
    }
}
