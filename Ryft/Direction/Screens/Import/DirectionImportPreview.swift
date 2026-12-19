import SwiftUI

struct DirectionImportPreview: View {
    let historyTitle: String
    let showAll: String
    let notice: String

    struct PlanInput: Identifiable {
        let id: UUID
        let name: Binding<String>
        let prompt: String
        let exercises: [ExerciseRow]
        let notes: [String]
    }

    struct ExerciseRow: Identifiable {
        let id: UUID
        let day: String
        let name: String
        let detail: String
        let target: String
    }

    struct SessionRow: Identifiable {
        let id: UUID
        let index: Int
        let labels: () -> (title: String, detail: String)
        let included: Binding<Bool>?
        let duplicate: Bool
        let inspect: () -> Void
    }

    var plans: [PlanInput] = []
    var workouts: [SessionRow] = []
    var notices: [String] = []
    var duplicateFilter: (review: String, all: String)?
    @State private var expanded: Set<UUID> = []
    @State private var reviewing = false

    var body: some View {
        ForEach(plans) { plan in
            DirectionLabeledField("import_plan_name", value: plan.name, prompt: Text(String(plan.prompt)))
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier("import.planName")
                .padding(.trailing, 2 * (DirectionSpacing.controlPadding - DirectionSpacing.cardPadding))
            if !plan.exercises.isEmpty { exercises(plan) }
            ForEach(plan.notes.indices, id: \.self) { index in DirectionImportStyle.note(plan.notes[index]) }
        }
        if !workouts.isEmpty {
            DirectionImportStyle.section(historyTitle)
            history
            if let duplicateFilter {
                DirectionImportStyle.secondary(reviewing ? duplicateFilter.all : duplicateFilter.review) { reviewing.toggle() }
                    .accessibilityIdentifier("import.duplicates")
            }
        }
        ForEach(notices.indices, id: \.self) { index in DirectionImportStyle.note(notices[index]) }
        DirectionImportStyle.note(notice)
    }

    private func exercises(_ plan: PlanInput) -> some View {
        let all = expanded.contains(plan.id)
        return DirectionCard {
            VStack(spacing: 0) {
                ForEach(all ? plan.exercises : Array(plan.exercises.prefix(2))) { row in
                    if row.id != plan.exercises.first?.id { DirectionImportStyle.divider }
                    DirectionImportRow(title: row.name, detail: all ? "\(row.day) · \(row.detail)" : row.detail) {
                        if all, row.detail != row.target {
                            DirectionImportLabel(row.target, .bodyM).foregroundStyle(DirectionColor.muted)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                if !all, plan.exercises.count > 2 {
                    DirectionImportStyle.divider
                    Button { expanded.insert(plan.id) } label: {
                        DirectionImportRow(title: showAll) {
                            DirectionIconView(.right, size: DirectionSurfaceMetrics.settingsIcon).accessibilityHidden(true)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("import.showAll")
                }
            }
        }
    }

    private var history: some View {
        let shown = reviewing ? workouts.filter(\.duplicate) : workouts
        return LazyVStack(spacing: 0) {
            ForEach(shown) { workout in
                if workout.id != shown.first?.id { DirectionImportStyle.divider }
                let labels = workout.labels()
                if let included = workout.included {
                    DirectionImportStyle.toggle(labels.title, detail: labels.detail, isOn: included, openDetail: workout.inspect,
                                                identifier: "import.session.\(workout.index).toggle")
                } else {
                    DirectionImportRow(title: labels.title, detail: labels.detail, openDetail: workout.inspect) {
                        DirectionIconView(.check).accessibilityHidden(true)
                    }
                }
            }
        }
        .background(DirectionColor.pure)
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
    }
}

#if DEBUG
#Preview("Preview") {
    DirectionImportFlow(step: 5, title: "Preview", back: {}, close: {}) {
        DirectionImportPreview(
            historyTitle: "Workout history",
            showAll: "Show all",
            notice: "Imported workouts count towards strain on their days, so past strain can change once.",
            workouts: [.init(id: UUID(), index: 0, labels: { ("Sun, Feb 1 · Upper Body", "5 exercises · 14 sets") },
                             included: .constant(true), duplicate: false, inspect: {})])
    }.directionPresented()
}
#endif
