import Foundation

/// What the Plus introduction shows for the store's state and the sheet's own progress (ui-spec A7–A11). Pure: the view
/// draws it, the tests check it, nothing here talks to StoreKit.
struct PlusIntroductionPresentation: Equatable {
    /// The App Store prices for this sheet.
    enum LoadPhase: Equatable, Sendable {
        case loading, loaded, couldNotLoad
    }

    /// The outline panel that takes the product rows' place (A9).
    enum Panel: Equatable, Sendable {
        case pending, activating
    }

    /// One product row (A4).
    struct Row: Equatable, Identifiable, Sendable {
        let product: PlusProduct
        /// This row's purchase is waiting on the system: `Confirming…`.
        let busy: Bool
        /// Another purchase or a restore is in flight.
        let disabled: Bool

        var id: String { product.id }
    }

    /// The Subscription section under its heading.
    enum Subscription: Equatable, Sendable {
        /// Outline placeholders while the prices load (A8): as many as the config's product IDs, one to three.
        case placeholders(count: Int, stillLoading: Bool)
        case rows([Row])
        /// StoreKit threw or the phone is offline: a notice with Try again.
        case couldNotLoad
        /// Loaded, but nothing with a period to offer: a notice, no button.
        case nothingToOffer
        case panel(Panel)
        /// A failure hides the rows: a second tap would buy again (A10).
        case hidden
    }

    /// What the failure notice offers (A10).
    enum NoticeAction: Equatable, Sendable {
        case none, details(requestID: String), restore, tryAgain
    }

    struct Notice: Equatable, Sendable {
        let failure: PlusFailure
        let isTestPurchase: Bool
        let action: NoticeAction
        /// Only where the user has something to fix; otherwise neutral. Never coral, never an alert.
        let needsAttention: Bool
    }

    /// The control under the rows (A5): Not now at the purchase rows' weight, or Done where nothing is being declined.
    enum Bottom: Equatable, Sendable {
        case notNow(disabled: Bool)
        case done
        case donePrimary
    }

    enum Mode: Equatable, Sendable {
        case offer
        /// A11: only from a fresh `plus.active` (the store's `.active`), never from StoreKit alone.
        case active(Plus)
    }

    struct Inputs: Equatable, Sendable {
        var state: PlusState
        var products: [PlusProduct] = []
        /// `productIds.count` of the config: the placeholders' count.
        var expectedProducts = 2
        var load: LoadPhase = .loading
        var stillLoading = false
        var busyProductID: String?
        var restoring = false
        var restoreFoundNothing = false
        /// A failure the user cleared here with Try again (`storeUnavailable`); the store keeps it until its next action.
        var clearedFailure: PlusFailure?
        /// The transaction behind `unlinked` came from a test environment. Step 1 doesn't say so yet: always false today.
        var isTestPurchase = false
    }

    let mode: Mode
    let subscription: Subscription
    let notice: Notice?
    let bottom: Bottom
    /// The Close circle: off while a purchase waits on the system (the swipe-down is left alone).
    let closeDisabled: Bool
    /// The auto-renew disclosure, with the purchase controls (or their placeholders).
    let showsDisclosure: Bool
    let restoreBusy: Bool
    let restoreDisabled: Bool
    /// "Nothing to restore for this Apple Account."
    let restoreFoundNothing: Bool

    init(_ inputs: Inputs) {
        let busy = inputs.busyProductID != nil
        if case .active(let plus) = inputs.state {
            mode = .active(plus)
            subscription = .hidden
            notice = nil
            bottom = .donePrimary
            closeDisabled = false
            showsDisclosure = false
            restoreBusy = false
            restoreDisabled = true
            restoreFoundNothing = false
            return
        }
        mode = .offer
        restoreBusy = inputs.restoring
        restoreDisabled = busy || inputs.restoring
        switch inputs.state {
        case .pending:
            subscription = .panel(.pending)
            notice = nil
            bottom = .done
        case .activating:
            subscription = .panel(.activating)
            notice = nil
            bottom = .done
        case .failed(let failure) where failure != inputs.clearedFailure
            && !(failure == .storeUnavailable && inputs.load == .couldNotLoad):
            let notice = Self.notice(failure, isTestPurchase: inputs.isTestPurchase)
            self.notice = notice
            if Self.showsRows(failure, isTestPurchase: inputs.isTestPurchase) {
                subscription = Self.offer(inputs)
                bottom = .notNow(disabled: busy)
            } else {
                subscription = .hidden
                bottom = .done
            }
        default:
            // `.none`, `.unknown`, `.stale` (it reads as `.none` here: Profile shows it), a cleared failure, and a load
            // failure that the "couldn't be loaded" notice already says.
            subscription = Self.offer(inputs)
            notice = nil
            bottom = .notNow(disabled: busy)
        }
        if case .rows(let rows) = subscription {
            closeDisabled = rows.contains(where: \.busy)
        } else {
            closeDisabled = false
        }
        switch subscription {
        case .rows, .placeholders: showsDisclosure = true
        default: showsDisclosure = false
        }
        restoreFoundNothing = inputs.restoreFoundNothing
    }

    /// Products without a period are not offered: the period is part of the disclosure (A4).
    static func offerable(_ products: [PlusProduct]) -> [PlusProduct] {
        products.filter { $0.period != nil }
    }

    private static func offer(_ inputs: Inputs) -> Subscription {
        switch inputs.load {
        case .loading:
            return .placeholders(count: min(max(inputs.expectedProducts, 1), 3), stillLoading: inputs.stillLoading)
        case .couldNotLoad:
            return .couldNotLoad
        case .loaded:
            let products = offerable(inputs.products)
            guard !products.isEmpty else { return .nothingToOffer }
            let busy = inputs.busyProductID
            return .rows(products.map { product in
                Row(product: product, busy: product.id == busy,
                    disabled: (busy != nil && product.id != busy) || inputs.restoring)
            })
        }
    }

    /// A10's "Rows" column: shown only where nothing was bought.
    static func showsRows(_ failure: PlusFailure, isTestPurchase: Bool) -> Bool {
        switch failure {
        case .storeUnavailable: return true
        case .unlinked: return isTestPurchase
        case .couldNotActivate, .notConfirmed, .otherAccount, .unavailable, .unverified: return false
        }
    }

    static func notice(_ failure: PlusFailure, isTestPurchase: Bool) -> Notice {
        switch failure {
        case .couldNotActivate(let requestID):
            return Notice(failure: failure, isTestPurchase: false, action: requestID.map { .details(requestID: $0) } ?? .none,
                          needsAttention: false)
        case .notConfirmed:
            return Notice(failure: failure, isTestPurchase: false, action: .restore, needsAttention: true)
        case .otherAccount:
            return Notice(failure: failure, isTestPurchase: false, action: .none, needsAttention: true)
        case .unlinked:
            return Notice(failure: failure, isTestPurchase: isTestPurchase, action: .none, needsAttention: isTestPurchase)
        case .unavailable:
            return Notice(failure: failure, isTestPurchase: false, action: .none, needsAttention: false)
        case .storeUnavailable:
            return Notice(failure: failure, isTestPurchase: false, action: .tryAgain, needsAttention: false)
        case .unverified:
            return Notice(failure: failure, isTestPurchase: false, action: .restore, needsAttention: true)
        }
    }
}
