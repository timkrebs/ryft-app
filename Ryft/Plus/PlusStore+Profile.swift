import Foundation

/// Profile's reads of the store (RFT-144 step 3): StoreKit's name for the subscription the account has. Only non-private
/// members: the products this store loaded.
extension PlusStore {
    /// StoreKit's `displayName` for `id` from the loaded products; nil when there is no product or it isn't loaded (the
    /// views then say "RYFT Plus", never a raw product ID).
    func displayName(forProduct id: String?) -> String? {
        Self.displayName(forProduct: id, in: products)
    }

    nonisolated static func displayName(forProduct id: String?, in products: [PlusProduct]) -> String? {
        guard let id else { return nil }
        return products.first { $0.id == id }?.displayName
    }
}
