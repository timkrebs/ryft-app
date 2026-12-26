import Foundation
import SwiftUI

@MainActor
enum DirectionWeekCheckout {
    /// Until a planning service and its access mapping are both released, no existing Plus key is a substitute.
    static func releasedFeature(_ action: WeekIntent.Action) -> PlusFeature? {
        switch action {
        case .generate, .review, .alternative, .adapt: nil
        }
    }

    static func bind(_ store: PlusStore, current: @escaping () -> Bool) -> WeekCheckout {
        WeekCheckout(permission: { action in
            guard current(), let feature = releasedFeature(action) else { return .unavailable }
            let access = store.access(feature)
            if access == .notOffered { return .unavailable }
            if access == .usable { return .usable }
            switch store.state {
            case .pending, .activating: return .pending
            case .unknown, .stale: return .checking
            case .failed, .active: return .failed
            case .none: return store.offersPurchase ? .needsPlus : .unavailable
            }
        }, rates: {
            guard current(), store.offersPurchase else { return [] }
            return store.products.compactMap { product -> WeekRate? in
                guard let period = product.period, period.value == 1, period.unit == .month || period.unit == .year,
                      !product.displayPrice.isEmpty else { return nil }
                return WeekRate(id: product.id, price: product.displayPrice, annual: period.unit == .year)
            }.sorted { $0.annual && !$1.annual }
        }, load: {
            guard current() else { return }
            store.offerViewed()
            await store.loadProducts()
        }, verify: {
            guard current() else { return }
            await store.revalidateIfStale()
        }, purchase: { id in
            guard current(), store.offersPurchase else { return .failed }
            await store.purchase(id)
            guard current() else { return .failed }
            return store.consumeCancellation() ? .cancelled : .updated
        }, restore: {
            guard current() else { return .failed }
            switch await store.restore() {
            case .found: return .updated
            case .nothingFound: return .nothing
            case .failed: return .failed
            case .cancelled: return .cancelled
            }
        }, legalLink: { title, privacy in
            AnyView(Link(title, destination: privacy ? LegalPage.privacy.url : LegalPage.terms.url).frame(minHeight: 44))
        })
    }
}
