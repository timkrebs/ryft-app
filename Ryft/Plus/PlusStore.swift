import Foundation
import Observation
import StoreKit

@MainActor
@Observable
final class PlusStore {
    private enum TokenState: Equatable {
        case unknown, known(UUID), unavailable
    }

    /// One delivery: for whom (the account session) and what (the transaction and its revocation). A revocation carrying
    /// an ID already posted is a new delivery. Not the JWS itself: StoreKit signs it again on every read (a new
    /// `signedDate`), so the same transaction read twice would look new and be posted again (measured with
    /// `PlusStoreKitSessionTests`: renewal, expiry and the offline sweep each posted twice).
    private struct DeliveryKey: Hashable, Sendable {
        let binding: AccountBinding
        let id: UInt64
        let revocationDate: Date?
    }

    private let env: AppEnvironment
    private let repository: Repository
    private var scope: AccountBinding
    private var loadedProducts: [PlusProduct] = []
    private var currentActivity: PlusActivity = .idle
    private var cancelled = false
    private var token: TokenState = .unknown

    @ObservationIgnored private var tokenTask: Task<UUID, Error>?
    @ObservationIgnored private var listener: Task<Void, Never>?
    @ObservationIgnored private var configWatch: ObservationWatch?
    @ObservationIgnored private var watchedConfig: PlusConfig?
    @ObservationIgnored private var watchedBinding: AccountBinding?
    @ObservationIgnored private var watchedStoreKit = false
    @ObservationIgnored private var inBackground = false
    @ObservationIgnored private var operationInFlight = false
    /// `AppStore.sync()` ran for this account session (it asks for the Apple ID's password): once is enough.
    @ObservationIgnored private var synced = false
    // The ledger, per account session (`DeliveryKey.binding`).
    /// Deliveries whose POST left (an attempt passed its last check). The listener, the sweep and a purchase send one
    /// only once; an explicit Restore sends it again. One whose every answer was silent (a gate, App Attest, a
    /// cancellation) is taken out again, so a later sweep sends it.
    @ObservationIgnored private var attempted: Set<DeliveryKey> = []
    /// Deliveries the platform confirmed (`200`) and StoreKit finished: nothing sends them again, Restore included.
    @ObservationIgnored private var confirmed: Set<DeliveryKey> = []
    /// The last failure per delivery. StoreKit answers a second purchase of an owned subscription with the same
    /// transaction, which isn't sent again: the purchase shows this instead.
    @ObservationIgnored private var failures: [DeliveryKey: PlusFailure] = [:]
    /// Deliveries an uncoded `404` kept (the route was missing, not the delivery wrong): attempted again once the route
    /// lock clears (`flagsOrAccountChanged`).
    @ObservationIgnored private var routeLocked: Set<DeliveryKey> = []
    @ObservationIgnored private var deliveries: [DeliveryKey: Task<Void, Never>] = [:]
    @ObservationIgnored private var lastDelivery: DeliveryKey?

    /// Where Plus analytics go: `env.analytics`. Tests record them here, since no privacy version names `plus` yet and
    /// the gate drops every one.
    @ObservationIgnored var tracks: @MainActor (AnalyticsPlusAction) -> Void

    init(state: AppState) {
        env = state.env
        repository = state.repository
        scope = AccountBinding(state.env)
        tracks = { [env = state.env] in env.analytics.track(.plus($0)) }
    }

    deinit { listener?.cancel() }

    var products: [PlusProduct] { isCurrent(scope) ? loadedProducts : [] }
    var activity: PlusActivity { isCurrent(scope) ? currentActivity : .idle }

    var state: PlusState {
        guard eligible else { return .none }
        let user = cachedUser
        return PlusState.derive(plus: user?.plus, userKnown: user != nil, activity: activity, now: env.clock.now())
    }

