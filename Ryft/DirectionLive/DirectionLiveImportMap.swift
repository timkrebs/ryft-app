import SwiftUI

extension DirectionImportAdapter {
    @ViewBuilder func map(_ sheets: DirectionImportMatches) -> some View {
        switch model.libraryState {
        case .loading:
            DirectionImportStyle.note(wording("Loading the exercise library…"))
        case .unavailable:
            DirectionImportStyle.note(wording("The exercise library isn't available offline yet."))
            DirectionImportStyle.note(wording("RYFT needs it to match exercises."))
            DirectionImportStyle.secondary(wording("Try again")) {
                Task { if current { await model.prepareMapping() } }
            }
            .accessibilityIdentifier("import.library")
        case .ready:
            if let mapping = model.mapping {
                matches(mapping) { sheets.actions($0, adapter: self) }
            }
        }
    }

    private func matches(_ mapping: ImportMappingState, actions: @escaping (ImportMappingRow) -> ExerciseMatchRow.Actions) -> some View {
        let total = mapping.rows.count
        let breakdown = mapping.allMatched ? wording("All \(total) matched. Check them if you like.")
            : [wording("\(mapping.matchedCount) matched"), wording("\(mapping.checkCount) to check"),
               wording("\(mapping.newCount) new")].joined(separator: " · ")
        let filter = model.showsMapControls ? DirectionImportMapData.Filter(
            search: Bindable(model).search, prompt: wording("Search exercises"), all: wording("All"),
            check: wording("Needs a check (\(mapping.leftToCheck))"),
            needsCheck: Binding(get: { model.filter == .needsCheck }, set: { model.filter = $0 ? .needsCheck : .all })) : nil
        let likely = mapping.likelyChecks.count
        let accept = likely > 0 ? DirectionImportAction(title: wording("Accept \(likely) likely matches"), identifier: "import.accept") {
            if current { model.acceptLikely() }
        } : nil
        let indices = Dictionary(uniqueKeysWithValues: mapping.rows.enumerated().map { ($0.element.id, $0.offset) })
        func rows(_ attention: Bool) -> [DirectionImportMapData.Match] {
            model.visibleRows(attention: attention).compactMap { row in
                guard let index = indices[row.id] else { return nil }
                return match(mapping.content(row), index: index, actions: actions(row))
            }
        }
        let attention = rows(true)
        let matched = model.filter == .needsCheck ? [] : rows(false)
        let message = attention.isEmpty && matched.isEmpty && !model.search.isEmpty ? wording("No exercise matches “\(model.search)”.") : nil
        return DirectionImportMap(
            attentionTitle: wording("Needs your attention"),
            matchedTitle: wording("Matched"),
            reminder: wording("RYFT remembers your choices for next time. They're part of Export my data, and you can clear them in Profile → Data."),
            breakdown: breakdown, filter: filter, accept: accept, attention: attention, matched: matched, message: message) { index in
            if mapping.rows.indices.contains(index) {
                let row = mapping.rows[index]
                let content = mapping.content(row)
                if needsOriginalRow(content) {
                    // Includes the editable BodyweightQuestion, the shared-match message and load warnings.
                    GroupedCard {
                        ExerciseMatchRow(content: content, index: index, actions: actions(row))
                    }
                    .environment(\.designRyft, false)
                    .environment(\.glassEnabled, false)
                } else if case .new(ready: false) = content.status {
                    Menu {
                        ForEach(Muscle.allCases.sorted { $0.title < $1.title }) { muscle in
                            Button(muscle.title) { actions(row).setMuscle(muscle) }
                        }
                    } label: {
                        Text("Muscle group").directionText(.bodyMStrong).frame(minHeight: DirectionHeight.hitArea)
                    }
                    .accessibilityIdentifier("import.muscle.\(index)")
                }
            }
        }
    }

    private func needsOriginalRow(_ content: ExerciseMatchRow.Content) -> Bool {
        !content.bodyweightOptions.isEmpty || content.dropsPlusLoad || content.row.source.hasAssistedSets || !content.alsoUsedFor.isEmpty
    }

    private func match(_ content: ExerciseMatchRow.Content, index: Int, actions: ExerciseMatchRow.Actions) -> DirectionImportMapData.Match {
        let name = content.matchName.map { "→ \($0)" }
        let checked: Bool
        let detail: String
        switch content.status {
        case .matched, .yourChoice, .check:
            if case .check = content.status { checked = false } else { checked = true }
            detail = [name, content.status.detail].compactMap { $0 }.joined(separator: " · ")
        case .new, .skipped:
            checked = false
            detail = content.status.detail ?? content.status.word
        }
        var shortcuts = [
            DirectionImportAction(title: wording("Choose another"), identifier: "choose", perform: actions.chooseAnother),
            DirectionImportAction(title: wording("Create custom"), identifier: "create", perform: actions.createCustom),
            DirectionImportAction(title: wording("Skip"), identifier: "skip", perform: actions.skip),
        ]
        if let accept = actions.accept {
            shortcuts.insert(.init(title: wording("Use suggestion"), identifier: "accept", perform: accept), at: 0)
        }
        return .init(id: index, title: content.row.source.displayName, detail: detail,
                     status: [content.matchName, content.status.detail ?? content.status.word].compactMap { $0 }.joined(separator: ", "),
                     checked: checked, actions: actions.open, showsQuestion: needsOriginalRow(content), shortcuts: shortcuts)
    }
}
