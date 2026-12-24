#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized) struct SummitOfferTests {
    @Test func catalogAndAccessibleRows() {
        let catalog = SummitOffer.Feature.allCases
        #expect(catalog.filter(\.shared) == [.daily, .training, .manual, .buddy])
        #expect(catalog.filter { !$0.shared } == [.chat, .notes, .analysis, .plan, .scan, .nutrition])
        for item in catalog {
            #expect(item.spoken.contains(item.title))
            #expect(!item.title.hasPrefix("summit_offer_"))
        }
    }

    @Test func samplePricesUseDecimalAmounts() throws {
        let offer = SummitOffer()
        #expect(!offer.active && offer.annual)
        let german = Locale(identifier: "de_DE")
        #expect(offer.plan.charge(locale: german).contains("39,99"))
        #expect(SummitOffer.Tariff.price(offer.plan.equivalent, locale: german).contains("3,33"))
        let savings = try #require(offer.plan.savings)
        #expect(savings > Decimal(33) / 100 && savings < Decimal(334) / 1000)
        #expect(savings.formatted(.percent.precision(.fractionLength(0)).locale(german)).contains("33"))
        offer.select(.monthly)
        #expect(offer.plan.savings == nil)
        #expect(offer.plan.charge(locale: german).contains("4,99"))
        #expect(offer.plan.charge(locale: Locale(identifier: "en_US")).contains("4.99"))
        #expect(!offer.active)
    }

    @Test func staleSelectionsAndRepeatedConfirmationCannotActivateTwice() {
        let offer = SummitOffer()
        let stale = offer.plan
        offer.select(.monthly)
        #expect(!offer.activate(.purchase, confirming: stale))
        #expect(offer.activate(.purchase, confirming: .monthly))
        #expect(!offer.activate(.purchase, confirming: .monthly))
        #expect(!offer.activate(.restored, confirming: .monthly))
        offer.select(.annual)
        #expect(offer.plan == .monthly && offer.activation == .purchase)
        offer.end()
        #expect(!offer.active && offer.activation == nil)
        #expect(offer.activate(.restored, confirming: .monthly))
        #expect(offer.activation == .restored)
        #expect(!SummitOffer().active)
    }

    private struct Harness: View {
        let model: SummitModel
        var body: some View {
            if let route = model.current {
                SummitOfferDetail(model: model, route: route).id(route)
            }
        }
    }

    private func tap(_ id: String, in host: HostedWindow) async throws {
        let key = "summit.offer." + id
        try await host.wait(key) { host.nodes().contains { $0.identifier == key } }
        let button = try #require(host.nodes().first { $0.identifier == key })
        #expect(button.isEnabled)
        try #require(button.activate())
    }

    @Test func freeComparisonAndDemoPurchase() async throws {
        let model = SummitModel()
        model.day = 2
        model.kind = .moa
        model.present(.compare)
        let page = Harness(model: model).directionPresented().environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 393, height: 852, page) { host in
            try await tap("free", in: host)
            #expect(model.current == .free && !model.offer.active)
            try await tap("compare", in: host)
            #expect(model.current == .compare && model.path.isEmpty)
            try await tap("prices", in: host)
            try await tap("monthly", in: host)
            #expect(model.current == .prices && !model.offer.annual && !model.offer.active)
            try await tap("legal", in: host)
            try await tap("return", in: host)
            #expect(model.current == .prices && !model.offer.annual)
            try await tap("buy", in: host)
            try await tap("cancel", in: host)
            #expect(model.current == .prices && !model.offer.annual && !model.offer.active)
            try await tap("buy", in: host)
            try await tap("confirm", in: host)
            #expect(model.current == .success && model.offer.activation == .purchase)
            try await tap("coach", in: host)
            #expect(model.current == nil && model.offer.active && model.day == 2 && model.kind == .moa)
            model.present(.compare)
            try await tap("account", in: host)
            try await tap("end", in: host)
            #expect(model.current == nil && !model.offer.active && model.kind == .moa)
        }
    }

    @Test func restoreRequiresAFoundSubscription() async throws {
        let model = SummitModel()
        model.kind = nil
        model.present(.prices)
        let page = Harness(model: model).directionPresented().environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 375, height: 812, page) { host in
            try await tap("restore", in: host)
            try await tap("cancel", in: host)
            #expect(model.current == .prices && !model.offer.active)
            try await tap("restore", in: host)
            try await tap("none", in: host)
            try await tap("return", in: host)
            #expect(model.current == .prices && !model.offer.active)
            try await tap("restore", in: host)
            try await tap("error", in: host)
            try await tap("retry", in: host)
            #expect(model.current == .restore && !model.offer.active)
            try await tap("found", in: host)
            #expect(model.current == .success && model.offer.active && model.offer.activation == .restored)
            try await tap("coach", in: host)
            #expect(model.current == nil && model.kind == nil)
        }
    }

    @Test func offerSurfaces() async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/SummitReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        let routes: [SummitRoute] = [.compare, .prices, .prices, .buy, .success, .account, .free, .restore, .legal]
        for (index, route) in routes.enumerated() {
            let model = SummitModel()
            model.present(route)
            if index >= 2 { model.offer.select(.monthly) }
            if route == .account || route == .success { _ = model.offer.activate(.purchase, confirming: model.offer.plan) }
            let page = Harness(model: model).directionPresented().environment(\.directionQuietMotion, true)
            try await HostedWindow.run(width: 377, height: 825, page) { host in
                try await host.settle()
                #expect(!host.nodes().isEmpty)
                let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                    host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
                }
                try #require(image.pngData()).write(to: folder.appendingPathComponent("offer-\(22 + index).png"))
            }
        }
    }
}
#endif