    /// A missing route (`404` from the token or the POST) hides the offer until the flags, Plus's config or the account
    /// change (`flagsOrAccountChanged`).
    var offersPurchase: Bool {
        usesStoreKit && env.flags.plusConfig?.productIds.isEmpty == false
            && (!scope.isCurrent(in: env) || token != .unavailable)
    }

    /// `plus.enabled` is on, shown and newest, for this account. Otherwise nothing touches StoreKit, asks for the token
    /// or POSTs a transaction: the cached server `plus` alone drives `state` and `access`. Profile's Plus page reads it too
    /// (Restore's entry, its product lookup).
    var usesStoreKit: Bool {
        eligible && flagsAreCurrent && flagAllowsStoreKit
    }

    private var flagAllowsStoreKit: Bool {
        env.flags.isOn(.plusEnabled) && env.flags.newest(.plusEnabled)
    }

    var warnsBeforeDeletion: Bool {
        guard eligible, let plus = cachedUser?.plus else { return false }
        return plus.source == .appStore && plus.willRenew
    }

    func access(_ feature: PlusFeature) -> PlusAccess {
        guard eligible, flagsAreCurrent else { return .notOffered }
        let flagOn = env.flags.isOn(feature.flag) && (feature != .nutritionPhoto || env.flags.newest(feature.flag))
        return PlusAccess.resolve(feature, flagOn: flagOn, config: env.flags.plusConfig,
                                  plus: cachedUser?.plus, now: env.clock.now())
    }

    private var eligible: Bool {
        env.auth.accountID != nil && !env.isDemo && !env.auth.isLeaving && !env.auth.isDeletingAccount
    }

    private var cachedUser: User? {
        guard let user = repository.user(),
              env.auth.accountID == "apikey" || env.auth.accountID == user.id.uuidString else { return nil }
        return user
    }

    private var flagsAreCurrent: Bool {
        guard let flags = env.flags as? FlagStore else { return true }
        return flags.account == env.auth.accountID && flags.demo == env.isDemo
    }

    private var transactionConfig: PlusConfig? {
        flagsAreCurrent ? env.flags.newestPlus : nil
    }

    /// Watches the flags, Plus's config and the account. The listener and the first sweep wait for `plus.enabled`.
    func start(launchedInBackground: Bool = false) {
        guard configWatch == nil else { return }
        inBackground = launchedInBackground
        watchedConfig = transactionConfig
        watchedBinding = AccountBinding(env)
        watchedStoreKit = usesStoreKit
        configWatch = ObservationWatch(read: { [weak self] in
            guard let self else { return }
            _ = self.transactionConfig
            _ = self.env.flags.plusConfig
            _ = self.usesStoreKit
            _ = AccountBinding(self.env)
        }, changed: { [weak self] in self?.flagsOrAccountChanged() })
        guard usesStoreKit else { return }
        listen()
        Task { [weak self] in await self?.sweepUnfinished() }
    }

    private func listen() {
        guard listener == nil else { return }
        let updates = env.storeKit.updates()
        listener = Task { [weak self] in
            for await transaction in updates {
                guard let self, !Task.isCancelled else { break }
                await self.deliver(transaction, binding: self.currentBinding(), userInitiated: self.userWaits)
            }
        }
    }

    /// The flags, Plus's config or the account changed: a missing route may be there now, so the offer shows again. Once
    /// `plus.enabled` turns on, the listener starts and one sweep sends what waited; a new account or product set sweeps.
    private func flagsOrAccountChanged() {
        let binding = currentBinding()
        if token == .unavailable { token = .unknown }
        attempted.subtract(routeLocked)
        routeLocked = []
        let previous = watchedConfig, wasOn = watchedStoreKit
        let config = transactionConfig, isOn = usesStoreKit
        let changedAccount = watchedBinding != binding
        watchedConfig = config
        watchedBinding = binding
        watchedStoreKit = isOn
        guard isOn else {
            // Off: nothing listens to `Transaction.updates` (the stream's termination ends the live subscription); on
            // again, `listen()` subscribes anew.
            listener?.cancel()
            listener = nil
            return
        }
        listen()
        if !wasOn || changedAccount || previous?.productIds != config?.productIds
            || previous?.subscriptionGroupId != config?.subscriptionGroupId,
            config?.productIds.isEmpty == false || config?.subscriptionGroupId != nil {
            Task { [weak self] in await self?.sweepUnfinished() }
        }
    }

