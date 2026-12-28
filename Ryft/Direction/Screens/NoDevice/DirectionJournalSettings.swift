import SwiftUI

struct DirectionJournalSettingsInput {
    struct Choice: Identifiable {
        let id: String
        let title: Text

        // swiftlint:disable:next unneeded_synthesized_initializer
        init(id: String, title: Text) {
            self.id = id
            self.title = title
        }
    }

    struct Habit: Identifiable {
        let id: UUID
        let title: String
        let on: Binding<Bool>
        let canDelete: Bool

        // swiftlint:disable:next unneeded_synthesized_initializer
        init(id: UUID, title: String, on: Binding<Bool>, canDelete: Bool) {
            self.id = id
            self.title = title
            self.on = on
            self.canDelete = canDelete
        }
    }

    let habits: [Habit]
    let kinds: [Choice]
    let categories: [Choice]
    let defaultCategory: String
    let reminderOn: Binding<Bool>?
    let reminderTime: Binding<Date>
    let limit: Int?
    let notice: String?
    let isValid: (String) -> Bool
    let add: (String, String, String, UUID) async -> String?
    let delete: (UUID) async -> String?
    let load: () async -> Void

    init(habits: [Habit], kinds: [Choice], categories: [Choice], defaultCategory: String, reminderOn: Binding<Bool>?,
         reminderTime: Binding<Date>, limit: Int?, notice: String?, isValid: @escaping (String) -> Bool,
         add: @escaping (String, String, String, UUID) async -> String?, delete: @escaping (UUID) async -> String?,
         load: @escaping () async -> Void) {
        self.habits = habits
        self.kinds = kinds
        self.categories = categories
        self.defaultCategory = defaultCategory
        self.reminderOn = reminderOn
        self.reminderTime = reminderTime
        self.limit = limit
        self.notice = notice
        self.isValid = isValid
        self.add = add
        self.delete = delete
        self.load = load
    }
}

struct DirectionJournalSettings: View {
    private enum Overlay: Equatable { case add, delete(UUID, String), reminder }
    let input: DirectionJournalSettingsInput
    let close: () -> Void
    var motion = DirectionInteractionMotion()
    @State private var overlay: Overlay?
    @State private var name = ""
    @State private var kind = ""
    @State private var category = ""
    @State private var habitID = UUID()
    @State private var failure: String?
    @State private var saving = false
    @State private var discardPrompt = false

