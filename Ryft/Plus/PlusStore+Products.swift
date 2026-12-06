import Foundation

extension PlusStore {
    /// StoreKit's name for a product ID (`plus.product`), from the products loaded for this account; nil for none, or for a
    /// product not loaded. The caller says "RYFT Plus" then, never the raw ID.
    func displayName(forProduct id: String?) -> String? {
        Self.displayName(forProduct: id, in: products)
    }

    nonisolated static func displayName(forProduct id: String?, in products: [PlusProduct]) -> String? {
        guard let id else { return nil }
        return products.first { $0.id == id }?.displayName
    }
}
