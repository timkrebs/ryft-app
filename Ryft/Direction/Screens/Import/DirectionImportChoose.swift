import SwiftUI

enum DirectionImportChooseData {
    struct PlanRow: Identifiable {
        let id: Int
        let title: String
        let detail: String
        let isOn: Binding<Bool>
        var enabled = true
        var tooLong = false
        var note: String?
        var replace: DirectionImportAction?
    }

    struct RangeRow: Identifiable {
        let title: String
        var id: String { title }
        let selected: Bool
        let custom: Bool
        let select: () -> Void
    }
}

struct DirectionImportChoose<PlanFallback: View, Dates: View>: View {
    let plansTitle: String
    let historyTitle: String
    let historyNote: String
    var plans: [DirectionImportChooseData.PlanRow] = []
    var active: Binding<Bool>?
    var activeTitle = ""
    var activeDetail: String?
    var activeOptions: [DirectionImportAction] = []
    var current: String?
    var history: Binding<Bool>?
    var counts = ""
    var ranges: [DirectionImportChooseData.RangeRow] = []
    @ViewBuilder let fallback: (Int) -> PlanFallback
    @ViewBuilder let dates: () -> Dates

    var body: some View {
        if !plans.isEmpty {
            DirectionImportStyle.section(plansTitle)
            DirectionCard {
                VStack(spacing: 0) {
                    ForEach(plans) { plan in
                        if plan.id != plans.first?.id { DirectionImportStyle.divider }
                        if plan.tooLong {
                            fallback(plan.id)
                        } else {
                            DirectionImportStyle.toggle(plan.title, detail: plan.detail, isOn: plan.isOn, identifier: "import.plan.\(plan.id)")
                                .disabled(!plan.enabled)
                            if let note = plan.note { DirectionImportStyle.note(note).padding(.bottom, DirectionSpacing.cardGap) }
                            if let replace = plan.replace {
                                DirectionImportStyle.secondary(replace.title, action: replace.perform)
                                    .accessibilityIdentifier(replace.identifier)
                            }
                        }
                    }
                    if let active {
                        DirectionImportStyle.divider
                        DirectionImportStyle.toggle(activeTitle, detail: activeDetail, isOn: active, identifier: "import.makeActive")
                    } else if let current {
                        DirectionImportStyle.divider
                        Menu {
                            ForEach(activeOptions, id: \.identifier) { option in
                                Button(action: option.perform) { Text(String(option.title)) }
                            }
                        } label: {
                            DirectionImportRow(title: activeTitle, detail: current) { DirectionIconView(.right) }
                        }
                        .accessibilityIdentifier("import.activePlan")
                        if let activeDetail { DirectionImportStyle.note(activeDetail).padding(.bottom, DirectionSpacing.cardGap) }
                    }
                }
            }
        }
        if let history {
            let title = historyTitle
            DirectionImportStyle.section(title)
            DirectionCard {
                VStack(spacing: 0) {
                    DirectionImportStyle.toggle(title, detail: counts, isOn: history, identifier: "import.history")
                    if history.wrappedValue {
                        ForEach(ranges) { row in
                            DirectionImportStyle.divider
                            Button(action: row.select) {
                                DirectionImportRow(title: row.title) {
                                    if row.selected { DirectionIconView(.check).accessibilityHidden(true) }
                                    if row.custom { DirectionIconView(.right, size: DirectionSurfaceMetrics.settingsIcon).accessibilityHidden(true) }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(row.selected ? .isSelected : [])
                        }
                        dates()
                    }
                }
            }
            if history.wrappedValue { DirectionImportStyle.note(historyNote) }
        }
    }
}

#if DEBUG
#Preview("Choose") {
    DirectionImportFlow(step: 3, title: "What to import", back: {}, close: {}) {
        DirectionImportChoose(
            plansTitle: "Plans",
            historyTitle: "Workout history",
            historyNote: "Imported workouts count towards strain on their days. Past strain can change once.",
            plans: [.init(id: 0, title: "Upper/Lower", detail: "4 weeks · 2 days", isOn: .constant(true))],
            history: .constant(true), counts: "6 from 5 Jan to 1 Feb 2026", fallback: { _ in }, dates: {})
    }.directionPresented()
}
#endif