    func sweepUnfinished() async {
        let binding = currentBinding()
        guard usesStoreKit, transactionConfig != nil else { return }
        for transaction in await env.storeKit.unfinished() {
            guard isCurrent(binding) else { return }
            await deliver(transaction, binding: binding, userInitiated: userWaits)
        }
    }

    /// Someone waits on a delivery that StoreKit brings rather than the purchase itself: a purchase or Restore in
    /// progress, or Ask to Buy's approval. Anything else (a renewal, a launch's sweep) is delivered without a word.
    private var userWaits: Bool { operationInFlight || currentActivity == .pending }

    /// The introduction calls this when shown.
    func offerViewed() {
        guard offersPurchase else { return }
        tracks(.offerViewed)
    }

    func loadProducts() async {
        let binding = currentBinding()
        guard offersPurchase, let ids = env.flags.plusConfig?.productIds else { return }
        do {
            _ = try await purchaseToken(binding)
        } catch {
            if isCurrent(binding), PlusDelivery.routeUnavailable(error) { loadedProducts = [] }
            return
        }
        do {
            let products = try await env.storeKit.products(for: ids)
            guard isCurrent(binding), offersPurchase, env.flags.plusConfig?.productIds == ids else { return }
            loadedProducts = products
        } catch {
            // Only over nothing, or over the same failure: a reopened introduction must not turn Ask to Buy's pending,
            // an activation or another failure into "App Store unavailable" (and show the rows again).
            guard isCurrent(binding), !Self.cancelled(error) else { return }
            switch currentActivity {
            case .idle, .failed(.storeUnavailable): fail(.storeUnavailable, track: false)
            case .activating, .pending, .failed: break
            }
        }
    }

    func purchase(_ productID: String) async {
        let binding = currentBinding()
        guard offersPurchase, env.flags.plusConfig?.productIds.contains(productID) == true, !operationInFlight else { return }
        operationInFlight = true
        defer { if isCurrent(binding) { operationInFlight = false } }
        cancelled = false
        currentActivity = .idle
        tracks(.purchaseStarted)

        let accountToken: UUID
        do {
            accountToken = try await purchaseToken(binding)
        } catch {
            guard isCurrent(binding) else { return }
            switch PlusDelivery.classify(.failure(error)) {
            case .keep(let failure): fail(failure)
            default: break
            }
            return
        }
        guard isCurrent(binding), offersPurchase, !Task.isCancelled,
              env.flags.plusConfig?.productIds.contains(productID) == true else { return }
        do {
            let outcome = try await env.storeKit.purchase(productID, appAccountToken: accountToken)
            guard isCurrent(binding) else { return }
            switch outcome {
            case .success(let transaction):
                guard transaction.verified else {
                    fail(.unverified)
                    return
                }
                await deliver(transaction, binding: binding, userInitiated: true)
            case .pending:
                currentActivity = .pending
                tracks(.pending)
            case .cancelled:
                currentActivity = .idle
                cancelled = true
                tracks(.cancelled)
            }
        } catch {
            guard isCurrent(binding) else { return }
            if Self.cancelled(error) { currentActivity = .idle } else { fail(.storeUnavailable) }
        }
    }

    /// A cancellation, StoreKit's own included (the App Store sign-in sheet dismissed): back to idle, not a failure.
    private static func cancelled(_ error: Error) -> Bool {
        if case .userCancelled? = error as? StoreKitError { return true }
        return FailureKind.of(error) == .cancelled
    }

    func consumeCancellation() -> Bool {
        guard isCurrent(scope), cancelled else { return false }
        cancelled = false
        return true
    }

