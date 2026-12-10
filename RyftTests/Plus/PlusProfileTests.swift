import Foundation
import StoreKit
import Testing
@testable import Ryft

/// RFT-144 step 3: RYFT Plus on Profile (ui-spec B): when the slot shows and its detail line, what the Plus page shows per
/// state, the Account page's deletion note and the delete alert's extra paragraph.
@MainActor
struct PlusProfileTests {
    typealias Presentation = PlusProfilePresentation

    nonisolated private static let date = Date(timeIntervalSince1970: 1_798_000_000)

    private static func plus(source: PlusSource? = .appStore, expiresAt: Date? = date, willRenew: Bool = true,
                             inGrace: Bool = false, environment: PlusEnvironment? = .production) -> Plus {
        Plus(active: true, source: source, product: MockPlus.monthly.id, expiresAt: expiresAt, willRenew: willRenew,
             inGrace: inGrace, environment: environment)
    }

    /// The slot as Profile decides it: the store's state, and for a free user the introduction's `canPresent` and the
    /// store's `usesStoreKit` (Restore).
    private static func showsSlot(_ rig: PlusRig, shipped: Set<PlusIntroFeature> = PlusIntroFeature.shippedInThisBuild,
                                  isDemo: Bool = false) -> Bool {
        let intro = PlusIntroduction(env: rig.env, store: rig.store, shipped: shipped)
        return Presentation.showsSlot(state: rig.store.state, canPresentOffer: intro.canPresent,
                                      canRestore: rig.store.usesStoreKit, isSignedIn: true, isDemo: isDemo, plusEnabled: rig.store.flagAllowsStoreKit)
    }

    /// The Plus page's presentation as Profile builds it, with the introduction's gate.
    private static func page(_ rig: PlusRig, shipped: Set<PlusIntroFeature> = PlusIntroFeature.shippedInThisBuild)
        -> Presentation {
        PlusProfileModel(store: rig.store, storeKit: MockStoreKitClient(),
                         introduction: PlusIntroduction(env: rig.env, store: rig.store, shipped: shipped)).presentation
    }

    // MARK: the slot's visibility (B1)

