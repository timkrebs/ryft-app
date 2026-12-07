// "Set up your coach" (RFT-171): one opening of the setup sheet. The brief supplies its missing steps and the opening
// goal profile read reconciles the goal and height. An eligible birth year is confirmed before writing the goal profile.
// Weight is collected through the Nutrition-to-Recovery enrollment. Each confirmed write revalidates the brief.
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
    case height, birthYear
}

/// One screen of the sheet.
enum CoachSetupStep: Hashable, Sendable {
    case goal
    /// Only the missing ones, in `CoachSetupField`'s order.
    case body([CoachSetupField])
    case recovery
    case done

    /// The goal, missing body numbers, Nutrition-to-Recovery enrollment, and Done.
    /// `consent`, `nutrition_access` and codes the app doesn't know are no step.
    static func steps(from missing: [CoachSetupNeed]) -> [CoachSetupStep] {
        var steps: [CoachSetupStep] = []
        if missing.contains(.goal) { steps.append(.goal) }
        let fields = CoachSetupField.allCases.filter { missing.contains($0.need) }
        if !fields.isEmpty { steps.append(.body(fields)) }
        if missing.contains(.weight) { steps.append(.recovery) }
        return steps.isEmpty ? [] : steps + [.done]
    }
}

extension CoachSetupField {
    var need: CoachSetupNeed {
        switch self {
        case .height: .height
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
        case coachingAge
        case profileChangedElsewhere
        /// RYFT couldn't save (or read the goal profile): Try again, with the status and request ID as Details.
        case failed(details: String?)
    }

    /// The server profile that changed after opening or since the last confirmation was offered.
    struct ProfileConflict: Equatable, Sendable {
        let previous: NutritionGoalProfile?
        let latest: NutritionGoalProfile?
        var requiresLegacyComparison = false
    }

    private enum GoalWrite: Sendable {
        case conflict(ProfileConflict)
        case saved(NutritionGoalProfile)
    }

    /// The Done screen (design-spec §7.3), from the brief read after the writes.
    enum Done: Equatable {
        /// The read hasn't answered yet.
        case pending
        /// A fuel plan for the account's current day.
        case ready
        /// Answered, still no plan: what the next brief misses.
        case partial
        /// The read ended without a brief for the account's current day: no promise of when the plan shows.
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
    let recovery: NutritionRecoveryEnrollment
    private let binding: AccountBinding
    /// The brief's `setup.missing` at opening.
    let missing: [CoachSetupNeed]

    private(set) var steps: [CoachSetupStep]
    private(set) var index = 0
    var goal: NutritionTrainingGoal?
    var height = ""
    var birthYear: Int? {
        didSet { if notice == .coachingAge { notice = nil } }
    }
    private var writing = false
    var saving: Bool { writing || recovery.busy }
    private(set) var notice: Notice?
    private(set) var profileConflict: ProfileConflict?
    private(set) var saved: Set<Part> = []
    /// The goal profile as read when the sheet opened: what the write merges onto. Unknown until read.
    private(set) var profile: NutritionGoalProfile?
    private(set) var profileRead = false
    /// When the last write answered: the brief read after it says what Done shows.
    private(set) var rereadSince: Date?
    /// The brief's re-reads, one per write (tests await them).
    @ObservationIgnored private(set) var rereads: [Task<Void, Never>] = []
    /// The last write's brief read came back without a newer brief (offline, a `429` hold, a gate, a failure).
    private(set) var rereadUnanswered = false
    /// Watches the network while the goal profile is unread: back online, it is read without another opening.
    @ObservationIgnored private var connectivityWatch: ObservationWatch?
    /// A goal profile read is out: no second one meanwhile.
    @ObservationIgnored private var readingProfile = false
    /// The user tapped a goal: the profile's answer doesn't overwrite it.
    @ObservationIgnored private var goalChosen = false

    init(missing: [CoachSetupNeed], state: AppState, brief: CoachBriefModel, body: BodySettingsEditor,
         locale: Locale = .current) {
        self.missing = missing
        self.state = state
        self.brief = brief
        self.body = body
        self.locale = locale
        bundle = .strings(for: locale)
        recovery = NutritionRecoveryEnrollment(env: state.env, timezone: state.user?.tz ?? TimeZone.current.identifier, locale: locale)
        binding = AccountBinding(state.env)
        steps = CoachSetupStep.steps(from: missing)
        goal = NutritionTrainingGoal(state.user?.goal)
    }

    /// One opening from Today's "Set up" or Nutrition's no-plan row: the shown brief's `setup.missing`, the shared brief
    /// owner and body editor. Nil when there is nothing to set up.
    static func opening(screens: ScreenModels, state: AppState, locale: Locale) -> CoachSetupModel? {
        guard let missing = screens.coachBrief.brief?.setup.missing, !CoachSetupStep.steps(from: missing).isEmpty else {
            return nil
        }
        return CoachSetupModel(missing: missing, state: state, brief: screens.coachBrief, body: screens.bodySettings,
                               locale: locale)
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
    /// A value typed that can't be used: its field shows the range message.
    var heightInvalid: Bool { !height.trimmingCharacters(in: .whitespaces).isEmpty && heightValue == nil }
    /// Next on the goal step: a goal chosen, the profile read (the write merges onto it), the account that opened the sheet.
    var canGoNext: Bool {
        step == .goal && goal != nil && profileRead && canWrite && profileConflict == nil
    }

    /// Save on the body step: every shown field valid, the profile read when the goal profile is written.
    var canSave: Bool {
        guard canWrite, profileConflict == nil else { return false }
        if writesGoalProfile && !profileRead { return false }
        for field in bodyFields {
            switch field {
            case .height: if heightValue == nil && !saved.contains(.goalProfile) { return false }
            case .birthYear: if birthYear == nil && !saved.contains(.birthYear) { return false }
            }
        }
        return true
    }

    private var canWrite: Bool { !saving && !isOffline && isCurrent }
    var canResolveConflict: Bool { canWrite && profileConflict != nil }

    /// The goal profile is part of this setup: the goal or the height is missing.
    private var writesGoalProfile: Bool { needsGoal || bodyFields.contains(.height) }

    /// Done: the brief read after the last write. Pending until it answers; unanswered when it came back without one (a
    /// later read, Today's, still turns it into a plan or what is missing).
    var done: Done {
        guard let since = rereadSince, let cached = brief.cached, cached.fetchedAt >= since, let shown = brief.brief else {
            return rereadUnanswered ? .unanswered : .pending
        }
        guard shown.day == brief.accountToday else { return .unanswered }
        return shown.fuel != nil ? .ready : .partial
    }

    /// The brief's mapper for the Done screen (the Fuel row as on Today, the "Add …" line), in this sheet's locale.
    var presentation: CoachBriefPresentation? {
        guard !brief.isDated else { return nil }
        return brief.presentation(strainSoFar: nil, locale: locale)
    }

    /// Use the same profile the next write would merge onto when explaining an intentional goal change.
    var goalChangeSource: NutritionGoalProfile? {
        guard goalChosen else { return nil }
        if let profileConflict { return profileConflict.latest }
        return profile
    }

    // MARK: opening

    /// Read the goal profile on opening and after reconnecting when it is still unread.
    func load() async {
        guard writesGoalProfile, !profileRead else { return }
        watchConnectivity()
        guard canWrite else { return }
        await readProfile()
    }

    private func watchConnectivity() {
        guard connectivityWatch == nil else { return }
        connectivityWatch = ObservationWatch(read: { [weak env = state.env] in _ = env?.connectivity.isOnline },
                                             changed: { [weak self] in self?.connectivityChanged() })
    }

    private func connectivityChanged() {
        guard canWrite, writesGoalProfile, !profileRead, !readingProfile else { return }
        Task { await self.load() }
    }

    /// The same profile read fills the initial form or replaces the goal and height drafts on Reload.
    private func readProfile(reloading: Bool = false) async {
        guard isCurrent, !isOffline, !readingProfile else { return }
        readingProfile = true
        defer { readingProfile = false }
        let changedElsewhere = notice == .profileChangedElsewhere
        notice = nil
        do {
            let read = try await withAccount { try await $0.nutritionGoalProfile() }
            guard isCurrent, !Task.isCancelled else { return }
            profile = read
            profileRead = true
            profileConflict = nil
            if reloading || changedElsewhere {
                goalChosen = false
                height = ""
                index = 0
            }
            var required = missing
            if let read {
                // Edits made while the opening read was out can still be saved as explicit changes.
                if !goalChosen || goal == read.goal { required.removeAll { $0 == .goal } }
                if Self.heightRange.contains(read.heightCm), height.isEmpty || height == formattedHeight(read.heightCm) {
                    required.removeAll { $0 == .height }
                }
            } else {
                if !required.contains(.goal) { required.append(.goal) }
                if !required.contains(.height) { required.append(.height) }
            }
            let remaining = CoachSetupStep.steps(from: required)
            steps = remaining.isEmpty ? [.done] : remaining
            if !goalChosen { goal = read?.goal ?? NutritionTrainingGoal(state.user?.goal) }
            if height.isEmpty, let read { height = formattedHeight(read.heightCm) }
            if step == .done { refreshBrief() }
        } catch {
            guard isCurrent, !error.isCancellation else { return }
            if changedElsewhere {
                notice = .profileChangedElsewhere
            } else {
                fail(details: error.diagnosticDetails)
            }
            Self.logFailure("goal profile read", error)
        }
    }

    private func formattedHeight(_ cm: Double) -> String {
        cm.formatted(.number.locale(locale).grouping(.never).servedPrecision(.fractionLength(0...6)))
    }

    /// Account weight can prefill enrollment. The recovery profile is written only through its explicit opt-in.
    func loadRecovery() async {
        guard step == .recovery, !recovery.loaded, !recovery.busy, recovery.hasAccess, recovery.online else { return }
        // State can contain body details held for a different consent. Only use the confirmed account weight here.
        let mass = state.user?.weightKg
        await recovery.load(prefillMass: mass)
    }

    func saveRecovery(confirmingConflict: Bool = false) async {
        guard step == .recovery, canWrite, await recovery.save(confirmingConflict: confirmingConflict),
              isCurrent, !Task.isCancelled else { return }
        written(.weight)
        index += 1
    }

    // MARK: actions

    func select(_ goal: NutritionTrainingGoal) {
        guard step == .goal, !saving else { return }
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
        guard !saving, profileConflict == nil, case .body = step, index > 0 else { return }
        notice = nil
        index -= 1
    }

    /// Save on the body step.
    func save() async {
        guard case .body = step, canSave else { return }
        await write()
    }

    func confirmGoalProfileWrite() async {
        guard canResolveConflict, let profileConflict else { return }
        await write(confirmedConflict: profileConflict)
    }

    func reloadGoalProfile() async {
        guard canResolveConflict else { return }
        writing = true
        defer { writing = false }
        await readProfile(reloading: true)
    }

    /// Try again under a failure: the opening read when it never answered, else the writes not saved yet.
    func retry() async {
        if writesGoalProfile && !profileRead {
            guard canWrite else { return }
            await readProfile()
        } else if step == .goal {
            await next()
        } else {
            await save()
        }
    }

    /// Save and confirm the birth year first. The goal profile requires evidence of adulthood.
    private func write(confirmedConflict: ProfileConflict? = nil) async {
        writing = true
        notice = nil
        defer { writing = false }
        if bodyFields.contains(.birthYear), !saved.contains(.birthYear), let year = birthYear {
            let clock = AccountClock(accountTimeZone: state.user?.tz)
            guard clock.establishesAdulthood(birthYear: year, at: state.env.clock.now()) else {
                notice = .coachingAge
                return
            }
            let answered = (try? await withAccount { _ in await self.body.setBirthYear(year) }) ?? false
            guard isCurrent, !Task.isCancelled else { return }
            guard answered else {
                fail(details: body.birthYearErrorDetails)
                return
            }
            written(.birthYear)
        }
        if writesGoalProfile && !saved.contains(.goalProfile) {
            guard await writeGoalProfile(confirmedConflict: confirmedConflict) else { return }
        }
        guard isCurrent, !Task.isCancelled else { return }
        index = steps.firstIndex(of: .recovery) ?? steps.firstIndex(of: .done) ?? index
    }

    /// Apply goal and height to the profile the user saw. D381 guards replacements and creates at the server.
    /// Older profiles without a version still use the fresh GET comparison before an unconditional PUT.
    private func writeGoalProfile(confirmedConflict: ProfileConflict?) async -> Bool {
        guard profileRead, let goal = goal ?? profile?.goal, let cm = heightValue ?? profile?.heightCm else {
            fail(details: nil)
            return false
        }
        let expected = if let confirmedConflict { confirmedConflict.latest } else { profile }
        let precondition: GoalProfilePrecondition = if confirmedConflict?.requiresLegacyComparison == true, expected?.version == nil {
            .unconditional
        } else {
            GoalProfilePrecondition(replacing: expected)
        }
        let changedGoal = goalChosen || profile == nil
        let originalHeight = profile.map { formattedHeight($0.heightCm) }
        let changedHeight = heightValue != nil && height != originalHeight
        do {
            let result = try await SettingsWrite.answer(in: state.env) {
                try await self.withAccount { api in
                    if precondition == .unconditional {
                        let current = try await api.nutritionGoalProfile()
                        try Task.checkCancellation()
                        guard self.isCurrent else { throw CancellationError() }
                        guard current == expected else {
                            return GoalWrite.conflict(ProfileConflict(previous: expected, latest: current, requiresLegacyComparison: true))
                        }
                    }
                    var next = expected ?? NutritionGoalProfile(goal: goal, raceDate: nil, heightCm: cm, bodyFatPct: nil,
                                                                ftpW: nil, hrMax: nil, hrRest: nil, gutTrained: false,
                                                                recreational: true, sweatNaMgPerL: nil, goalAdjustment: nil,
                                                                trainLow: false)
                    if changedGoal { next = next.applyingGoal(goal) }
                    if changedHeight { next.heightCm = cm }
                    return GoalWrite.saved(try await api.saveNutritionGoalProfile(next, precondition: precondition))
                }
            }
            guard isCurrent, !Task.isCancelled else { return false }
            switch result {
            case .conflict(let conflict):
                profileConflict = conflict
                return false
            case .saved(let stored):
                profile = stored
                profileConflict = nil
                written(.goalProfile)
                return true
            }
        } catch let conflict as GoalProfilePreconditionFailed {
            guard isCurrent, !Task.isCancelled else { return false }
            switch conflict.current {
            case .profile(let current):
                profileConflict = ProfileConflict(previous: expected, latest: current)
            case .missing:
                profileConflict = ProfileConflict(previous: expected, latest: nil)
            case .omitted:
                profileConflict = nil
                profileRead = false
                await readProfile(reloading: true)
                if isCurrent, !Task.isCancelled { notice = .profileChangedElsewhere }
            }
            return false
        } catch {
            guard isCurrent, !error.isCancellation else { return false }
            fail(details: error.diagnosticDetails)
            Self.logFailure("goal profile write", error)
            return false
        }
    }

    private func withAccount<T: Sendable>(_ operation: (PlatformAPI) async throws -> T) async throws -> T {
        try Task.checkCancellation()
        guard isCurrent else { throw CancellationError() }
        let env = state.env, api = env.api
        if binding.demo { return try await operation(api) }
        return try await env.auth.withBoundAccount(binding) { try await operation(api) }
    }

    /// A part saved: kept, and the brief read again (`userInitiated`: past a `Retry-After` hold), asked no earlier than now.
    private func written(_ part: Part) {
        saved.insert(part)
        refreshBrief()
    }

    /// Read the brief after a write or when the opening goal profile already satisfies the remaining setup.
    private func refreshBrief() {
        let at = state.env.clock.now()
        rereadSince = at
        rereadUnanswered = false
        let brief = brief
        rereads.append(Task {
            guard self.isCurrent else { return }
            await brief.load(userInitiated: true, scoresUpdatedAt: at)
            self.rereadEnded(at)
        })
    }

    /// The read after the write asked `at` ended: still no brief from then on (and no later write's read to wait for), so
    /// Done stops promising when the plan shows.
    private func rereadEnded(_ at: Date) {
        guard isCurrent, rereadSince == at, done == .pending else { return }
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
                    birthYear: Int? = nil, saved: Set<Part> = [], rereadAt: Date? = nil,
                    rereadUnanswered: Bool = false, profileRead: Bool = true) -> CoachSetupModel {
        self.rereadUnanswered = rereadUnanswered
        if let step { index = step }
        if let goal { self.goal = goal }
        if let height { self.height = height }
        if let birthYear { self.birthYear = birthYear }
        self.notice = notice
        self.saved = saved
        self.profileRead = profileRead
        rereadSince = rereadAt
        return self
    }
}
#endif
