import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct RyftTokenTests {
    private typealias Palette = Theme.Ryft

    @Test func colourSetsMatchTheDesign() throws {
        let expected: [(String, Color, UInt32)] = [
            ("RyftPaper", Palette.paper, 0xFFFFFF), ("RyftPanel", Palette.panel, 0xF0F5EF),
            ("RyftLine", Palette.line, 0xCDD7CD), ("RyftInk", Palette.ink, 0x101611),
            ("RyftMuted", Palette.muted, 0x505B52), ("RyftForest", Palette.forest, 0x154E42),
            ("RyftRecoveryPrimary", Palette.recoveryPrimary, 0x5CC68B), ("RyftRecoveryTint", Palette.recoveryTint, 0xBDF2C5),
            ("RyftSleepPrimary", Palette.sleepPrimary, 0xB0CDF0), ("RyftSleepTint", Palette.sleepTint, 0xC6E4FF),
            ("RyftStrainPrimary", Palette.strainPrimary, 0xEDAC65), ("RyftStrainTint", Palette.strainTint, 0xFFDDB0),
            ("RyftWorkoutsPrimary", Palette.workoutsPrimary, 0xB99BEA), ("RyftWorkoutsTint", Palette.workoutsTint, 0xE5D5FF),
            ("RyftNutritionPrimary", Palette.nutritionPrimary, 0xE097BC), ("RyftNutritionTint", Palette.nutritionTint, 0xFFDAEA),
        ]
        #expect(expected.map { $0.0 } == Palette.colourSetNames)
        let catalog = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Ryft/Assets.xcassets")
        let sets = try FileManager.default.contentsOfDirectory(at: catalog, includingPropertiesForKeys: [.isDirectoryKey])
            .filter { url in
                guard url.pathExtension == "colorset", url.lastPathComponent.hasPrefix("Ryft") else { return false }
                return try url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true
            }
            .map { $0.deletingPathExtension().lastPathComponent }
        #expect(sets.count == 16)
        #expect(Set(sets) == Set(Palette.colourSetNames))
        for (name, color, hex) in expected {
            // Light only (ADR 0031 §1): one universal value, no dark or contrast variant.
            let json = try Data(contentsOf: catalog.appendingPathComponent("\(name).colorset/Contents.json"))
            let entries = try #require((try JSONSerialization.jsonObject(with: json) as? [String: Any])?["colors"] as? [[String: Any]])
            #expect(entries.count == 1 && entries.allSatisfy { $0["appearances"] == nil && $0["idiom"] as? String == "universal" },
                    "\(name) has \(entries.count) entries")
            #expect(color == Color(name))
            let actual = NocturneTokenTests.resolve(color)
            #expect(NocturneTokenTests.describe(actual) == NocturneTokenTests.describe(NocturneTokenTests.rgba(hex)), "\(name)")
        }
    }

    @Test func topicAndMuscleMappings() {
        let topics: [(RyftTopic, Color, Color, Color)] = [
            (.recovery, Palette.recoveryPrimary, Palette.recoveryTint, Palette.forest),
            (.sleep, Palette.sleepPrimary, Palette.sleepTint, Palette.ink),
            (.strain, Palette.strainPrimary, Palette.strainTint, Palette.ink),
            (.workouts, Palette.workoutsPrimary, Palette.workoutsTint, Palette.ink),
            (.nutrition, Palette.nutritionPrimary, Palette.nutritionTint, Palette.ink),
        ]
        #expect(topics.map { $0.0 } == RyftTopic.allCases)
        for (topic, primary, tint, text) in topics {
            #expect(Palette.primary(topic) == primary)
            #expect(Palette.tint(topic) == tint)
            #expect(Palette.textOnTint(topic) == text)
        }
        #expect(Palette.muscle(.fresh) == Palette.recoveryPrimary)
        #expect(Palette.muscle(.recovering) == Palette.workoutsPrimary)
        #expect(Palette.muscle(.fatigued) == Palette.strainPrimary)
    }

    @Test func layoutAndAppearance() {
        #expect(Palette.grid == 4)
        #expect([0, 1, 3, 5].map(Palette.space) == [0, 4, 12, 20])
        #expect(Palette.lineWidth == 1)
        #expect(Palette.screenPadding == 20)
        #expect(Palette.buttonMinHeight == 52)
        #expect(Palette.chipMinHeight == 36)
        #expect(Palette.switchSize == CGSize(width: 46, height: 28))
        #expect(Palette.tabBarMinHeight == 64)
        #expect(Palette.headerMinHeight == 44)
        #expect(Theme.Metrics.minHitTarget == 44)
        #expect(RyftDesign.colorScheme(false) == .dark)
        #expect(RyftDesign.colorScheme(true) == .light)
        #expect(!RyftDesign.acceptsRemote)
    }
}
