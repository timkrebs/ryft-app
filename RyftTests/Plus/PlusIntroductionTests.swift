import Foundation
import StoreKit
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

    /// German's positional `%1$@` / `%2$lld`: the price first, the count second, in the catalog's order.
    @Test func germanPriceLinePutsThePriceAndTheCountInPlace() {
        let copy = PlusCopy(locale: Locale(identifier: "de_DE"))
        #expect(copy.priceLine("11,99 €", period: PlusPeriod(value: 3, unit: .month)) == "11,99 € alle 3 Monate")
        #expect(copy.priceLine("4,99 €", period: PlusPeriod(value: 1, unit: .month)) == "4,99 € pro Monat")
    }

    @Test func laterSentenceJoinsTheLaterFeaturesAndIsAbsentWithoutThem() {
        let copy = PlusCopy(locale: Locale(identifier: "en_US"))
        #expect(copy.laterSentence([.proposals, .ask, .photoMeals])
            == "Later: proposals for your plan, Ask, and meals from photos. These aren't part of Plus yet.")
        #expect(copy.laterSentence([]) == nil)
    }

    // MARK: what Plus adds (A3)

    /// With the designed shipped set (`MockPlus.shipped`, the note and the weekly review), as the previews and shots draw it.
    @Test func featuresFollowTheConfigAndTheFlags() {
        let config = MockPlus.config
        let shipped = MockPlus.shipped
        let coachOn = PlusIntroFeatures.resolve(config: config, shipped: shipped) {
            $0.flag == .coachEnabled ? .needsPlus : .notOffered
        }
        #expect(coachOn == PlusIntroFeatures(included: [.coachNote, .weeklyReview], later: [.proposals, .ask, .photoMeals]))
        #expect(MockPlus.features == coachOn)
        let coachOff = PlusIntroFeatures.resolve(config: config, shipped: shipped) { _ in .notOffered }
        #expect(coachOff == PlusIntroFeatures(included: [], later: [.coachNote, .weeklyReview, .proposals, .ask, .photoMeals]))
        let noteOnly = PlusConfig(productIds: [], subscriptionGroupId: nil, features: ["coach.note": true])
        #expect(PlusIntroFeatures.resolve(config: noteOnly, shipped: shipped) { _ in .needsPlus }
            == PlusIntroFeatures(included: [.coachNote]))
        // `false` in `features`: neither included nor later.
        let someOff = PlusConfig(productIds: [], subscriptionGroupId: nil,
                                 features: ["coach.note": false, "coach.weekly_review": true, "coach.ask": false,
                                            "nutrition.photo": true])
        #expect(PlusIntroFeatures.resolve(config: someOff, shipped: shipped) { _ in .needsPlus }
            == PlusIntroFeatures(included: [.weeklyReview], later: [.photoMeals]))
        #expect(PlusIntroFeatures.resolve(config: nil, shipped: shipped) { _ in .usable } == PlusIntroFeatures())
        // A build with nothing shipped lists every feature in `features` under Later, whatever the flags say.
        #expect(PlusIntroFeatures.resolve(config: config, shipped: []) { _ in .usable }
            == PlusIntroFeatures(included: [], later: [.coachNote, .weeklyReview, .proposals, .ask, .photoMeals]))
    }

    /// Guideline 3.1.2(c): the production feature map (`coach.note` and `coach.weekly_review` true), `coach.enabled` and
    /// `plus.enabled` on, products to buy, no Plus. This scenario ships none of the paid features, so nothing is "Included now",
    /// the sheet can't open and the teaser row doesn't show.
    @Test func productionFeatureMapSellsNothingThisBuildDoesntShip() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        #expect(rig.config.features["coach.note"] == true)
        #expect(rig.config.features["coach.weekly_review"] == true)
        #expect(rig.store.offersPurchase)
        #expect(rig.store.state == .none)
        #expect(rig.store.access(.coachNote) == .needsPlus)
        let intro = PlusIntroduction(env: rig.env, store: rig.store)
        #expect(intro.features.included.isEmpty)
        #expect(intro.canPresent == false)
        #expect(intro.showsNoteTeaser == false)
    }

    /// Once a build ships the coach's note (injected here), the same production config makes the offer reachable, and it
    /// sells only the note: the weekly review, in `features` with its flag on, is still Later.
    @Test func aShippedNoteMakesTheOfferReachableAndIsAllItSells() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let intro = PlusIntroduction(env: rig.env, store: rig.store, shipped: [.coachNote])
        #expect(intro.features.included == [.coachNote])
        #expect(rig.config.features["coach.weekly_review"] == true)
        #expect(intro.features.later.contains(.weeklyReview))
        #expect(intro.canPresent)
        #expect(intro.showsNoteTeaser)
    }

    // MARK: the teaser row and "seen" (A1, A2)

    @Test func teaserShowsForAFreeUserUntilTheIntroductionIsSeen() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let intro = PlusIntroduction(env: rig.env, store: rig.store, shipped: MockPlus.shipped)
        #expect(intro.canPresent)
        #expect(intro.showsNoteTeaser)
        intro.markSeen()
        #expect(intro.isSeen)
        #expect(!intro.showsNoteTeaser)
        // A relaunch reads it back from the account's store.
        #expect(PlusIntroduction(env: rig.env, store: PlusStore(state: rig.state), shipped: MockPlus.shipped).isSeen)
    }

    @Test func teaserHidesWithTheFlagOffInDemoAndForActivePlus() throws {
        let off = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        let offIntro = PlusIntroduction(env: off.env, store: off.store, shipped: MockPlus.shipped)
        #expect(!offIntro.showsNoteTeaser)
        #expect(!offIntro.canPresent)

        let demo = try PlusRig(kit: MockStoreKitClient(), demo: true)
        let demoIntro = PlusIntroduction(env: demo.env, store: demo.store, shipped: MockPlus.shipped)
        #expect(!demoIntro.showsNoteTeaser)
        demoIntro.markSeen()
        #expect(!demoIntro.isSeen)

        let active = try PlusRig(kit: MockStoreKitClient())
        active.seed(active.active)
        #expect(active.store.state == .active(active.active))
        #expect(!PlusIntroduction(env: active.env, store: active.store, shipped: MockPlus.shipped).showsNoteTeaser)
    }

    @Test func seenIsPerAccountAndGoesWithTheAccountsStore() async throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let first = try #require(rig.env.auth.accountID)
        let intro = PlusIntroduction(env: rig.env, store: rig.store, shipped: MockPlus.shipped)
        #expect(!intro.isSeen)
        intro.markSeen()
        #expect(rig.env.persistence.document(PlusIntroSeenProbe.self, key: PlusIntroduction.documentKey(first)) != nil)
        #expect(intro.isSeen)

        // Another account signs in on this phone: the first one's "seen" doesn't count for it. (The auth service's
        // `authStateChanges` task subscribes first, as in `AuthServiceTests.settle()`.)
        for _ in 0..<20 { await Task.yield() }
        try await rig.switchAccount()
        rig.state.repository.store(user: try #require(rig.secondUser))
        let second = try #require(rig.env.auth.accountID)
        #expect(second != first)
        #expect(!intro.isSeen)
        #expect(intro.showsNoteTeaser)
        intro.markSeen()
        #expect(intro.isSeen)
        #expect(rig.env.persistence.document(PlusIntroSeenProbe.self, key: PlusIntroduction.documentKey(second)) != nil)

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

    // MARK: Restore's outcome (the store says; the sheet doesn't guess)

    @Test func restoreReturnsWhatItCameTo() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        rig.api.meAnswer = rig.user(plus: nil)

        await kit.setSyncError(StoreKitError.userCancelled)
        #expect(await rig.store.restore() == .cancelled)
        #expect(rig.store.state == .none)

        await kit.setSyncError(StoreKitError.networkError(URLError(.notConnectedToInternet)))
        #expect(await rig.store.restore() == .failed(.storeUnavailable))
        #expect(await rig.store.restore() == .failed(.storeUnavailable))

        await kit.setSyncError(nil)
        #expect(await rig.store.restore() == .nothingFound)
        // A restore answers the earlier failure.
        #expect(rig.store.state == .none)
    }

    @Test func restoreThatFindsAPurchaseItCantActivateFails() async throws {
        let kit = MockStoreKitClient()
        let rig = try PlusRig(kit: kit)
        rig.api.meAnswer = rig.user(plus: nil)
        await kit.setCurrentEntitlements([rig.transaction()])
        // Every tap re-posts what the platform hasn't confirmed for this account: it answers 409 both times.
        rig.api.plusTransactionAnswers = [.failure(APIError.http(409, "", code: .plusOtherAccount)),
                                          .failure(APIError.http(409, "", code: .plusOtherAccount))]

        #expect(await rig.store.restore() == .failed(.otherAccount))
        #expect(rig.store.state == .failed(.otherAccount))
        // Again (no second sync this launch): the same failure, not "nothing to restore".
        #expect(await rig.store.restore() == .failed(.otherAccount))
        #expect(await kit.syncCount == 1)
        #expect(rig.api.plusPosts.count == 2)
    }

    @Test func modelRestoreCancelledSaysNothingAndAFailureIsItsNotice() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        let rig = try PlusRig(kit: kit)
        rig.api.meAnswer = rig.user(plus: nil)
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await model.appear()

        await kit.setSyncError(StoreKitError.userCancelled)
        await model.restore()
        #expect(!model.presentation.restoreFoundNothing)
        #expect(model.presentation.notice == nil)
        #expect(!model.restoredPlus)

        // The App Store unreachable, twice: its notice each time, never "Nothing to restore".
        await kit.setSyncError(StoreKitError.networkError(URLError(.notConnectedToInternet)))
        for _ in 0..<2 {
            await model.restore()
            #expect(model.presentation.notice?.failure == .storeUnavailable)
            #expect(!model.presentation.restoreFoundNothing)
        }
    }

    @Test func modelRestoreFoundPlusIsAnnouncedAsRestoredAndMarksSeen() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        let rig = try PlusRig(kit: kit)
        await kit.setCurrentEntitlements([rig.transaction()])
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        rig.api.meAnswer = rig.user(plus: rig.active)
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await model.appear()
        #expect(!model.activatedByRestore)

        await model.restore()
        #expect(rig.store.state == .active(rig.active))
        #expect(model.restoredPlus)
        #expect(model.activatedByRestore)
        #expect(!model.presentation.restoreFoundNothing)
        #expect(model.introduction.isSeen)
    }

    @Test func modelPurchaseThatTurnsPlusOnMarksSeenAndIsNoRestore() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        let rig = try PlusRig(kit: kit)
        await kit.enqueuePurchase(.success(.success(rig.transaction())))
        rig.api.plusTransactionAnswers = [.success(rig.active)]
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await model.appear()
        #expect(!model.introduction.isSeen)

        await model.purchase(rig.productID)
        #expect(rig.store.state == .active(rig.active))
        #expect(model.introduction.isSeen)
        #expect(!model.activatedByRestore)
        #expect(model.presentation.mode == .active(rig.active))
    }

    // MARK: prices: the caption, Try again, a reopened sheet

    @Test func stillLoadingCaptionFollowsTheClock() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        let rig = try PlusRig(kit: kit)
        let gate = PlusTestGate()
        rig.api.beforePlusAttempt = { await gate.wait() }
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        let count = min(max(rig.config.productIds.count, 1), 3)

        let appear = Task { await model.appear() }
        try await plusEventually { await gate.waiters == 1 }
        try await plusEventually { rig.clock.pendingSleeps == 1 }
        #expect(model.presentation.subscription == .placeholders(count: count, stillLoading: false))

        rig.clock.advance(by: PlusIntroductionModel.stillLoadingAfter)
        try await plusEventually { model.stillLoading }
        #expect(model.presentation.subscription == .placeholders(count: count, stillLoading: true))

        await gate.open()
        await appear.value
        #expect(!model.stillLoading)
        #expect(model.presentation.subscription
            == .rows(MockPlus.products.map { .init(product: $0, busy: false, disabled: false) }))
    }

    @Test func retryLoadBringsThePricesAfterTheyCouldNotLoad() async throws {
        let kit = MockStoreKitClient()
        await kit.setProductsError(StoreKitError.networkError(URLError(.notConnectedToInternet)))
        let rig = try PlusRig(kit: kit)
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await model.appear()
        #expect(rig.store.state == .failed(.storeUnavailable))
        #expect(model.presentation.subscription == .couldNotLoad)
        #expect(model.presentation.notice == nil)

        await kit.setProductsError(nil)
        await kit.setProducts(MockPlus.products)
        await model.retryLoad()
        #expect(model.presentation.subscription
            == .rows(MockPlus.products.map { .init(product: $0, busy: false, disabled: false) }))
        #expect(model.presentation.notice == nil)
    }

    @Test func clearStoreFailureTakesTheNoticeAndKeepsTheRows() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        await kit.enqueuePurchase(.failure(StoreKitError.networkError(URLError(.notConnectedToInternet))))
        let rig = try PlusRig(kit: kit)
        let model = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await model.appear()
        await model.purchase(rig.productID)
        #expect(model.presentation.notice?.action == .tryAgain)

        await model.clearStoreFailure()
        #expect(model.presentation.notice == nil)
        #expect(model.presentation.subscription
            == .rows(MockPlus.products.map { .init(product: $0, busy: false, disabled: false) }))
    }

    @Test func reopeningDuringAskToBuyKeepsThePendingPanel() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        await kit.enqueuePurchase(.success(.pending))
        let rig = try PlusRig(kit: kit)
        let first = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await first.appear()
        await first.purchase(rig.productID)
        #expect(rig.store.state == .pending)

        // Reopened while the App Store can't be reached: the prices fail, Ask to Buy's pending stays.
        await kit.setProductsError(StoreKitError.networkError(URLError(.notConnectedToInternet)))
        let reopened = PlusIntroductionModel(introduction: PlusIntroduction(env: rig.env, store: rig.store), clock: rig.clock) { true }
        await reopened.appear()
        #expect(rig.store.state == .pending)
        #expect(reopened.presentation.subscription == .panel(.pending))
    }

    @Test func aLoadFailureOverAnotherFailureKeepsThatFailure() async throws {
        let kit = MockStoreKitClient()
        await kit.setProducts(MockPlus.products)
        let rig = try PlusRig(kit: kit)
        await kit.enqueuePurchase(.success(.success(rig.transaction())))
        rig.api.plusTransactionAnswers = [.failure(APIError.http(409, "", code: .plusOtherAccount))]
        await rig.store.loadProducts()
        await rig.store.purchase(rig.productID)
        #expect(rig.store.state == .failed(.otherAccount))

        await kit.setProductsError(StoreKitError.networkError(URLError(.notConnectedToInternet)))
        await rig.store.loadProducts()
        #expect(rig.store.state == .failed(.otherAccount))
    }
}

/// The seen document's shape, read back to check it is in the account's store.
private struct PlusIntroSeenProbe: Codable {
    let seenAt: Date
}
