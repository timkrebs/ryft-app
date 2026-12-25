import SwiftUI

struct DirectionWorkoutPicker: View {
    let catalog: DirectionWorkoutCatalog
    let replacing: DirectionWorkoutExercise?
    @Binding var query: String
    @Binding var selected: [UUID]
    @Binding var alsoChangePlan: Bool
    let addFailed: Bool
    let replace: (UUID) -> Void
    let add: () -> Void
    let custom: () -> Void
    @FocusState private var searchFocused: Bool
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.locale) private var locale
    private var motion = DirectionInteractionMotion()
    @State private var muscle: String?
    @State private var detail: DirectionWorkoutChoice?
    @State private var pendingDetail: UUID?
    // The parent also prunes selections on catalog refresh. Only a tap should animate Add.
    @State private var addEnabledStep = false
    @State private var addTitleStep = false

    init(catalog: DirectionWorkoutCatalog, replacing: DirectionWorkoutExercise?, query: Binding<String>, selected: Binding<[UUID]>,
         alsoChangePlan: Binding<Bool>, addFailed: Bool, replace: @escaping (UUID) -> Void, add: @escaping () -> Void, custom: @escaping () -> Void) {
        self.catalog = catalog
        self.replacing = replacing
        _query = query
        _selected = selected
        _alsoChangePlan = alsoChangePlan
        self.addFailed = addFailed
        self.replace = replace
        self.add = add
        self.custom = custom
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            search
            if catalog.offline || catalog.refreshFailed {
                HStack(spacing: 8) {
                    DirectionIconView(.info, size: 16).accessibilityHidden(true)
                    Text(catalog.offline ? "workout_catalog_offline" : "workout_catalog_refresh_failed", tableName: "Direction")
                        .directionText(.label)
                }
                .foregroundStyle(DirectionColor.muted)
                .accessibilityIdentifier("direction.workout.catalogNotice")
            }
            if catalog.showsLoading {
                loading
            } else {
                let groups = catalog.pickerResults(query, replacing: replacing?.catalogID, muscle: muscle)
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if !catalog.rows.isEmpty && !catalog.muscles.isEmpty {
                            DirectionExerciseFilters(muscles: catalog.muscles, selected: $muscle)
                        }
                        results(groups)
                        if size.isAccessibilitySize && replacing == nil { customRow(noMatches: groups.isEmpty) }
                        if groups.isEmpty && (!query.isEmpty || muscle != nil) {
                            DirectionQuietButton("training_reset") {
                                query = ""
                                muscle = nil
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                if replacing?.canChangePlan == true { planToggle }
                if replacing == nil {
                    if !size.isAccessibilitySize { customRow(noMatches: groups.isEmpty) }
                    if addFailed {
                        Text("workout_add_failed", tableName: "Direction")
                            .directionText(.caption)
                            .foregroundStyle(DirectionColor.muted)
                            .accessibilityIdentifier("direction.workout.addFailed")
                    }
                    if !groups.isEmpty || !selected.isEmpty { addButton }
                }
            }
        }
        .buttonStyle(.plain)
        .sheet(item: $detail, onDismiss: applyDetail) { choice in
            DirectionExerciseDetail(choice: choice, actionTitle: replacing == nil ? "training_add" : "training_replace") {
                pendingDetail = choice.id
                detail = nil
            }
            .directionPresented()
        }
    }

    private func applyDetail() {
        guard let id = pendingDetail else { return }
        pendingDetail = nil
        guard catalog.rows.contains(where: { $0.id == id }) else { return }
        if replacing != nil {
            replace(id)
        } else {
            if !selected.contains(id) { selected.append(id) }
            add()
        }
    }

    private var search: some View {
        HStack(spacing: 12) {
            DirectionIconView(.search, size: 18).foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
            TextField(text: $query) { Text("workout_search_exercises", tableName: "Direction") }
                .directionText(.bodyL)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($searchFocused)
                .onSubmit { searchFocused = false }
                .accessibilityIdentifier("direction.workout.searchExercises")
            if !query.isEmpty {
                Button { query = "" } label: { DirectionIconView(.x, size: 16).frame(width: 44, height: 44) }
                    .accessibilityLabel(Text("clear_search", tableName: "Direction"))
            }
        }
        .padding(.horizontal, 18)
        .frame(minHeight: 52)
        .directionEffect(.glass, in: Capsule())
    }

    private var planToggle: some View {
        DirectionCard {
            HStack(spacing: 12) {
                DirectionIconView(.calendar, size: 16)
                    .frame(width: 32, height: 32)
                    .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
                Toggle(isOn: $alsoChangePlan) { Text("workout_also_plan", tableName: "Direction") }
                    .toggleStyle(DirectionToggleStyle())
                    .accessibilityIdentifier("direction.workout.alsoChangePlan")
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 62)
        }
    }

    @ViewBuilder private func results(_ groups: DirectionWorkoutCatalog.PickerResults) -> some View {
        if groups.isEmpty {
            VStack(spacing: 8) {
                DirectionIconView(.search, size: 22)
                    .foregroundStyle(DirectionColor.muted)
                    .frame(width: 48, height: 48)
                    .background(DirectionColor.pure, in: Circle())
                    .accessibilityHidden(true)
                Text(emptyMessage, tableName: "Direction")
                    .directionText(.bodyM).foregroundStyle(DirectionColor.muted)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("direction.workout.noExercises")
            }
            .padding(.vertical, 28)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 146)
        } else {
            if !groups.featured.isEmpty {
                group(replacing == nil ? "workout_recent" : "workout_similar", rows: groups.featured)
            }
            if !groups.remaining.isEmpty { group("workout_all_exercises", rows: groups.remaining) }
        }
    }

    private var emptyMessage: LocalizedStringKey {
        if catalog.rows.isEmpty, catalog.offline || catalog.refreshFailed { return "workout_catalog_unavailable" }
        return replacing == nil ? "workout_catalog_empty" : "workout_catalog_no_results"
    }

    private func group(_ title: LocalizedStringKey, rows: [DirectionWorkoutChoice]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title, tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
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
        return HStack(spacing: 6) {
            Button {
                if replacing != nil {
                    replace(row.id)
                    return
                }
                let wasEmpty = selected.isEmpty
                if selected.contains(row.id) {
                    selected.removeAll { $0 == row.id }
                } else {
                    selected.append(row.id)
                }
                // Zero and one share a title. Other taps change only the count in the label.
                if wasEmpty || selected.isEmpty { addEnabledStep.toggle() } else { addTitleStep.toggle() }
            } label: {
                HStack(spacing: 10) {
                    DirectionExerciseThumbnail(target: row.target)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(String(row.title)).directionText(.bodyLMedium)
                        if !row.detail.isEmpty { Text(String(row.detail)).directionText(.caption).foregroundStyle(DirectionColor.muted) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if replacing == nil {
                        DirectionIconView(picked ? .check : .plus, size: 16)
                            .foregroundStyle(picked ? DirectionColor.pure : DirectionColor.carbon)
                            .frame(width: 28, height: 28)
                            .background(picked ? DirectionColor.carbon : DirectionColor.cloud, in: Circle())
                            .directionSelectionStep(picked)
                            .accessibilityHidden(true)
                    }
                }
                .multilineTextAlignment(.leading)
                .padding(.leading, 12).padding(.vertical, 8)
                .contentShape(Rectangle())
            }
            .accessibilityAddTraits(picked ? .isSelected : [])
            .accessibilityIdentifier("direction.workout.exercise.\(row.id.uuidString)")
            Button {
                searchFocused = false
                detail = row
            } label: {
                DirectionIconView(.right, size: 16).frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .accessibilityLabel(Text("training_details", tableName: "Direction"))
            .accessibilityValue(Text(String(row.title)))
            .accessibilityIdentifier("direction.workout.detail.\(row.id.uuidString)")
        }
    }

    private func customRow(noMatches: Bool) -> some View {
        let name = noMatches ? query.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        return Button(action: custom) {
            DirectionWorkoutRow(icon: .plus, title: Text("workout_custom", tableName: "Direction"),
                                detail: name.isEmpty ? nil : Text(String(name)), trailing: .right, height: name.isEmpty ? 62 : 57)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 24))
        }
        .accessibilityIdentifier("direction.workout.customExercise")
    }

    private var addButton: some View {
        let reduceMotion = motion.reduceMotion
        return DirectionActionButton(text: Text(String(DirectionWorkoutFormat.addTitle(selected.count, locale: locale))),
            fill: DirectionColor.volt, ink: DirectionColor.carbon, action: add)
            .disabled(selected.isEmpty)
            .contentTransition(.opacity)
            .animation(reduceMotion ? nil : DirectionMotion.Week.titleCrossfade(reduceMotion: false), value: addTitleStep)
            .directionSelectionStep(addEnabledStep)
            .accessibilityIdentifier("direction.workout.confirmExercises")
    }

    private var loading: some View {
        VStack(alignment: .leading, spacing: 12) {
            Capsule().fill(DirectionColor.hairline).frame(width: 64, height: 12)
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
        .accessibilityIdentifier("direction.workout.loadingExercises")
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
        _name = State(initialValue: String(name.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.prefix(80)))
        _muscle = State(initialValue: muscles.first?.id ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("workout_name", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                TextField(text: $name) { Text("workout_name", tableName: "Direction") }
                    .directionText(.button)
                    .accessibilityIdentifier("direction.workout.customName")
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
