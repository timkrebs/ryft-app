import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
struct RyftTypeTests {
    @Test func typeMatchesTheTwelveFigmaStyles() {
        typealias Row = (RyftType, RyftType.Family, Font.Weight, CGFloat, CGFloat, CGFloat, String, Font.TextStyle?)
        let rows: [Row] = [
            (.hero, .inter, .medium, 48, 47.04, -1.44, "Inter28pt-Medium", .largeTitle),
            (.heroSmall, .inter, .medium, 40, 39.20, -1.20, "Inter28pt-Medium", .largeTitle),
            (.heading, .inter, .semibold, 28, 30.80, -0.56, "Inter28pt-SemiBold", .title),
            (.headingSmall, .inter, .semibold, 24, 26.40, -0.48, "Inter28pt-SemiBold", .title2),
            (.cardTitle, .inter, .medium, 18, 21.60, -0.18, "Inter18pt-Medium", .headline),
            (.wordmark, .inter, .semibold, 18, 18, -1.44, "Inter18pt-SemiBold", nil),
            (.body, .inter, .regular, 15, 21.75, 0, "Inter18pt-Regular", .body),
            (.bodySmall, .inter, .regular, 14, 20.30, 0, "Inter18pt-Regular", .subheadline),
            (.button, .inter, .medium, 14, 14, 0, "Inter18pt-Medium", .body),
            (.utility, .plexMono, .regular, 11, 13.20, 0, "IBMPlexMono", .caption2),
            (.utilityCaps, .plexMono, .regular, 11, 13.20, 0.44, "IBMPlexMono", .caption2),
            (.micro, .plexMono, .medium, 10, 11.00, 0.40, "IBMPlexMono-Medm", .caption2),
        ]
        #expect(rows.map { $0.0 } == RyftType.allCases)
        for (type, family, weight, size, height, tracking, name, style) in rows {
            #expect(type.family == family && type.weight == weight && type.size == size, "\(type)")
            #expect(abs(type.lineHeight - height) < 0.0001)
            #expect(abs(type.tracking(atSize: size) - tracking) < 0.0001)
            #expect(type.postScriptName == name && type.relativeTo == style)
            #expect(type.isUppercased == (type == .utilityCaps || type == .micro))
            #expect(RyftType.scaledSize(type, for: .large) == size)
            let ax3 = RyftType.scaledSize(type, for: .accessibility3)
            #expect(type == .wordmark ? ax3 == size : ax3 > size)
            #expect(abs(type.tracking(atSize: ax3) - ax3 * tracking / size) < 0.0001)
        }
    }

    @Test func allSevenRegisteredFacesLoad() throws {
        let files = try #require(Bundle.main.object(forInfoDictionaryKey: "UIAppFonts") as? [String])
        let faces = [
            "Inter_18pt-Regular.ttf": "Inter18pt-Regular",
            "Inter_18pt-Medium.ttf": "Inter18pt-Medium",
            "Inter_18pt-SemiBold.ttf": "Inter18pt-SemiBold",
            "Inter_28pt-Medium.ttf": "Inter28pt-Medium",
            "Inter_28pt-SemiBold.ttf": "Inter28pt-SemiBold",
            "IBMPlexMono-Regular.otf": "IBMPlexMono",
            "IBMPlexMono-Medium.otf": "IBMPlexMono-Medm",
        ]
        for (file, name) in faces {
            #expect(files.contains(file))
            #expect(UIFont(name: name, size: 15)?.fontName == name)
        }
    }
}
