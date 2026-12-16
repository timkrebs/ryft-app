import Foundation
import Testing

@MainActor
struct DirectionWelcomeFrameTests {
    @Test func recoverySummaryUsesPlainText() throws {
        let picture = try read("Screens/Onboarding/DirectionWelcomePicture.swift")
        #expect(picture.contains(#"Text("recovery_is_high", tableName: "Direction").directionText(.bodyMStrong)"#))
        #expect(!picture.contains("DirectionDetailState("))
    }

    @Test func sleepAndStrainUseTheNarrowerEnglishSubtitleMeasure() throws {
        let welcome = try read("Screens/Onboarding/DirectionOnboardingWelcome.swift")
        let metrics = try read("Design/DirectionOnboardingMetrics.swift")
        #expect(welcome.contains("page != .recovery && locale.language.languageCode == .english"))
        #expect(welcome.contains(".padding(.trailing, longEnglishSubtitle ? metrics.welcomeLongSubtitleInset : metrics.rowGap)"))
        #expect(metrics.contains("welcomeLongSubtitleInset: CGFloat = 24"))
    }

    private func read(_ path: String) throws -> String {
        try String(contentsOf: DirectionSources.repo.appendingPathComponent("Ryft/Direction/" + path), encoding: .utf8)
    }
}
