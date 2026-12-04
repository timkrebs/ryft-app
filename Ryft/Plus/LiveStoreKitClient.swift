import Foundation
import StoreKit

actor LiveStoreKitClient: StoreKitClient {
    private var loadedProducts: [String: Product] = [:]
    private var transactions = LatestTransactions<Transaction>()

    func products(for ids: [String]) async throws -> [PlusProduct] {
        let products = try await Product.products(for: ids)
        let byID = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0) })
        loadedProducts.merge(byID) { _, latest in latest }
        return ids.compactMap { byID[$0] }.map {
            PlusProduct(id: $0.id, displayName: $0.displayName, displayPrice: $0.displayPrice,
                        period: $0.subscription.flatMap { PlusPeriod($0.subscriptionPeriod) })
        }
    }

    func purchase(_ productID: String, appAccountToken: UUID) async throws -> PlusPurchaseResult {
        var product = loadedProducts[productID]
        if product == nil {
            _ = try await products(for: [productID])
            product = loadedProducts[productID]
        }
        guard let product else { throw StoreUnavailable() }
        switch try await product.purchase(options: [.appAccountToken(appAccountToken)]) {
        case .success(let result): return .success(await mapped(result))
        case .pending: return .pending
        case .userCancelled: return .cancelled
        @unknown default: throw StoreUnavailable()
        }
    }

    nonisolated func updates() -> AsyncStream<PlusTransaction> {
        AsyncStream { continuation in
            let listener = Task {
                for await result in Transaction.updates {
                    guard !Task.isCancelled else { break }
                    continuation.yield(await self.mapped(result))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in listener.cancel() }
        }
    }

    func unfinished() async -> [PlusTransaction] {
        var result: [PlusTransaction] = []
        for await transaction in Transaction.unfinished { result.append(await mapped(transaction)) }
        return result
    }

    func currentEntitlements() async -> [PlusTransaction] {
        var result: [PlusTransaction] = []
        for await transaction in Transaction.currentEntitlements { result.append(await mapped(transaction)) }
        return result
    }

    func sync() async throws { try await AppStore.sync() }

    func finish(_ version: PlusTransactionVersion) async {
        guard let transaction = transactions.take(version) else { return }
        await transaction.finish()
    }

    private func mapped(_ result: VerificationResult<Transaction>) async -> PlusTransaction {
        let transaction = result.unsafePayloadValue
        let verified: Bool
        let renewal: String?
        switch result {
        case .verified:
            verified = true
            transactions.read(transaction, as: PlusTransactionVersion(id: transaction.id,
                                                                      revocationDate: transaction.revocationDate))
            renewal = await transaction.subscriptionStatus?.renewalInfo.jwsRepresentation
        case .unverified:
            verified = false
            renewal = nil
        }
        return PlusTransaction(id: transaction.id, productID: transaction.productID,
                               subscriptionGroupID: transaction.subscriptionGroupID, verified: verified,
                               signedTransaction: result.jwsRepresentation, signedRenewalInfo: renewal,
                               appAccountToken: transaction.appAccountToken, revocationDate: transaction.revocationDate)
    }

    private struct StoreUnavailable: Error {}
}

private extension PlusPeriod {
    init?(_ period: Product.SubscriptionPeriod) {
        let unit: Unit
        switch period.unit {
        case .day: unit = .day
        case .week: unit = .week
        case .month: unit = .month
        case .year: unit = .year
        @unknown default: return nil
        }
        self.init(value: period.value, unit: unit)
    }
}
