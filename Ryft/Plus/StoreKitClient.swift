import Foundation

protocol StoreKitClient: Sendable {
    func products(for ids: [String]) async throws -> [PlusProduct]
    func purchase(_ productID: String, appAccountToken: UUID) async throws -> PlusPurchaseResult
    func updates() -> AsyncStream<PlusTransaction>
    func unfinished() async -> [PlusTransaction]
    func currentEntitlements() async -> [PlusTransaction]
    func sync() async throws
    func finish(_ transactionID: UInt64) async
}

struct PlusTransaction: Sendable, Equatable {
    let id: UInt64
    let productID: String
    let subscriptionGroupID: String?
    let verified: Bool
    let signedTransaction: String
    let signedRenewalInfo: String?
    let appAccountToken: UUID?
    let revocationDate: Date?
}

struct PlusProduct: Sendable, Equatable, Identifiable {
    let id: String
    let displayName: String
    let displayPrice: String
    let period: PlusPeriod?
}

struct PlusPeriod: Sendable, Equatable {
    enum Unit: Sendable { case day, week, month, year }

    let value: Int
    let unit: Unit
}

enum PlusPurchaseResult: Sendable, Equatable {
    case success(PlusTransaction), pending, cancelled
}
