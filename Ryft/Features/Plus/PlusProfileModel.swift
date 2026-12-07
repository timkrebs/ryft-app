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
    /// The offer's gate (`PlusIntroduction.canPresent`; nil: never offered): "See what Plus adds" shows only when it opens.
    private let introduction: PlusIntroduction?
    /// The account's cached Plus (`ProfileViewModel.accountPlus`; nil in Demo data) and the clock: what the state reads as
    /// without the store's activity, so a failure doesn't hide a stale Plus.
    private let cachedPlus: @MainActor () -> Plus?
    private let now: @MainActor () -> Date

    private(set) var restoring = false
    private(set) var restoreFoundNothing = false
    /// StoreKit's name for `plus.product` when the store hasn't loaded its products (Plus bought on another device): asked
    /// once, quietly, and only while `plus.enabled` lets the store use StoreKit; nil keeps "RYFT Plus".
    private(set) var fetchedName: (id: String, name: String)?

    init(store: PlusStore, storeKit: StoreKitClient, introduction: PlusIntroduction? = nil,
         cachedPlus: @escaping @MainActor () -> Plus? = { nil }, now: @escaping @MainActor () -> Date = { Date() }) {
        self.store = store
        self.storeKit = storeKit
        self.introduction = introduction
        self.cachedPlus = cachedPlus
        self.now = now
    }

    /// The cached Plus without the store's activity (`.none` when there is none).
    private var underlying: PlusState {
        PlusState.derive(plus: cachedPlus(), userKnown: true, activity: .idle, now: now())
    }

    /// The account's App Store product, when it has one (also under a failure).
    private var productID: String? {
        let state = store.state
        switch state.isFailed ? underlying : state {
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
        let state = store.state
        return PlusProfilePresentation(.init(state: state, productName: productName, canRestore: store.usesStoreKit,
                                             canPresentOffer: introduction?.canPresent ?? false,
                                             underlying: state.isFailed ? underlying : nil, restoring: restoring,
                                             restoreFoundNothing: restoreFoundNothing))
    }

    /// The page appeared: StoreKit's name for the account's product, if the store doesn't have it. A read only: nothing in
    /// the store changes, and a failure leaves "RYFT Plus". With `plus.enabled` off (`usesStoreKit` false) nothing asks
    /// StoreKit: "RYFT Plus" stays.
    func appear() async {
        guard store.usesStoreKit, let id = productID, store.displayName(forProduct: id) == nil, fetchedName?.id != id
        else { return }
        guard let product = try? await storeKit.products(for: [id]).first, product.id == id else { return }
        fetchedName = (id, product.displayName)
    }

    /// Restore purchases, by its outcome: found (the page announces "RYFT Plus restored."), nothing found (a calm line under
    /// the card), failed (the state's notice says it), cancelled (nothing at all).
    @discardableResult
    func restore() async -> PlusRestoreOutcome {
        guard !restoring else { return .cancelled }
        restoring = true
        restoreFoundNothing = false
        let outcome = await store.restore()
        restoring = false
        restoreFoundNothing = outcome == .nothingFound
        return outcome
    }

    /// Check again, in the stale notice.
    func checkAgain() async {
        await store.revalidateIfStale()
    }
}

private extension PlusState {
    var isFailed: Bool {
        if case .failed = self { return true }
        return false
    }
}
