// "Set up your coach" (RFT-171, steps 3–5 design-spec §7, design note §6): one opening of the setup sheet, like the
// check-in's sheet model. Its steps come from the brief's `setup.missing` at opening: the goal, the body numbers that are
// missing, then Done. Existing endpoints only: the goal profile (goal and height, read-modify-write) and `PATCH /v1/me`
// (birth year, weight) through `BodySettingsEditor`, so the body-details consent hold applies. After each write the brief
// is read again; a partial success keeps what saved, and Done says what the next brief still misses. `consent` is never a
// step (the consent screen), and nothing asks for Plus. No value of the user's goes into a log or an analytics event.
import Foundation
import Observation
import OSLog

/// What the no-plan Fuel row offers (design-spec §7.1): the setup sheet, or the consent screen.
enum CoachSetupEntry: Equatable, Sendable {
    case setup
    case consent
}

/// One of the body numbers the setup can ask, in the sheet's order.
enum CoachSetupField: Equatable, Hashable, Sendable, CaseIterable {
    case height, weight, birthYear
}

/// One screen of the sheet.
enum CoachSetupStep: Equatable, Sendable {
    case goal
    /// Only the missing ones, in `CoachSetupField`'s order.
    case body([CoachSetupField])
    case done

    /// The steps for `missing` (design note §6): the goal if `goal`, the body numbers that are missing, then Done.
    /// `consent`, `nutrition_access` and codes the app doesn't know are no step.
    static func steps(from missing: [CoachSetupNeed]) -> [CoachSetupStep] {
        var steps: [CoachSetupStep] = []
        if missing.contains(.goal) { steps.append(.goal) }
        let fields = CoachSetupField.allCases.filter { missing.contains($0.need) }
        if !fields.isEmpty { steps.append(.body(fields)) }
        return steps.isEmpty ? [] : steps + [.done]
    }
}

extension CoachSetupField {
    var need: CoachSetupNeed {
        switch self {
        case .height: .height
        case .weight: .weight
        case .birthYear: .birthYear
        }
    }
}

extension CoachBrief {
    /// The setup the no-plan Fuel row offers, or nil (design note §6, spec §7.1). Only without a fuel plan and while setup
    /// isn't ready. Consent missing wins: the consent screen, and only when agreeing can help (`consentCanHelp`,
    /// `ConsentState.policyConsentCanHelp`); otherwise nothing in the app can fix it. Without nutrition access no write can
    /// make a plan, so the sheet isn't offered; nor when no step is left (only unknown codes).
    func setupEntry(consentCanHelp: Bool) -> CoachSetupEntry? {
        guard fuel == nil, setup.state.resolved != .ready else { return nil }
        if setup.missing.contains(.consent) { return consentCanHelp ? .consent : nil }
        guard !setup.missing.contains(.nutritionAccess), !CoachSetupStep.steps(from: setup.missing).isEmpty else { return nil }
        return .setup
    }
}

extension NutritionTrainingGoal {
    /// The goal the account named in onboarding, as the goal profile has it (D304): endurance → Marathon, strength →
    /// Hypertrophy, body composition → Fat loss or recomposition; nil for the others (nothing preselected).
    init?(_ goal: UserGoal?) {
        switch goal {
        case .endurance: self = .marathon
        case .strength: self = .hypertrophy
        case .bodyComposition: self = .recomposition
        default: return nil
        }
    }
}

@MainActor
@Observable
final class CoachSetupModel: Identifiable {
    /// What the pinned notice says (design-spec §7.2). Offline is derived (`isOffline`), never stored.
    enum Notice: Equatable {
        /// The weight waits on this phone (`BodySettingsEditor`'s hold, a `403 consent_required`). `canHelp`: agreeing on the
        /// consent screen can cover it, so "Review consent" opens it; otherwise the consent RYFT holds is to the policy in
        /// force and that version doesn't name weight (`consentCurrentWithoutBodyDetails`): one inline line, no button.
        case consent(canHelp: Bool)
        /// RYFT couldn't save (or read the goal profile): Try again, with the status and request ID as Details.
        case failed(details: String?)
    }

