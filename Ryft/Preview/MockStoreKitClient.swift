import Foundation
import os

actor MockStoreKitClient: StoreKitClient {
    struct Purchase: Equatable, Sendable {
        let productID: String
        let appAccountToken: UUID
    }

    /// Every `StoreKitClient` call in order (`updates()` included), by name: tests that expect none read it.
    nonisolated var calls: [String] { log.withLock { $0 } }
    private nonisolated let log = OSAllocatedUnfairLock<[String]>(initialState: [])
    private nonisolated func record(_ name: String) { log.withLock { $0.append(name) } }

    private(set) var purchases: [Purchase] = []
    /// The IDs finished, in order, and the versions they were finished as.
    private(set) var finished: [UInt64] = []
    private(set) var finishedVersions: [PlusTransactionVersion] = []
    private(set) var syncCount = 0
    private var offered: [PlusProduct] = []
    private var queued: [PlusTransaction] = []
    private var entitlements: [PlusTransaction] = []
    private var purchaseAnswers: [Result<PlusPurchaseResult, Error>] = []

    private struct Subscribers {
        var next = 0
        var live: [Int: AsyncStream<PlusTransaction>.Continuation] = [:]
        var terminated = 0
    }

    /// Each `updates()` is its own subscription, as `Transaction.updates` is: `emit` reaches the live ones.
    private nonisolated let subscribers = OSAllocatedUnfairLock(initialState: Subscribers())
    /// `updates()` subscriptions not yet terminated, and the ones whose stream terminated (the listener cancelled).
    nonisolated var liveSubscriptions: Int { subscribers.withLock { $0.live.count } }
    nonisolated var terminatedSubscriptions: Int { subscribers.withLock { $0.terminated } }

    func setProducts(_ products: [PlusProduct]) { offered = products }
    func setUnfinished(_ transactions: [PlusTransaction]) { queued = transactions }
    func setCurrentEntitlements(_ transactions: [PlusTransaction]) { entitlements = transactions }
    func enqueuePurchase(_ answer: Result<PlusPurchaseResult, Error>) { purchaseAnswers.append(answer) }
    /// What the next `sync()` throws (the sign-in sheet cancelled, the store unreachable); nil succeeds.
    func setSyncError(_ error: Error?) { syncError = error }
    private var syncError: Error?
    /// What `products(for:)` throws (the App Store unreachable); nil answers with the products set.
    func setProductsError(_ error: Error?) { productsError = error }
    private var productsError: Error?

    func products(for ids: [String]) async throws -> [PlusProduct] {
        record("products")
        if let productsError { throw productsError }
        return ids.compactMap { id in offered.first { $0.id == id } }
    }

    func purchase(_ productID: String, appAccountToken: UUID) async throws -> PlusPurchaseResult {
        record("purchase")
        purchases.append(Purchase(productID: productID, appAccountToken: appAccountToken))
        let result = try purchaseAnswers.isEmpty ? .cancelled : purchaseAnswers.removeFirst().get()
        // An owned subscription bought again answers with the same transaction.
        if case .success(let transaction) = result, !queued.contains(transaction) { queued.append(transaction) }
        return result
    }

    nonisolated func updates() -> AsyncStream<PlusTransaction> {
        record("updates")
        let (stream, continuation) = AsyncStream<PlusTransaction>.makeStream()
        let id = subscribers.withLock {
            $0.next += 1
            $0.live[$0.next] = continuation
            return $0.next
        }
        continuation.onTermination = { [subscribers] _ in
            subscribers.withLock {
                $0.live[id] = nil
                $0.terminated += 1
            }
        }
        return stream
    }

    /// A newer version of a queued ID (a revocation) replaces it, as `Transaction.unfinished` brings the latest.
    func emit(_ transaction: PlusTransaction) {
        queued.removeAll { $0.id == transaction.id }
        queued.append(transaction)
        for continuation in subscribers.withLock({ Array($0.live.values) }) { continuation.yield(transaction) }
    }

    func unfinished() async -> [PlusTransaction] {
        record("unfinished")
        return queued
    }

    func currentEntitlements() async -> [PlusTransaction] {
        record("currentEntitlements")
        return entitlements
    }

    func sync() async throws {
        record("sync")
        syncCount += 1
        if let syncError { throw syncError }
    }

    /// As `LiveStoreKitClient`: StoreKit finishes per ID, so once a newer version of it is queued (a revocation), an older
    /// version's finish does nothing.
    func finish(_ version: PlusTransactionVersion) async {
        record("finish")
        if let latest = queued.last(where: { $0.id == version.id }), latest.version != version { return }
        finished.append(version.id)
        finishedVersions.append(version)
        queued.removeAll { $0.id == version.id }
    }
}
