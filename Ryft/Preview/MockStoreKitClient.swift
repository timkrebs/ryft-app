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
    private(set) var finished: [UInt64] = []
    private(set) var syncCount = 0
    private var offered: [PlusProduct] = []
    private var queued: [PlusTransaction] = []
    private var entitlements: [PlusTransaction] = []
    private var purchaseAnswers: [Result<PlusPurchaseResult, Error>] = []
    private let stream = AsyncStream<PlusTransaction>.makeStream()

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
        return stream.stream
    }

    func emit(_ transaction: PlusTransaction) {
        queued.append(transaction)
        stream.continuation.yield(transaction)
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

    func finish(_ transactionID: UInt64) async {
        record("finish")
        finished.append(transactionID)
        queued.removeAll { $0.id == transactionID }
    }
}
