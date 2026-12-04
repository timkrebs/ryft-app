import Foundation

/// RYFT Plus mock data for previews and shots: StoreKit's products as `MockStoreKitClient` serves them, the platform's `Plus`
/// per state, the config's features. Nothing here reaches StoreKit or a server.
enum MockPlus {
    static let monthly = PlusProduct(id: "dev.timkrebs.ryft.plus.monthly", displayName: "RYFT Plus Monthly",
                                     displayPrice: "$4.99", period: PlusPeriod(value: 1, unit: .month))
    static let yearly = PlusProduct(id: "dev.timkrebs.ryft.plus.yearly", displayName: "RYFT Plus Yearly",
                                    displayPrice: "$39.99", period: PlusPeriod(value: 1, unit: .year))
    static let products = [monthly, yearly]

    /// `PlusStore.displayName(forProduct:)` over these products, for the plan summary in previews.
    static func displayName(forProduct id: String?) -> String? {
        products.first { $0.id == id }?.displayName
    }

    /// The config of `GET /v1/config` → `plus` (the API.md example).
    static let config = PlusConfig(productIds: products.map(\.id), subscriptionGroupId: "21480001",
                                   features: ["coach.note": true, "coach.weekly_review": true, "coach.proposals": true,
                                              "coach.ask": true, "nutrition.photo": true])

    /// The designed state's shipped set (ui-spec A3): previews and shots show the note and the weekly review "Included now".
    /// Production ships what `PlusIntroFeature.shippedInThisBuild` says.
    static let shipped: Set<PlusIntroFeature> = [.coachNote, .weeklyReview]

    /// The designed split, with `shipped` and the coach on: the note and the weekly review; proposals, Ask and photo meals
    /// later.
    static let features = PlusIntroFeatures.resolve(config: config, shipped: shipped) { _ in .needsPlus }

    static let renewsInAMonth: Date = Calendar.current.date(byAdding: .month, value: 1, to: .now) ?? .now

    static let active = Plus(active: true, source: .appStore, product: monthly.id, expiresAt: renewsInAMonth, willRenew: true,
                             inGrace: false, environment: .production)

    static let sandbox = Plus(active: true, source: .appStore, product: monthly.id, expiresAt: renewsInAMonth, willRenew: true,
                              inGrace: false, environment: .sandbox)

    /// Every state of the introduction the previews and the shots draw (ui-spec D), by name.
    static let introductionStates: [(name: String, inputs: PlusIntroductionPresentation.Inputs)] = [
        ("offer", .init(state: .none, products: products, load: .loaded)),
        ("one-product", .init(state: .none, products: [monthly], expectedProducts: 1, load: .loaded)),
        ("loading", .init(state: .none, load: .loading)),
        ("still-loading", .init(state: .none, load: .loading, stillLoading: true)),
        ("could-not-load", .init(state: .failed(.storeUnavailable), load: .couldNotLoad)),
        ("nothing-to-offer", .init(state: .none, load: .loaded)),
        ("confirming", .init(state: .none, products: products, load: .loaded, busyProductID: monthly.id)),
        ("pending", .init(state: .pending, products: products, load: .loaded)),
        ("activating", .init(state: .activating, products: products, load: .loaded)),
        ("failed-could-not-activate", .init(state: .failed(.couldNotActivate(requestID: "req_7f3a9c")), products: products,
                                            load: .loaded)),
        ("failed-not-confirmed", .init(state: .failed(.notConfirmed), products: products, load: .loaded)),
        ("failed-other-account", .init(state: .failed(.otherAccount), products: products, load: .loaded)),
        ("failed-unlinked", .init(state: .failed(.unlinked), products: products, load: .loaded)),
        ("failed-unlinked-test", .init(state: .failed(.unlinked), products: products, load: .loaded, isTestPurchase: true)),
        ("failed-unavailable", .init(state: .failed(.unavailable), products: products, load: .loaded)),
        ("failed-store-unavailable", .init(state: .failed(.storeUnavailable), products: products, load: .loaded)),
        ("failed-unverified", .init(state: .failed(.unverified), products: products, load: .loaded)),
        ("restore-nothing", .init(state: .none, products: products, load: .loaded, restoreFoundNothing: true)),
        ("active", .init(state: .active(active), products: products, load: .loaded)),
        ("active-sandbox", .init(state: .active(sandbox), products: products, load: .loaded)),
    ]

    static func introductionInputs(_ name: String) -> PlusIntroductionPresentation.Inputs {
        introductionStates.first { $0.name == name }?.inputs ?? .init(state: .none, products: products, load: .loaded)
    }
}
