// "Set up your coach" (RFT-171, steps 3–5 design-spec §7.2–§7.3, artboards `coach/setup-1-goal`, `-2-body`, `-3-done`): one
// sheet, up to three steps from the brief's `setup.missing`, a step rule on top, a heading, a lead, the controls and a
// pinned bar. Step changes cross-fade in 250 ms (a cut under Reduce Motion) and VoiceOver moves to the new heading. Close
// discards what was typed and keeps what was saved. Nothing in the flow mentions Plus.
import SwiftUI

struct CoachSetupFlow: View {
    @Bindable var model: CoachSetupModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var headingFocused: Bool

    private var words: CoachSetupWords { CoachSetupWords(bundle: model.bundle, locale: model.locale) }

    /// The goals the goal profile takes, in the Nutrition editor's words and order. No teaser for later goals.
    static let goals: [NutritionTrainingGoal] = [.hypertrophy, .marathon, .cyclingRace, .recomposition]

    var body: some View {
        SheetFrame(Text(verbatim: words.title), closeLabel: Text(verbatim: words.close)) {
            EmptyView()
        } pinned: {
            if model.step != .done { notice }
        } content: {
            VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
                StepRule(step: model.stepNumber, count: model.stepCount)
                    .accessibilityIdentifier("coach.setup.step")
                stepBody
                    .id(model.index)
                    .transition(.opacity)
            }
            .animation(Theme.Motion.respecting(reduceMotion), value: model.index)
            .disabled(model.saving)
        }
        .closeDisabled(model.saving)
        .closeIdentifier("coach.setup.close")
        .pinnedBar { bar }
        .interactiveDismissDisabled(model.saving)
        .presentationDetents([.large])
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("coach.setup.sheet")
        .task { await model.load() }
        .onChange(of: model.index) { _, _ in headingFocused = true }
    }

    // MARK: steps

    @ViewBuilder private var stepBody: some View {
        switch model.step {
        case .goal: goalStep
        case .body(let fields): bodyStep(fields)
        case .done: doneStep
        }
    }

    private func heading(_ title: String, lead: String?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title)
                .font(.ryft(.title))
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($headingFocused)
                .accessibilityIdentifier("coach.setup.heading")
            if let lead {
                Text(verbatim: lead)
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var goalStep: some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            heading(words.goalTitle, lead: words.goalLead)
            GroupedCard {
                ForEach(Self.goals) { goal in
                    GroupedRow.select(Text(verbatim: words.goal(goal)), isSelected: model.goal == goal,
                                      identifier: "coach.setup.goal.\(goal.rawValue)") {
                        model.select(goal)
                    }
                }
            }
        }
    }

    private func bodyStep(_ fields: [CoachSetupField]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            heading(words.bodyTitle, lead: words.bodyLead)
            ForEach(fields, id: \.self) { field in
                switch field {
                case .height:
                    GroupedCard(footer: model.heightInvalid ? Text(verbatim: words.heightRange) : nil) {
                        NutritionInputRow(title: Text(verbatim: words.height), value: $model.height, numeric: true)
                            .accessibilityIdentifier("coach.setup.height")
                    }
                case .weight:
                    GroupedCard(footer: weightFooter) {
                        NutritionInputRow(title: Text(verbatim: words.weight), value: $model.weight, numeric: true)
                            .accessibilityIdentifier("coach.setup.weight")
                    }
                case .birthYear:
                    GroupedCard {
                        GroupedRow.menu(Text(verbatim: words.birthYear),
                                        value: Text(verbatim: model.birthYear.map { "\($0)" } ?? words.notSet),
                                        identifier: "coach.setup.birthYear") {
                            Picker(selection: $model.birthYear) {
                                ForEach(model.birthYears, id: \.self) { year in
                                    Text(verbatim: "\(year)").tag(Optional(year))
                                }
                            } label: {
                                Text(verbatim: words.birthYear)
                            }
                        }
                    }
                }
            }
        }
    }

    private var weightFooter: Text? {
        if model.weightInvalid { return Text(verbatim: BodyWeight.rangeMessage) }
        return model.weightFromHealth ? Text(verbatim: words.fromHealth) : nil
    }

    @ViewBuilder private var doneStep: some View {
        let presentation = model.presentation
        VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            switch model.done {
            case .ready:
                heading(words.readyTitle, lead: nil)
                if let presentation {
                    Card { BriefRow(presentation.fuelRow) }
                        .accessibilityIdentifier("coach.setup.plan")
                }
            case .pending, .unanswered:
                heading(words.pendingTitle, lead: model.done == .pending ? words.pendingLead : words.unansweredLead)
                Card { BriefRow(words.pendingFuelRow(label: presentation?.fuelRow.label)) }
            case .partial:
                heading(words.partialTitle, lead: presentation.map { $0.setupLine ?? $0.noPlanLine })
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("coach.setup.done")
    }

    // MARK: the pinned bar and the notice

    @ViewBuilder private var bar: some View {
        switch model.step {
        case .goal:
            PillButton(Text(verbatim: words.next), busy: model.saving) { await model.next() }
                .disabled(!model.canGoNext)
                .accessibilityIdentifier("coach.setup.next")
            Button { dismiss() } label: { Text(verbatim: words.notNow) }
                .ryftLink()
                .disabled(model.saving)
                .accessibilityIdentifier("coach.setup.notNow")
        case .body:
            PillButton(Text(verbatim: words.save), systemImage: PillButton.Icon.confirm, busy: model.saving) { await model.save() }
                .disabled(!model.canSave)
                .accessibilityIdentifier("coach.setup.save")
            if model.index > 0 {
                Button { model.back() } label: { Text(verbatim: words.back) }
                    .ryftLink()
                    .disabled(model.saving)
                    .accessibilityIdentifier("coach.setup.back")
            }
        case .done:
            PillButton(Text(verbatim: words.done), systemImage: PillButton.Icon.confirm) { dismiss() }
                .accessibilityIdentifier("coach.setup.finish")
        }
    }

    @ViewBuilder private var notice: some View {
        if model.isOffline {
            InlineMessage(message: words.offline, systemImage: "wifi.exclamationmark", identifier: "coach.setup.offline")
        } else if let notice = model.notice {
            switch notice {
            case .consent(let canHelp):
                if canHelp {
                    InlineMessage(message: words.consentNotice, systemImage: "hand.raised", identifier: "coach.setup.consent",
                                  action: (title: words.reviewConsent, perform: { model.reviewConsent() }),
                                  actionIdentifier: "coach.setup.consent.review")
                } else {
                    InlineMessage(message: words.consentNotYet, systemImage: "hand.raised", identifier: "coach.setup.consent")
                }
            case .failed(let details):
                InlineMessage(message: words.error, systemImage: "exclamationmark.circle", details: details,
                              retry: { await model.retry() }, identifier: "coach.setup.error")
            }
        }
    }
}

