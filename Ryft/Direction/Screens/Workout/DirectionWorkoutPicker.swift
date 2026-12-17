import SwiftUI

struct DirectionWorkoutPicker: View {
    let catalog: DirectionWorkoutCatalog
    let replacing: DirectionWorkoutExercise?
    @Binding var query: String
    @Binding var selected: [UUID]
    @Binding var alsoChangePlan: Bool
    let replace: (UUID) -> Void
    let add: () -> Void
    let custom: () -> Void
    @Environment(\.locale) private var locale

    init(catalog: DirectionWorkoutCatalog, replacing: DirectionWorkoutExercise?, query: Binding<String>, selected: Binding<[UUID]>,
         alsoChangePlan: Binding<Bool>, replace: @escaping (UUID) -> Void, add: @escaping () -> Void, custom: @escaping () -> Void) {
        self.catalog = catalog
        self.replacing = replacing
        _query = query
        _selected = selected
        _alsoChangePlan = alsoChangePlan
        self.replace = replace
        self.add = add
        self.custom = custom
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            search
            if catalog.offline {
                Text("workout_catalog_offline", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            if catalog.loading && catalog.rows.isEmpty && !catalog.offline {
                loading
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        results
                    }
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                if replacing?.canChangePlan == true { planToggle }
                if replacing == nil {
                    customRow
                    if !matches.isEmpty || !selected.isEmpty { addButton }
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var search: some View {
        HStack(spacing: 12) {
            DirectionIconView(.search, size: 18).accessibilityHidden(true)
            TextField(text: $query) { Text("workout_search_exercises", tableName: "Direction") }
                .directionText(.bodyL)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button { query = "" } label: { DirectionIconView(.x, size: 16).frame(width: 44, height: 44) }
                    .accessibilityLabel(Text("clear_search", tableName: "Direction"))
            }
        }
        .padding(.horizontal, 18)
        .frame(minHeight: 52)
        .directionEffect(.glass, in: Capsule())
    }

    private var matches: [DirectionWorkoutChoice] { catalog.matching(query, excluding: replacing?.catalogID) }

    private var planToggle: some View {
        DirectionCard {
            HStack(spacing: 12) {
                DirectionIconView(.calendar, size: 16)
                    .frame(width: 32, height: 32)
                    .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
                Toggle(isOn: $alsoChangePlan) { Text("workout_also_plan", tableName: "Direction") }
                    .toggleStyle(DirectionToggleStyle())
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 62)
        }
    }

    @ViewBuilder private var results: some View {
        if matches.isEmpty {
            VStack(spacing: 10) {
                DirectionIconView(.search, size: 20)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(width: 48, height: 48)
                    .background(DirectionColor.pure, in: Circle())
                    .accessibilityHidden(true)
                Text("workout_catalog_empty", tableName: "Direction")
                    .directionText(.bodyM).foregroundStyle(DirectionColor.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
            .frame(maxWidth: .infinity, minHeight: 142)
        } else {
            let priority = query.isEmpty ? featured : []
            if !priority.isEmpty {
                group(replacing == nil ? "workout_recent" : "workout_similar", rows: priority)
            }
            let rest = matches.filter { row in !priority.contains(where: { $0.id == row.id }) }
            if !rest.isEmpty { group("workout_all_exercises", rows: rest) }

        }
    }

    private var featured: [DirectionWorkoutChoice] {
        if replacing != nil {
            return matches.compactMap { row in row.similarRank.map { ($0, row) } }
                .sorted { $0.0 < $1.0 }.prefix(3).map(\.1)
        }
        return Array(matches.filter(\.recent).prefix(3))
    }

    private func group(_ title: LocalizedStringKey, rows: [DirectionWorkoutChoice]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title, tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
            DirectionCard {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { row in
                        if row.id != rows.first?.id { DirectionWorkoutDivider() }
                        choice(row)
                    }
                }
            }
        }
    }

    private func choice(_ row: DirectionWorkoutChoice) -> some View {
        let picked = selected.contains(row.id)
        return Button {
            if replacing != nil {
                replace(row.id)
            } else if picked {
                selected.removeAll { $0 == row.id }
            } else {
                selected.append(row.id)
            }
        } label: {
            DirectionWorkoutRow(icon: .dumbbell, title: Text(String(row.title)), detail: Text(String(row.detail)))
                .padding(.trailing, replacing == nil ? 46 : 0)
                .overlay(alignment: .trailing) {
                    if replacing == nil {
                        DirectionIconView(picked ? .check : .plus, size: 16)
                            .foregroundStyle(picked ? DirectionColor.pure : DirectionColor.carbon)
                            .frame(width: 28, height: 28)
                            .background(picked ? DirectionColor.carbon : DirectionColor.cloud, in: Circle())
                            .padding(.trailing, 16)
                            .accessibilityHidden(true)
                    }
                }
        }
        .accessibilityAddTraits(picked ? .isSelected : [])
        .accessibilityIdentifier("direction.workout.exercise.\(row.id.uuidString)")
    }

    private var customRow: some View {
        Button(action: custom) {
            DirectionWorkoutRow(icon: .plus, title: Text("workout_custom", tableName: "Direction"),
                                detail: matches.isEmpty && !query.isEmpty ? Text(String(query)) : nil, trailing: .right)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 24))
        }
    }

    private var addButton: some View {
        DirectionActionButton(text: selected.count <= 1 ? Text("workout_add_exercise", tableName: "Direction")
            : Text(String(DirectionWorkoutFormat.text("workout_add_count", locale: locale, selected.count))),
            fill: DirectionColor.volt, ink: DirectionColor.carbon, action: add)
            .disabled(selected.isEmpty)
            .accessibilityIdentifier("direction.workout.confirmExercises")
    }

    private var loading: some View {
        VStack(alignment: .leading, spacing: 12) {
            Capsule().fill(DirectionColor.hairline.opacity(0.58)).frame(width: 64, height: 12)
            DirectionCard {
                VStack(spacing: 0) {
                    ForEach(0..<6) { index in
                        if index != 0 { DirectionWorkoutDivider() }
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 10).fill(DirectionColor.hairline).frame(width: 32, height: 32)
                            VStack(alignment: .leading, spacing: 8) {
                                Capsule().fill(DirectionColor.hairline)
                                    .frame(width: [150, 120, 170, 110, 140, 130][index], height: 12)
                                Capsule().fill(DirectionColor.hairline).frame(width: 60, height: 10)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("workout_loading_exercises", tableName: "Direction"))
    }
}

struct DirectionWorkoutCustom: View {
    let muscles: [DirectionWorkoutMuscle]
    let create: (String, DirectionWorkoutCustomKind, String) async -> Bool
    @State private var name: String
    @State private var kind = DirectionWorkoutCustomKind.weight
    @State private var muscle: String
    @State private var failed = false
    @State private var saving = false

    init(muscles: [DirectionWorkoutMuscle], name: String, create: @escaping (String, DirectionWorkoutCustomKind, String) async -> Bool) {
        self.muscles = muscles
        self.create = create
        _name = State(initialValue: String(name.prefix(80)))
        _muscle = State(initialValue: muscles.first?.id ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("workout_name", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                TextField(text: $name) { Text("workout_name", tableName: "Direction") }
                    .directionText(.button)
                    .onChange(of: name) { _, value in name = String(value.unicodeScalars.prefix(80)) }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 60)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 16))
            Text("workout_name_limit", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
            Text("workout_kind", tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
            ForEach(DirectionWorkoutCustomKind.allCases) { option in
                DirectionSelectRow(option.label, kind: .radio, selected: kind == option) { kind = option }
            }
            Text("workout_main_muscle", tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
            Menu {
                ForEach(muscles) { item in
                    Button { muscle = item.id } label: { Text(String(item.title)) }
                }
            } label: {
                HStack {
                    Text(String(muscles.first { $0.id == muscle }?.title ?? ""))
                    Spacer()
                    DirectionIconView(.right, size: 16).accessibilityHidden(true)
                }
                .directionText(.bodyLMedium)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .background(DirectionColor.pure, in: Capsule())
            }
            if failed {
                Text("workout_custom_failed", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
            }
            DirectionActionButton(text: Text("workout_add", tableName: "Direction"), fill: DirectionColor.volt,
                                  ink: DirectionColor.carbon, busy: saving) {
                saving = true
                Task {
                    defer { saving = false }
                    failed = !(await create(name, kind, muscle))
                }
            }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || muscle.isEmpty)
        }
    }
}

#if DEBUG
#Preview("Add exercise") { DirectionWorkoutFixtures.screen(sheet: .picker) }
#Preview("Replace") { DirectionWorkoutFixtures.screen(sheet: .replace) }
#Preview("Loading") { DirectionWorkoutFixtures.screen(sheet: .picker, catalog: .init(loading: true)) }
#Preview("No results") { DirectionWorkoutFixtures.screen(sheet: .picker, catalog: .init()) }
#Preview("Offline library") { DirectionWorkoutFixtures.screen(offline: true, sheet: .picker) }
#Preview("Custom exercise") { DirectionWorkoutFixtures.screen(sheet: .custom) }
#endif
