import Foundation
import Testing
@testable import Ryft

/// RFT-144 step 2: the Plus introduction's decisions (ui-spec A2, A3, A7–A11): which section, notice and control each state
/// shows, the period strings, the feature split, and the teaser row's rule with "seen" per account.
@MainActor
struct PlusIntroductionTests {
    typealias Presentation = PlusIntroductionPresentation

    // MARK: state → what the sheet shows (A7)

    @Test func loadingShowsPlaceholdersPerProductIDAndNotNow() {
        let p = Presentation(.init(state: .none, expectedProducts: 2, load: .loading))
        #expect(p.mode == .offer)
        #expect(p.subscription == .placeholders(count: 2, stillLoading: false))
        #expect(p.bottom == .notNow(disabled: false))
        #expect(p.showsDisclosure)
        #expect(Presentation(.init(state: .unknown, expectedProducts: 7, load: .loading, stillLoading: true)).subscription
            == .placeholders(count: 3, stillLoading: true))
        #expect(Presentation(.init(state: .none, expectedProducts: 0, load: .loading)).subscription
            == .placeholders(count: 1, stillLoading: false))
    }

    @Test func loadedOfferListsProductsWithAPeriodInOfferOrder() {
        let noPeriod = PlusProduct(id: "lifetime", displayName: "Lifetime", displayPrice: "$99", period: nil)
        let p = Presentation(.init(state: .none, products: [MockPlus.yearly, noPeriod, MockPlus.monthly], load: .loaded))
        #expect(p.subscription == .rows([.init(product: MockPlus.yearly, busy: false, disabled: false),
                                         .init(product: MockPlus.monthly, busy: false, disabled: false)]))
        #expect(p.notice == nil)
        #expect(p.bottom == .notNow(disabled: false))
        #expect(!p.closeDisabled)
        #expect(Presentation(.init(state: .none, products: [noPeriod], load: .loaded)).subscription == .nothingToOffer)
        #expect(Presentation(.init(state: .none, load: .loaded)).subscription == .nothingToOffer)
    }

    @Test func purchaseWaitingOnTheSystemConfirmsOneRowAndHoldsTheRest() {
        let p = Presentation(.init(state: .none, products: MockPlus.products, load: .loaded, busyProductID: MockPlus.monthly.id))
        #expect(p.subscription == .rows([.init(product: MockPlus.monthly, busy: true, disabled: false),
                                         .init(product: MockPlus.yearly, busy: false, disabled: true)]))
        #expect(p.bottom == .notNow(disabled: true))
        #expect(p.closeDisabled)
        #expect(p.restoreDisabled)
    }

    @Test func pendingAndActivatingReplaceTheRowsWithAPanelAndDone() {
        let pending = Presentation(.init(state: .pending, products: MockPlus.products, load: .loaded))
        #expect(pending.subscription == .panel(.pending))
        #expect(pending.bottom == .done)
        #expect(!pending.showsDisclosure)
        let activating = Presentation(.init(state: .activating, products: MockPlus.products, load: .loaded,
                                            busyProductID: MockPlus.monthly.id))
        #expect(activating.subscription == .panel(.activating))
        #expect(activating.bottom == .done)
        // Closing is fine while RYFT turns Plus on: the activation continues.
        #expect(!activating.closeDisabled)
        #expect(activating.mode == .offer)
    }

    @Test func activeShowsOnlyFromTheStoresActiveState() {
        let plus = MockPlus.active
        let p = Presentation(.init(state: .active(plus), products: MockPlus.products, load: .loaded))
        #expect(p.mode == .active(plus))
        #expect(p.bottom == .donePrimary)
        #expect(!p.showsDisclosure)
        let stale = Presentation(.init(state: .stale(plus, asOf: .now), products: MockPlus.products, load: .loaded))
        #expect(stale.mode == .offer)
        #expect(stale.notice == nil)
    }

    @Test(arguments: [
        (PlusFailure.couldNotActivate(requestID: "req_1"), false, Presentation.NoticeAction.details(requestID: "req_1"), false),
        (.couldNotActivate(requestID: nil), false, .none, false),
        (.notConfirmed, false, .restore, true),
        (.otherAccount, false, .none, true),
        (.unlinked, false, .none, false),
        (.unavailable, false, .none, false),
        (.storeUnavailable, true, .tryAgain, false),
        (.unverified, false, .restore, true),
    ])
    func eachFailureHasItsNoticeAndHidesRowsUnlessNothingWasBought(_ failure: PlusFailure, _ rows: Bool,
                                                                    _ action: Presentation.NoticeAction, _ attention: Bool) {
        let p = Presentation(.init(state: .failed(failure), products: MockPlus.products, load: .loaded))
        #expect(p.notice == .init(failure: failure, isTestPurchase: false, action: action, needsAttention: attention))
        if rows {
            #expect(p.subscription == .rows(MockPlus.products.map { .init(product: $0, busy: false, disabled: false) }))
            #expect(p.bottom == .notNow(disabled: false))
        } else {
            #expect(p.subscription == .hidden)
            #expect(p.bottom == .done)
        }
    }

    @Test func aTestPurchaseThatIsntLinkedCanBuyAgain() {
        let p = Presentation(.init(state: .failed(.unlinked), products: MockPlus.products, load: .loaded, isTestPurchase: true))
        #expect(p.notice?.isTestPurchase == true)
        #expect(p.bottom == .notNow(disabled: false))
        guard case .rows = p.subscription else {
            Issue.record("A test purchase that isn't linked shows the rows")
            return
        }
    }

    @Test func pricesThatCouldNotLoadSayItOnceAndAClearedFailureIsTheOffer() {
        let load = Presentation(.init(state: .failed(.storeUnavailable), load: .couldNotLoad))
        #expect(load.subscription == .couldNotLoad)
        #expect(load.notice == nil)
        #expect(load.bottom == .notNow(disabled: false))
        let cleared = Presentation(.init(state: .failed(.storeUnavailable), products: MockPlus.products, load: .loaded,
                                         clearedFailure: .storeUnavailable))
        #expect(cleared.notice == nil)
        #expect(cleared.subscription == .rows(MockPlus.products.map { .init(product: $0, busy: false, disabled: false) }))
    }

    @Test func restoreRunsAloneAndSaysWhenItFoundNothing() {
        let running = Presentation(.init(state: .none, products: MockPlus.products, load: .loaded, restoring: true))
        #expect(running.restoreBusy)
        #expect(running.subscription == .rows(MockPlus.products.map { .init(product: $0, busy: false, disabled: true) }))
        #expect(Presentation(.init(state: .none, products: MockPlus.products, load: .loaded, restoreFoundNothing: true))
            .restoreFoundNothing)
    }

    // MARK: words (C2)

    @Test(arguments: [
        (PlusPeriod.Unit.day, 1, "$4.99 per day"), (.day, 3, "$4.99 every 3 days"),
        (.week, 1, "$4.99 per week"), (.week, 3, "$4.99 every 3 weeks"),
        (.month, 1, "$4.99 per month"), (.month, 3, "$4.99 every 3 months"),
        (.year, 1, "$4.99 per year"), (.year, 3, "$4.99 every 3 years"),
    ])
    func priceLineCarriesStoreKitsPriceAndThePeriod(_ unit: PlusPeriod.Unit, _ value: Int, _ expected: String) {
        let copy = PlusCopy(locale: Locale(identifier: "en_US"))
        #expect(copy.priceLine("$4.99", period: PlusPeriod(value: value, unit: unit)) == expected)
        #expect(copy.priceLine(PlusProduct(id: "x", displayName: "X", displayPrice: "$4.99", period: nil)) == nil)
    }

    @Test func laterSentenceJoinsTheLaterFeaturesAndIsAbsentWithoutThem() {
        let copy = PlusCopy(locale: Locale(identifier: "en_US"))
        #expect(copy.laterSentence([.proposals, .ask, .photoMeals])
            == "Later: proposals for your plan, Ask, and meals from photos. These aren't part of Plus yet.")
        #expect(copy.laterSentence([]) == nil)
    }

    // MARK: what Plus adds (A3)

    @Test func featuresFollowTheConfigAndTheFlags() {
        let config = MockPlus.config
        let coachOn = PlusIntroFeatures.resolve(config: config) { $0.flag == .coachEnabled ? .needsPlus : .notOffered }
        #expect(coachOn == PlusIntroFeatures(included: [.coachNote, .weeklyReview], later: [.proposals, .ask, .photoMeals]))
        let coachOff = PlusIntroFeatures.resolve(config: config) { _ in .notOffered }
        #expect(coachOff == PlusIntroFeatures(included: [], later: [.coachNote, .weeklyReview, .proposals, .ask, .photoMeals]))
        let noteOnly = PlusConfig(productIds: [], subscriptionGroupId: nil, features: ["coach.note": true])
        #expect(PlusIntroFeatures.resolve(config: noteOnly) { _ in .needsPlus } == PlusIntroFeatures(included: [.coachNote]))
        #expect(PlusIntroFeatures.resolve(config: nil) { _ in .usable } == PlusIntroFeatures())
    }

    // MARK: the teaser row and "seen" (A1, A2)

    @Test func teaserShowsForAFreeUserUntilTheIntroductionIsSeen() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let intro = PlusIntroduction(env: rig.env, store: rig.store)
        #expect(intro.canPresent)
        #expect(intro.showsNoteTeaser)
        intro.markSeen()
        #expect(intro.isSeen)
        #expect(!intro.showsNoteTeaser)
        // A relaunch reads it back from the account's store.
        #expect(PlusIntroduction(env: rig.env, store: PlusStore(state: rig.state)).isSeen)
    }

    @Test func teaserHidesWithTheFlagOffInDemoAndForActivePlus() throws {
        let off = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        let offIntro = PlusIntroduction(env: off.env, store: off.store)
        #expect(!offIntro.showsNoteTeaser)
        #expect(!offIntro.canPresent)

        let demo = try PlusRig(kit: MockStoreKitClient(), demo: true)
        let demoIntro = PlusIntroduction(env: demo.env, store: demo.store)
        #expect(!demoIntro.showsNoteTeaser)
        demoIntro.markSeen()
        #expect(!demoIntro.isSeen)

        let active = try PlusRig(kit: MockStoreKitClient())
        active.seed(active.active)
        #expect(active.store.state == .active(active.active))
        #expect(!PlusIntroduction(env: active.env, store: active.store).showsNoteTeaser)
    }

    @Test func seenIsPerAccountAndGoesWithTheAccountsStore() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let account = try #require(rig.env.auth.accountID)
        // Another account's record on this phone doesn't count for this one.
        rig.env.persistence.saveDocument(PlusIntroSeenProbe(seenAt: .now), key: PlusIntroduction.documentKey("another"),
                                         at: .now)
        let intro = PlusIntroduction(env: rig.env, store: rig.store)
        #expect(!intro.isSeen)

        intro.markSeen()
        #expect(rig.env.persistence.document(PlusIntroSeenProbe.self, key: PlusIntroduction.documentKey(account)) != nil)
        #expect(intro.isSeen)
        // A wipe of the account's store (sign-out, switch, deletion) takes it.
        rig.env.persistence.wipe()
        #expect(!intro.isSeen)
        #expect(intro.showsNoteTeaser)
    }

    // MARK: the sheet's model

    @Test func modelLoadsPricesAndACancelIsTheOfferAgain() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        let rig = try PlusRig(kit: kit)
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        #expect(model.presentation.subscription == .placeholders(count: 2, stillLoading: false))

        await model.appear()
        let offer = PlusIntroductionPresentation.Subscription.rows(
            MockPlus.products.map { .init(product: $0, busy: false, disabled: false) })
        #expect(model.presentation.subscription == offer)

        await model.purchase(MockPlus.monthly.id)
        #expect(await kit.purchases.count == 1)
        #expect(model.presentation.subscription == offer)
        #expect(model.presentation.notice == nil)
        #expect(!rig.store.consumeCancellation())
    }

    @Test func modelShowsPendingAfterAskToBuy() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        await kit.enqueuePurchase(.success(.pending))
        let rig = try PlusRig(kit: kit)
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await model.appear()
        await model.purchase(MockPlus.monthly.id)
        #expect(model.presentation.subscription == .panel(.pending))
        #expect(model.presentation.bottom == .done)
    }

    @Test func modelTellsPricesThatCouldNotLoadFromNothingToOffer() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let offline = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { false }
        await offline.appear()
        #expect(offline.presentation.subscription == .couldNotLoad)

        let online = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await online.appear()
        #expect(online.presentation.subscription == .nothingToOffer)
    }

    @Test func modelRestoreWithNothingFoundSaysSo() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        let rig = try PlusRig(kit: kit)
        rig.api.meAnswer = rig.user(plus: nil)
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await model.appear()
        await model.restore()
        #expect(model.presentation.restoreFoundNothing)
        #expect(!model.restoredPlus)
    }
}

/// The seen document's shape, read back to check it is in the account's store.
private struct PlusIntroSeenProbe: Codable {
    let seenAt: Date
}
