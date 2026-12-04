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

    // MARK: Profile (ui-spec B)

    static let endsInTwoWeeks: Date = Calendar.current.date(byAdding: .day, value: 14, to: .now) ?? .now
    /// When a stale Plus was last known active: three days ago.
    static let lastKnownActive: Date = Calendar.current.date(byAdding: .day, value: -3, to: .now) ?? .now

    static let ending = Plus(active: true, source: .appStore, product: yearly.id, expiresAt: endsInTwoWeeks, willRenew: false,
                             inGrace: false, environment: .production)
    static let grace = Plus(active: true, source: .appStore, product: monthly.id, expiresAt: renewsInAMonth, willRenew: true,
                            inGrace: true, environment: .production)
    static let grant = Plus(active: true, source: .grant, product: nil, expiresAt: renewsInAMonth, willRenew: false,
                            inGrace: false, environment: nil)
    static let stale = Plus(active: true, source: .appStore, product: monthly.id, expiresAt: lastKnownActive, willRenew: true,
                            inGrace: false, environment: .production)

    /// Every state of Profile → RYFT Plus the previews and the shots draw (ui-spec B3, D), by name: with `plus.enabled` on
    /// and the offer reachable (the designed shipped set), but "free-restore-only" and "flag-off-renews".
    static let profileStates: [(name: String, inputs: PlusProfilePresentation.Inputs)] = [
        ("free", .init(state: .none, canRestore: true, canPresentOffer: true)),
        // No paid benefit shipped (the offer can't open): the slot still leads here, to Restore.
        ("free-restore-only", .init(state: .none, canRestore: true)),
        ("renews", .init(state: .active(active), productName: monthly.displayName, canRestore: true)),
        ("ends", .init(state: .active(ending), productName: yearly.displayName, canRestore: true)),
        ("grace", .init(state: .active(grace), productName: monthly.displayName, canRestore: true)),
        ("sandbox", .init(state: .active(sandbox), productName: monthly.displayName, canRestore: true)),
        ("grant", .init(state: .active(grant), canRestore: true)),
        ("stale", .init(state: .stale(stale, asOf: lastKnownActive), canRestore: true)),
        ("activating", .init(state: .activating, canRestore: true)),
        ("pending", .init(state: .pending, canRestore: true)),
        ("failed-could-not-activate", .init(state: .failed(.couldNotActivate(requestID: "req_7f3a9c")), canRestore: true)),
        ("restore-nothing", .init(state: .none, canRestore: true, canPresentOffer: true, restoreFoundNothing: true)),
        ("restore-failed", .init(state: .failed(.storeUnavailable), canRestore: true)),
        // Restore failed over a Plus RYFT can't confirm: the failure first, then the stale plan "as of" its date.
        ("restore-failed-stale", .init(state: .failed(.storeUnavailable), productName: monthly.displayName, canRestore: true,
                                       underlying: .stale(stale, asOf: lastKnownActive))),
        // `plus.enabled` off over a cached subscriber: the status and Manage, no Restore.
        ("flag-off-renews", .init(state: .active(active), productName: monthly.displayName)),
    ]

    static func profileInputs(_ name: String) -> PlusProfilePresentation.Inputs {
        profileStates.first { $0.name == name }?.inputs ?? .init(state: .none, canRestore: true, canPresentOffer: true)
    }

    /// The slot's states on Profile's main page (B1), as the account's cached Plus gives them.
    static let slotStates: [(name: String, plus: Plus?)] = [
        ("free", nil), ("renews", active), ("ends", ending), ("grace", grace), ("stale", stale),
    ]
}
