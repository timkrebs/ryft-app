#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor @Suite(.serialized) struct SummitAvailabilityTests {
    private let locale = Locale(identifier: "de_DE")
    private let monthly = PlusProduct(id: "month", displayName: "Month", displayPrice: "4,99 €", period: .init(value: 1, unit: .month))
    private let annual = PlusProduct(id: "year", displayName: "Year", displayPrice: "39,99 €", period: .init(value: 1, unit: .year))

    private func view(_ items: [PlusProduct], state: PlusState = .none, configured: Set<String> = ["year", "month", "extra"],
                      included: [PlusIntroFeature] = [.photoMeals], canPresent: Bool = true, canRestore: Bool = true,
                      restoring: Bool = false, busy: String? = nil, load: PlusIntroductionPresentation.LoadPhase = .loaded)
        -> DirectionLiveSummit.Snapshot {
        let profile = PlusProfilePresentation(.init(state: state, canRestore: canRestore, canPresentOffer: canPresent))
        let offer = PlusIntroductionPresentation(.init(state: state, products: items, load: load,
                                                       busyProductID: busy, restoring: restoring))
        let catalog = DirectionLiveSummit.Catalog(features: .init(included: included), configured: configured, canPresent: canPresent)
        return DirectionLiveSummit.project(state: state, profile: profile, offer: offer, catalog: catalog, locale: locale)
    }

    @Test func gateIsClosedEvenWithFlags() {
        let rig = DirectionLiveHostedTests.Rig(extraFlags: [.plusEnabled: true, .coachEnabled: true, .nutritionRecognition: true])
        let profile = DirectionLiveProfile(state: rig.state, screens: rig.screens, locale: locale)
        let input = DirectionLiveSummit(profile: profile).current
        #expect(input.products.isEmpty && input.features.isEmpty)
        #expect(!input.canManage && !input.canRestore && !input.active)
    }

    @Test func shippedAndPaidAreDistinctFromUsable() {
        let config = PlusConfig(productIds: ["month"], subscriptionGroupId: nil,
                                features: [PlusFeature.nutritionPhoto.key: false, PlusFeature.coachNote.key: true])
        let catalog = PlusIntroFeatures.resolve(config: config) { _ in .usable }
        #expect(catalog.included.isEmpty && catalog.later == [.coachNote])
        let empty = view([monthly], included: catalog.included)
        #expect(empty.features.isEmpty && empty.products.isEmpty)
        let coach = view([annual], included: [.coachNote, .weeklyReview, .proposals, .ask])
        #expect(coach.features.isEmpty && coach.products.isEmpty)
        let photo = view([annual], included: [.coachNote, .photoMeals])
        #expect(photo.features.count == 1 && photo.features.first?.icon == .camera)
        let gated = view([monthly], canPresent: false)
        #expect(gated.products.isEmpty && gated.features.isEmpty && gated.canRestore)
    }

    @Test func productIdentityAndPriceMustStillMatch() throws {
        let extra = PlusProduct(id: "extra", displayName: "", displayPrice: "12,99 €", period: .init(value: 3, unit: .month))
        let candidate = view([annual, monthly, extra])
        #expect(candidate.products.map(\.id) == ["year", "month", "extra"])
        let selection = try #require(candidate.products.first)
        #expect(view([monthly, annual]).stillAvailable(selection))
        #expect(!view([monthly]).stillAvailable(selection))
        #expect(!view([annual], configured: []).stillAvailable(selection))
        let repriced = PlusProduct(id: annual.id, displayName: annual.displayName, displayPrice: "41,99 €", period: annual.period)
        #expect(!view([repriced]).stillAvailable(selection))
        #expect(view([annual, repriced]).products.isEmpty)
        #expect(candidate.products.last?.title != extra.id)
        #expect(candidate.products.last?.priceLine.contains(extra.displayPrice) == true)
        let missing = PlusProduct(id: "extra", displayName: "N", displayPrice: "2,99 €", period: nil)
        #expect(view([missing]).products.isEmpty)
        #expect(view([missing, monthly]).products.map(\.id) == ["month"])
        #expect(view([annual], load: .loading).products.isEmpty)
        #expect(view([annual], load: .couldNotLoad).products.isEmpty)
    }

    @Test func noSecondPurchaseAndNoEarlyActivation() throws {
        let selection = try #require(view([annual]).products.first)
        for snapshot in [view([annual], busy: annual.id), view([annual, monthly], busy: monthly.id), view([annual], restoring: true)] {
            #expect(!snapshot.stillAvailable(selection) && !snapshot.canRestore)
        }
        let states: [PlusState] = [.unknown, .activating, .pending, .failed(.unverified), .failed(.notConfirmed), .failed(.otherAccount)]
        for state in states {
            let input = view([annual], state: state)
            #expect(input.products.isEmpty && !input.active)
        }
    }

    @Test func grantsStorePlansAndStaleStatus() {
        let end = Date(timeIntervalSince1970: 1_900_000_000)
        let grant = Plus(active: true, source: .grant, product: nil, expiresAt: end, willRenew: false, inGrace: false, environment: nil)
        let store = Plus(active: true, source: .appStore, product: annual.id, expiresAt: end, willRenew: true, inGrace: false, environment: .sandbox)
        let granted = view([annual], state: .active(grant))
        #expect(granted.active && granted.products.isEmpty && !granted.canManage && !granted.canRestore)
        let subscriber = view([annual], state: .active(store), canPresent: false)
        #expect(subscriber.active && subscriber.products.isEmpty && subscriber.sandbox && subscriber.canManage)
        #expect(subscriber.profileDetail == PlusCopy(locale: locale).slotDetail(.renews(end)))
        let stale = view([annual], state: .stale(store, asOf: end))
        #expect(!stale.active && stale.products.isEmpty && stale.canManage)
        #expect(stale.profileDetail == PlusCopy(locale: locale).slotDetail(.notConfirmed(asOf: end)))
    }
}
#endif