    /// Every tap sends this account each matching entitlement the platform hasn't confirmed for it (a purchase it
    /// couldn't find before, one another account held), then reads the user. `AppStore.sync()` runs once per account.
    @discardableResult
    func restore() async -> PlusRestoreOutcome {
        let binding = currentBinding()
        guard usesStoreKit, !operationInFlight else { return .cancelled }
        operationInFlight = true
        tracks(.restoreStarted)
        defer {
            if isCurrent(binding) {
                operationInFlight = false
                tracks(.restoreFinished)
            }
        }
        // A restore answers an earlier failure (as a purchase does); a failure it finds is shown again below.
        if case .failed = currentActivity { currentActivity = .idle }
        if !synced {
            do {
                try await env.storeKit.sync()
            } catch {
                guard isCurrent(binding) else { return .cancelled }
                if Self.cancelled(error) {
                    currentActivity = .idle
                    return .cancelled
                }
                fail(.storeUnavailable, track: false)
                return .failed(.storeUnavailable)
            }
            guard isCurrent(binding) else { return .cancelled }
            synced = true
        }
        guard isCurrent(binding), usesStoreKit else { return .cancelled }
        let entitlements = await env.storeKit.currentEntitlements()
        for transaction in entitlements {
            guard isCurrent(binding) else { return .cancelled }
            await deliver(transaction, binding: binding, userInitiated: true, readBackIfNeeded: false, restoring: true)
        }
        guard isCurrent(binding) else { return .cancelled }
        env.reads.supersede(ReadKey(.me))
        try? await repository.refreshUser(mode: .latest, userInitiated: true)
        guard isCurrent(binding) else { return .cancelled }
        if case .active = state { return .found }
        // What the App Store holds failed for this account (now, or on an earlier Restore): that failure, shown again.
        let keys = entitlements.map { DeliveryKey(binding: binding, id: $0.id, revocationDate: $0.revocationDate) }
        if let failed = keys.first(where: { failures[$0] != nil }), let failure = failures[failed] {
            showOutcome(of: failed)
            return .failed(failure)
        }
        return .nothingFound
    }

    func revalidateIfStale() async {
        inBackground = false
        guard eligible, let plus = cachedUser?.plus, plus.active, !plus.isFreshAndActive(at: env.clock.now()) else { return }
        try? await repository.refreshUser(mode: .latest)
    }

    func accountChanged() {
        scope = AccountBinding(env)
        tokenTask?.cancel()
        tokenTask = nil
        token = .unknown
        loadedProducts = []
        currentActivity = .idle
        cancelled = false
        operationInFlight = false
        synced = false
        lastDelivery = nil
        // The old session's ledger goes; its deliveries in flight still finish what the platform decided.
        attempted = attempted.filter { $0.binding == scope }
        confirmed = confirmed.filter { $0.binding == scope }
        failures = failures.filter { $0.key.binding == scope }
    }

    private func currentBinding() -> AccountBinding {
        if !scope.isCurrent(in: env) { accountChanged() }
        return scope
    }

    private func isCurrent(_ binding: AccountBinding) -> Bool {
        eligible && binding.isCurrent(in: env)
    }

    private func purchaseToken(_ binding: AccountBinding) async throws -> UUID {
        switch token {
        case .known(let value): return value
        case .unavailable: throw APIError.http(404, "")
        case .unknown: break
        }
        if let tokenTask { return try await tokenTask.value }
        let epoch = APIStatus.shared.epoch
        let task = Task { [self] in
            defer { if isCurrent(binding), !Task.isCancelled { tokenTask = nil } }
            do {
                let response = try await withBoundRequest(binding, epoch: epoch) { try await env.liveAPI.plusToken() }
                try checkRequest(binding, epoch: epoch)
                guard token != .unavailable else { throw APIError.http(404, "") }
                token = .known(response.appAccountToken)
                return response.appAccountToken
            } catch {
                if isCurrent(binding), !Task.isCancelled, PlusDelivery.routeUnavailable(error) { token = .unavailable }
                throw error
            }
        }
        tokenTask = task
        return try await task.value
    }