/// The sheet's words, in the model's locale (`Bundle.strings(for:)`), as the coach's mapper has them.
struct CoachSetupWords {
    let bundle: Bundle
    let locale: Locale

    var title: String {
        String(localized: "coach.setup.title", defaultValue: "Set up your coach", bundle: bundle, locale: locale,
               comment: "Coach setup sheet: the title.")
    }
    var goalTitle: String {
        String(localized: "coach.setup.goal.title", defaultValue: "What are you training for?", bundle: bundle, locale: locale,
               comment: "Coach setup, step goal: the heading.")
    }
    var goalLead: String {
        String(localized: "coach.setup.goal.lead", defaultValue: "Your fuel plan follows your goal. You can change it later.",
               bundle: bundle, locale: locale, comment: "Coach setup, step goal: the line under the heading.")
    }
    var bodyTitle: String {
        String(localized: "coach.setup.body.title", defaultValue: "A few numbers", bundle: bundle, locale: locale,
               comment: "Coach setup, step body (height, weight, birth year): the heading.")
    }
    var bodyLead: String {
        String(localized: "coach.setup.body.lead", defaultValue: "These let RYFT size your fuel plan.", bundle: bundle, locale: locale,
               comment: "Coach setup, step body: the line under the heading.")
    }
    var readyTitle: String {
        String(localized: "coach.setup.done.ready", defaultValue: "Your fuel plan is ready", bundle: bundle, locale: locale,
               comment: "Coach setup, done: the brief read after the writes has a fuel plan.")
    }
    var pendingTitle: String {
        String(localized: "coach.setup.done.pending", defaultValue: "Setting up your plan", bundle: bundle, locale: locale,
               comment: "Coach setup, done: the brief hasn't been read again yet.")
    }
    var pendingLead: String {
        String(localized: "coach.setup.done.pending.body", defaultValue: "It appears on Today in a moment.", bundle: bundle,
               locale: locale, comment: "Coach setup, done, pending: where the plan appears.")
    }
    var unansweredLead: String {
        String(localized: "coach.setup.done.pending.later", defaultValue: "It appears on Today once it's ready.", bundle: bundle,
               locale: locale,
               comment: "Coach setup, done: the brief couldn't be read again (offline, busy, gated). What saved stays saved; no promise of when the plan shows.")
    }
    var partialTitle: String {
        String(localized: "coach.setup.done.partial", defaultValue: "Almost there", bundle: bundle, locale: locale,
               comment: "Coach setup, done: the brief still misses something (the line under it says what).")
    }
    var error: String {
        String(localized: "coach.setup.error", defaultValue: "RYFT couldn't save this. Try again.", bundle: bundle, locale: locale,
               comment: "Coach setup: a write failed; what saved before stays saved.")
    }
    var offline: String {
        String(localized: "coach.setup.offline", defaultValue: "You're offline. Setup needs a connection.", bundle: bundle,
               locale: locale, comment: "Coach setup: the iPhone is offline; nothing is sent.")
    }
    var consentNotice: String {
        String(localized: "coach.setup.consent.notice",
               defaultValue: "Saving your weight needs your consent to a privacy policy that names it.", bundle: bundle,
               locale: locale, comment: "Coach setup: the weight waits for a consent that names it; nothing was stored, the value is kept.")
    }
    var consentNotYet: String {
        String(localized: "coach.setup.consent.notYet",
               defaultValue: "Your weight is kept on this device for now. Saving it needs a privacy update that isn't out yet.",
               bundle: bundle, locale: locale,
               comment: "Coach setup: the consent RYFT holds is to the current privacy policy, which doesn't name weight, so agreeing can't help. Nothing was stored; the value stays on this iPhone for the session.")
    }
    var reviewConsent: String {
        String(localized: "coach.consent.review", defaultValue: "Review consent", bundle: bundle, locale: locale,
               comment: "Coach: the text button that opens the consent screen.")
    }