    var body: some View {
        VStack(spacing: DirectionProfileMetrics.contentTop) {
            DirectionCoverHeader("journal", back: true, close: close)
                .overlay(alignment: .trailing) {
                    DirectionCircleButton(.plus, label: "journal_add_habit", backdrop: DirectionColor.cloud, action: openAdd)
                        .padding(.trailing, DirectionSpacing.cardPadding)
                        .accessibilityIdentifier("direction.profile.journal.add")
                }
            ScrollView {
                settings.padding(.horizontal, DirectionSpacing.cardPadding)
                    .directionEscape(close)
            }.scrollIndicators(.hidden)
        }
        .directionCoverSurface()
        .directionEscape(close)
        .accessibilityHidden(overlay != nil)
        .overlay(alignment: .bottom) {
            if let overlay {
                ZStack(alignment: .bottom) {
                    Button(action: closeOverlay) {
                        DirectionColor.carbon.opacity(0.36).ignoresSafeArea()
                    }.buttonStyle(.plain)
                        .accessibilityLabel(Text("close", tableName: "Direction"))
                        .disabled(saving)
                    overlayPanel(overlay).directionPresented()
                }.directionEscape(closeOverlay).transition(.opacity)
            }
        }
        .directionDiscardChanges($discardPrompt) { show(nil) }
        .task { await input.load() }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            DirectionProfileHeading("evening_questions")
            if !input.habits.isEmpty {
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(input.habits) { habit in
                            HStack(spacing: 0) {
                                DirectionSettingsRow(text: Text(String(habit.title)), accessory: .toggle(habit.on))
                                if habit.canDelete {
                                    DirectionCircleButton(.x, label: "journal_delete_habit", backdrop: DirectionColor.pure) {
                                        show(.delete(habit.id, habit.title))
                                    }.padding(.trailing, DirectionSpacing.cardGap)
                                }
                            }.directionProfileDivider(after: habit.id != input.habits.last?.id)
                        }
                    }
                }
            }
            if let notice = input.notice {
                Text(String(notice)).directionText(.caption)
                    .padding(.horizontal, DirectionSpacing.cardPadding)
            }
            if let on = input.reminderOn {
                DirectionCard {
                    let time = on.wrappedValue ? input.reminderTime.wrappedValue.formatted(.dateTime.hour().minute()) : nil
                    DirectionSettingsRow("reminder", formattedValue: time, accessory: .chevron { show(.reminder) })
                }
                Text("skipping_a_day_is_fine", tableName: "Direction").directionText(.caption)
                    .foregroundStyle(DirectionColor.muted).padding(.leading, DirectionSpacing.controlPadding)
            }
        }
    }

    private func overlayPanel(_ overlay: Overlay) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DirectionSheetHeader(title(overlay), close: closeOverlay)
                VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                    switch overlay {
                    case .add:
                        addForm
                    case .delete(let id, let name):
                        deleteForm(id: id, name: name)
                    case .reminder:
                        if let on = input.reminderOn {
                            DirectionSettingsRow("reminder", accessory: .toggle(on))
                            if on.wrappedValue {
                                DatePicker(selection: input.reminderTime, displayedComponents: .hourAndMinute) {
                                    Text("reminder", tableName: "Direction")
                                }.frame(minHeight: DirectionHeight.hitArea)
                            }
                        }
                    }
                    if let failure {
                        Text(String(failure)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                            .directionIssueAnchor()
                    }
                }.padding(.horizontal, DirectionSpacing.controlPadding).padding(.bottom, DirectionSpacing.controlPadding)
            }
        }
        .directionRevealIssue(failure)
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: height(overlay))
        .disabled(saving)
        .directionEffect(.sheet, in: UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34))
    }

    private var addForm: some View {
        Group {
            DirectionLabeledField("journal_name", value: $name)
            DirectionProfileHeading("journal_answer")
            DirectionCard {
                VStack(spacing: 0) {
                    ForEach(input.kinds) { choice in
                        DirectionSelectRow(text: choice.title, kind: .radio, selected: kind == choice.id) { kind = choice.id }
                    }
                }
            }
            Menu {
                ForEach(input.categories) { choice in
                    Button { category = choice.id } label: { choice.title }
                }
            } label: {
                DirectionLabeledField("journal_category", readout: input.categories.first { $0.id == category }?.title ?? Text(String()))
            }.buttonStyle(.plain)
            if let limit = input.limit {
                Text(String(DirectionDetailFormat.text("journal_limit", limit))).directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
            }
            DirectionPrimaryButton("journal_add") {
                Task { await run { await input.add(name, kind, category, habitID) } }
            }.disabled(input.limit != nil || !input.isValid(name))
        }
    }

    private func deleteForm(id: UUID, name: String) -> some View {
        Group {
            Text(String(DirectionDetailFormat.text("journal_delete_name", name))).directionText(.cardTitle)
            Text("journal_delete_body", tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
            DirectionActionButton(title: "journal_delete_habit", fill: DirectionColor.strain.opacity(0.14), ink: DirectionColor.carbon) {
                Task { await run { await input.delete(id) } }
            }
            DirectionQuietButton("cancel", action: closeOverlay)
        }
    }

    private func title(_ overlay: Overlay) -> LocalizedStringKey {
        switch overlay {
        case .add: "journal_add_habit"
        case .delete: "journal_delete_habit"
        case .reminder: "reminder"
        }
    }

    private func height(_ overlay: Overlay) -> CGFloat {
        switch overlay {
        case .add: input.limit == nil ? 531 : 565
        case .delete: 257
        case .reminder: 258
        }
    }

    private func openAdd() {
        name = ""
        kind = input.kinds.first?.id ?? ""
        category = input.defaultCategory
        habitID = UUID()
        show(.add)
    }

    private func closeOverlay() {
        guard !saving else { return }
        if overlay == .add && (!name.allSatisfy(\.isWhitespace) || kind != (input.kinds.first?.id ?? "") || category != input.defaultCategory) {
            discardPrompt = true
        } else {
            show(nil)
        }
    }

    private func show(_ next: Overlay?) {
        guard !saving else { return }
        failure = nil
        let reduceMotion = motion.reduceMotion
        withAnimation(reduceMotion ? nil : DirectionMotion.overlay) { overlay = next }
    }

    private func run(_ action: () async -> String?) async {
        guard !saving else { return }
        saving = true
        let error = await action()
        saving = false
        if let error { failure = error } else { show(nil) }
    }
}

#if DEBUG
#Preview("Profile Journal") {
    DirectionJournalSettings(input: DirectionJournalFixtures.settings, close: {}).directionPresented()
}
#endif
