import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Set MEAL_PHOTO_SHOTS_DIR, or place .capture in build/previews/meal-photo, to write the review PNGs.
@MainActor
@Suite("Meal photo screen captures", .serialized)
struct MealPhotoShotsTests {
    nonisolated static let screens = [
        "entry", "analysing", "review", "review-ready", "review-personal", "nothing-found", "failed", "no-connection",
        "consent", "profile",
    ]

    private static var shotsDirectory: URL? {
        if let dir = ProcessInfo.processInfo.environment["MEAL_PHOTO_SHOTS_DIR"] {
            return URL(fileURLWithPath: dir, isDirectory: true)
        }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let dir = root.appendingPathComponent("build/previews/meal-photo")
        return FileManager.default.fileExists(atPath: dir.appendingPathComponent(".capture").path) ? dir : nil
    }

    @Test(arguments: screens)
    func writeScreen(_ name: String) async throws {
        guard let directory = Self.shotsDirectory else { return }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let isReview = name.hasPrefix("review")
        var variants: [(String, DynamicTypeSize, UIContentSizeCategory, Locale)] = [
            ("en", .large, .large, Locale(identifier: "en")),
        ]
        if name == "review" || name == "review-personal" || name == "consent" {
            variants += [
                ("en-ax5", .accessibility5, .accessibilityExtraExtraExtraLarge, Locale(identifier: "en")),
                ("de", .large, .large, Locale(identifier: "de")),
                ("de-ax5", .accessibility5, .accessibilityExtraExtraExtraLarge, Locale(identifier: "de")),
            ]
        }
        if name == "review-ready" {
            variants.append(("en-ax5", .accessibility5, .accessibilityExtraExtraExtraLarge, Locale(identifier: "en")))
        }
        for (suffix, typeSize, category, locale) in variants {
            try await HostedWindow.run(width: 390, height: 844, typeSize: typeSize, category: category,
                                       // A hosted window has no SwiftUI scene, so `scenePhase` isn't `.active` and the
                                       // privacy cover (F3) would hide the flow; the app's own scene is active.
                                       MealPhotoPreview.screen(name).environment(\.locale, locale)
                                           .environment(\.scenePhase, .active)
                                           .environment(\.colorScheme, .dark).tint(Theme.textPrimary)) { window in
                try await window.settle()
                try await window.settle()
                let image = try await PagedWindowShot.image(
                    window, coveredTop: isReview ? PinnedBarSpec.topPadding
                        : min(PinnedBarSpec.topPadding, SheetFrameSpec.bodyInsets.top),
                    respectsBottomInset: isReview)
                let png = try #require(image.pngData())
                try png.write(to: directory.appendingPathComponent("\(name)-\(suffix).png"))
            }
        }
    }
}
