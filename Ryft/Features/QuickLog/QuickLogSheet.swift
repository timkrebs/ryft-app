import SwiftUI

@MainActor
struct QuickLogSheet: View {
    static let titleResource = LocalizedStringResource(
        "Quick log", comment: "Today: opens a sheet to log a meal or activity, or to start a workout."
    )

    let actions: [QuickLogRoute]
    let workoutInProgress: Bool
    let select: (QuickLogRoute) -> Void

    @Environment(\.designRyft) private var designRyft
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens: ScreenModels?
    @State private var showsWater = false
    @State private var waterAccount: AccountBinding?
    @State private var waterVolume: Int?

    private var showsWaterAction: Bool { screens?.hydration.scanAvailable == true }

    var body: some View {
        Group {
            if designRyft {
                frame.ryftTodaySheet()
                    .environment(\.ryftScope, true)
                    .sheetDetents(compact: [.height(TodayQuickLogSheet.ryftCompactHeight), .large])
            } else {
                frame.sheetDetents(compact: [.medium])
            }
        }
        .sheet(isPresented: $showsWater, onDismiss: finishWater) {
            HydrationQuickAddSheet { volume in
                waterVolume = volume
                showsWater = false
            }
            .presentedRoot()
        }
        .onChange(of: showsWaterAction) { _, available in
            if !available {
                waterVolume = nil
                showsWater = false
            }
        }
    }

    private var frame: some View {
        let available = QuickLogAction.available(actions, hydration: showsWaterAction)
        return SheetFrame(Text(Self.titleResource)) {
            if available.isEmpty {
                InlineMessage(message: String(localized: "Nothing is available to log yet.",
                                              comment: "Empty state of the Quick log sheet."),
                              systemImage: "plus.circle", announces: false)
            } else {
                GroupedCard {
                    ForEach(available) { action in
                        row(action)
                    }
                }
                .frame(maxWidth: SubpageSpec.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func row(_ action: QuickLogAction) -> GroupedRow {
        switch action {
        case .route(let route):
            return GroupedRow.push(title(route), icon: icon(route), identifier: "quickLog.\(action.id)") { select(route) }
        case .water:
            return GroupedRow.push(Text("Add water"), icon: "drop", identifier: "quickLog.\(action.id)") {
                waterAccount = AccountBinding(env)
                showsWater = true
            }
        }
    }

    private func finishWater() {
        defer {
            waterAccount = nil
            waterVolume = nil
        }
        guard let waterVolume, waterAccount?.isCurrent(in: env) == true, showsWaterAction else { return }
        dismiss()
        screens?.hydrationScan.quickAdd(volumeMl: waterVolume, source: .quickLog)
    }

    private func title(_ action: QuickLogRoute) -> Text {
        switch action {
        case .meal: Text("Log meal", comment: "Action that opens the meal editor.")
        case .barcode: Text("Scan barcode", comment: "Action that opens barcode entry in the food picker.")
        case .workout:
            workoutInProgress
                ? Text("Resume workout", comment: "Action that resumes the current workout.")
                : Text("Start workout", comment: "Button label.")
        case .activity: Text("Add activity", comment: "My Day and the sheet's title: type in an activity.")
        // The app's own words for both (Profile → Journal, My Day's Add sleep), so German reads the same everywhere.
        case .journal: Text("Journal")
        case .sleep: Text("Add sleep")
        }
    }

    private func icon(_ action: QuickLogRoute) -> String {
        switch action {
        case .meal: "fork.knife"
        case .barcode: "barcode.viewfinder"
        case .workout: "dumbbell"
        case .activity: "figure.walk"
        case .journal: "book.closed"
        case .sleep: "bed.double"
        }
    }
}

#Preview("Quick log") {
    QuickLogSheet(actions: QuickLogRoute.allCases, workoutInProgress: false) { _ in }
        .previewEnvironment(.preview(flags: [.hydrationEnabled: true]))
}
