import SwiftUI

enum TodayQuickLogAction: String, Identifiable {
    case meal, activity, workout

    var id: String { rawValue }

    func title(workoutInProgress: Bool) -> Text {
        switch self {
        case .meal: Text("Log meal")
        case .activity: Text("Add activity")
        case .workout: workoutInProgress ? Text("Resume workout") : Text("Start workout")
        }
    }

    var icon: String {
        switch self {
        case .meal: "fork.knife"
        case .activity: "figure.walk"
        case .workout: "dumbbell"
        }
    }
}

struct TodayQuickLogButton: View {
    let open: () -> Void

    @Environment(\.designRyft) private var designRyft

    /// The Ryft light system (ADR 0031 §2): the primary button's look as a square, 52 pt (`buttonMinHeight`), `ink` with the
    /// plus in `paper` (18.34:1); no circle, no shadow.
    static let ryftSide = Theme.Ryft.buttonMinHeight

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    private var ryftBody: some View {
        Button(action: open) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Theme.Ryft.paper)
                .frame(width: Self.ryftSide, height: Self.ryftSide)
                .background(Theme.Ryft.ink)
                .contentShape(Rectangle())
        }
        .buttonStyle(RyftButtonPressStyle())
        .accessibilityLabel(Text("Quick log"))
        .accessibilityIdentifier("today.quickLog")
    }

    private var existingBody: some View {
        Button(action: open) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Theme.background)
                .frame(width: Theme.Metrics.pillHeight, height: Theme.Metrics.pillHeight)
                .background(Theme.textPrimary, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(Text("Quick log"))
        .accessibilityIdentifier("today.quickLog")
    }
}

struct TodayQuickLogSheet: View {
    let actions: [TodayQuickLogAction]
    let workoutInProgress: Bool
    let select: (TodayQuickLogAction) -> Void

    @Environment(\.designRyft) private var designRyft

    /// The header's row is 40, or the Ryft header's 44 (`SheetHeader`'s); a row is the icon (the disc, or the Ryft row icon
    /// at the disc's 36) and its padding either way.
    private var compactHeight: CGFloat {
        // t7's compact sheet is 522 pt including the 34 pt bottom safe area.
        if designRyft { return 488 }
        let rowHeight = IconDisc.regularDiameter + 2 * GroupedListSpec.textPadding
        let headerHeight = designRyft ? Theme.Ryft.headerMinHeight : SheetHeaderSpec.height
        return SheetHeaderSpec.topInset + headerHeight + SheetFrameSpec.bodyGap
            + CGFloat(actions.count) * rowHeight + SubpageSpec.bottomPadding
    }

    var body: some View {
        // t7 is in the Ryft light system (PR 4a).
        if designRyft { ryftBody.environment(\.ryftScope, true) } else { existingBody }
    }

    private var ryftBody: some View {
        existingBody.ryftTodaySheet()
    }

    private var existingBody: some View {
        SheetFrame(Text("Quick log")) {
            GroupedCard {
                ForEach(actions) { action in
                    GroupedRow.push(action.title(workoutInProgress: workoutInProgress), icon: action.icon,
                                    identifier: "today.quickLog.\(action.id)") { select(action) }
                }
            }
            .frame(maxWidth: SubpageSpec.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .sheetDetents(compact: [.height(compactHeight), .large])
    }
}

// MARK: - previews (the Ryft light system on; the Nocturne path is the base's)

#Preview("Quick log button · Ryft light", traits: .sizeThatFitsLayout) {
    TodayQuickLogButton {}
        .padding(Theme.Ryft.screenPadding)
        .ryftDesignPreview()
}

#Preview("Quick log sheet · Ryft light") {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            TodayQuickLogSheet(actions: [.meal, .activity, .workout], workoutInProgress: false) { _ in }
                .ryftDesignPreview()
                .presentedRoot()
        }
        .ryftDesignPreview()
}

#Preview("Quick log sheet · Ryft light · AX3") {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            TodayQuickLogSheet(actions: [.meal, .activity, .workout], workoutInProgress: true) { _ in }
                .ryftDesignPreview()
                .environment(\.dynamicTypeSize, .accessibility3)
                .presentedRoot()
        }
        .ryftDesignPreview()
}
