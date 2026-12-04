import Foundation
import Testing
@testable import Ryft

/// RFT-144 step 3: RYFT Plus on Profile (ui-spec B): when the slot shows and its detail line, what the Plus page shows per
/// state, the Account page's deletion note and the delete alert's extra paragraph.
@MainActor
struct PlusProfileTests {
    typealias Presentation = PlusProfilePresentation

    private static let date = Date(timeIntervalSince1970: 1_798_000_000)

    private static func plus(source: PlusSource? = .appStore, expiresAt: Date? = date, willRenew: Bool = true,
                             inGrace: Bool = false, environment: PlusEnvironment? = .production) -> Plus {
        Plus(active: true, source: source, product: MockPlus.monthly.id, expiresAt: expiresAt, willRenew: willRenew,
             inGrace: inGrace, environment: environment)
    }

    // MARK: the slot's visibility (B1)

    @Test func slotIsHiddenWithTheFlagOffAndNoPlus() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        #expect(rig.store.state == .none)
        #expect(!Presentation.showsSlot(state: rig.store.state, offersPurchase: rig.store.offersPurchase, isSignedIn: true,
                                        isDemo: false))
    }

    @Test func slotShowsWithTheFlagOffWhenTheAccountHasPlus() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        rig.seed(rig.active)
        #expect(!rig.store.offersPurchase)
        #expect(Presentation.showsSlot(state: rig.store.state, offersPurchase: rig.store.offersPurchase, isSignedIn: true,
                                       isDemo: false))
        // Stale too: its plan and Manage stay reachable.
        let stale = Self.plus(expiresAt: Date(timeIntervalSince1970: 1))
        #expect(Presentation.showsSlot(state: .stale(stale, asOf: Date(timeIntervalSince1970: 1)), offersPurchase: false,
                                       isSignedIn: true, isDemo: false))
    }

    @Test func slotShowsForAFreeUserWithTheFlagOn() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        #expect(rig.store.state == .none)
        #expect(Presentation.showsSlot(state: rig.store.state, offersPurchase: rig.store.offersPurchase, isSignedIn: true,
                                       isDemo: false))
    }

    @Test func slotIsHiddenInDemoSignedOutAndBeforeTheAccountIsKnown() throws {
        let demo = try PlusRig(kit: MockStoreKitClient(), demo: true)
        #expect(!Presentation.showsSlot(state: demo.store.state, offersPurchase: demo.store.offersPurchase, isSignedIn: true,
                                        isDemo: true))
        let active = PlusState.active(Self.plus())
        #expect(!Presentation.showsSlot(state: active, offersPurchase: true, isSignedIn: true, isDemo: true))
        #expect(!Presentation.showsSlot(state: active, offersPurchase: true, isSignedIn: false, isDemo: false))
        #expect(!Presentation.showsSlot(state: .unknown, offersPurchase: true, isSignedIn: true, isDemo: false))
        for state in [PlusState.activating, .pending, .failed(.unavailable)] {
            #expect(Presentation.showsSlot(state: state, offersPurchase: false, isSignedIn: true, isDemo: false))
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
    }

    @Test func slotDetailWordsCarryTheLocalesDate() {
        let en = Locale(identifier: "en_US")
        let copy = PlusCopy(locale: en)
        let d = Self.date
        #expect(copy.slotDetail(.renews(d)) == "Renews on \(Fmt.date(d, locale: en))")
        #expect(copy.slotDetail(.ends(d)) == "Ends on \(Fmt.date(d, locale: en))")
        #expect(copy.slotDetail(.renews(d), spoken: true) == "Renews on \(Fmt.spokenDate(d, locale: en))")
        #expect(copy.slotDetail(.notConfirmed(asOf: d)) == "Not confirmed · as of \(Fmt.date(d, locale: en))")
        #expect(copy.slotDetail(.paymentNeedsAttention) == "Payment needs attention")
        #expect(copy.slotDetail(.activating) == "Activating Plus…")
        #expect(copy.slotDetail(.pending) == "Waiting for approval")
        #expect(copy.slotDetail(.notActiveYet) == "Not active yet")
    }

    // MARK: the page (B2–B4)

    @Test func freeUserCanSeeWhatPlusAddsAndRestore() {
        let p = Presentation(.init(state: .none, offersPurchase: true))
        #expect(p.notice == nil)
        #expect(p.plan == .notActive)
        #expect(p.actions == [.seeWhatPlusAdds, .restore])
        #expect(Presentation(.init(state: .none, offersPurchase: false)).actions == [.restore])
    }

    @Test func activeRenewsOrEndsWithManageAndRestore() {
        let renews = Presentation(.init(state: .active(Self.plus()), productName: "RYFT Plus Monthly"))
        #expect(renews.notice == nil)
        #expect(renews.plan == PlusPlanSummary(name: .product("RYFT Plus Monthly"), term: .renews(Self.date), isTestPurchase: false))
        #expect(renews.planFooters.isEmpty)
        #expect(renews.actions == [.manage, .restore])

        let ends = Presentation(.init(state: .active(Self.plus(willRenew: false)), productName: "RYFT Plus Monthly"))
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
        let p = Presentation(.init(state: .active(Self.plus(inGrace: true)), productName: "RYFT Plus Monthly"))
        #expect(p.notice == .grace)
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
        let p = Presentation(.init(state: .stale(Self.plus(expiresAt: asOf), asOf: asOf), productName: "RYFT Plus Monthly"))
        #expect(p.notice == .stale(asOf: asOf))
        #expect(p.plan == PlusPlanSummary(name: .product("RYFT Plus Monthly"), term: nil, isTestPurchase: false))
        #expect(p.actions == [.manage, .restore])
        let copy = PlusCopy(locale: Locale(identifier: "en_US"))
        #expect(copy.staleNotice(asOf: asOf).contains(Fmt.date(asOf, locale: Locale(identifier: "en_US"))))
    }

    @Test func inFlightAndFailedStatesShowTheirNotice() {
        let activating = Presentation(.init(state: .activating))
        #expect(activating.notice == .activating)
        #expect(activating.plan == .notActive)
        #expect(activating.actions.isEmpty)

        let pending = Presentation(.init(state: .pending))
        #expect(pending.notice == .pending)
        #expect(pending.actions == [.restore])

        let failed = Presentation(.init(state: .failed(.couldNotActivate(requestID: "req_1"))))
        #expect(failed.notice == .failure(.init(failure: .couldNotActivate(requestID: "req_1"), isTestPurchase: false,
                                                action: .details(requestID: "req_1"), needsAttention: false)))
        #expect(failed.actions == [.restore, .reportProblem])
        #expect(Presentation(.init(state: .failed(.unlinked))).actions == [.restore, .reportProblem])
        #expect(Presentation(.init(state: .failed(.otherAccount))).actions == [.restore])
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
        let found = await model.restore()
        #expect(!found)
        #expect(model.presentation.restoreFoundNothing)
        #expect(!model.presentation.restoreBusy)
    }

    @Test func restoreThatFindsPlusIsAnnounced() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        rig.api.meAnswer = rig.user(plus: rig.active)
        let model = PlusProfileModel(store: rig.store, storeKit: MockStoreKitClient())
        #expect(await model.restore())
        #expect(!model.presentation.restoreFoundNothing)
        #expect(model.presentation.actions == [.manage, .restore])
    }

    @Test func pageNamesTheProductFromStoreKitWithTheFlagOff() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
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

    @Test func deletionNoteShowsWithTheFlagOnOrAnAppStorePlus() {
        #expect(Presentation.showsDeletionNote(plusEnabled: true, state: .none))
        #expect(!Presentation.showsDeletionNote(plusEnabled: false, state: .none))
        #expect(Presentation.showsDeletionNote(plusEnabled: false, state: .active(Self.plus())))
        #expect(Presentation.showsDeletionNote(plusEnabled: false, state: .stale(Self.plus(), asOf: Self.date)))
        #expect(!Presentation.showsDeletionNote(plusEnabled: false, state: .active(Self.plus(source: .grant))))
    }

    @Test func deleteAlertAddsTheSubscriptionParagraphOnlyWhenItRenews() throws {
        let copy = PlusCopy(locale: Locale(identifier: "en_US"))
        let plain = copy.deleteAccountMessage(warnsAboutSubscription: false)
        #expect(plain.hasPrefix("This permanently deletes your account"))
        #expect(!plain.contains("App Store"))
        #expect(copy.deleteAccountMessage(warnsAboutSubscription: true)
            == plain + "\n\nYour RYFT Plus subscription is billed by Apple and keeps renewing after the account is deleted. Cancel it in the App Store first.")

        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        rig.seed(rig.active)
        #expect(rig.store.warnsBeforeDeletion)
        rig.seed(Self.plus(willRenew: false))
        #expect(!rig.store.warnsBeforeDeletion)
    }
}
