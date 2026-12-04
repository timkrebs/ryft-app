import Foundation

/// The plan summary (ui-spec A11, B2): the subscription's name, when it renews or ends, and a test purchase marked as one.
/// The introduction's active view and Profile's Plus page draw it with `PlusPlanCard`.
struct PlusPlanSummary: Equatable, Sendable {
    enum Name: Equatable, Sendable {
        /// StoreKit's `displayName` for `plus.product`.
        case product(String)
        /// "RYFT Plus": a grant, or a product StoreKit hasn't named (never a raw product ID).
        case ryftPlus
        /// "Not active": no Plus.
        case notActive
    }

    enum Term: Equatable, Sendable {
        case renews(Date), ends(Date)
    }

    let name: Name
    let term: Term?
    let isTestPurchase: Bool

    static let notActive = PlusPlanSummary(name: .notActive, term: nil, isTestPurchase: false)

    init(name: Name, term: Term?, isTestPurchase: Bool) {
        self.name = name
        self.term = term
        self.isTestPurchase = isTestPurchase
    }

    /// `showsTerm` false where a date would read as current (grace, stale).
    init(plus: Plus, productName: String?, showsTerm: Bool = true) {
        name = plus.source == .grant ? .ryftPlus : productName.map(Name.product) ?? .ryftPlus
        term = showsTerm ? PlusProfilePresentation.term(plus) : nil
        isTestPurchase = plus.environment == .sandbox
    }
}

/// What Profile shows of RYFT Plus (ui-spec B): whether the slot shows and its detail line, the Plus page's notice, plan card,
/// footers and actions, and the Account page's deletion note. Pure: the views draw it, the tests check it.
struct PlusProfilePresentation: Equatable, Sendable {
    // MARK: the slot (B1)

    /// The slot's detail line under "RYFT Plus".
    enum SlotDetail: Equatable, Sendable {
        case renews(Date), ends(Date), paymentNeedsAttention, notConfirmed(asOf: Date), activating, pending, notActiveYet
    }

    /// The slot between the identity row and "You": signed in, not Demo data, and either the account has Plus (or a
    /// purchase in flight, or its failure), whatever `plus.enabled` says, so its plan and Manage stay reachable, or it has
    /// none and either the offer may open (`PlusIntroduction.canPresent`: `plus.enabled`, something to buy, and a paid
    /// benefit shipped in this build) or Restore may run (`PlusStore.usesStoreKit`): a returning subscriber whose
    /// `/v1/me` reads inactive has no other way to Restore. The slot always opens the Plus page, never the offer.
    static func showsSlot(state: PlusState, canPresentOffer: Bool, canRestore: Bool, isSignedIn: Bool,
                          isDemo: Bool) -> Bool {
        guard isSignedIn, !isDemo else { return false }
        switch state {
        case .active, .stale, .activating, .pending, .failed: return true
        case .none: return canPresentOffer || canRestore
        case .unknown: return false
        }
    }

    /// B1's table. None for a free user and for a grant without an end. A failure over a stale Plus (`underlying`, as the
    /// page's) keeps the stale line: the failure doesn't make the Plus "not active yet".
    static func slotDetail(_ state: PlusState, underlying: PlusState? = nil) -> SlotDetail? {
        if case .failed = state, case .stale(_, let asOf)? = underlying { return .notConfirmed(asOf: asOf) }
        switch state {
        case .active(let plus):
            if plus.inGrace, plus.source != .grant { return .paymentNeedsAttention }
            switch term(plus) {
            case .renews(let date): return .renews(date)
            case .ends(let date): return .ends(date)
            case nil: return nil
            }
        case .stale(_, let asOf): return .notConfirmed(asOf: asOf)
        case .activating: return .activating
        case .pending: return .pending
        case .failed: return .notActiveYet
        case .none, .unknown: return nil
        }
    }

    /// Renews on `expires_at` when `will_renew`, else ends then; a grant only ends. None without `expires_at`.
    static func term(_ plus: Plus) -> PlusPlanSummary.Term? {
        guard let date = plus.expiresAt else { return nil }
        return plus.willRenew && plus.source != .grant ? .renews(date) : .ends(date)
    }

    // MARK: the Account page (B5)

    /// "Deleting your account doesn't cancel an App Store subscription." under the card with Delete account: while
    /// `plus.enabled` is on (an Apple Account may hold a subscription this account doesn't show), when the account has an App
    /// Store Plus, and with Demo data on: Delete account still deletes the signed-in account there, whose Plus this iPhone
    /// can't read while the demo's person is shown (`PlusStore` reads nothing in Demo data).
    static func showsDeletionNote(plusEnabled: Bool, state: PlusState, isDemo: Bool) -> Bool {
        if plusEnabled || isDemo { return true }
        switch state {
        case .active(let plus), .stale(let plus, _): return plus.source == .appStore
        default: return false
        }
    }

    /// What the delete confirmation adds about an App Store subscription (B5).
    enum DeletionWarning: Equatable, Sendable {
        /// Nothing: RYFT confirms an App Store Plus that won't renew, so the alert is as it was.
        case none
        /// RYFT confirms an App Store Plus that renews: "Your RYFT Plus subscription … Cancel it in the App Store first.",
        /// and Manage subscription.
        case renews
        /// RYFT confirms no App Store Plus, yet Apple may bill one it doesn't show (a purchase whose linking failed, one
        /// made while `plus.enabled` was off, or Demo data hiding the account's Plus): the general sentence ("Deleting your
        /// account doesn't cancel an App Store subscription."), and Manage subscription. Never claims a subscription.
        case unknown

        /// The alert's Manage subscription button, listed above Delete account.
        var offersManage: Bool { self != .none }
    }

