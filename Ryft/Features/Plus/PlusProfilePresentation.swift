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
    /// none and there is something to buy (`offersPurchase`, which means `plus.enabled` is on).
    static func showsSlot(state: PlusState, offersPurchase: Bool, isSignedIn: Bool, isDemo: Bool) -> Bool {
        guard isSignedIn, !isDemo else { return false }
        switch state {
        case .active, .stale, .activating, .pending, .failed: return true
        case .none: return offersPurchase
        case .unknown: return false
        }
    }

    /// B1's table. None for a free user and for a grant without an end.
    static func slotDetail(_ state: PlusState) -> SlotDetail? {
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
    /// `plus.enabled` is on (an Apple Account may hold a subscription this account doesn't show), or the account has an App
    /// Store Plus.
    static func showsDeletionNote(plusEnabled: Bool, state: PlusState) -> Bool {
        if plusEnabled { return true }
        switch state {
        case .active(let plus), .stale(let plus, _): return plus.source == .appStore
        default: return false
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
        var offersPurchase = false
        var restoring = false
        var restoreFoundNothing = false
    }

    let notice: Notice?
    let plan: PlusPlanSummary
    let planFooters: [Footer]
    let actions: [Action]
    let restoreBusy: Bool
    /// "Nothing to restore for this Apple Account." under the actions card.
    let restoreFoundNothing: Bool

    init(_ inputs: Inputs) {
        var notice: Notice?
        var plan = PlusPlanSummary.notActive
        var footers: [Footer] = []
        var actions: [Action] = []
        switch inputs.state {
        case .active(let plus) where plus.source == .grant:
            plan = PlusPlanSummary(plus: plus, productName: nil)
            footers = [.grant]
        case .active(let plus):
            let grace = plus.inGrace
            notice = grace ? .grace : nil
            plan = PlusPlanSummary(plus: plus, productName: inputs.productName, showsTerm: !grace)
            if !grace, case .ends? = plan.term { footers.append(.endsWithoutRenewal) }
            if plan.isTestPurchase { footers.append(.testPurchase) }
            actions = (plus.source == .appStore ? [.manage] : []) + [.restore]
        case .stale(let plus, let asOf):
            notice = .stale(asOf: asOf)
            // No date: it would read as current.
            plan = PlusPlanSummary(plus: plus, productName: inputs.productName, showsTerm: false)
            if plan.isTestPurchase { footers.append(.testPurchase) }
            actions = plus.source == .grant ? [] : (plus.source == .appStore ? [.manage] : []) + [.restore]
        case .activating:
            notice = .activating
        case .pending:
            notice = .pending
            actions = [.restore]
        case .failed(let failure):
            notice = .failure(PlusIntroductionPresentation.notice(failure, isTestPurchase: false))
            actions = [.restore]
            switch failure {
            case .couldNotActivate, .unlinked: actions.append(.reportProblem)
            default: break
            }
        case .none, .unknown:
            actions = (inputs.offersPurchase ? [.seeWhatPlusAdds] : []) + [.restore]
        }
        self.notice = notice
        self.plan = plan
        planFooters = footers
        self.actions = actions
        restoreBusy = inputs.restoring
        restoreFoundNothing = inputs.restoreFoundNothing && actions.contains(.restore)
    }
}
