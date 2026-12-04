import Foundation
import Observation

/// Profile → RYFT Plus (ui-spec B2–B4): runs Restore and Check again through `PlusStore`, and keeps what only this page knows
/// (Restore's progress and result, StoreKit's name for the account's product). The store owns the state; the page reads it
/// through `presentation`.
@MainActor
@Observable
final class PlusProfileModel {
    let store: PlusStore
    private let storeKit: StoreKitClient

    private(set) var restoring = false
    private(set) var restoreFoundNothing = false
    /// StoreKit's name for `plus.product` when the store hasn't loaded its products (Plus bought on another device, or with
    /// `plus.enabled` off): asked once, quietly; nil keeps "RYFT Plus".
    private(set) var fetchedName: (id: String, name: String)?

    init(store: PlusStore, storeKit: StoreKitClient) {
        self.store = store
        self.storeKit = storeKit
    }

    /// The account's App Store product, when it has one.
    private var productID: String? {
        switch store.state {
        case .active(let plus), .stale(let plus, _):
            return plus.source == .appStore ? plus.product : nil
        default:
            return nil
        }
    }

    var productName: String? {
        if let name = store.displayName(forProduct: productID) { return name }
        guard let fetchedName, fetchedName.id == productID else { return nil }
        return fetchedName.name
    }

    var presentation: PlusProfilePresentation {
        PlusProfilePresentation(.init(state: store.state, productName: productName, offersPurchase: store.offersPurchase,
                                      restoring: restoring, restoreFoundNothing: restoreFoundNothing))
    }

    /// The page appeared: StoreKit's name for the account's product, if the store doesn't have it. A read only: nothing in
    /// the store changes, and a failure leaves "RYFT Plus".
    func appear() async {
        guard let id = productID, store.displayName(forProduct: id) == nil, fetchedName?.id != id else { return }
        guard let product = try? await storeKit.products(for: [id]).first, product.id == id else { return }
        fetchedName = (id, product.displayName)
    }

    /// Restore purchases: Plus when the store finds it (true: the page announces "RYFT Plus restored."), a calm line when
    /// there is nothing, the failure's notice otherwise.
    @discardableResult
    func restore() async -> Bool {
        guard !restoring else { return false }
        let before = store.state
        restoring = true
        restoreFoundNothing = false
        await store.restore()
        restoring = false
        switch store.state {
        case .active:
            if case .active = before { return false }
            return true
        case .failed where store.state != before:
            return false
        default:
            restoreFoundNothing = true
            return false
        }
    }

    /// Check again, in the stale notice.
    func checkAgain() async {
        await store.revalidateIfStale()
    }
}