    /// The Done screen (design-spec §7.3), from the brief read after the writes.
    enum Done: Equatable {
        /// The read hasn't answered yet.
        case pending
        /// A fuel plan.
        case ready
        /// Answered, still no plan: what the next brief misses.
        case partial
        /// The read came back without a brief (offline, a `429` hold, a gate, a failure): no promise of when the plan shows.
        case unanswered
    }

    /// What has been saved in this opening: kept on Close, never sent again.
    enum Part: Hashable { case goalProfile, birthYear, weight }

    /// Height, as the Nutrition editor takes it (`NutritionSettingsView`).
    nonisolated static let heightRange: ClosedRange<Double> = 120...230

    private static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "coach")

    let id = UUID()
    let locale: Locale
    let bundle: Bundle
    private let state: AppState
    private let brief: CoachBriefModel
    private let body: BodySettingsEditor
    private let openConsent: () -> Void
    private let binding: AccountBinding
    /// The brief's `setup.missing` at opening.
    let missing: [CoachSetupNeed]

    private(set) var steps: [CoachSetupStep]
    private(set) var index = 0
    var goal: NutritionTrainingGoal?
    var height = ""
    var weight = ""
    var birthYear: Int?
    private(set) var saving = false
    private(set) var notice: Notice?
    private(set) var saved: Set<Part> = []
    /// The goal profile as read when the sheet opened: what the write merges onto. Unknown until read.
    private(set) var profile: NutritionGoalProfile?
    private(set) var profileRead = false
    /// When the last write answered: the brief read after it says what Done shows.
    private(set) var rereadSince: Date?
    /// The brief's re-reads, one per write (tests await them).
    @ObservationIgnored private(set) var rereads: [Task<Void, Never>] = []
    /// The account's consent when the weight was held: the notice stands until it changes.
    @ObservationIgnored private var heldUnder: Consent??
    /// The last write's brief read came back without a newer brief (offline, a `429` hold, a gate, a failure).
    private(set) var rereadUnanswered = false
    /// Watches the network while the goal profile is unread: back online, it is read without another opening.
    @ObservationIgnored private var connectivityWatch: ObservationWatch?
    /// A goal profile read is out: no second one meanwhile.
    @ObservationIgnored private var readingProfile = false
    /// The user tapped a goal: the profile's answer doesn't overwrite it.
    @ObservationIgnored private var goalChosen = false

    /// `missing`: the brief's `setup.missing`. `openConsent`: the consent screen (`OnboardingCoordinator.show(.consent)`).
    init(missing: [CoachSetupNeed], state: AppState, brief: CoachBriefModel, body: BodySettingsEditor,
         locale: Locale = .current, openConsent: @escaping () -> Void = {}) {
        self.missing = missing
        self.state = state
        self.brief = brief
        self.body = body
        self.locale = locale
        bundle = .strings(for: locale)
        self.openConsent = openConsent
        binding = AccountBinding(state.env)
        steps = CoachSetupStep.steps(from: missing)
        goal = NutritionTrainingGoal(state.user?.goal)
    }

    /// One opening from Today's "Set up" or Nutrition's no-plan row: the shown brief's `setup.missing`, the shared brief
    /// owner and body editor, the consent screen from the onboarding coordinator. Nil when there is nothing to set up.
    static func opening(screens: ScreenModels, state: AppState, locale: Locale) -> CoachSetupModel? {
        guard let missing = screens.coachBrief.brief?.setup.missing, !CoachSetupStep.steps(from: missing).isEmpty else {
            return nil
        }
        let onboarding = screens.onboarding
        return CoachSetupModel(missing: missing, state: state, brief: screens.coachBrief, body: screens.bodySettings,
                               locale: locale) { onboarding.show(.consent) }
    }

    // MARK: what the sheet shows

    var step: CoachSetupStep { steps.indices.contains(index) ? steps[index] : .done }
    /// "Step 1 of 3": the Done screen counts.
    var stepNumber: Int { index + 1 }
    var stepCount: Int { steps.count }
    var isOffline: Bool { !state.isDemo && !state.env.connectivity.isOnline }
    private var isCurrent: Bool { binding.isCurrent(in: state.env) }

    var needsGoal: Bool { steps.contains(.goal) }
    var bodyFields: [CoachSetupField] {
        for step in steps { if case .body(let fields) = step { return fields } }
        return []
    }

    /// The years offered: 1920 to this year − 16, newest first (About you's).
    var birthYears: [Int] { body.birthYears }

    var heightValue: Double? { try? NutritionNumbers.parse(height, in: Self.heightRange, locale: locale) }
    var weightValue: Double? { BodyWeight.parse(weight, locale: locale) }
    /// A value typed that can't be used: its field shows the range message.
    var heightInvalid: Bool { !height.trimmingCharacters(in: .whitespaces).isEmpty && heightValue == nil }
    var weightInvalid: Bool { !weight.trimmingCharacters(in: .whitespaces).isEmpty && weightValue == nil }

    /// The weight's prefill came from Apple Health (`From Apple Health` under the field).
    private(set) var weightFromHealth = false

    /// Next on the goal step: a goal chosen, the profile read (the write merges onto it), the account that opened the sheet.
    var canGoNext: Bool {
        goal != nil && profileRead && !saving && !isOffline && !consentHolds && isCurrent
    }

    /// Save on the body step: every shown field valid, the profile read when the goal profile is written.
    var canSave: Bool {
        guard !saving, !isOffline, !consentHolds, isCurrent else { return false }
        if writesGoalProfile && !profileRead { return false }
        for field in bodyFields {
            switch field {
            case .height: if heightValue == nil && !saved.contains(.goalProfile) { return false }
            case .weight: if weightValue == nil && !saved.contains(.weight) { return false }
            case .birthYear: if birthYear == nil && !saved.contains(.birthYear) { return false }
            }
        }
        return true
    }

    /// The weight is held for a consent and nothing changed since: saving again would only hold it again.
    var consentHolds: Bool {
        guard case .consent = notice, let heldUnder else { return false }
        return heldUnder == currentGrant
    }

    private var currentGrant: Consent? { state.isDemo ? nil : state.env.confirmedConsent() }

    /// The goal profile is part of this setup: the goal or the height is missing.
    private var writesGoalProfile: Bool { needsGoal || bodyFields.contains(.height) }

    /// Done: the brief read after the last write. Pending until it answers; unanswered when it came back without one (a
    /// later read, Today's, still turns it into a plan or what is missing).
    var done: Done {
        guard let since = rereadSince, let cached = brief.cached, cached.fetchedAt >= since, let shown = brief.brief else {
            return rereadUnanswered ? .unanswered : .pending
        }
        return shown.fuel != nil ? .ready : .partial
    }

    /// The brief's mapper for the Done screen (the Fuel row as on Today, the "Add …" line), in this sheet's locale.
    var presentation: CoachBriefPresentation? { brief.presentation(strainSoFar: nil, locale: locale) }

    // MARK: opening

    /// The sheet opened: the goal profile is read once when the goal or the height is part of the setup, and the goal and
    /// height prefilled from it (the goal from onboarding's answer otherwise, D304). Without a profile a goal can only be
    /// stored with a height, so the height is asked too. The weight is prefilled from Apple Health, as `BodyDetailsFields`.
    /// Opened offline, the offline notice stands and the profile is read once the network is back (review C1).
    func load() async {
        if bodyFields.contains(.weight), weight.isEmpty, let prefill = await prefillWeight(), weight.isEmpty {
            weight = BodyWeight.number(prefill.kg, locale: locale)
            weightFromHealth = prefill.fromHealth
        }
        guard writesGoalProfile, !profileRead else { return }
        watchConnectivity()
        await readProfile()
    }

    private func watchConnectivity() {
        guard connectivityWatch == nil else { return }
        connectivityWatch = ObservationWatch(read: { [weak env = state.env] in _ = env?.connectivity.isOnline },
                                             changed: { [weak self] in self?.connectivityChanged() })
    }

    /// Back online with the profile unread: read it now (a failure says so with Try again).
    private func connectivityChanged() {
        guard !isOffline, writesGoalProfile, !profileRead, !readingProfile else { return }
        Task { await self.readProfile() }
    }

    /// `GET /v1/users/goal-profile`; a failure says so with Try again (`retry`), and nothing is written meanwhile. One at a
    /// time. A goal the user tapped before it answered stays the user's.
    func readProfile() async {
        guard !isOffline, !readingProfile else { return }
        readingProfile = true
        defer { readingProfile = false }
        notice = nil
        do {
            let read = try await state.env.api.nutritionGoalProfile()
            guard isCurrent else { return }
            profile = read
            profileRead = true
            if let read {
                if !goalChosen { goal = read.goal }
                if height.isEmpty {
                    // As the Nutrition editor shows it, in this sheet's locale (it parses it back in that locale).
                    height = read.heightCm.formatted(.number.locale(locale).grouping(.never).servedPrecision(.fractionLength(0...6)))
                }
            } else if needsGoal, !bodyFields.contains(.height) {
                // No profile: the goal goes with a height (the profile's required field), so the body step asks it.
                addField(.height)
            }
        } catch {
            guard isCurrent, !error.isCancellation else { return }
            notice = .failed(details: error.diagnosticDetails)
            Self.logFailure("goal profile read", error)
        }
    }

    /// The account's weight when RYFT holds one, else Apple Health's latest (not in Demo, not after "Not now" on Connect
    /// Apple Health), as `OnboardingCoordinator.bodyDetailsPrefillWeight`. `fromHealth`: say so under the field.
    private func prefillWeight() async -> (kg: Double, fromHealth: Bool)? {
        if let saved = body.weightKg { return (saved, body.weightSource == .healthkit) }
        guard !state.isDemo, !state.env.settings.healthIntroDeclined,
              let read = await state.env.health.latestBodyMassKg(), isCurrent else { return nil }
        return (read, true)
    }

    private func addField(_ field: CoachSetupField) {
        var fields = bodyFields
        guard !fields.contains(field) else { return }
        fields.append(field)
        fields = CoachSetupField.allCases.filter { fields.contains($0) }
        if let at = steps.firstIndex(where: { if case .body = $0 { true } else { false } }) {
            steps[at] = .body(fields)
        } else {
            steps.insert(.body(fields), at: steps.firstIndex(of: .done) ?? steps.endIndex)
        }
    }

    // MARK: actions

    func select(_ goal: NutritionTrainingGoal) {
        guard !saving else { return }
        self.goal = goal
        goalChosen = true
    }

    /// Next on the goal step: with a body step to come, on to it (the goal is written with the height there); otherwise
    /// the goal is written now (with the stored profile's height) and the sheet moves to Done.
    func next() async {
        guard step == .goal, canGoNext else { return }
        if bodyFields.isEmpty {
            await write()
        } else {
            index += 1
        }
    }

    /// Back from the body step to the goal.
    func back() {
        guard !saving, index > 0, step != .done else { return }
        notice = nil
        index -= 1
    }

    /// Save on the body step.
    func save() async {
        guard case .body = step, canSave else { return }
        await write()
    }

    /// "Review consent" under the weight's notice, only when agreeing can help.
    func reviewConsent() {
        guard notice == .consent(canHelp: true) else { return }
        openConsent()
    }

    /// Try again under a failure: the profile read again when it never answered, else the writes not saved yet.
    func retry() async {
        if writesGoalProfile && !profileRead {
            await readProfile()
        } else if step == .goal {
            await next()
        } else {
            await save()
        }
    }

    /// Every part of this setup not saved yet, in order: the goal profile, the birth year, the weight. The first failure
    /// stops there and says so; what saved stays saved. Each saved write reads the brief again.
    private func write() async {
        saving = true
        notice = nil
        defer { saving = false }
        if writesGoalProfile && !saved.contains(.goalProfile) {
            guard await writeGoalProfile() else { return }
        }
        if bodyFields.contains(.birthYear), !saved.contains(.birthYear), let year = birthYear {
            let answered = await body.setBirthYear(year)
            guard isCurrent else { return }
            guard answered else {
                fail(details: body.birthYearErrorDetails)
                return
            }
            written(.birthYear)
        }
        if bodyFields.contains(.weight), !saved.contains(.weight), let kg = weightValue {
            let answered = await body.setWeight(kg)
            guard isCurrent else { return }
            if answered && body.holdsBodyDetails {
                // Nothing stored: the weight waits on this phone (the editor's hold). Agreeing can cover it unless the consent
                // RYFT holds is to the policy in force and that version doesn't name weight (the editor keeps it here then).
                heldUnder = .some(currentGrant)
                notice = .consent(canHelp: !state.env.consent.consentCurrentWithoutBodyDetails(of: state.user))
                return
            }
            guard answered else {
                fail(details: body.bodyDetailsDetails)
                return
            }
            written(.weight)
        }
        guard isCurrent else { return }
        index = steps.firstIndex(of: .done) ?? steps.endIndex - 1
    }

    /// Read, change, write: the stored profile (read on opening) with the goal and the height of this setup, its other
    /// fields untouched. A new profile takes the Nutrition editor's defaults.
    private func writeGoalProfile() async -> Bool {
        guard profileRead, let goal = goal ?? profile?.goal, let height = heightValue ?? profile?.heightCm else {
            notice = .failed(details: nil)
            return false
        }
        var next = profile ?? NutritionGoalProfile(goal: goal, raceDate: nil, heightCm: height, bodyFatPct: nil, ftpW: nil,
                                                    hrMax: nil, hrRest: nil, gutTrained: false, recreational: true,
                                                    sweatNaMgPerL: nil, goalAdjustment: nil, trainLow: false)
        next.goal = goal
        next.heightCm = height
        let api = state.env.api, env = state.env
        do {
            let stored = try await SettingsWrite.answer(in: env) { try await api.saveNutritionGoalProfile(next) }
            guard isCurrent else { return false }
            profile = stored
            written(.goalProfile)
            return true
        } catch {
            guard isCurrent, !error.isCancellation else { return false }
            fail(details: error.diagnosticDetails)
            Self.logFailure("goal profile write", error)
            return false
        }
    }

    /// A part saved: kept, and the brief read again (`userInitiated`: past a `Retry-After` hold), asked no earlier than now.
    private func written(_ part: Part) {
        saved.insert(part)
        let at = state.env.clock.now()
        rereadSince = at
        rereadUnanswered = false
        let brief = brief
        rereads.append(Task {
            await brief.load(userInitiated: true, scoresUpdatedAt: at)
            self.rereadEnded(at)
        })
    }

    /// The read after the write asked `at` ended: still no brief from then on (and no later write's read to wait for), so
    /// Done stops promising when the plan shows.
    private func rereadEnded(_ at: Date) {
        guard rereadSince == at, done == .pending else { return }
        rereadUnanswered = true
    }

    private func fail(details: String?) {
        notice = .failed(details: details)
    }

    /// Status and request ID only: never a value of the user's.
    private static func logFailure(_ what: String, _ error: Error) {
        let apiError = error as? APIError
        log.info("""
            coach setup \(what, privacy: .public) failed: status \(apiError?.status ?? 0, privacy: .public) \
            request \(apiError?.requestID ?? "-", privacy: .public)
            """)
    }
}

#if DEBUG
extension CoachSetupModel {
    /// Previews: the sheet on `step` with a notice, values typed, parts saved.
    func previewing(step: Int? = nil, notice: Notice? = nil, goal: NutritionTrainingGoal? = nil, height: String? = nil,
                    weight: String? = nil, birthYear: Int? = nil, saved: Set<Part> = [], rereadAt: Date? = nil,
                    rereadUnanswered: Bool = false, profileRead: Bool = true) -> CoachSetupModel {
        self.rereadUnanswered = rereadUnanswered
        if let step { index = step }
        if let goal { self.goal = goal }
        if let height { self.height = height }
        if let weight { self.weight = weight }
        if let birthYear { self.birthYear = birthYear }
        self.notice = notice
        self.saved = saved
        self.profileRead = profileRead
        rereadSince = rereadAt
        return self
    }
}
#endif
