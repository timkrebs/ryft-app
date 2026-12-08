// "Set up your coach" (RFT-171, steps 3–5 design-spec §7.2–§7.3, artboards `coach/setup-1-goal`, `-2-body`, `-3-done`): one
// sheet with steps from the brief's `setup.missing`, a step rule on top, a heading, a lead, the controls and a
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
        ScrollViewReader { scroll in
            frame.onChange(of: model.profileConflict) { _, conflict in
                if conflict != nil { scroll.scrollTo("coach.setup.conflict", anchor: .top) }
            }
        }
        .presentationDetents([.large])
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("coach.setup.sheet")
        .task { await model.load() }
        .onChange(of: model.step) { _, _ in headingFocused = true }
    }

    private var frame: some View {
        SheetFrame(Text(verbatim: words.title), closeLabel: Text(verbatim: words.close)) {
            EmptyView()
        } pinned: {
            if model.step != .done || model.notice == .profileChangedElsewhere { notice }
        } content: {
            VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
                StepRule(step: model.stepNumber, count: model.stepCount)
                    .accessibilityIdentifier("coach.setup.step")
                if let conflict = model.profileConflict {
                    InlineMessage(message: words.conflict(from: conflict.previous, to: conflict.latest),
                                  systemImage: "arrow.triangle.2.circlepath", identifier: "coach.setup.conflict")
                        .id("coach.setup.conflict")
                }
                if let profile = model.goalChangeSource, let goal = model.goal {
                    ForEach(words.goalChange(from: profile, to: goal), id: \.self) { message in
                        InlineMessage(message: message, systemImage: "info.circle")
                    }
                }
                stepBody
                    .id(model.step)
                    .transition(.opacity)
            }
            .animation(Theme.Motion.respecting(reduceMotion), value: model.step)
            .disabled(model.saving)
        }
        .closeDisabled(model.saving)
        .closeIdentifier("coach.setup.close")
        .pinnedBar { bar }
        .interactiveDismissDisabled(model.saving)
    }

    // MARK: steps

    @ViewBuilder private var stepBody: some View {
        switch model.step {
        case .goal: goalStep
        case .body(let fields): bodyStep(fields)
        case .recovery: recoveryStep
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
            heading(model.profile == nil ? words.goalTitle : words.trainingGoal, lead: words.goalLead)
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
                        .disabled(model.saved.contains(.birthYear))
                    }
                }
            }
        }
    }

    private var recoveryStep: some View {
        let enrollment = model.recovery
        return VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
            heading(words.recoveryTitle, lead: nil)
            if !enrollment.hasAccess {
                InlineMessage(message: words.nutritionUnavailable, systemImage: "fork.knife")
            } else if enrollment.loaded {
                NutritionRecoveryForm(enrollment: enrollment, saveIcon: PillButton.Icon.confirm,
                                      saveIdentifier: "coach.setup.recovery.save") { confirmingConflict in
                    await model.saveRecovery(confirmingConflict: confirmingConflict)
                }
            } else {
                PillButton(Text("Load profile"), style: .secondary, busy: enrollment.busy) { await model.loadRecovery() }
                    .disabled(!enrollment.online)
            }
            if let message = enrollment.failure {
                InlineMessage(message: message, systemImage: "exclamationmark.circle", details: enrollment.details)
            }
        }
        .task(id: enrollment.online && enrollment.hasAccess) { await model.loadRecovery() }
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
        if model.profileConflict != nil {
            PillButton(Text(verbatim: words.saveAnyway), busy: model.saving) { await model.confirmGoalProfileWrite() }
                .disabled(!model.canResolveConflict)
                .accessibilityIdentifier("coach.setup.conflict.confirm")
            Button { Task { await model.reloadGoalProfile() } } label: { Text(verbatim: words.reload) }
                .ryftLink()
                .disabled(!model.canResolveConflict)
                .accessibilityIdentifier("coach.setup.conflict.reload")
        } else {
            stepBar
        }
    }

    @ViewBuilder private var stepBar: some View {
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
        case .recovery:
            EmptyView()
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
            case .coachingAge:
                InlineMessage(message: words.coachingAge, systemImage: "info.circle", identifier: "coach.setup.age")
            case .profileChangedElsewhere:
                InlineMessage(message: words.changedElsewhere, systemImage: "arrow.triangle.2.circlepath",
                              retry: model.profileRead ? nil : { await model.load() }, identifier: "coach.setup.changedElsewhere")
            case .failed(let details):
                InlineMessage(message: words.error, systemImage: "exclamationmark.circle", details: details,
                              retry: model.profileConflict == nil ? { await model.retry() } : nil, identifier: "coach.setup.error")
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
               comment: "Coach setup, step body (height and birth year): the heading.")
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
               comment: "Coach setup, done: today's brief is unavailable. No promise of when the plan shows.")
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
    var coachingAge: String {
        String(localized: "coach.setup.age", defaultValue: "Coaching is available from the calendar year you turn 19.",
               bundle: bundle, locale: locale, comment: "Coach setup: the selected birth year does not meet the coaching age rule.")
    }
    var reload: String {
        String(localized: "coach.setup.conflict.reload", defaultValue: "Reload profile", bundle: bundle, locale: locale)
    }
    var saveAnyway: String {
        String(localized: "coach.setup.conflict.save", defaultValue: "Save anyway", bundle: bundle, locale: locale)
    }
    var changedElsewhere: String {
        String(localized: "coach.setup.conflict.elsewhere", defaultValue: "Your training goal profile changed elsewhere.",
               bundle: bundle, locale: locale)
    }

    /// Name only the stored fields the new goal will clear.
    func goalChange(from profile: NutritionGoalProfile, to goal: NutritionTrainingGoal) -> [String] {
        let updated = profile.applyingGoal(goal)
        var messages: [String] = []
        if profile.raceDate != updated.raceDate {
            messages.append(String(localized: "coach.setup.goal.clearsRaceDate",
                                   defaultValue: "Changing your goal will clear your race date.", bundle: bundle, locale: locale))
        }
        if profile.goalAdjustment != updated.goalAdjustment {
            messages.append(String(localized: "coach.setup.goal.clearsAdjustment",
                                   defaultValue: "Changing your goal will clear your preferred surplus or deficit.",
                                   bundle: bundle, locale: locale))
        }
        return messages
    }

    /// Name the fields that differ from the opening profile. Creation and deletion have their own messages.
    func conflict(from original: NutritionGoalProfile?, to latest: NutritionGoalProfile?) -> String {
        guard let latest else {
            return String(localized: "coach.setup.conflict.deleted",
                          defaultValue: "Your training goal profile was removed. Saving will create a new profile.",
                          bundle: bundle, locale: locale)
        }
        guard let original else {
            return String(localized: "coach.setup.conflict.created",
                          defaultValue: "A training goal profile was created while setup was open.",
                          bundle: bundle, locale: locale)
        }

        var fields: [String] = []
        if original.goal != latest.goal { fields.append(String(localized: "Goal", bundle: bundle, locale: locale)) }
        if original.heightCm != latest.heightCm { fields.append(height) }
        if original.raceDate != latest.raceDate { fields.append(String(localized: "Race day", bundle: bundle, locale: locale)) }
        if original.bodyFatPct != latest.bodyFatPct {
            fields.append(String(localized: "Body fat (%)", bundle: bundle, locale: locale))
        }
        if original.ftpW != latest.ftpW { fields.append(String(localized: "Cycling FTP (W)", bundle: bundle, locale: locale)) }
        if original.hrMax != latest.hrMax {
            fields.append(String(localized: "Maximum heart rate (bpm)", bundle: bundle, locale: locale))
        }
        if original.hrRest != latest.hrRest {
            fields.append(String(localized: "Resting heart rate (bpm)", bundle: bundle, locale: locale))
        }
        if original.gutTrained != latest.gutTrained {
            fields.append(String(localized: "Gut-trained for endurance fueling", bundle: bundle, locale: locale))
        }
        if original.recreational != latest.recreational {
            fields.append(String(localized: "Recreational athlete", bundle: bundle, locale: locale))
        }
        if original.sweatNaMgPerL != latest.sweatNaMgPerL {
            fields.append(String(localized: "Sweat sodium (mg/L)", bundle: bundle, locale: locale))
        }
        if original.goalAdjustment != latest.goalAdjustment {
            fields.append(latest.goal == .hypertrophy
                          ? String(localized: "Preferred surplus (%)", bundle: bundle, locale: locale)
                          : String(localized: "Preferred deficit (%)", bundle: bundle, locale: locale))
        }
        if original.trainLow != latest.trainLow {
            fields.append(String(localized: "Allow low-carbohydrate Zone 2 sessions", bundle: bundle, locale: locale))
        }
        guard !fields.isEmpty else { return changedElsewhere }
        let list = fields.formatted(.list(type: .and).locale(locale))
        return String(localized: "coach.setup.conflict.changed",
                      defaultValue: "Your training goal profile changed in these fields.\n\(list)",
                      bundle: bundle, locale: locale)
    }

    // Existing keys (the Nutrition editor's and About you's words).
    var close: String { String(localized: "Close", bundle: bundle, locale: locale) }
    var next: String { String(localized: "Next", bundle: bundle, locale: locale) }
    var save: String { String(localized: "Save", bundle: bundle, locale: locale) }
    var back: String { String(localized: "Back", bundle: bundle, locale: locale) }
    var done: String { String(localized: "Done", bundle: bundle, locale: locale) }
    var notNow: String { String(localized: "Not now", bundle: bundle, locale: locale) }
    var trainingGoal: String { String(localized: "Training goal", bundle: bundle, locale: locale) }
    var height: String { String(localized: "Height (cm)", bundle: bundle, locale: locale) }
    var recoveryTitle: String { String(localized: "Recovery profile", bundle: bundle, locale: locale) }
    var nutritionUnavailable: String {
        String(localized: "Nutrition isn't available for this account yet.", bundle: bundle, locale: locale)
    }
    var birthYear: String { String(localized: "Birth year", bundle: bundle, locale: locale) }
    var notSet: String { String(localized: "Not set", bundle: bundle, locale: locale) }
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
#Preview("Setup · 2 body, height and birth year") {
    CoachSetupPreview(missing: [.goal, .height, .weight, .birthYear]) {
        $0.previewing(step: 1, goal: .hypertrophy, height: "182", birthYear: 1990)
    }
}
#Preview("Setup · 2 body, one field") { CoachSetupPreview(missing: [.birthYear]) { $0.previewing(step: 0) } }
#Preview("Setup · 2 body, invalid value") {
    CoachSetupPreview { $0.previewing(step: 1, goal: .marathon, height: "302") }
}
#Preview("Setup · 2 body · AX3 · German") {
    CoachSetupPreview(missing: [.goal, .height, .weight, .birthYear], locale: Locale(identifier: "de_DE")) {
        $0.previewing(step: 1, goal: .marathon, height: "176", birthYear: 1988)
    }
    .environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Setup · Recovery profile · German") {
    CoachSetupPreview(missing: [.weight], locale: Locale(identifier: "de_DE"))
}
#Preview("Setup · Birth year below coaching age") {
    CoachSetupPreview(missing: [.birthYear]) { $0.previewing(notice: .coachingAge) }
}
#Preview("Setup · 2 body, failed with Details") {
    CoachSetupPreview {
        $0.previewing(step: 1, notice: .failed(details: "HTTP 503 · Request ID 01JF8Z3K"), goal: .marathon, height: "176")
    }
}
#Preview("Setup · offline") { CoachSetupPreview(online: false) }
#Preview("Setup · Done, ready") {
    CoachSetupPreview(scenario: .mara) { $0.previewing(step: 3, saved: [.goalProfile, .weight], rereadAt: .distantPast) }
}
#Preview("Setup · Done, ready · AX3") {
    CoachSetupPreview(scenario: .mara) { $0.previewing(step: 3, saved: [.goalProfile, .weight], rereadAt: .distantPast) }
        .environment(\.dynamicTypeSize, .accessibility3)
}
#Preview("Setup · Done, pending") {
    CoachSetupPreview { $0.previewing(step: 3, saved: [.goalProfile, .weight], rereadAt: .distantFuture) }
}
#Preview("Setup · Done, brief not read again") {
    CoachSetupPreview {
        $0.previewing(step: 3, saved: [.goalProfile, .weight], rereadAt: .distantFuture, rereadUnanswered: true)
    }
}
#Preview("Setup · Done, partial success") {
    CoachSetupPreview { $0.previewing(step: 3, saved: [.goalProfile], rereadAt: .distantPast) }
}
#Preview("Setup · Done, partial success · German") {
    CoachSetupPreview(locale: Locale(identifier: "de_DE")) {
        $0.previewing(step: 3, saved: [.goalProfile], rereadAt: .distantPast)
    }
}
#endif
