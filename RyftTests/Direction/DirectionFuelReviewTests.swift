#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized) struct DirectionFuelReviewTests {
    @Test func codePreservesLeadingZerosAndRejectsPartialOrMixedInput() {
        for code in ["01234567", "012345678901", "0123456789012", "01234567890123"] {
            #expect(FuelMeasure.isCode(code))
        }
        for code in ["", "1234567", "012345678", "12345ABC", "01234567 ", "012345678901234"] {
            #expect(!FuelMeasure.isCode(code))
        }
    }

    @Test func previewSurfaces() async throws {
        let home = ScrollView {
            DirectionFuelHome(data: .orchardPreview,
                              actions: FuelHomeActions(day: { _ in }, search: { _ in }, scan: {}, meal: { _ in }, water: {}, glass: {}))
                .padding(.horizontal, 14)
        }
        .background(DirectionColor.cloud)
        .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
        try await check(home, "home", height: 1240)
        try await check(home.dynamicTypeSize(.accessibility5), "large", width: 375)
        try await check(home, "english", width: 375, language: "en_US")
        try await check(DirectionScanBoard.controls(barcode: false), "photo")
        try await check(DirectionScanBoard.controls(barcode: true), "barcode")
        try await check(DirectionScanBoard.review(), "review")
        try await check(FuelBalanceSheet(data: .orchardPreview, actions: FuelHomeActions(), macrosFirst: false, finish: { _ in }), "balance")
        try await check(FuelCalendar(data: .orchardPreview, choose: { _ in }), "calendar")
    }

    private func check<V: View>(_ view: V, _ name: String, width: CGFloat = 393, height: CGFloat = 852,
                                language: String = "de_DE") async throws {
        let page = view.directionPresented().environment(\.locale, Locale(identifier: language))
        try await HostedWindow.run(width: width, height: height, page) { host in
            try await host.settle()
            #expect(!host.window.subviews.isEmpty)
            let folder = DirectionSources.repo.appendingPathComponent("build/FuelReview")
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try await host.waitForTransitions()
            try await Task.sleep(for: .milliseconds(1500))
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
        }
    }
}
#endif