    @Test func slotIsHiddenWithTheFlagOffAndNoPlus() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        #expect(rig.store.state == .none)
        #expect(!Self.showsSlot(rig, shipped: MockPlus.shipped))
    }

    @Test func slotIsHiddenWithTheFlagOffEvenWhenTheAccountHasPlus() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        rig.seed(rig.active)
        #expect(!rig.store.offersPurchase)
        #expect(!Self.showsSlot(rig))
        // An older cached subscription also stays hidden.
        let stale = Self.plus(expiresAt: Date(timeIntervalSince1970: 1))
        #expect(!Presentation.showsSlot(state: .stale(stale, asOf: Date(timeIntervalSince1970: 1)), canPresentOffer: false,
                                       canRestore: false, isSignedIn: true, isDemo: false, plusEnabled: false))
    }

    @Test func slotShowsForAFreeUserWhenTheOfferCanOpen() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        #expect(rig.store.state == .none)
        #expect(Self.showsSlot(rig, shipped: MockPlus.shipped))
    }

    @Test func slotIsHiddenInDemoSignedOutAndBeforeTheAccountIsKnown() throws {
        let demo = try PlusRig(kit: MockStoreKitClient(), demo: true)
        #expect(!Self.showsSlot(demo, shipped: MockPlus.shipped, isDemo: true))
        let active = PlusState.active(Self.plus())
        #expect(!Presentation.showsSlot(state: active, canPresentOffer: true, canRestore: true, isSignedIn: true, isDemo: true, plusEnabled: true))
        #expect(!Presentation.showsSlot(state: active, canPresentOffer: true, canRestore: true, isSignedIn: false,
                                        isDemo: false, plusEnabled: true))
        #expect(!Presentation.showsSlot(state: .unknown, canPresentOffer: true, canRestore: true, isSignedIn: true,
                                        isDemo: false, plusEnabled: true))
        for state in [PlusState.activating, .pending, .failed(.unavailable)] {
            #expect(Presentation.showsSlot(state: state, canPresentOffer: false, canRestore: false, isSignedIn: true,
                                           isDemo: false, plusEnabled: true))
        }
    }

    @Test func theSlotIsACardOfItsOwnAndChangesNoGroup() {
        var facts = ProfileRowFacts(journalLive: true)
        #expect(!facts.showsPlus)
        let groups = ProfileRows.groups(facts)
        facts.showsPlus = true
        #expect(ProfileRows.groups(facts) == groups)
    }

    // MARK: the slot's detail line (B1)

    @Test func slotDetailPerState() {
        let d = Self.date
        #expect(Presentation.slotDetail(.none) == nil)
        #expect(Presentation.slotDetail(.unknown) == nil)
        #expect(Presentation.slotDetail(.active(Self.plus())) == .renews(d))
        #expect(Presentation.slotDetail(.active(Self.plus(willRenew: false))) == .ends(d))
        // Grace says so instead of a date.
        #expect(Presentation.slotDetail(.active(Self.plus(inGrace: true))) == .paymentNeedsAttention)
        #expect(Presentation.slotDetail(.stale(Self.plus(), asOf: d)) == .notConfirmed(asOf: d))
        #expect(Presentation.slotDetail(.activating) == .activating)
        #expect(Presentation.slotDetail(.pending) == .pending)
        #expect(Presentation.slotDetail(.failed(.notConfirmed)) == .notActiveYet)
        // A grant: no line without an end, "Ends on" with one.
        #expect(Presentation.slotDetail(.active(Self.plus(source: .grant, expiresAt: nil, willRenew: false))) == nil)
        #expect(Presentation.slotDetail(.active(Self.plus(source: .grant, willRenew: true))) == .ends(d))
        // A failure over a stale Plus keeps the stale line.
        #expect(Presentation.slotDetail(.failed(.storeUnavailable), underlying: .stale(Self.plus(), asOf: d))
            == .notConfirmed(asOf: d))
        #expect(Presentation.slotDetail(.failed(.storeUnavailable), underlying: PlusState.none) == .notActiveYet)
    }

    @Test func slotDetailWordsCarryTheLocalesDate() {
        let en = Locale(identifier: "en_US")
        let copy = PlusCopy(locale: en)
        let d = Self.date
        let shown = copy.shownDate(d)
        #expect(copy.slotDetail(.renews(d)) == "Renews on \(shown)")
        #expect(copy.slotDetail(.ends(d)) == "Ends on \(shown)")
        #expect(copy.slotDetail(.renews(d), spoken: true) == "Renews on \(Fmt.spokenDate(d, locale: en))")
        #expect(copy.slotDetail(.notConfirmed(asOf: d)) == "Not confirmed · as of \(shown)")
        #expect(copy.slotDetail(.paymentNeedsAttention) == "Payment needs attention")
        #expect(copy.slotDetail(.activating) == "Activating Plus…")
        #expect(copy.slotDetail(.pending) == "Waiting for approval")
        #expect(copy.slotDetail(.notActiveYet) == "Not active yet")
    }

    @Test func aShownDateNeverBreaksInside() {
        for id in ["en_US", "de_DE"] {
            let locale = Locale(identifier: id)
            let shown = PlusCopy(locale: locale).shownDate(Self.date)
            #expect(!shown.contains(" "))
            #expect(shown.replacingOccurrences(of: "\u{00A0}", with: " ") == Fmt.date(Self.date, locale: locale))
        }
    }

    // MARK: the page (B2–B4)

    @Test func freeUserCanSeeWhatPlusAddsAndRestore() {
        let p = Presentation(.init(state: .none, canRestore: true, canPresentOffer: true))
        #expect(p.notices.isEmpty)
        #expect(p.plan == .notActive)
        #expect(p.actions == [.seeWhatPlusAdds, .restore])
        // StoreKit in use but no offer that may open: Restore only. `plus.enabled` off: nothing.
        #expect(Presentation(.init(state: .none, canRestore: true)).actions == [.restore])
        #expect(Presentation(.init(state: .none, canRestore: false)).actions.isEmpty)
    }

    @Test func activeRenewsOrEndsWithManageAndRestore() {
        let renews = Presentation(.init(state: .active(Self.plus()), productName: "RYFT Plus Monthly", canRestore: true))
        #expect(renews.notices.isEmpty)
        #expect(renews.plan == PlusPlanSummary(name: .product("RYFT Plus Monthly"), term: .renews(Self.date), isTestPurchase: false))
        #expect(renews.planFooters.isEmpty)
        #expect(renews.actions == [.manage, .restore])

        let ends = Presentation(.init(state: .active(Self.plus(willRenew: false)), productName: "RYFT Plus Monthly",
                                      canRestore: true))
        #expect(ends.plan.term == .ends(Self.date))
        #expect(ends.planFooters == [.endsWithoutRenewal])
        #expect(ends.actions == [.manage, .restore])
    }

    @Test func aProductStoreKitHasntNamedReadsRYFTPlus() {
        #expect(Presentation(.init(state: .active(Self.plus()))).plan.name == .ryftPlus)
        #expect(PlusStore.displayName(forProduct: MockPlus.yearly.id, in: MockPlus.products) == "RYFT Plus Yearly")
        #expect(PlusStore.displayName(forProduct: "other", in: MockPlus.products) == nil)
        #expect(PlusStore.displayName(forProduct: nil, in: MockPlus.products) == nil)
    }

    @Test func graceAsksForAttentionWithoutADate() {
        let p = Presentation(.init(state: .active(Self.plus(inGrace: true)), productName: "RYFT Plus Monthly",
                                   canRestore: true))
        #expect(p.notices == [.grace])
        #expect(p.plan.term == nil)
        #expect(p.planFooters.isEmpty)
        #expect(p.actions == [.manage, .restore])
    }

    @Test func aTestPurchaseIsMarkedAndSaysItIsntCharged() {
        let p = Presentation(.init(state: .active(Self.plus(environment: .sandbox))))
        #expect(p.plan.isTestPurchase)
        #expect(p.planFooters == [.testPurchase])
        let ends = Presentation(.init(state: .active(Self.plus(willRenew: false, environment: .sandbox))))
        #expect(ends.planFooters == [.endsWithoutRenewal, .testPurchase])
    }

    @Test func aGrantIsRYFTPlusWithNothingToManageOrRestore() {
        let p = Presentation(.init(state: .active(Self.plus(source: .grant, willRenew: false)), productName: "RYFT Plus Monthly"))
        #expect(p.plan == PlusPlanSummary(name: .ryftPlus, term: .ends(Self.date), isTestPurchase: false))
        #expect(p.planFooters == [.grant])
        #expect(p.actions.isEmpty)
        #expect(!Presentation(.init(state: .active(Self.plus(source: .grant)), restoreFoundNothing: true)).restoreFoundNothing)
    }

    @Test func staleShowsItsDateInTheNoticeAndNoneInThePlan() {
        let asOf = Date(timeIntervalSince1970: 1_790_000_000)
        let p = Presentation(.init(state: .stale(Self.plus(expiresAt: asOf), asOf: asOf), productName: "RYFT Plus Monthly",
                                   canRestore: true))
        #expect(p.notices == [.stale(asOf: asOf)])
        #expect(p.plan == PlusPlanSummary(name: .product("RYFT Plus Monthly"), term: nil, isTestPurchase: false))
        #expect(p.actions == [.manage, .restore])
        let copy = PlusCopy(locale: Locale(identifier: "en_US"))
        #expect(copy.staleNotice(asOf: asOf).contains(copy.shownDate(asOf)))
    }

    @Test func aFailureOverAStalePlusKeepsThePlanAsOfItsDate() {
        let asOf = Date(timeIntervalSince1970: 1_790_000_000)
        let stale = PlusState.stale(Self.plus(expiresAt: asOf), asOf: asOf)
        let failure = PlusIntroductionPresentation.notice(.storeUnavailable, isTestPurchase: false)
        let p = Presentation(.init(state: .failed(.storeUnavailable), productName: "RYFT Plus Monthly", canRestore: true,
                                   underlying: stale))
        #expect(p.notices == [.failure(failure), .stale(asOf: asOf)])
        #expect(p.plan == PlusPlanSummary(name: .product("RYFT Plus Monthly"), term: nil, isTestPurchase: false))
        #expect(p.actions == [.manage, .restore])
        // Report a problem follows where the failure asks for it.
        let unlinked = Presentation(.init(state: .failed(.unlinked), canRestore: true, underlying: stale))
        #expect(unlinked.actions == [.manage, .restore, .reportProblem])
        // Without a stale Plus under it, the failure alone.
        let alone = Presentation(.init(state: .failed(.storeUnavailable), canRestore: true, underlying: PlusState.none))
        #expect(alone.notices == [.failure(failure)])
        #expect(alone.plan == .notActive)
        #expect(alone.actions == [.restore])
    }

    @Test func inFlightAndFailedStatesShowTheirNotice() {
        let activating = Presentation(.init(state: .activating))
        #expect(activating.notices == [.activating])
        #expect(activating.plan == .notActive)
        #expect(activating.actions.isEmpty)

        let pending = Presentation(.init(state: .pending, canRestore: true))
        #expect(pending.notices == [.pending])
        #expect(pending.actions == [.restore])

        let failed = Presentation(.init(state: .failed(.couldNotActivate(requestID: "req_1")), canRestore: true))
        #expect(failed.notices == [.failure(.init(failure: .couldNotActivate(requestID: "req_1"), isTestPurchase: false,
                                                  action: .details(requestID: "req_1"), needsAttention: false))])
        #expect(failed.actions == [.restore, .reportProblem])
        #expect(Presentation(.init(state: .failed(.unlinked), canRestore: true)).actions == [.restore, .reportProblem])
        #expect(Presentation(.init(state: .failed(.otherAccount), canRestore: true)).actions == [.restore])
        // `plus.enabled` turned off mid-flight: never Restore, Report a problem still.
        #expect(Presentation(.init(state: .pending)).actions.isEmpty)
        #expect(Presentation(.init(state: .failed(.unlinked))).actions == [.reportProblem])
    }

    @Test func footerWords() {
        let copy = PlusCopy(locale: Locale(identifier: "en_US"))
        #expect(copy.footer(.endsWithoutRenewal) == "Plus stays on until then and won't renew unless you subscribe again.")
        #expect(copy.footer(.testPurchase) == "Test purchases aren't charged.")
        #expect(copy.footer(.grant) == "Plus is included with your account.")
    }

    // MARK: the page's model

    @Test func restoreThatFindsNothingSaysSo() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        rig.api.meAnswer = rig.user(plus: nil)
        let model = PlusProfileModel(store: rig.store, storeKit: MockStoreKitClient())
        #expect(await model.restore() == .nothingFound)
        #expect(model.presentation.restoreFoundNothing)
        #expect(model.presentation.notices.isEmpty)
        #expect(!model.presentation.restoreBusy)
    }

    @Test func restoreThatFindsPlusIsAnnounced() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        rig.api.meAnswer = rig.user(plus: rig.active)
        let model = PlusProfileModel(store: rig.store, storeKit: MockStoreKitClient())
        #expect(await model.restore() == .found)
        #expect(!model.presentation.restoreFoundNothing)
        #expect(model.presentation.actions == [.manage, .restore])
    }

    @Test func restoreThatFailsShowsTheFailureNotNothingFound() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        await kit.setSyncError(StoreKitError.networkError(URLError(.notConnectedToInternet)))
        let model = PlusProfileModel(store: rig.store, storeKit: kit)
        #expect(await model.restore() == .failed(.storeUnavailable))
        #expect(!model.presentation.restoreFoundNothing)
        #expect(model.presentation.notices == [.failure(PlusIntroductionPresentation.notice(.storeUnavailable,
                                                                                            isTestPurchase: false))])
    }

    @Test func restoreThatIsCancelledSaysNothing() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        await kit.setSyncError(StoreKitError.userCancelled)
        let model = PlusProfileModel(store: rig.store, storeKit: kit)
        #expect(await model.restore() == .cancelled)
        #expect(!model.presentation.restoreFoundNothing)
        #expect(model.presentation.notices.isEmpty)
        #expect(!model.presentation.restoreBusy)
        #expect(rig.store.state == .none)
    }

    @Test func aFailedRestoreDoesntHideAStalePlus() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        let expiry = try #require(rig.active.expiresAt)
        rig.seed(rig.active)
        rig.clock.set(expiry)
        #expect(rig.store.state == .stale(rig.active, asOf: expiry))
        await kit.setSyncError(StoreKitError.networkError(URLError(.notConnectedToInternet)))
        let model = PlusProfileModel(store: rig.store, storeKit: kit, cachedPlus: { rig.active }, now: { rig.clock.now() })
        #expect(await model.restore() == .failed(.storeUnavailable))
        // The store's state is the failure; the page still shows the plan RYFT last confirmed, with its date, and Manage.
        #expect(rig.store.state == .failed(.storeUnavailable))
        let p = model.presentation
        #expect(p.notices == [.failure(PlusIntroductionPresentation.notice(.storeUnavailable, isTestPurchase: false)),
                              .stale(asOf: expiry)])
        #expect(p.plan.name != .notActive)
        #expect(p.actions == [.manage, .restore])
    }

    /// Plus bought on another device: the store hasn't loaded its product, so the page asks StoreKit for its name once.
    @Test func pageNamesTheProductFromStoreKitWhenTheStoreHasntLoadedIt() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        rig.seed(rig.active)
        let kit = MockStoreKitClient()
        let id = try #require(rig.active.product)
        await kit.setProducts([PlusProduct(id: id, displayName: "RYFT Plus Monthly", displayPrice: "$4.99",
                                           period: PlusPeriod(value: 1, unit: .month))])
        let model = PlusProfileModel(store: rig.store, storeKit: kit)
        #expect(model.presentation.plan.name == .ryftPlus)
        await model.appear()
        #expect(model.presentation.plan.name == .product("RYFT Plus Monthly"))
        // A read only: the store's state is untouched.
        #expect(rig.store.state == .active(rig.active))
    }

    // MARK: the Account page and the delete alert (B5)

    @Test func deletionNoteAndAlertFollowTheCachedAppStoreSubscription() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        for flag in [false, true] {
            for demo in [false, true] {
                #expect(Presentation.showsDeletionNote(plusEnabled: flag, state: .none, isDemo: demo) == (flag || demo))
                for state: PlusState in [.active(rig.active), .stale(rig.active, asOf: rig.clock.now())] {
                    #expect(Presentation.showsDeletionNote(plusEnabled: flag, state: state, isDemo: demo))
                }
            }
        }
        rig.seed(rig.active)
        #expect(Self.deletionWarning(rig) == .renews)
        #expect(Self.deletionWarning(rig, isDemo: true) == .unknown)
        rig.seed(nil)
        #expect(Self.deletionWarning(rig) == .none)
    }

    @Test func deleteAlertAddsTheSubscriptionParagraphOnlyWhenItRenews() throws {
        let copy = PlusCopy(locale: Locale(identifier: "en_US"))
        let plain = copy.deleteAccountMessage(.none)
        #expect(plain.hasPrefix("This permanently deletes your account"))
        #expect(!plain.contains("App Store"))
        #expect(copy.deleteAccountMessage(.renews)
            == plain + "\n\nYour RYFT Plus subscription is billed by Apple and keeps renewing after the account is deleted. Cancel it in the App Store first.")
        #expect(copy.deleteAccountMessage(.unknown)
            == plain + "\n\nDeleting your account doesn't cancel an App Store subscription.")

        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: true)
        rig.seed(rig.active)
        #expect(Self.deletionWarning(rig) == .renews)
        rig.seed(Self.plus(willRenew: false))
        #expect(Self.deletionWarning(rig) == .none)
        #expect(!PlusProfilePresentation.DeletionWarning.none.offersManage)
    }

    /// The delete alert's warning as Profile decides it: the account's cached server `plus` on the rig's clock.
    private static func deletionWarning(_ rig: PlusRig, isDemo: Bool = false) -> Presentation.DeletionWarning {
        Presentation.deletionWarning(plus: rig.state.repository.user()?.plus, now: rig.clock.now(), isDemo: isDemo,
                                    plusEnabled: rig.env.flags.newest(.plusEnabled))
    }

    // MARK: review round 1

    /// While Plus is offered, an inactive subscription gets the general Apple billing message.
    @Test func deletionWithAnInactiveAppStorePlusWarnsInGeneral() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: true)
        rig.seed(Plus(active: false, source: .appStore, product: MockPlus.monthly.id, expiresAt: Date(timeIntervalSince1970: 1),
                      willRenew: false, inGrace: false, environment: .production))
        let warning = Self.deletionWarning(rig)
        #expect(warning == .unknown)
        #expect(warning.offersManage)
        #expect(PlusManageSubscriptions.route(flags: rig.env.flags) == .sheet)
        #expect(PlusManageSubscriptions.appleSubscriptionsURL?.absoluteString == "https://apps.apple.com/account/subscriptions")
        #expect(PlusCopy(locale: Locale(identifier: "en_US")).deleteAccountMessage(warning)
            .hasSuffix("\n\nDeleting your account doesn't cancel an App Store subscription."))
    }

    /// Finding 7: no `plus` at all, a grant, an App Store Plus RYFT can't confirm any more that won't renew: the general
    /// sentence, flag on or off.
    @Test func deletionWithoutAConfirmedAppStorePlusWarnsInGeneral() throws {
        for flag in [false, true] {
            let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: flag)
            rig.seed(nil)
            #expect(Self.deletionWarning(rig) == (flag ? .unknown : .none))
            #expect(Self.deletionWarning(rig).offersManage == flag)
            rig.seed(Self.plus(source: .grant, willRenew: false))
            #expect(Self.deletionWarning(rig) == (flag ? .unknown : .none))
            rig.seed(Self.plus(source: nil))
            #expect(Self.deletionWarning(rig) == (flag ? .unknown : .none))
            let expiry = try #require(rig.active.expiresAt)
            rig.seed(Self.plus(expiresAt: expiry, willRenew: false))
            rig.clock.set(expiry)
            #expect(Self.deletionWarning(rig) == .unknown)
        }
        // With the flag on, Manage is StoreKit's sheet.
        let on = try PlusRig(kit: MockStoreKitClient())
        #expect(PlusManageSubscriptions.route(flags: on.env.flags) == .sheet)
    }

    /// Finding 7: a confirmed App Store Plus keeps today's alert: the renewal paragraph when it renews (also when RYFT can't
    /// confirm it right now), nothing when it won't.
    @Test func deletionWithAConfirmedAppStorePlusIsPersonal() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: true)
        rig.seed(rig.active)
        #expect(rig.active.source == .appStore && rig.active.willRenew)
        #expect(Self.deletionWarning(rig) == .renews)
        #expect(Self.deletionWarning(rig).offersManage)
        rig.clock.set(try #require(rig.active.expiresAt))
        #expect(Self.deletionWarning(rig) == .renews)
    }

    /// Finding 2: the flag off over a cached active App Store subscriber: the status on the slot and the page, Manage, no
    /// Restore and no offer (even with a shipped benefit). Round 3, F6a: the page asks StoreKit nothing, not even the
    /// product's name ("RYFT Plus" stays).
    @Test func flagOffSubscriberSeesTheStatusWithoutRestoreOrOffer() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        rig.seed(rig.active)
        let expiry = try #require(rig.active.expiresAt)
        #expect(!Self.showsSlot(rig, shipped: MockPlus.shipped))
        #expect(Self.deletionWarning(rig) == .renews)
        #expect(Presentation.slotDetail(rig.store.state) == .renews(expiry))
        let p = Self.page(rig, shipped: MockPlus.shipped)
        #expect(p.plan.term == .renews(expiry))
        #expect(p.actions == [.manage])

        let kit = MockStoreKitClient()
        await kit.setProducts([PlusProduct(id: try #require(rig.active.product), displayName: "RYFT Plus Monthly",
                                           displayPrice: "$4.99", period: PlusPeriod(value: 1, unit: .month))])
        let model = PlusProfileModel(store: rig.store, storeKit: kit)
        await model.appear()
        #expect(kit.calls.isEmpty)
        #expect(model.presentation.plan.name == .ryftPlus)
    }

    /// Finding 2: the flag off and no Plus: nothing on Profile leads to the offer or Restore, even with a shipped benefit.
    @Test func flagOffWithoutPlusOffersNothing() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        #expect(!Self.showsSlot(rig, shipped: MockPlus.shipped))
        #expect(!PlusIntroduction(env: rig.env, store: rig.store, shipped: MockPlus.shipped).canPresent)
        #expect(Self.page(rig, shipped: MockPlus.shipped).actions.isEmpty)
        #expect(PlusProfileModel(store: rig.store, storeKit: MockStoreKitClient()).presentation.actions.isEmpty)
    }

    /// Finding 2: the flag on, but this build ships no paid benefit: no "See what Plus adds". Round 3, F1: the slot stays
    /// for a free user, as the way to Restore.
    @Test func flagOnWithNothingShippedOffersNoEntry() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        #expect(rig.store.offersPurchase)
        #expect(PlusIntroFeature.shippedInThisBuild == [.photoMeals])
        #expect(!PlusIntroduction(env: rig.env, store: rig.store, shipped: []).canPresent)
        #expect(Self.showsSlot(rig, shipped: []))
        #expect(Self.page(rig, shipped: []).actions == [.restore])
    }

    /// Finding 2: with a shipped benefit (injected) the offer may open: the free slot and "See what Plus adds" appear.
    @Test func aShippedBenefitBringsTheEntryBack() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        #expect(Self.showsSlot(rig, shipped: [.coachNote]))
        #expect(Self.page(rig, shipped: [.coachNote]).actions == [.seeWhatPlusAdds, .restore])
    }

    // MARK: review round 3

    /// F1: `plus.enabled` on, no paid benefit shipped (the offer can't open), a returning subscriber whose StoreKit
    /// entitlement was finished long ago (nothing unfinished for the launch sweep) and an inactive `/v1/me`: Profile still
    /// shows the slot, its page offers Restore (and not the offer), and Restore sends the entitlement once.
    @Test func aReturningSubscriberCanRestoreWithoutTheOffer() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        rig.seed(Plus(active: false, source: .appStore, product: rig.productID, expiresAt: Date(timeIntervalSince1970: 1),
                      willRenew: false, inGrace: false, environment: .production))
        let transaction = rig.transaction()
        await kit.setCurrentEntitlements([transaction])
        #expect(await kit.unfinished().isEmpty)
        #expect(PlusIntroFeature.shippedInThisBuild == [.photoMeals])
        #expect(rig.store.state == .none)
        let intro = PlusIntroduction(env: rig.env, store: rig.store, shipped: [])
        #expect(!intro.canPresent)

        #expect(Self.showsSlot(rig, shipped: []))
        #expect(Presentation.slotDetail(rig.store.state) == nil)
        let model = PlusProfileModel(store: rig.store, storeKit: kit, introduction: intro)
        #expect(model.presentation.plan == .notActive)
        #expect(model.presentation.actions == [.restore])

        rig.api.plusTransactionAnswers = [.success(rig.active)]
        rig.api.meAnswer = rig.user(plus: rig.active)
        #expect(await model.restore() == .found)
        #expect(rig.api.plusPosts == [transaction.post])
        #expect(rig.store.state == .active(rig.active))
    }

    /// F1: Restore needs StoreKit only, not a product list (`offersPurchase`): with the config naming no product the offer
    /// is closed, yet the slot and the page's Restore stay.
    @Test func restoreDoesntWaitForSomethingToBuy() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        (rig.env.flags as? StaticFlags)?.plus = PlusConfig(productIds: [], subscriptionGroupId: rig.config.subscriptionGroupId,
                                                           features: rig.config.features)
        #expect(!rig.store.offersPurchase)
        #expect(rig.store.usesStoreKit)
        #expect(Self.showsSlot(rig, shipped: MockPlus.shipped))
        #expect(Self.page(rig, shipped: MockPlus.shipped).actions == [.restore])
    }

    @Test func demoDataKeepsTheDeletionWarning() throws {
        // Demo data over a signed-in account whose Plus renews: the store can't see it there and doesn't warn…
        let rig = try PlusRig(kit: MockStoreKitClient(), demo: true)
        rig.seed(rig.active)
        #expect(!rig.store.warnsBeforeDeletion)
        // …so the alert says the general sentence and offers Manage subscription, without claiming a subscription.
        let warning = Self.deletionWarning(rig, isDemo: true)
        #expect(warning == .unknown)
        #expect(warning.offersManage)
        let message = PlusCopy(locale: Locale(identifier: "en_US")).deleteAccountMessage(warning)
        #expect(message.hasSuffix("Deleting your account doesn't cancel an App Store subscription."))
        #expect(!message.contains("keeps renewing"))
    }
}
