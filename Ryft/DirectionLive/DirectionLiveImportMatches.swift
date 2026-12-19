import SwiftUI

/// One map page owns the picker and its unsaved edits. Dismissing a sheet never commits a draft.
@MainActor
@Observable
final class DirectionImportMatches {
    enum Route { case actions, library, custom }

    struct Target: Identifiable {
        let id = UUID()
        let key: SourceExerciseKey
    }

    var target: Target?
    var route = Route.actions
    var query = ""
    var muscle: Muscle?
    var kind: ExerciseKind?
    private var drafts: [SourceExerciseKey: CustomExerciseDraft] = [:]

    func open(_ route: Route, row: ImportMappingRow) {
        target = Target(key: row.id)
        self.route = route
        query = row.source.name
        muscle = nil
        kind = nil
    }

    func actions(_ row: ImportMappingRow, adapter: DirectionImportAdapter) -> ExerciseMatchRow.Actions {
        let model = adapter.model
        let check = if case .check = row.decision { true } else { false }
        return .init(
            open: { if adapter.current { self.open(.actions, row: row) } },
            accept: check ? { if adapter.current { model.accept(row.id) } } : nil,
            chooseAnother: { if adapter.current { self.open(.library, row: row) } },
            createCustom: { if adapter.current { self.open(.custom, row: row) } },
            skip: { if adapter.current { model.skip(row.id) } },
            setMuscle: { if adapter.current { model.setMuscle(row.id, $0) } },
            answer: { if adapter.current { model.answer(row.id, $0) } })
    }

    func draft(_ item: Target, adapter: DirectionImportAdapter, base: ImportCustomDraft) -> Binding<CustomExerciseDraft> {
        Binding(get: { self.drafts[item.key] ?? CustomExerciseDraft(base) }, set: {
            guard self.current(item, adapter), self.route == .custom else { return }
            self.drafts[item.key] = $0
        })
    }

    func save(_ item: Target, adapter: DirectionImportAdapter, base: ImportCustomDraft) {
        guard current(item, adapter), route == .custom else { return }
        let edited = draft(item, adapter: adapter, base: base).wrappedValue
        guard edited.canSave else { return }
        drafts[item.key] = nil
        target = nil
        adapter.model.create(item.key, ImportCustomDraft(edited, base: base))
    }

    private func current(_ item: Target, _ adapter: DirectionImportAdapter) -> Bool {
        adapter.current && target?.id == item.id && adapter.model.mapping?.row(item.key) != nil
    }

    @ViewBuilder func contents(_ item: Target, adapter: DirectionImportAdapter) -> some View {
        if current(item, adapter), let row = adapter.model.mapping?.row(item.key) {
            let close = { if self.current(item, adapter) { self.target = nil } }
            switch route {
            case .actions: menu(row, item, adapter, close)
            case .library: library(row, item, adapter, close)
            case .custom: custom(row, item, adapter, close)
            }
        }
    }

    func menu(_ row: ImportMappingRow, _ item: Target, _ adapter: DirectionImportAdapter,
              _ close: @escaping () -> Void) -> DirectionImportMatchActions {
        var suggestion: DirectionImportAction?
        if case .check = row.decision, let name = adapter.model.mapping?.exercise(for: row)?.name {
            suggestion = .init(title: adapter.wording("Use “\(name)”"), identifier: "import.match.accept") {
                guard self.current(item, adapter), self.route == .actions else { return }
                close()
                adapter.model.accept(row.id)
            }
        }
        return DirectionImportMatchActions(
            title: row.source.displayName, suggestion: suggestion,
            choose: .init(title: adapter.wording("Choose another exercise…"), identifier: "import.match.choose") {
                if self.current(item, adapter) { self.route = .library }
            },
            create: create(item, adapter, title: adapter.wording("Create a custom exercise…")),
            skip: .init(title: adapter.wording("Skip this exercise"), identifier: "import.match.skip") {
                guard self.current(item, adapter), self.route == .actions else { return }
                close()
                adapter.model.skip(row.id)
            }, warning: adapter.wording("Its sets aren't imported and it's removed from the plan."), close: close)
    }

    private func create(_ item: Target, _ adapter: DirectionImportAdapter, title: String) -> DirectionImportAction {
        .init(title: title, identifier: "exercise.custom") {
            if self.current(item, adapter) { self.route = .custom }
        }
    }

