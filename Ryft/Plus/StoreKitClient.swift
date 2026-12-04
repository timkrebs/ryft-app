import Foundation

protocol StoreKitClient: Sendable {
    func products(for ids: [String]) async throws -> [PlusProduct]
    func purchase(_ productID: String, appAccountToken: UUID) async throws -> PlusPurchaseResult
    func updates() -> AsyncStream<PlusTransaction>
    func unfinished() async -> [PlusTransaction]
    func currentEntitlements() async -> [PlusTransaction]
    func sync() async throws
    /// Finishes `version`'s transaction, only while it's the newest version read for its ID: StoreKit finishes per ID,
    /// so an older version's finish would acknowledge a newer one (a revocation) before the platform decided it.
    func finish(_ version: PlusTransactionVersion) async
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

    var version: PlusTransactionVersion { PlusTransactionVersion(id: id, revocationDate: revocationDate) }
}

/// One version of a transaction: a revocation keeps the ID.
struct PlusTransactionVersion: Hashable, Sendable {
    let id: UInt64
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