    /// From the account's cached server `plus` (nil in Demo data or without one), never from `plus.enabled`: only a
    /// confirmed App Store Plus (active and current, `.active`) says whether it renews; a stale one that renews keeps the
    /// renewal sentence (the server's last word). Anything else (no Plus, inactive, a grant, a stale one that won't renew,
    /// Demo data) gets the general sentence.
    static func deletionWarning(plus: Plus?, now: Date, isDemo: Bool) -> DeletionWarning {
        guard !isDemo else { return .unknown }
        switch PlusState.derive(plus: plus, userKnown: true, activity: .idle, now: now) {
        case .active(let plus) where plus.source == .appStore:
            return plus.willRenew ? .renews : .none
        case .stale(let plus, _) where plus.source == .appStore && plus.willRenew:
            return .renews
        default:
            return .unknown
        }
    }

    // MARK: the page (B2–B4)

    enum Notice: Equatable, Sendable {
        /// Billing grace: "Payment needs attention. Plus stays on while Apple tries again." (attention)
        case grace
        /// RYFT can't confirm Plus: its last known end, and Check again.
        case stale(asOf: Date)
        /// The introduction's panels (A9).
        case activating, pending
        /// The introduction's failure notice (A10); on this page its Restore and Try again are the actions card's Restore.
        case failure(PlusIntroductionPresentation.Notice)
    }

    enum Action: Hashable, Sendable {
        case manage, seeWhatPlusAdds, restore, reportProblem
    }

    enum Footer: Equatable, Sendable {
        /// "Plus stays on until then and won't renew unless you subscribe again."
        case endsWithoutRenewal
        /// "Test purchases aren't charged."
        case testPurchase
        /// "Plus is included with your account."
        case grant
    }

    struct Inputs: Equatable, Sendable {
        var state: PlusState
        /// StoreKit's name for `plus.product` (`PlusStore.displayName(forProduct:)`), nil when not loaded.
        var productName: String?
        /// `PlusStore.usesStoreKit` (`plus.enabled` on, newest, for this account): Restore purchases shows only then, with
        /// or without something to buy. Off, the page is the server's status and Manage alone.
        var canRestore = false
        /// `PlusIntroduction.canPresent`: "See what Plus adds" shows only when the offer may open.
        var canPresentOffer = false
        /// The account's cached Plus as it reads without the store's activity (`PlusState.derive` with `.idle`): a failure
        /// (a failed Restore) takes the state's place, but a stale Plus under it still shows its plan and date.
        var underlying: PlusState?
        var restoring = false
        var restoreFoundNothing = false
    }

    /// Top to bottom: the state's notice, and under a failure the stale Plus it would otherwise hide.
    let notices: [Notice]
    let plan: PlusPlanSummary
    let planFooters: [Footer]
    let actions: [Action]
    let restoreBusy: Bool
    /// "Nothing to restore for this Apple Account." under the actions card.
    let restoreFoundNothing: Bool

    init(_ inputs: Inputs) {
        var notices: [Notice] = []
        var plan = PlusPlanSummary.notActive
        var footers: [Footer] = []
        var actions: [Action] = []
        // Restore touches StoreKit: only while `plus.enabled` lets the store use it.
        let restore: [Action] = inputs.canRestore ? [.restore] : []
        switch inputs.state {
        case .active(let plus) where plus.source == .grant:
            plan = PlusPlanSummary(plus: plus, productName: nil)
            footers = [.grant]
        case .active(let plus):
            let grace = plus.inGrace
            if grace { notices = [.grace] }
            plan = PlusPlanSummary(plus: plus, productName: inputs.productName, showsTerm: !grace)
            if !grace, case .ends? = plan.term { footers.append(.endsWithoutRenewal) }
            if plan.isTestPurchase { footers.append(.testPurchase) }
            actions = (plus.source == .appStore ? [.manage] : []) + restore
        case .stale(let plus, let asOf):
            (notices, plan, footers, actions) = Self.stale(plus, asOf: asOf, productName: inputs.productName, restore: restore)
        case .activating:
            notices = [.activating]
        case .pending:
            notices = [.pending]
            actions = restore
        case .failed(let failure):
            let notice = Notice.failure(PlusIntroductionPresentation.notice(failure, isTestPurchase: false))
            let reports: [Action] = switch failure {
            case .couldNotActivate, .unlinked: [.reportProblem]
            default: []
            }
            if case .stale(let plus, let asOf)? = inputs.underlying {
                // A failed Restore over a stale Plus: the failure, then the plan RYFT last confirmed with its date.
                (notices, plan, footers, actions) = Self.stale(plus, asOf: asOf, productName: inputs.productName,
                                                               restore: restore)
                notices.insert(notice, at: 0)
                actions += reports
            } else {
                notices = [notice]
                actions = restore + reports
            }
        case .none, .unknown:
            actions = (inputs.canPresentOffer ? [.seeWhatPlusAdds] : []) + restore
        }
        self.notices = notices
        self.plan = plan
        planFooters = footers
        self.actions = actions
        restoreBusy = inputs.restoring
        restoreFoundNothing = inputs.restoreFoundNothing && actions.contains(.restore)
    }

    /// A stale Plus: the notice with its date and Check again; the plan without a date (it would read as current); Manage
    /// for an App Store one and Restore (when offered) unless it was granted.
    private static func stale(_ plus: Plus, asOf: Date, productName: String?, restore: [Action])
        -> (notices: [Notice], plan: PlusPlanSummary, footers: [Footer], actions: [Action]) {
        let plan = PlusPlanSummary(plus: plus, productName: productName, showsTerm: false)
        let actions: [Action] = plus.source == .grant ? [] : (plus.source == .appStore ? [.manage] : []) + restore
        return ([.stale(asOf: asOf)], plan, plan.isTestPurchase ? [.testPurchase] : [], actions)
    }
}
