import SwiftUI

enum TodayCompactPreviewScenario {
    case scored, checkInDue, missing

    @MainActor
    func state() -> AppState {
        let state = AppState.preview(flags: [.todayRedesign: true, .structureV2: true, .todayRecommendation: true,
                                             .recoveryCheckin: self == .checkInDue],
                                     scenario: self == .missing ? .pendingNoPrevious : nil)
        // The demo platform serves no brief until a scenario is set (as `coachBriefState` in TodayView's previews).
        (state.env.api as? MockPlatformAPI)?.coachBriefScenario = .mara
        if self == .checkInDue {
            var detail = MockData.todayDetail
            detail.score.readiness = nil
            detail.score.recovery = nil
            state.history = Array(MockData.history.dropLast()) + [detail.score]
            state.today = detail
            (state.env.api as? MockPlatformAPI)?.recoveryStatusOverride = RecoveryStatus(
                date: detail.score.day, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil
            )
        }
        return state
    }

    @MainActor
    func view(locale: Locale = Locale(identifier: "en_US"), scheme: ColorScheme = .dark) -> some View {
        RootTabs()
            .previewEnvironment(state())
            .environment(\.locale, locale)
            .environment(\.colorScheme, scheme)
            .preferredColorScheme(scheme)
    }
}

#Preview("Compact Today · EN · dark") {
    TodayCompactPreviewScenario.scored.view()
}

#Preview("Compact Today · DE · light · AX3") {
    TodayCompactPreviewScenario.scored.view(locale: Locale(identifier: "de_DE"), scheme: .light)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Compact Today · check-in due") {
    TodayCompactPreviewScenario.checkInDue.view(locale: Locale(identifier: "de_DE"))
}

#Preview("Compact Today · missing scores") {
    TodayCompactPreviewScenario.missing.view()
}

private struct TodayCompactComponentPreview: View {
    @Environment(\.locale) private var locale

    var body: some View {
        let score = MockData.todayScore
        let brief = MockCoach.presentation(.mara, locale: locale).card(setup: nil, style: .compact)
        let tiles = TodayTilesContent(recovery: score.recovery, hrvWeek: [], sleepMinutes: score.sleepActualMin,
                                      sleepWeek: TodaySleepWeek(nights: []), strain: score.strain, isEarlierDay: false)
        ScrollView {
            VStack(spacing: TodayLayout.Compact.tilesToBrief) {
                OrbitGauge(mode: .scored(.previewScored), size: .compactHero, showsCaption: false)
                OrbitGauge(mode: .scored(.empty), size: .compactHero, showsCaption: false, compactCentreIsAction: true)
                    .overlay { TodayOrbitCheckinButton {} }
                TodayCompactTiles(content: tiles, sleep: TodayCompactSleep(score: score), open: { _ in }, explain: { _ in })
                BriefCard(brief, onWhy: {}) {
                    NoteBlock(MockCoach.note(.fresh, locale: locale), onNumber: { _ in }, onShowSources: {})
                }
                BriefStatusControl(brief.status, centered: true) {}
            }
            .padding(Theme.Metrics.screenPadding)
        }
        .background(Theme.background)
    }
}

#Preview("Compact Today components · EN · dark") {
    TodayCompactComponentPreview()
        .environment(\.locale, Locale(identifier: "en_US"))
        .preferredColorScheme(.dark)
}

#Preview("Compact Today components · DE · light · AX3") {
    TodayCompactComponentPreview()
        .environment(\.locale, Locale(identifier: "de_DE"))
        .preferredColorScheme(.light)
        .dynamicTypeSize(.accessibility3)
}
