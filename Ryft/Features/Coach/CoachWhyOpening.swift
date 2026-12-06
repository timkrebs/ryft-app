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

extension View {
    /// Presents `CoachWhySheet` over this view while `opening` is set. The sheet reads the live `model`, and closes itself
    /// when the brief goes (a `404`, the kill switch, an account change).
    func coachWhySheet(_ opening: Binding<CoachWhyOpening?>, model: CoachBriefModel) -> some View {
        modifier(CoachWhySheetPresenter(opening: opening, model: model))
    }
}

private struct CoachWhySheetPresenter: ViewModifier {
    @Binding var opening: CoachWhyOpening?
    let model: CoachBriefModel

    func body(content: Content) -> some View {
        content
            .sheet(item: $opening) { CoachWhySheet(model: model, opening: $0).presentedRoot() }
            .onChange(of: model.isShown) { _, shown in if !shown { opening = nil } }
            .onChange(of: model.owner) { _, _ in opening = nil }
    }
}
