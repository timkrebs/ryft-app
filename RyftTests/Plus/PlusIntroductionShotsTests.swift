import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Writes the Plus introduction's states (ui-spec D) and its three components as 3x PNGs, whole pages
/// (`PagedWindowShot`), in English and German, at the default size and at AX3, when `PLUS_SHOTS_DIR` is set (or a `.capture`
/// file is in the checkout's `build/previews/plus-intro/`); otherwise does nothing. For comparing with the brand board and the spec before a change ships:
/// `TEST_RUNNER_PLUS_SHOTS_DIR=<dir> xcodebuild … -only-testing:RyftTests/PlusIntroductionShotsTests test-without-building`
/// (`TEST_RUNNER_PLUS_SHOTS_ONLY=offer,active` draws a subset). Drawn from a real window; not a golden-file test.
@MainActor
@Suite("RFT-144: Plus introduction, shots", .serialized)
struct PlusIntroductionShotsTests {
    nonisolated static let screens = MockPlus.introductionStates.map(\.name) + ["teaser", "product-rows", "panels"]

    private static func view(_ name: String) -> AnyView {
        switch name {
        case "teaser":
            return board(Card {
                VStack(alignment: .leading, spacing: 12) {
                    Text(verbatim: "Ease off today").font(.ryft(.title)).foregroundStyle(Theme.textPrimary)
                    Text(verbatim: "Confidence: medium · 5 of 7 nights").font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
                    PlusTeaserRow {}
                }
            })
        case "product-rows":
            return AnyView(ProductRowsBoard())
        case "panels":
            return board(VStack(spacing: 12) {
                PlusOutlinePanel.pending
                PlusOutlinePanel.activating
                PlusProductPlaceholders(count: 2)
            })
        default:
            return AnyView(PlusIntroductionPreview.content(name))
        }
    }

    private static func board(_ content: some View) -> AnyView {
        AnyView(ScrollView {
            content
                .padding(.horizontal, Theme.Metrics.screenPadding)
                .padding(.vertical, 24)
        }
        .background(Theme.background.ignoresSafeArea()))
    }

    /// `PLUS_SHOTS_DIR`, or the checkout's `build/previews/plus-intro/` when a `.capture` file is in it (a simulator reads the
    /// Mac's disk; for runs that can't set the runner's environment).
    private static var shotsDirectory: String? {
        if let dir = ProcessInfo.processInfo.environment["PLUS_SHOTS_DIR"] { return dir }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let dir = root.appendingPathComponent("build/previews/plus-intro")
        return FileManager.default.fileExists(atPath: dir.appendingPathComponent(".capture").path) ? dir.path : nil
    }

    @Test(arguments: screens)
    func writeScreen(_ name: String) async throws {
        let env = ProcessInfo.processInfo.environment
        guard let dir = Self.shotsDirectory else { return }
        if let only = env["PLUS_SHOTS_ONLY"], !only.split(separator: ",").contains(Substring(name)) { return }
        let variants: [(String, DynamicTypeSize, UIContentSizeCategory, Locale)] = [
            ("en", .large, .large, Locale(identifier: "en_US")),
            ("en-ax3", .accessibility3, .accessibilityExtraLarge, Locale(identifier: "en_US")),
            ("de", .large, .large, Locale(identifier: "de_DE")),
            ("de-ax3", .accessibility3, .accessibilityExtraLarge, Locale(identifier: "de_DE")),
        ]
        for (suffix, typeSize, category, locale) in variants {
            try await HostedWindow.run(width: 390, height: 844, typeSize: typeSize, category: category,
                                       Self.view(name).environment(\.locale, locale)
                                           .environment(\.colorScheme, .dark).tint(Theme.textPrimary)) { w in
                try await w.settle()
                try await w.settle()
                let image = try await PagedWindowShot.image(w)
                let data = try #require(image.pngData())
                try data.write(to: URL(fileURLWithPath: "\(dir)/\(name)-\(suffix).png"))
            }
        }
    }
}

/// Monthly and yearly, one confirming with the other held, a quarter with a long name, in the locale's words.
private struct ProductRowsBoard: View {
    @Environment(\.locale) private var locale

    var body: some View {
        let copy = PlusCopy(locale: locale)
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: PlusProductRowSpec.spacing) {
                    ForEach(MockPlus.products) { product in
                        PlusProductRow(name: product.displayName, priceLine: copy.priceLine(product) ?? "") {}
                    }
                }
                VStack(spacing: PlusProductRowSpec.spacing) {
                    PlusProductRow(name: MockPlus.monthly.displayName, priceLine: copy.priceLine(MockPlus.monthly) ?? "",
                                   busy: true) {}
                    PlusProductRow(name: MockPlus.yearly.displayName, priceLine: copy.priceLine(MockPlus.yearly) ?? "") {}
                        .disabled(true)
                }
                PlusProductRow(name: "RYFT Plus Quarterly, billed every three months",
                               priceLine: copy.priceLine("$11.99", period: PlusPeriod(value: 3, unit: .month))) {}
            }
            .padding(.horizontal, Theme.Metrics.screenPadding)
            .padding(.vertical, 24)
        }
        .background(Theme.background.ignoresSafeArea())
    }
}
