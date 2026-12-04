import Foundation
import Observation
import StoreKit

@MainActor
@Observable
final class PlusStore {
    private enum TokenState: Equatable {
        case unknown, known(UUID), unavailable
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
    @ObservationIgnored private var inBackground = false
    @ObservationIgnored private var operationInFlight = false
    @ObservationIgnored private var restored = false
    /// Transactions whose POST left this launch (an attempt passed its last check). One whose every answer was silent
    /// (a gate, App Attest, a cancellation) is taken out again, so a later sweep sends it.
    @ObservationIgnored private var sent: Set<UInt64> = []
    /// The last failure per transaction this launch. StoreKit answers a second purchase of an owned subscription with
    /// the same transaction, which isn't sent again: the purchase shows this instead.
    @ObservationIgnored private var failures: [UInt64: PlusFailure] = [:]
    @ObservationIgnored private var deliveries: [UInt64: Task<Void, Never>] = [:]
    @ObservationIgnored private var lastDelivery: UInt64?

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

    var offersPurchase: Bool {
        eligible && flagsAreCurrent && env.flags.isOn(.plusEnabled) && env.flags.newest(.plusEnabled)
            && env.flags.plusConfig?.productIds.isEmpty == false
            && (!scope.isCurrent(in: env) || token != .unavailable)
    }

    var warnsBeforeDeletion: Bool {
        guard eligible, let plus = cachedUser?.plus else { return false }
        return plus.source == .appStore && plus.willRenew
    }

