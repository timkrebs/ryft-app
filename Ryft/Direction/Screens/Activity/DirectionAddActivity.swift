import SwiftUI

/// The live closure reads the current draft on each render. Only navigation, focus and submission UI live here.
struct DirectionAddActivity: View {
    let input: () -> DirectionActivityForm?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) var locale
    @Environment(\.calendar) var calendar
    @Environment(\.dynamicTypeSize) var size
    var motion = DirectionInteractionMotion()
    @State private var picksSport = false
    @State private var initial: Draft?
    @State private var confirmDiscard = false

    struct Draft: Equatable {
        let sport: String?
        let start: Date
        let end: Date
        let distance: String?
        let effort: Int?
        let notes: String

        init(_ form: DirectionActivityForm) {
            sport = form.sport.id
            start = form.start.wrappedValue
            end = form.end.wrappedValue
            distance = form.distance?.value.wrappedValue
            effort = form.effort.wrappedValue
            notes = form.notes.wrappedValue
        }
    }

    private func cancel(_ form: DirectionActivityForm) {
        guard !finished, !form.saving else { return }
        if let initial, initial != Draft(form) {
            focus = nil
            confirmDiscard = true
        } else {
            dismiss()
        }
    }

    @State private var sportChange: (id: String, previous: DirectionActivity)?
    @State private var failed = false
    @State private var finished = false
    @State private var validationRevision = 0
    @State var expanded: Endpoint?
    @FocusState var focus: Field?

    enum Endpoint { case start, end, duration }
    enum Field { case notes, distance }

    var body: some View {
        // The clock isn't observable. Re-read the draft, its issues and the picker range on each tick or refusal.
        _ = validationRevision
        let form = input()
        return NavigationStack {
            if let form {
                VStack(spacing: 0) {
                    DirectionCoverHeader(form.editing ? "activity_edit" : "activity_add") { cancel(form) }
                    contents(form)
                    if !form.suggestsTrain { saveButton(form) }
                }
                .padding(.top, DirectionSpacing.controlPadding)
                .foregroundStyle(DirectionColor.carbon)
                .background { DirectionPageBackground() }
                .directionEscape { cancel(form) }
                .onAppear { if initial == nil { initial = Draft(form) } }
                .interactiveDismissDisabled(form.saving || (initial != nil && initial != Draft(form)))
                .confirmationDialog(Text("training_discard_question", tableName: "Direction"), isPresented: $confirmDiscard, titleVisibility: .visible) {
                    Button(role: .destructive) { dismiss() } label: { Text("training_discard", tableName: "Direction") }
                    Button(role: .cancel) {} label: { Text("training_keep", tableName: "Direction") }
                }
                .toolbar(.hidden, for: .navigationBar)
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button { focus = nil } label: { Text("workout_done", tableName: "Direction") }
                    }
                }
                .navigationDestination(isPresented: $picksSport) {
                    if let picker = form.picker {
                        DirectionSportPicker(selection: picker) { id in
                            if !motion.reduceMotion { sportChange = (id, form.sport) }
                        }
                        .onDisappear { sportChange = nil }
                    }
                }
                .onChange(of: form.validation) { previous, current in
                    if let issue = current.first(where: { !previous.contains($0) }) {
                        AccessibilityNotification.Announcement(issue).post()
                    }
                }
            }
        }
        .onChange(of: form == nil, initial: true) { _, expired in if expired { dismiss() } }
        .task {
            guard let wait = form?.waitForMinute else { return }
            while !Task.isCancelled {
                do { try await wait() } catch { return }
                validationRevision += 1
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        .presentationBackground(DirectionColor.cloud)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("addActivity.sheet")
    }

    private func contents(_ form: DirectionActivityForm) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    if failed {
                        DirectionCard {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(String(form.failure)).directionText(.bodyM)
                                    .accessibilityIdentifier("addActivity.saveError")
                                DirectionQuietButton("workout_try_again") { save(form) }.disabled(!form.canSave || form.suggestsTrain)
                            }
                            .padding(DirectionSpacing.controlPadding)
                        }
                    }
                    sportRow(form)
                    if let measured = form.measured {
                        HStack(alignment: .top, spacing: DirectionSurfaceMetrics.iconGap) {
                            DirectionIconView(.lock, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                            Text(String(measured)).directionText(.caption)
                                .accessibilityIdentifier("addActivity.measured")
                        }
                        .foregroundStyle(DirectionColor.muted)
                        .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
                    }
                    if let strength = form.strength { strengthCard(strength, form: form) }
                    if !form.suggestsTrain {
                        times(form)
                        ForEach(form.timeIssues) { issue($0) }
                        if let distance = form.distance { distanceField(distance) }
                        effort(form)
                        notes(form)
                        if let footer = form.footer {
                            Text(String(footer)).directionText(.caption)
                                .foregroundStyle(DirectionColor.muted)
                                .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
                                .accessibilityIdentifier("addActivity.footer")
                        }
                    }
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
                .padding(.vertical, DirectionStateMetrics.coverContentGap)
                .id("addActivity.top")
                .directionEscape { cancel(form) }
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: failed) { _, show in if show { proxy.scrollTo("addActivity.top", anchor: .top) } }
            .onChange(of: form.timeIssues) { _, issues in
                if expanded == nil, let issue = issues.first { proxy.scrollTo(issue.id, anchor: .center) }
            }
        }
    }

    private func sportRow(_ form: DirectionActivityForm) -> some View {
        let sport = form.sport
        let value = sport.formattedTitle ?? ""
        // The picker pops immediately. Crossfade the title when it has left, only if the draft accepted the tap.
        // The button's accessibility value always comes straight from the draft.
        let previous = sportChange.flatMap { $0.id == sport.id && !motion.reduceMotion ? $0.previous : nil }
        let label = row("activity_sport", value: value, sport: previous ?? sport, editable: form.picker != nil,
                        previousTitle: previous?.formattedTitle)
        return DirectionCard {
            if form.picker != nil {
                Button {
                    expanded = nil
                    focus = nil
                    picksSport = true
                } label: { label }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("activity_sport", tableName: "Direction"))
                    .accessibilityValue(Text(String(value)))
                    .accessibilityIdentifier("addActivity.sport")
            } else {
                label.accessibilityElement(children: .combine)
            }
        }
    }

    private func strengthCard(_ strength: DirectionActivityForm.Strength, form: DirectionActivityForm) -> some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                switch strength {
                case let .suggestion(message, addHere):
                    Text(String(message)).directionText(.bodyM)
                    DirectionPrimaryButton("activity_log_train") { train(form) }
                        .accessibilityIdentifier("addActivity.logInTrain")
                    DirectionQuietButton("activity_here", action: addHere)
                        .accessibilityIdentifier("addActivity.addAnyway")
                case let .reminder(message):
                    Text(String(message)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                    DirectionQuietButton("activity_log_train") { train(form) }
                        .accessibilityIdentifier("addActivity.strengthNote.logInTrain")
                }
            }
            .padding(DirectionSpacing.controlPadding)
        }
    }

    private func train(_ form: DirectionActivityForm) {
        guard !finished, form.logInTrain() else { return }
        finished = true
        dismiss()
    }

    private func saveButton(_ form: DirectionActivityForm) -> some View {
        DirectionActionButton(text: Text("save", tableName: "Direction"),
                              fill: form.canSave ? DirectionColor.volt : DirectionColor.journalSaveDisabledFill,
                              ink: form.canSave ? DirectionColor.carbon : DirectionColor.journalSaveDisabledInk,
                              busy: form.saving, disabledOpacity: 1) { save(form) }
            .disabled(!form.canSave || finished)
            .accessibilityHint(Text(String(form.validation.first ?? "")))
            .accessibilityIdentifier("addActivity.save")
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.bottom, focus == nil && !size.isAccessibilitySize ? DirectionActivityMetrics.saveBottom : DirectionSpacing.cardGap)
    }

    private func save(_ form: DirectionActivityForm) {
        guard !finished else { return }
        switch form.save() {
        case .ignored: return
        case .invalid:
            focus = nil
            expanded = nil
            failed = false
            validationRevision += 1
        case .saved:
            finished = true
            failed = false
            dismiss()
        case .failed:
            focus = nil
            failed = true
            AccessibilityNotification.Announcement(form.failure).post()
        }
    }
}

#if DEBUG
#Preview("Add activity") {
    DirectionAddActivity { .sample }.directionPresented()
}
#endif