    // Existing keys (the Nutrition editor's and About you's words).
    var close: String { String(localized: "Close", bundle: bundle, locale: locale) }
    var next: String { String(localized: "Next", bundle: bundle, locale: locale) }
    var save: String { String(localized: "Save", bundle: bundle, locale: locale) }
    var back: String { String(localized: "Back", bundle: bundle, locale: locale) }
    var done: String { String(localized: "Done", bundle: bundle, locale: locale) }
    var notNow: String { String(localized: "Not now", bundle: bundle, locale: locale) }
    var height: String { String(localized: "Height (cm)", bundle: bundle, locale: locale) }
    var weight: String { String(localized: "Weight (kg)", bundle: bundle, locale: locale) }
    var birthYear: String { String(localized: "Birth year", bundle: bundle, locale: locale) }
    var notSet: String { String(localized: "Not set", bundle: bundle, locale: locale) }
    var fromHealth: String { String(localized: "From Apple Health", bundle: bundle, locale: locale) }
    var heightRange: String { String(localized: "Enter valid numbers in the selected units.", bundle: bundle, locale: locale) }

    func goal(_ goal: NutritionTrainingGoal) -> String {
        switch goal {
        case .hypertrophy: String(localized: "Hypertrophy", bundle: bundle, locale: locale)
        case .marathon: String(localized: "Marathon", bundle: bundle, locale: locale)
        case .cyclingRace: String(localized: "Cycling race", bundle: bundle, locale: locale)
        case .recomposition: String(localized: "Fat loss or recomposition", bundle: bundle, locale: locale)
        }
    }

    /// The Fuel row before the brief answers: "–", no caption (design-spec §7.3, no spinner).
    func pendingFuelRow(label: String?) -> BriefRowContent {
        let label = label ?? String(localized: "coach.fuel.label", defaultValue: "Fuel", bundle: bundle, locale: locale,
                                    comment: "Coach card: the Fuel row's label.")
        return BriefRowContent(pillar: .fuel, label: label, value: Fmt.placeholder, unit: nil, ruler: nil, macros: [], tag: nil,
                               delta: nil, captions: [], actionTitle: nil, accessibilityLabel: label)
    }
}

// MARK: - previews (dark; AX3; German)

#if DEBUG
/// The sheet on the demo platform: the brief serves `scenario` (what the re-read after the writes answers), the model is
/// put in the state `edit` leaves it in.
private struct CoachSetupPreview: View {
    let missing: [CoachSetupNeed]
    let scenario: MockCoach.Scenario
    let locale: Locale
    let online: Bool
    let edit: (CoachSetupModel) -> CoachSetupModel

    @State private var model: CoachSetupModel?

