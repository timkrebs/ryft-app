#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Owner decision D12 (21 Dec): the Plus page says what the site says, and Fuel's "AI log" tile is gone.
/// Both are checked on the smallest supported width (375 pt) at the default size and the largest accessibility size.
@MainActor
@Suite(.serialized)
struct DirectionOwnerD12Tests {
    private static let width: CGFloat = 375
    private static let plusLine = [
        "en": "Your scores, your history and the export of your data stay free after the beta too. If RYFT Plus comes later, "
            + "it adds features; it never takes away what you already have.",
        "de": "Deine Werte, dein Verlauf und der Export deiner Daten bleiben auch nach der Beta kostenlos. Wenn später RYFT Plus "
            + "kommt, kommen Funktionen dazu; was du schon hast, bleibt.",
    ]

    @Test(arguments: ["en", "de"], [false, true])
    func plusLineIsTheSitesWordingAndWrapsWhole(_ language: String, largest: Bool) async throws {
        let expected = try #require(Self.plusLine[language])
        let locale = Locale(identifier: language)
        #expect(DirectionUnwiredNotice.localized("everything_you_see_today_stays_free_plus_add", locale: locale) == expected)
        let plus = DirectionRyftPlus(profile: DirectionProfileStore().input(), comingSoon: true)
        try await hosted(plus, language: language, largest: largest) { window in
            let line = try #require(window.node(expected, exactly: true), "The Plus line is on the page")
            #expect(line.frame.minX >= 0 && line.frame.maxX <= Self.width)
            #expect(line.frame.height > 0)
        }
    }

    @Test(arguments: ["en", "de"], [false, true])
    func fuelShowsThreeTilesWithoutAGap(_ language: String, largest: Bool) async throws {
        let locale = Locale(identifier: language)
        let fuel = DirectionTabPage(.fuel, day: DirectionDeviceFixtures.device.day) { DirectionFuel(data: .comingSoon, isComingSoon: true) }
            .directionTabScroll()
        try await hosted(fuel, language: language, largest: largest) { window in
            let tiles = try ["scan", "search", "add_food"].map { key in
                try #require(window.node(DirectionUnwiredNotice.localized(key, locale: locale), exactly: true), "\(key) tile")
            }
            for label in ["AI log", "Log with AI", "KI-Log", "KI-Eintrag"] {
                #expect(window.node(label, exactly: true) == nil, "\(label) is gone")
            }
            let frames = tiles.map(\.frame)
            let widths = frames.map(\.width)
            #expect(widths.allSatisfy { abs($0 - widths[0]) < 1 }, "Equal tile widths: \(widths)")
            #expect(frames.allSatisfy { $0.width >= 44 && $0.height >= 44 })
            if largest {
                // One tile per row, each as wide as the row: no orphan beside an empty slot.
                #expect(zip(frames, frames.dropFirst()).allSatisfy { $0.maxY <= $1.minY }, "Stacked: \(frames)")
                #expect(frames.allSatisfy { abs($0.minX - frames[0].minX) < 1 })
                #expect(frames[0].width > Self.width / 2)
            } else {
                // One row of three that spans the row: the right edge lines up with the cards above, no empty fourth slot.
                #expect(frames.allSatisfy { abs($0.minY - frames[0].minY) < 1 }, "One row: \(frames)")
                let left = try #require(frames.first).minX, right = try #require(frames.last).maxX
                #expect(abs(left - (Self.width - right)) < 1, "Row is centred: \(left) / \(Self.width - right)")
            }
        }
    }

    private func hosted(_ view: some View, language: String, largest: Bool, body: (HostedWindow) async throws -> Void) async throws {
        let content = view.directionPresented().environment(\.locale, Locale(identifier: language))
            .onPreferenceChange(Text.LayoutKey.self) { layouts in
                for item in layouts where item.layout.isTruncated {
                    Issue.record("Truncated text in \(language)\(largest ? " AX5" : ""): \(item.layout)")
                }
            }
        try await HostedWindow.run(width: Self.width, height: largest ? 4000 : 1600, typeSize: largest ? .accessibility5 : .large,
                                   category: largest ? .accessibilityExtraExtraExtraLarge : .large, deviceInsets: .zero, content) { window in
            try await window.settle()
            try await body(window)
        }
    }
}
#endif
