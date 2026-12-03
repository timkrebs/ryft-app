import Foundation
import Observation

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
    @ObservationIgnored private var sent: Set<UInt64> = []
    @ObservationIgnored private var deliveries: [UInt64: Task<Void, Never>] = [:]
    @ObservationIgnored private var lastDelivery: UInt64?

    init(state: AppState) {
        env = state.env
        repository = state.repository
        scope = AccountBinding(state.env)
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
                await self.deliver(transaction, binding: self.currentBinding())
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
            await deliver(transaction, binding: binding)
        }
    }

    /// The introduction calls this when shown.
    func offerViewed() {
        guard offersPurchase else { return }
        env.analytics.track(.plus(.offerViewed))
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
            if isCurrent(binding), FailureKind.of(error) != .cancelled { fail(.storeUnavailable, track: false) }
        }
    }

    func purchase(_ productID: String) async {
        let binding = currentBinding()
        guard offersPurchase, env.flags.plusConfig?.productIds.contains(productID) == true, !operationInFlight else { return }
        operationInFlight = true
        defer { if isCurrent(binding) { operationInFlight = false } }
        cancelled = false
        currentActivity = .idle
        env.analytics.track(.plus(.purchaseStarted))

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
                await deliver(transaction, binding: binding)
            case .pending:
                currentActivity = .pending
                env.analytics.track(.plus(.pending))
            case .cancelled:
                currentActivity = .idle
                cancelled = true
                env.analytics.track(.plus(.cancelled))
            }
        } catch {
            if isCurrent(binding), FailureKind.of(error) != .cancelled { fail(.storeUnavailable) }
        }
    }

    func consumeCancellation() -> Bool {
        guard isCurrent(scope), cancelled else { return false }
        cancelled = false
        return true
    }

    func restore() async {
        let binding = currentBinding()
        guard eligible, !operationInFlight else { return }
        operationInFlight = true
        env.analytics.track(.plus(.restoreStarted))
        defer {
            if isCurrent(binding) {
                operationInFlight = false
                env.analytics.track(.plus(.restoreFinished))
            }
        }
        if !restored {
            do {
                try await env.storeKit.sync()
            } catch {
                if isCurrent(binding), FailureKind.of(error) != .cancelled { fail(.storeUnavailable, track: false) }
                return
            }
            guard isCurrent(binding) else { return }
            for transaction in await env.storeKit.currentEntitlements() {
                guard isCurrent(binding) else { return }
                await deliver(transaction, binding: binding, readBackIfNeeded: false)
            }
            guard isCurrent(binding) else { return }
            restored = true
        }
        env.reads.supersede(ReadKey(.me))
        try? await repository.refreshUser(mode: .latest, userInitiated: true)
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

    private func deliver(_ transaction: PlusTransaction, binding: AccountBinding, readBackIfNeeded: Bool = true) async {
        guard isCurrent(binding), transaction.verified, matches(transaction) else { return }
        if let delivery = deliveries[transaction.id] {
            await delivery.value
            return
        }
        guard !sent.contains(transaction.id) else { return }

        // Keep this account's writes in order. A new account can start while the old account's answer is outstanding.
        let previous = lastDelivery.flatMap { deliveries[$0] }
        let task = Task { [self] in
            defer {
                deliveries[transaction.id] = nil
                if lastDelivery == transaction.id { lastDelivery = nil }
            }
            if let previous { await previous.value }
            guard isCurrent(binding), matches(transaction) else { return }
            await post(transaction, binding: binding, readBackIfNeeded: readBackIfNeeded)
        }
        deliveries[transaction.id] = task
        lastDelivery = transaction.id
        await task.value
    }

    private func matches(_ transaction: PlusTransaction) -> Bool {
        guard let config = transactionConfig else { return false }
        return config.productIds.contains(transaction.productID)
            || (config.subscriptionGroupId != nil && config.subscriptionGroupId == transaction.subscriptionGroupID)
    }

    private func post(_ transaction: PlusTransaction, binding: AccountBinding, readBackIfNeeded: Bool) async {
        let change = repository.userChange()
        let epoch = APIStatus.shared.epoch
        let body = PlusTransactionPost(signedTransaction: transaction.signedTransaction,
                                       signedRenewalInfo: transaction.signedRenewalInfo)
        sent.insert(transaction.id)
        currentActivity = .activating
        let result = await submit(body, binding: binding, epoch: epoch)

        // Account changes discard presentation and cache writes. The server still decides whether StoreKit can finish.
        switch result {
        case .confirmed(let plus):
            let applies = isCurrent(binding) && repository.isCurrent(change) && APIStatus.shared.epoch == epoch
            let needsUser = applies && cachedUser == nil
            let ticket = applies ? repository.store(plus: plus, asOf: change) : nil
            await env.storeKit.finish(transaction.id)
            _ = await ticket?.committed()
            guard applies, isCurrent(binding), repository.isCurrent(change) else { return }
            if needsUser, readBackIfNeeded {
                _ = try? await repository.readUserBack(since: env.clock.now())
            }
            guard isCurrent(binding), repository.isCurrent(change) else { return }
            currentActivity = .idle
            if plus.active { env.analytics.track(.plus(.activated)) }
        case .finish(let failure):
            await env.storeKit.finish(transaction.id)
            if isCurrent(binding), repository.isCurrent(change) { fail(failure) }
        case .keep(let failure):
            if isCurrent(binding), repository.isCurrent(change) { fail(failure) }
        case .silent:
            if isCurrent(binding), repository.isCurrent(change) { currentActivity = .idle }
        }
    }

    private func submit(_ body: PlusTransactionPost, binding: AccountBinding, epoch: Int) async -> PlusDelivery {
        let background = APIClient.runsInBackground || inBackground
        let policy: RetryPolicy = background ? .background : .foreground
        var attempt = 1
        while true {
            do {
                try checkRequest(binding, epoch: epoch)
                let plus = try await APIClient.$runsInBackground.withValue(background) {
                    try await APIClient.$singleAttempt.withValue(true) {
                        try await withBoundRequest(binding, epoch: epoch) { try await env.liveAPI.postPlusTransaction(body) }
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

    private func withBoundRequest<Value>(_ binding: AccountBinding, epoch: Int,
                                         request: () async throws -> Value) async throws -> Value {
        try await env.auth.withBoundAccount(binding) {
            let check: @Sendable () async throws -> Void = { [self] in try await checkRequest(binding, epoch: epoch) }
            return try await APIClient.$plusAttemptCheck.withValue(check) {
                try await request()
            }
        }
    }

    private func checkRequest(_ binding: AccountBinding, epoch: Int) throws {
        try Task.checkCancellation()
        guard isCurrent(binding), APIStatus.shared.epoch == epoch else { throw CancellationError() }
    }

    private func fail(_ failure: PlusFailure, track: Bool = true) {
        currentActivity = .failed(failure)
        if track { env.analytics.track(.plus(.activationFailed(.init(failure)))) }
    }
}

private extension Error {
    var urlErrorCode: URLError.Code? {
        if case .transport(let underlying)? = self as? APIError { return (underlying as? URLError)?.code }
        return (self as? URLError)?.code
    }
}
