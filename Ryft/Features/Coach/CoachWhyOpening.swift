// Where "How today was decided" opens (RFT-171, design note §4): from Today's card at the top, and later (step 4) from a
// coach row in Fitness, Nutrition or Sleep at its section. One modifier per presenter, so each tab adds one line.
import SwiftUI

/// The Why sheet's sections that can be opened at.
enum CoachWhySection: Hashable, Sendable {
    case training, recovery, fuel, yesterday
}

/// One opening of the Why sheet: `section` nil opens at the top.
struct CoachWhyOpening: Identifiable, Hashable, Sendable {
    let id = UUID()
    let section: CoachWhySection?

    init(section: CoachWhySection? = nil) {
        self.section = section
    }
}

/// The originating tab's day and score values for the guide.
struct CoachScoreGuideDisplay {
    struct Sleep: Equatable {
        let minutes: Int?
        let need: Int?
        let performance: Int?
    }

    var day: String? = nil
    var readiness: Int? = nil
    var recovery: Int? = nil
    var recoveryConfidence: RecoveryConfidence? = nil
    var sleep: Sleep? = nil
    var strain: Double? = nil

    static var unavailable: Self { Self() }

    func matchingSections(in source: Self) -> Set<ScoreGuideSection> {
        var sections: Set<ScoreGuideSection> = []
        if readiness != nil, readiness == source.readiness { sections.insert(.readiness) }
        if recovery != nil, recovery == source.recovery, recoveryConfidence == source.recoveryConfidence {
            sections.insert(.recovery)
        }
        if sleep != nil, sleep == source.sleep { sections.insert(.sleep) }
        if strain != nil, strain == source.strain { sections.insert(.strain) }
        return sections
    }
}

extension View {
    /// Presents `CoachWhySheet` over this view while `opening` is set. The sheet reads the live `model`, and closes itself
    /// when the brief goes (a `404`, the kill switch, an account change).
    func coachWhySheet(_ opening: Binding<CoachWhyOpening?>, model: CoachBriefModel,
                       guide: @escaping @MainActor () -> CoachScoreGuideDisplay) -> some View {
        modifier(CoachWhySheetPresenter(opening: opening, model: model, guide: guide))
    }
}

private struct CoachWhySheetPresenter: ViewModifier {
    @Binding var opening: CoachWhyOpening?
    let model: CoachBriefModel
    let guide: @MainActor () -> CoachScoreGuideDisplay

    func body(content: Content) -> some View {
        content
            .sheet(item: $opening) { CoachWhySheet(model: model, opening: $0, guide: guide).presentedRoot() }
            .onChange(of: model.isShown) { _, shown in if !shown { opening = nil } }
            .onChange(of: model.owner) { _, _ in opening = nil }
    }
}
