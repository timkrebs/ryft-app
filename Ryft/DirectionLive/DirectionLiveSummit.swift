import Foundation

/// A read-only adapter for the existing Plus presentations. The Direction rollout is still
/// closed, independently of server flags. Reading a profile never creates a purchase model,
/// requests products, marks the introduction seen or starts a transaction.
@MainActor
struct DirectionLiveSummit {
    struct Catalog {
        let features: PlusIntroFeatures
        let configured: Set<String>
        let canPresent: Bool
    }

    struct Product: Equatable, Identifiable {
        let id: String
        let title: String
        let priceLine: String
        let busy: Bool
        let disabled: Bool
    }

    struct Snapshot {
        let features: [DirectionFeature]
        let products: [Product]
        let profileDetail: String?
        let canManage: Bool
        let canRestore: Bool
        let active: Bool
        let sandbox: Bool

        static let unavailable = Self(features: [], products: [], profileDetail: nil, canManage: false,
                                      canRestore: false, active: false, sandbox: false)

        /// Compare the full displayed row, not just its position or a previously chosen ID.
        func stillAvailable(_ selection: Product) -> Bool {
            !active && !selection.disabled && !selection.busy && products.contains(selection)
        }
    }

    let profile: DirectionLiveProfile
    private let isCurrent: () -> Bool

    init(profile: DirectionLiveProfile) {
        self.profile = profile
        let owner = AccountBinding(profile.env)
        isCurrent = { owner.account != nil && !owner.demo && profile.isCurrent(owner) }
    }

    /// Keep the gate closed alongside DirectionLiveRoot's Coming Soon presentation.
    var current: Snapshot { read(released: false) }

    /// Observe only the models belonging to this presentation. On a new login even the same
    /// account must reopen the screen. Missing models cannot produce example prices.
    func read(released: Bool, offer: PlusIntroductionModel? = nil, account: PlusProfileModel? = nil) -> Snapshot {
        guard released, isCurrent() else { return .unavailable }
        let intro = profile.screens.plusIntroduction
        let store = intro.store
        if let offer, offer.introduction !== intro { return .unavailable }
        if let account, account.store !== store { return .unavailable }
        let state = store.state
        guard PlusProfilePresentation.showsSlot(state: state, canPresentOffer: intro.canPresent,
                                               canRestore: store.usesStoreKit, isSignedIn: profile.model.isSignedIn,
                                               isDemo: profile.model.demoMode, plusEnabled: store.flagAllowsStoreKit)
        else { return .unavailable }
        let underlying = PlusState.derive(plus: profile.model.accountPlus, userKnown: true, activity: .idle, now: profile.env.clock.now())
        let status = account?.presentation ?? PlusProfilePresentation(.init(
            state: state, canRestore: store.usesStoreKit, canPresentOffer: intro.canPresent, underlying: underlying))
        let catalog = Catalog(features: intro.features, configured: Set(profile.env.flags.plusConfig?.productIds ?? []),
                              canPresent: intro.canPresent)
        return Self.project(state: state, underlying: underlying, profile: status, offer: offer?.presentation,
                            catalog: catalog, locale: profile.locale)
    }

    static func project(state: PlusState, underlying: PlusState? = nil, profile: PlusProfilePresentation,
                        offer: PlusIntroductionPresentation?, catalog: Catalog, locale: Locale) -> Snapshot {
        let copy = PlusCopy(locale: locale)
        let active: Bool
        if case .active = state { active = true } else { active = false }
        let available = catalog.features.included.filter { PlusIntroFeature.shippedInThisBuild.contains($0) }
        let visible = catalog.canPresent || active ? available.compactMap(feature) : []
        let products: [Product]
        if state == .none, catalog.canPresent, !visible.isEmpty, !profile.restoreBusy, let offer,
           case .rows(let rows) = offer.subscription {
            products = validRows(rows, configured: catalog.configured, copy: copy)
        } else {
            products = []
        }
        let detail = PlusProfilePresentation.slotDetail(state, underlying: underlying).map { copy.slotDetail($0) }
        return Snapshot(features: visible, products: products, profileDetail: detail,
                        canManage: profile.actions.contains(.manage),
                        canRestore: profile.actions.contains(.restore) && !profile.restoreBusy && offer?.restoreDisabled != true,
                        active: active, sandbox: profile.plan.isTestPurchase)
    }

    private static func validRows(_ rows: [PlusIntroductionPresentation.Row], configured: Set<String>, copy: PlusCopy) -> [Product] {
        let grouped = Dictionary(grouping: rows, by: \.id)
        return rows.compactMap { row in
            let product = row.product
            guard configured.contains(row.id), !row.id.isEmpty, grouped[row.id]?.count == 1,
                  let period = product.period, period.value > 0,
                  !product.displayPrice.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  let line = copy.priceLine(product) else { return nil }
            let name = product.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            let title = name.isEmpty || name == row.id ? DirectionUnwiredNotice.localized("ryft_plus", locale: copy.locale) : name
            return Product(id: row.id, title: title, priceLine: line, busy: row.busy, disabled: row.disabled)
        }
    }

    private static func feature(_ feature: PlusIntroFeature) -> DirectionFeature? {
        switch feature {
        case .photoMeals: .init(title: "meal_capture", detail: "log_a_meal_from_a_photo", icon: .camera)
        case .coachNote, .weeklyReview, .proposals, .ask: nil
        }
    }
}