    /// `userInitiated`: someone waits on it (a purchase, Restore, Ask to Buy's approval), so it shows `.activating`, its
    /// failure and its analytics. Without, only the cache and StoreKit change. `restoring`: an explicit Restore, which
    /// sends a delivery again unless it's in flight (joined) or the platform confirmed it for this account.
    private func deliver(_ transaction: PlusTransaction, binding: AccountBinding, userInitiated: Bool,
                         readBackIfNeeded: Bool = true, restoring: Bool = false) async {
        guard isCurrent(binding), usesStoreKit, transaction.verified, matches(transaction) else { return }
        let key = DeliveryKey(binding: binding, id: transaction.id, revocationDate: transaction.revocationDate)
        if let delivery = deliveries[key] {
            if userInitiated { currentActivity = .activating }
            await delivery.value
            if userInitiated, isCurrent(binding) { showOutcome(of: key) }
            return
        }
        guard !confirmed.contains(key), restoring || !attempted.contains(key) else {
            if userInitiated { showOutcome(of: key) }
            return
        }

        // Keep this account's writes in order. A new account can start while the old account's answer is outstanding.
        let previous = lastDelivery.flatMap { deliveries[$0] }
        let task = Task { [self] in
            defer {
                deliveries[key] = nil
                if lastDelivery == key { lastDelivery = nil }
            }
            if let previous { await previous.value }
            guard isCurrent(binding), usesStoreKit, matches(transaction) else { return }
            await post(transaction, key: key, userInitiated: userInitiated, readBackIfNeeded: readBackIfNeeded)
        }
        deliveries[key] = task
        lastDelivery = key
        await task.value
    }

    /// A delivery this account already decided (sent once, or joined in flight): its last failure again, else nothing
    /// more to wait for.
    private func showOutcome(of key: DeliveryKey) {
        if let failure = failures[key] {
            currentActivity = .failed(failure)
        } else if currentActivity == .activating {
            currentActivity = .idle
        }
    }

    private func matches(_ transaction: PlusTransaction) -> Bool {
        guard let config = transactionConfig else { return false }
        return config.productIds.contains(transaction.productID)
            || (config.subscriptionGroupId != nil && config.subscriptionGroupId == transaction.subscriptionGroupID)
    }

    private func post(_ transaction: PlusTransaction, key: DeliveryKey, userInitiated: Bool,
                      readBackIfNeeded: Bool) async {
        let binding = key.binding
        let change = repository.userChange()
        let epoch = APIStatus.shared.epoch
        let body = PlusTransactionPost(signedTransaction: transaction.signedTransaction,
                                       signedRenewalInfo: transaction.signedRenewalInfo)
        // A renewal of a Plus already active is no activation.
        let wasActive = cachedUser?.plus?.isFreshAndActive(at: env.clock.now()) == true
        if userInitiated { currentActivity = .activating }
        let result = await submit(body, key: key, epoch: epoch)

        // Account changes discard presentation and cache writes. The server still decides whether StoreKit can finish.
        let shows = { [self] in userInitiated && isCurrent(binding) && repository.isCurrent(change) }
        switch result {
        case .confirmed(let plus):
            failures[key] = nil
            let applies = isCurrent(binding) && repository.isCurrent(change) && APIStatus.shared.epoch == epoch
            let needsUser = applies && cachedUser == nil
            // Dropped when a GET was stored while the POST was out (ADR 0027): the user is asked again. StoreKit still
            // finishes, since the platform took the transaction.
            let ticket = applies ? repository.store(plus: plus, asOf: change) : nil
            if await finish(key) { confirmed.insert(key) }
            let written = await ticket?.committed().dropped == false
            guard applies, isCurrent(binding), repository.isCurrent(change) else { return }
            if needsUser, readBackIfNeeded {
                _ = try? await repository.readUserBack(since: env.clock.now())
            }
            guard shows() else { return }
            currentActivity = .idle
            if plus.active, !wasActive, written || needsUser { tracks(.activated) }
        case .finish(let failure):
            failures[key] = failure
            _ = await finish(key)
            if shows() { fail(failure) }
        case .keep(let failure):
            failures[key] = failure
            if shows() { fail(failure) }
        case .silent:
            // Nothing was decided (a gate, App Attest, a cancellation): a later sweep may send it again.
            attempted.remove(key)
            failures[key] = nil
            if shows() { currentActivity = .idle }
        }
    }