    func access(_ feature: PlusFeature) -> PlusAccess {
        guard eligible, flagsAreCurrent else { return .notOffered }
        return PlusAccess.resolve(feature, flagOn: env.flags.isOn(feature.flag), config: env.flags.plusConfig,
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

    func start(launchedInBackground: Bool = false) {
        guard listener == nil else { return }
        inBackground = launchedInBackground
        let updates = env.storeKit.updates()
        listener = Task { [weak self] in
            for await transaction in updates {
                guard let self, !Task.isCancelled else { break }
                await self.deliver(transaction, binding: self.currentBinding(), userInitiated: self.userWaits)
            }
        }
        watchedConfig = transactionConfig
        watchedBinding = AccountBinding(env)
        configWatch = ObservationWatch(read: { [weak self] in
            guard let self else { return }
            _ = self.transactionConfig
            _ = AccountBinding(self.env)
        }, changed: { [weak self] in
            guard let self else { return }
            let previous = self.watchedConfig
            let config = self.transactionConfig
            let binding = self.currentBinding()
            let changedAccount = self.watchedBinding != binding
            self.watchedConfig = config
            self.watchedBinding = binding
            if (changedAccount || previous?.productIds != config?.productIds
                || previous?.subscriptionGroupId != config?.subscriptionGroupId),
               config?.productIds.isEmpty == false || config?.subscriptionGroupId != nil {
                Task { [weak self] in await self?.sweepUnfinished() }
            }
        })
        Task { [weak self] in await self?.sweepUnfinished() }
    }

    func sweepUnfinished() async {
        let binding = currentBinding()
        guard eligible, transactionConfig != nil else { return }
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

    /// Restore purchases: syncs with the App Store once per launch, delivers what the Apple Account owns, reads Plus back.
    @discardableResult
    func restore() async -> PlusRestoreOutcome {
        let binding = currentBinding()
        guard eligible, !operationInFlight else { return .cancelled }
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
        let entitlements: [PlusTransaction]
        if !restored {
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
            entitlements = await env.storeKit.currentEntitlements()
            for transaction in entitlements {
                guard isCurrent(binding) else { return .cancelled }
                await deliver(transaction, binding: binding, userInitiated: true, readBackIfNeeded: false)
            }
            guard isCurrent(binding) else { return .cancelled }
            restored = true
        } else {
            entitlements = await env.storeKit.currentEntitlements()
        }
        env.reads.supersede(ReadKey(.me))
        try? await repository.refreshUser(mode: .latest, userInitiated: true)
        guard isCurrent(binding) else { return .cancelled }
        if case .active = state { return .found }
        // What the App Store holds failed this launch (now, or on an earlier Restore): that failure, shown again.
        if let failed = entitlements.first(where: { failures[$0.id] != nil }), let failure = failures[failed.id] {
            showOutcome(of: failed.id)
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
        restored = false
        lastDelivery = nil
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
    /// failure and its analytics. Without, only the cache and StoreKit change.
    private func deliver(_ transaction: PlusTransaction, binding: AccountBinding, userInitiated: Bool,
                         readBackIfNeeded: Bool = true) async {
        guard isCurrent(binding), transaction.verified, matches(transaction) else { return }
        if let delivery = deliveries[transaction.id] {
            if userInitiated { currentActivity = .activating }
            await delivery.value
            if userInitiated, isCurrent(binding) { showOutcome(of: transaction.id) }
            return
        }
        guard !sent.contains(transaction.id) else {
            if userInitiated { showOutcome(of: transaction.id) }
            return
        }

        // Keep this account's writes in order. A new account can start while the old account's answer is outstanding.
        let previous = lastDelivery.flatMap { deliveries[$0] }
        let task = Task { [self] in
            defer {
                deliveries[transaction.id] = nil
                if lastDelivery == transaction.id { lastDelivery = nil }
            }
            if let previous { await previous.value }
            guard isCurrent(binding), matches(transaction) else { return }
            await post(transaction, binding: binding, userInitiated: userInitiated, readBackIfNeeded: readBackIfNeeded)
        }
        deliveries[transaction.id] = task
        lastDelivery = transaction.id
        await task.value
    }

    /// A delivery this launch already decided (sent once, or joined in flight): its last failure again, else nothing more
    /// to wait for.
    private func showOutcome(of id: UInt64) {
        if let failure = failures[id] {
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

    private func post(_ transaction: PlusTransaction, binding: AccountBinding, userInitiated: Bool,
                      readBackIfNeeded: Bool) async {
        let change = repository.userChange()
        let epoch = APIStatus.shared.epoch
        let body = PlusTransactionPost(signedTransaction: transaction.signedTransaction,
                                       signedRenewalInfo: transaction.signedRenewalInfo)
        // A renewal of a Plus already active is no activation.
        let wasActive = cachedUser?.plus?.isFreshAndActive(at: env.clock.now()) == true
        if userInitiated { currentActivity = .activating }
        let result = await submit(body, transactionID: transaction.id, binding: binding, epoch: epoch)

        // Account changes discard presentation and cache writes. The server still decides whether StoreKit can finish.
        let shows = { [self] in userInitiated && isCurrent(binding) && repository.isCurrent(change) }
        switch result {
        case .confirmed(let plus):
            failures[transaction.id] = nil
            let applies = isCurrent(binding) && repository.isCurrent(change) && APIStatus.shared.epoch == epoch
            let needsUser = applies && cachedUser == nil
            let ticket = applies ? repository.store(plus: plus, asOf: change) : nil
            await env.storeKit.finish(transaction.id)
            _ = await ticket?.committed()
            guard applies, isCurrent(binding), repository.isCurrent(change) else { return }
            if needsUser, readBackIfNeeded {
                _ = try? await repository.readUserBack(since: env.clock.now())
            }
            guard shows() else { return }
            currentActivity = .idle
            if plus.active, !wasActive { tracks(.activated) }
        case .finish(let failure):
            failures[transaction.id] = failure
            await env.storeKit.finish(transaction.id)
            if shows() { fail(failure) }
        case .keep(let failure):
            failures[transaction.id] = failure
            if shows() { fail(failure) }
        case .silent:
            // Nothing was decided (a gate, App Attest, a cancellation): a later sweep may send it again.
            sent.remove(transaction.id)
            failures[transaction.id] = nil
            if shows() { currentActivity = .idle }
        }
    }

    private func submit(_ body: PlusTransactionPost, transactionID: UInt64, binding: AccountBinding,
                        epoch: Int) async -> PlusDelivery {
        let background = APIClient.runsInBackground || inBackground
        let policy: RetryPolicy = background ? .background : .foreground
        var attempt = 1
        while true {
            do {
                try checkRequest(binding, epoch: epoch)
                let plus = try await APIClient.$runsInBackground.withValue(background) {
                    try await APIClient.$singleAttempt.withValue(true) {
                        try await withBoundRequest(binding, epoch: epoch, sending: transactionID) {
                            try await env.liveAPI.postPlusTransaction(body)
                        }
                    }
                }
                return .classify(.success(plus))
            } catch {
                if isCurrent(binding), APIStatus.shared.epoch == epoch, PlusDelivery.routeUnavailable(error) {
                    token = .unavailable
                    loadedProducts = []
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

    /// `sending`: the transaction a POST carries, taken into this launch's ledger once an attempt passes its last check.
    private func withBoundRequest<Value>(_ binding: AccountBinding, epoch: Int, sending transactionID: UInt64? = nil,
                                         request: () async throws -> Value) async throws -> Value {
        try await env.auth.withBoundAccount(binding) {
            let check: @Sendable () async throws -> Void = { [self] in
                try await attemptLeaves(binding, epoch: epoch, sending: transactionID)
            }
            return try await APIClient.$plusAttemptCheck.withValue(check) {
                try await request()
            }
        }
    }

    private func attemptLeaves(_ binding: AccountBinding, epoch: Int, sending transactionID: UInt64?) throws {
        try checkRequest(binding, epoch: epoch)
        if let transactionID { sent.insert(transactionID) }
    }

    private func checkRequest(_ binding: AccountBinding, epoch: Int) throws {
        try Task.checkCancellation()
        guard isCurrent(binding), APIStatus.shared.epoch == epoch else { throw CancellationError() }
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
