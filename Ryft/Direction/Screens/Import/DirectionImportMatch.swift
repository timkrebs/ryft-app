import SwiftUI

struct DirectionImportMatchActions: View {
    let title: String
    var suggestion: DirectionImportAction?
    let choose: DirectionImportAction
    let create: DirectionImportAction
    let skip: DirectionImportAction
    let warning: String
    let close: () -> Void

    var body: some View {
        DirectionImportSheet(title: title, close: close) {
            DirectionCard {
                VStack(spacing: 0) {
                    if let suggestion {
                        Self.row(suggestion, icon: .check)
                        DirectionImportStyle.divider
                    }
                    Self.row(choose, icon: .search, trailing: .right)
                    DirectionImportStyle.divider
                    Self.row(create, icon: .plus, trailing: .right)
                }
            }
            DirectionCard { Self.row(skip, detail: warning, icon: .x) }
        }
    }

    static func row(_ action: DirectionImportAction, detail: String? = nil, icon: DirectionIcon, trailing: DirectionIcon? = nil) -> some View {
        Button(action: action.perform) {
            DirectionImportRow(title: action.title, detail: detail, icon: icon, danger: icon == .x) {
                if let trailing {
                    DirectionIconView(trailing, size: trailing == .right ? DirectionSurfaceMetrics.settingsIcon : DirectionControlMetrics.navigateIcon)
                        .foregroundStyle(trailing == .right ? DirectionColor.muted : DirectionColor.carbon)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(String(action.title)))
        .accessibilityValue(Text(String(detail ?? "")))
        .accessibilityAddTraits(trailing == .check ? .isSelected : [])
        .accessibilityIdentifier(action.identifier)
    }
}

struct DirectionImportOption: Identifiable {
    let action: DirectionImportAction
    let detail: String
    let selected: Bool
    var id: String { action.identifier }
}

// Read the adjusted target inside the sheet, where DirectionImportSheet sets it.
private struct ImportSheetHitArea: ViewModifier {
    @Environment(\.directionSheetHitArea) private var hitArea
    var icon = false

    func body(content: Content) -> some View {
        if icon {
            content.frame(width: hitArea, height: hitArea).contentShape(Rectangle())
        } else {
            content.frame(minHeight: hitArea)
        }
    }
}

struct DirectionImportMatchExercise<Filters: View>: View {
    let title: String
    let prompt: String
    @Binding var query: String
    let filtersTitle: String
    let results: [DirectionImportOption]
    let empty: String
    let create: DirectionImportAction
    let close: () -> Void
    @ViewBuilder let filters: () -> Filters

    var body: some View {
        DirectionImportSheet(title: title, close: close) {
            HStack(spacing: 0) {
                Menu(content: filters) {
                    DirectionIconView(.search, size: DirectionSurfaceMetrics.settingsIcon)
                        .modifier(ImportSheetHitArea(icon: true))
                }
                .accessibilityLabel(Text(String(filtersTitle)))
                .accessibilityIdentifier("import.match.filters")
                TextField(text: $query, prompt: Text(String(prompt))) { Text(String(prompt)) }
                    .directionText(.bodyL)
                    .autocorrectionDisabled().submitLabel(.search)
                    .modifier(ImportSheetHitArea())
                    .accessibilityIdentifier("exercise.search")
                if !query.isEmpty {
                    Button { query = "" } label: {
                        DirectionIconView(.x).modifier(ImportSheetHitArea(icon: true))
                    }
                    .accessibilityLabel(Text("clear_search", tableName: "Direction"))
                    .accessibilityIdentifier("import.match.clear")
                }
            }
            .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
            .frame(minHeight: DirectionCoverMetrics.searchHeight)
            .directionGlass(backdrop: DirectionColor.cloud, in: Capsule())
            if results.isEmpty {
                DirectionImportStyle.note(empty)
            } else {
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(results) { result in
                            if result.id != results.first?.id { DirectionImportStyle.divider }
                            DirectionImportMatchActions.row(result.action, detail: result.detail, icon: .dumbbell,
                                                            trailing: result.selected ? .check : nil)
                        }
                    }
                }
            }
            DirectionCard { DirectionImportMatchActions.row(create, icon: .plus, trailing: .right) }
        }
    }
}

struct DirectionImportCustomExercise<Equipment: View, Muscles: View>: View {
    let title: String
    @Binding var name: String
    let note: String
    var validation: String?
    let kind: String
    let muscleTitle: String
    let muscle: String
    let save: DirectionImportAction
    let close: () -> Void
    @ViewBuilder let equipment: () -> Equipment
    @ViewBuilder let muscles: () -> Muscles
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionImportSheet(title: title, close: close) {
            DirectionLabeledField("workout_name", value: $name)
                .modifier(ImportSheetHitArea())
                .accessibilityIdentifier("customExercise.name")
            if let validation { DirectionImportLabel(validation, .caption) }
            DirectionImportLabel(note, .caption).foregroundStyle(DirectionColor.muted)
            DirectionCard {
                VStack(spacing: 0) {
                    choice(String(localized: "import_equipment", table: "Direction", locale: locale), value: kind, options: equipment)
                        .accessibilityIdentifier("customExercise.kind")
                    DirectionImportStyle.divider
                    choice(muscleTitle, value: muscle, options: muscles)
                        .accessibilityIdentifier("customExercise.muscle")
                }
            }
            DirectionActionButton(text: DirectionImportCopy.label(save.title), fill: DirectionColor.volt, ink: DirectionColor.carbon,
                                  action: save.perform)
                .disabled(!save.enabled)
                .accessibilityIdentifier(save.identifier)
        }
    }

    private func choice(_ label: String, value: String, @ViewBuilder options: () -> some View) -> some View {
        Menu(content: options) {
            DirectionImportRow(title: label) {
                DirectionImportLabel(value, .bodyM).foregroundStyle(DirectionColor.muted)
                DirectionIconView(.right, size: DirectionSurfaceMetrics.settingsIcon).foregroundStyle(DirectionColor.muted)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(String(label)))
        .accessibilityValue(Text(String(value)))
    }
}

#if DEBUG
#Preview("Match actions") {
    DirectionImportMatchActions(title: "Skull Crushers · EZ bar", choose: .init(title: "Choose another exercise…", identifier: "pick", perform: {}),
                                create: .init(title: "Create a custom exercise…", identifier: "custom", perform: {}),
                                skip: .init(title: "Skip this exercise", identifier: "skip", perform: {}),
                                warning: "Its sets aren't imported and it's removed from the plan.", close: {}).directionPresented()
}

#Preview("Match exercise") {
    DirectionImportMatchExercise(title: "Match “Skull Crushers”", prompt: "Search exercises", query: .constant(""), filtersTitle: "All muscles",
                         results: [.init(action: .init(title: "Triceps pushdown", identifier: "pick", perform: {}), detail: "Arms", selected: true)],
                         empty: "", create: .init(title: "Create as custom exercise", identifier: "custom", perform: {}), close: {}) {
        EmptyView()
    }.directionPresented()
}

#Preview("Custom exercise") {
    DirectionImportCustomExercise(title: "Custom exercise", name: .constant("Skull Crushers"), note: "New · created when you import",
                          kind: "EZ bar", muscleTitle: "Muscle group", muscle: "Arms",
                          save: .init(title: "Save", identifier: "save", perform: {}), close: {}, equipment: { EmptyView() }, muscles: { EmptyView() })
        .directionPresented()
}
#endif
