import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Writes the Hydration previews (B1) as PNGs, whole pages, at the default size and at AX3, in English and German, when
/// `HYDRATION_SHOTS_DIR` is set; otherwise does nothing. For comparing with the brand board before and after a change:
/// `TEST_RUNNER_HYDRATION_SHOTS_DIR=<dir> xcodebuild … -only-testing:RyftTests/HydrationShotsTests test-without-building`.
/// Drawn from a real window (`drawHierarchy`); not a golden-file test.
@MainActor
@Suite("Hydration B1: card, banner, sheets and stickers, shots", .serialized)
struct HydrationShotsTests {
    nonisolated static let screens = ["card", "card-fallback", "card-offline", "banner", "duplicate", "portion",
                                      "setup", "edit", "restore", "list-empty", "list", "list-deleted"]

    private static func view(_ name: String) -> AnyView {
        switch name {
        case "card": return AnyView(HydrationMock.card())
        case "card-fallback": return AnyView(HydrationMock.card(.fallback))
        case "card-offline": return AnyView(HydrationMock.card(.offline))
        case "banner":
            return AnyView(DarkPreview {
                HydrationLogBanner(banner: HydrationMock.banner, adjust: {}, undo: {}, dismiss: {})
            })
        case "duplicate":
            return AnyView(DarkPreview {
                HydrationDuplicateSheet(tag: HydrationMock.bottle, logAgain: {}, changeLast: {}, deleteLast: {})
            })
        case "portion": return AnyView(DarkPreview { HydrationPortionSheet(tag: HydrationMock.bottle) { _ in } })
        case "setup": return AnyView(HydrationMock.setup(.setup))
        case "edit": return AnyView(HydrationMock.setup(.edit(1)))
        case "restore": return AnyView(HydrationMock.setup(.restore(2)))
        case "list-empty": return AnyView(HydrationMock.list(.empty))
        case "list": return AnyView(HydrationMock.list(.normal))
        default: return AnyView(HydrationMock.list(.deleted))
        }
    }

    @Test(arguments: screens)
    func writeScreen(_ name: String) async throws {
        guard let dir = ProcessInfo.processInfo.environment["HYDRATION_SHOTS_DIR"] else { return }
        for language in ["en", "de"] {
            for (size, typeSize, category) in [("default", DynamicTypeSize.large, UIContentSizeCategory.large),
                                               ("ax3", .accessibility3, .accessibilityExtraLarge)] {
                try await HostedWindow.run(width: 390, height: 844, typeSize: typeSize, category: category,
                                           Self.view(name).toggleStyle(.ryft)
                                               .environment(\.locale, Locale(identifier: language))) { w in
                    try await w.settle()
                    try await w.settle()
                    let image = try await PagedWindowShot.image(w)
                    let data = try #require(image.pngData())
                    try data.write(to: URL(fileURLWithPath: "\(dir)/\(name)-\(language)-\(size).png"))
                }
            }
        }
    }
}