    /// Finishes a transaction the platform decided, unless `plus.enabled` went off while the POST was out: StoreKit isn't
    /// touched then, and the delivery is forgotten, so the sweep once it's on again sends it.
    private func finish(_ key: DeliveryKey) async -> Bool {
        guard flagAllowsStoreKit else {
            attempted.remove(key)
            return false
        }
        await env.storeKit.finish(PlusTransactionVersion(id: key.id, revocationDate: key.revocationDate))
        return true
    }

    private func submit(_ body: PlusTransactionPost, key: DeliveryKey, epoch: Int) async -> PlusDelivery {
        let binding = key.binding
        let background = APIClient.runsInBackground || inBackground
        let policy: RetryPolicy = background ? .background : .foreground
        var attempt = 1
        while true {
            do {
                try checkRequest(binding, epoch: epoch)
                let plus = try await APIClient.$runsInBackground.withValue(background) {
                    try await APIClient.$singleAttempt.withValue(true) {
                        try await withBoundRequest(binding, epoch: epoch, sending: key) {
                            try await env.liveAPI.postPlusTransaction(body)
                        }
                    }
                }
                return .classify(.success(plus))
            } catch {
                if isCurrent(binding), APIStatus.shared.epoch == epoch, PlusDelivery.routeUnavailable(error) {
                    token = .unavailable
                    loadedProducts = []
                    routeLocked.insert(key)
                }
                guard isCurrent(binding), APIStatus.shared.epoch == epoch, env.connectivity.isOnline,
                      error.urlErrorCode != .notConnectedToInternet,
                      let delay = policy.delay(before: attempt, after: error, random: { Double.random(in: $0) })
                else { return .classify(.failure(error)) }
                do {
                    try await env.clock.sleep(for: delay)
                } catch {
                    return .silent
                }
                attempt += 1
            }
        }
    }

    /// `sending`: the delivery a POST carries, taken into this account's ledger once an attempt passes its last check.
    private func withBoundRequest<Value>(_ binding: AccountBinding, epoch: Int, sending key: DeliveryKey? = nil,
                                         request: () async throws -> Value) async throws -> Value {
        try await env.auth.withBoundAccount(binding) {
            let check: @Sendable () async throws -> Void = { [self] in
                try await attemptLeaves(binding, epoch: epoch, sending: key)
            }
            return try await APIClient.$plusAttemptCheck.withValue(check) {
                try await request()
            }
        }
    }

    private func attemptLeaves(_ binding: AccountBinding, epoch: Int, sending key: DeliveryKey?) throws {
        try checkRequest(binding, epoch: epoch)
        if let key { attempted.insert(key) }
    }

    /// Also `plus.enabled`: no POST, token request or retry leaves once it's off. A request stopped here is silent (not
    /// attempted), so the sweep once it's on again sends it.
    private func checkRequest(_ binding: AccountBinding, epoch: Int) throws {
        try Task.checkCancellation()
        guard isCurrent(binding), usesStoreKit, APIStatus.shared.epoch == epoch else { throw CancellationError() }
    }

    private func fail(_ failure: PlusFailure, track: Bool = true) {
        currentActivity = .failed(failure)
        if track { tracks(.activationFailed(.init(failure))) }
    }
}

private extension Error {
    var urlErrorCode: URLError.Code? {
        if case .transport(let underlying)? = self as? APIError { return (underlying as? URLError)?.code }
        return (self as? URLError)?.code
    }
}