    init(missing: [CoachSetupNeed] = [.goal, .height, .weight], scenario: MockCoach.Scenario = .notSetUp,
         locale: Locale = Locale(identifier: "en_GB"), online: Bool = true,
         edit: @escaping (CoachSetupModel) -> CoachSetupModel = { $0 }) {
        self.missing = missing
        self.scenario = scenario
        self.locale = locale
        self.online = online
        self.edit = edit
    }

    var body: some View {
        Group {
            if let model {
                CoachSetupFlow(model: model)
            } else {
                Theme.background.ignoresSafeArea()
            }
        }
        .environment(\.locale, locale)
        .preferredColorScheme(.dark)
        .task {
            // Offline is an account's state (Demo data never waits for a network).
            let state = AppState.preview(online: online, flags: [.todayRecommendation: true], demo: online)
            state.user = MockData.user
            (state.env.api as? MockPlatformAPI)?.coachBriefScenario = scenario
            let brief = CoachBriefModel(state: state)
            await brief.load()
            model = edit(CoachSetupModel(missing: missing, state: state, brief: brief, body: BodySettingsEditor(state: state),
                                         locale: locale))
        }
    }
}

#Preview("Setup · 1 goal") { CoachSetupPreview { $0.previewing(goal: .marathon) } }
#Preview("Setup · 1 goal · AX3") {
    CoachSetupPreview { $0.previewing(goal: .marathon) }.environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Setup · 1 goal · German") { CoachSetupPreview(locale: Locale(identifier: "de_DE")) }
#Preview("Setup · 2 body, all three") {
    CoachSetupPreview(missing: [.goal, .height, .weight, .birthYear]) {
        $0.previewing(step: 1, goal: .hypertrophy, height: "182", weight: "78.2", birthYear: 1990)
    }
}
#Preview("Setup · 2 body, one field") { CoachSetupPreview(missing: [.birthYear]) { $0.previewing(step: 0) } }
#Preview("Setup · 2 body, invalid value") {
    CoachSetupPreview { $0.previewing(step: 1, goal: .marathon, height: "302", weight: "7") }
}
#Preview("Setup · 2 body · AX3 · German") {
    CoachSetupPreview(missing: [.goal, .height, .weight, .birthYear], locale: Locale(identifier: "de_DE")) {
        $0.previewing(step: 1, goal: .marathon, height: "176", weight: "70,5", birthYear: 1988)
    }
    .environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Setup · 2 body, consent notice · German") {
    CoachSetupPreview(locale: Locale(identifier: "de_DE")) {
        $0.previewing(step: 1, notice: .consent(canHelp: true), goal: .marathon, height: "176", weight: "70,5",
                      saved: [.goalProfile])
    }
}
#Preview("Setup · 2 body, consent can't help") {
    CoachSetupPreview {
        $0.previewing(step: 1, notice: .consent(canHelp: false), goal: .marathon, height: "176", weight: "70.5",
                      saved: [.goalProfile])
    }
}
#Preview("Setup · 2 body, failed with Details") {
    CoachSetupPreview {
        $0.previewing(step: 1, notice: .failed(details: "HTTP 503 · Request ID 01JF8Z3K"), goal: .marathon, height: "176",
                      weight: "70.5")
    }
}
#Preview("Setup · offline") { CoachSetupPreview(online: false) }
#Preview("Setup · 3 done, ready") {
    CoachSetupPreview(scenario: .mara) { $0.previewing(step: 2, saved: [.goalProfile, .weight], rereadAt: .distantPast) }
}
#Preview("Setup · 3 done, ready · AX3") {
    CoachSetupPreview(scenario: .mara) { $0.previewing(step: 2, saved: [.goalProfile, .weight], rereadAt: .distantPast) }
        .environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Setup · 3 done, pending") {
    CoachSetupPreview { $0.previewing(step: 2, saved: [.goalProfile, .weight], rereadAt: .distantFuture) }
}
#Preview("Setup · 3 done, brief not read again") {
    CoachSetupPreview {
        $0.previewing(step: 2, saved: [.goalProfile, .weight], rereadAt: .distantFuture, rereadUnanswered: true)
    }
}
#Preview("Setup · 3 done, partial success") {
    CoachSetupPreview { $0.previewing(step: 2, saved: [.goalProfile], rereadAt: .distantPast) }
}
#Preview("Setup · 3 done, partial success · German") {
    CoachSetupPreview(locale: Locale(identifier: "de_DE")) {
        $0.previewing(step: 2, saved: [.goalProfile], rereadAt: .distantPast)
    }
}
#endif