    private func library(_ row: ImportMappingRow, _ item: Target, _ adapter: DirectionImportAdapter, _ close: @escaping () -> Void) -> some View {
        let exercises = adapter.model.deps.library.exercises
        let results = AddExerciseSheet.results(in: exercises, query: query, muscle: muscle, kind: kind)
        let allMuscles = adapter.wording("All muscles")
        let allKinds = adapter.wording("All kinds")
        let empty = exercises.isEmpty ? adapter.wording("The exercise library hasn't loaded yet. Create a custom exercise to log it now.")
            : adapter.wording("No exercise matches. Create it as a custom exercise.")
        return DirectionImportMatchExercise(
            title: adapter.wording("Match “\(row.source.name)”"), prompt: adapter.wording("Search exercises"),
            query: Bindable(self).query, filtersTitle: [muscle?.title ?? allMuscles, kind?.title ?? allKinds].joined(separator: ", "),
            results: results.map { exercise in
                option(exercise, row: row, item: item, adapter: adapter)
            },
            empty: empty, create: create(item, adapter, title: adapter.wording("Create as custom exercise")), close: close) {
                Picker(selection: Bindable(self).muscle) {
                    Text(String(allMuscles)).tag(Muscle?.none)
                    ForEach(Set(exercises.flatMap(\.primaryMuscles)).sorted { $0.title < $1.title }) { Text(String($0.title)).tag(Optional($0)) }
                } label: { Text(String(allMuscles)) }
                Picker(selection: Bindable(self).kind) {
                    Text(String(allKinds)).tag(ExerciseKind?.none)
                    ForEach(ExerciseKind.allCases.filter { k in exercises.contains { $0.kind == k } }) { Text(String($0.title)).tag(Optional($0)) }
                } label: { Text(String(allKinds)) }
            }
    }

    func option(_ exercise: Exercise, row: ImportMappingRow, item: Target, adapter: DirectionImportAdapter) -> DirectionImportOption {
        let identifier = exercise.slug.isEmpty ? exercise.id.uuidString : exercise.slug
        let pick = DirectionImportAction(title: exercise.name, identifier: "exercise.pick.\(identifier)") {
            guard self.current(item, adapter), self.route == .library else { return }
            self.target = nil
            adapter.model.choose(item.key, exercise)
        }
        let muscles = exercise.primaryMuscles.map(\.title).joined(separator: ", ")
        return .init(action: pick, detail: muscles.isEmpty ? exercise.kind.title : muscles, selected: exercise.id == row.exerciseID)
    }

    private func custom(_ row: ImportMappingRow, _ item: Target, _ adapter: DirectionImportAdapter, _ close: @escaping () -> Void) -> some View {
        let base = adapter.model.draft(for: item.key) ?? ImportCustomDraft(name: row.source.name, kind: .machine, loadType: .weight, muscle: nil)
        let edited = draft(item, adapter: adapter, base: base)
        let value = edited.wrappedValue
        let validation = value.nameIsTooLong ? adapter.wording("Up to \(CustomExerciseDraft.maxNameLength)\u{00A0}characters.") : nil
        let save = DirectionImportAction(title: adapter.wording("Save"), identifier: "customExercise.save", enabled: value.canSave) {
            self.save(item, adapter: adapter, base: base)
        }
        return DirectionImportCustomExercise(
            title: adapter.wording("Custom exercise"), name: edited.name, note: adapter.wording("New · created when you import"),
            validation: validation, kind: value.kind.title, muscleTitle: adapter.wording("Muscle group"),
            muscle: value.muscle?.title ?? adapter.wording("Choose"), save: save, close: close) {
            Picker(selection: edited.kind) {
                ForEach(ExerciseKind.allCases) { Text(String($0.title)).tag($0) }
            } label: { Text("Kind") }
                .pickerStyle(.inline)
            Picker(selection: edited.loadType) {
                ForEach(CustomExerciseForm.loadTypes, id: \.self) { Text(String($0.title)).tag($0) }
            } label: { Text("Logged as") }
            Toggle("One side at a time", isOn: edited.unilateral)
        } muscles: {
            Picker(selection: edited.muscle) {
                if value.muscle == nil { Text("Choose").tag(Muscle?.none) }
                ForEach(CustomExerciseForm.muscles) { Text(String($0.title)).tag(Optional($0)) }
            } label: { Text("Main muscle") }
                .pickerStyle(.inline)
        }
    }
}
