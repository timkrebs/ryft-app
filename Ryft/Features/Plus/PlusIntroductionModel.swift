import Foundation
import Observation

/// One open Plus introduction (ui-spec A): loads the prices, runs a purchase or a restore through `PlusStore`, and keeps what
/// only this sheet knows (the prices' progress, the row waiting on the system, the restore's result). The store owns the
/// state; the sheet reads it through `presentation`.
@MainActor
@Observable
final class PlusIntroductionModel {
    /// A8: after this long a caption says the prices are still loading. It never turns into an error by itself.
    static let stillLoadingAfter: Duration = .seconds(6)

    let introduction: PlusIntroduction
    private let clock: AppClock
    private let isOnline: @MainActor () -> Bool

    private(set) var load: PlusIntroductionPresentation.LoadPhase = .loading
    private(set) var stillLoading = false
    private(set) var busyProductID: String?
    private(set) var restoring = false
    private(set) var restoreFoundNothing = false
    /// The last restore found Plus (`activatedByRestore`).
    private(set) var restoredPlus = false
    private(set) var clearedFailure: PlusFailure?
    @ObservationIgnored private var viewed = false
    @ObservationIgnored private var loads = 0

    private var store: PlusStore { introduction.store }

    init(introduction: PlusIntroduction, clock: AppClock, isOnline: @escaping @MainActor () -> Bool) {
        self.introduction = introduction
        self.clock = clock
        self.isOnline = isOnline
    }

    convenience init(introduction: PlusIntroduction, env: AppEnvironment) {
        self.init(introduction: introduction, clock: env.clock) { [weak env] in env?.connectivity.isOnline ?? true }
    }

    var presentation: PlusIntroductionPresentation {
        PlusIntroductionPresentation(.init(
            state: store.state, products: store.products, expectedProducts: introduction.expectedProducts, load: load,
            stillLoading: stillLoading, busyProductID: busyProductID, restoring: restoring,
            restoreFoundNothing: restoreFoundNothing, clearedFailure: clearedFailure))
    }

    var features: PlusIntroFeatures { introduction.features }

    /// The sheet appeared: the offer counts as viewed once (analytics, a token), and the prices load.
    func appear() async {
        if !viewed {
            viewed = true
            store.offerViewed()
        }
        await loadProducts()
    }

    /// Loads (or reloads) the prices. Prices already in the store show at once and are refreshed quietly.
    func loadProducts() async {
        loads += 1
        let attempt = loads
        load = store.products.isEmpty ? .loading : .loaded
        stillLoading = false
        let caption = Task { [clock] in
            try await clock.sleep(for: Self.stillLoadingAfter)
            guard attempt == loads, load == .loading else { return }
            stillLoading = true
        }
        await store.loadProducts()
        caption.cancel()
        guard attempt == loads else { return }
        stillLoading = false
        if !store.products.isEmpty {
            load = .loaded
            // A reload that worked answers an earlier "App Store isn't available".
            if store.state == .failed(.storeUnavailable) { clearedFailure = .storeUnavailable }
        } else if store.state == .failed(.storeUnavailable) || !isOnline() {
            load = .couldNotLoad
        } else {
            // StoreKit answered with nothing to offer (or the purchase surface is off for this account).
            load = .loaded
        }
    }

    /// "Try again" under "Prices couldn't be loaded".
    func retryLoad() async {
        await loadProducts()
    }

    /// "Try again" in the App Store failure notice: the notice goes, the rows come back (A10).
    func clearStoreFailure() async {
        clearedFailure = .storeUnavailable
        if store.products.isEmpty { await loadProducts() }
    }

    /// A product row: Apple's confirmation follows; the row says `Confirming…` until the store answers. A cancel is the
    /// offer again, with no message (A7).
    func purchase(_ productID: String) async {
        guard busyProductID == nil, !restoring else { return }
        clearedFailure = nil
        restoreFoundNothing = false
        restoredPlus = false
        busyProductID = productID
        await store.purchase(productID)
        busyProductID = nil
        _ = store.consumeCancellation()
        if case .active = store.state { introduction.markSeen() }
    }

    /// Restore purchases, by the store's outcome: Plus when it found it, a calm line when there is nothing, the failure's
    /// notice (the store's state) when it failed, and nothing at all when the Apple Account sheet was dismissed.
    func restore() async {
        guard !restoring, busyProductID == nil else { return }
        restoring = true
        restoreFoundNothing = false
        restoredPlus = false
        clearedFailure = nil
        let outcome = await store.restore()
        restoredPlus = outcome == .found
        restoreFoundNothing = outcome == .nothingFound
        restoring = false
        if outcome == .found { introduction.markSeen() }
    }

    /// Plus turned on through Restore (it may turn on while the restore still runs): VoiceOver says "RYFT Plus restored."
    /// rather than "RYFT Plus is on." (A13).
    var activatedByRestore: Bool { restoring || restoredPlus }
}
