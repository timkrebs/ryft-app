import SwiftUI

/// About you in the first run: the birth year, then sex and weight behind their own consent, one page at a time inside the
/// one `.aboutYou` step. The answers and the page live in `draft`; nothing is sent before the last page, where one
/// `saveAboutYou` writes what changed.
struct DirectionLiveAboutYou: View {
    @Environment(\.locale) private var locale
    @Environment(\.appEnvironment) private var env
    @State private var draft: Draft
    @State private var legal: LegalPage?
    let model: OnboardingCoordinator
    let header: DirectionGateHeader
    let isCurrent: () -> Bool

    /// The consent page as it opened: the policy version it showed is the one "Allow" records.
    struct ConsentRequest: Identifiable, Equatable {
        let id = UUID()
        let version: String?
    }

    /// A regrant under the same policy and a second sign-in to the same account are both new boundaries.
    struct Scope: Equatable {
        let userID: UUID?
        let accountChanges: Int
        let policy: String?
        let editingVersion: String?
        let grantedAt: Date?
        let agreementAt: Date?
        let withdrawal: Int

        func sameSession(as other: Scope) -> Bool {
            userID != nil && userID == other.userID && accountChanges == other.accountChanges
        }
    }

    struct Draft {
        var scope: Scope?
        var page: DirectionAboutYouPage
        var year: Int?
        private(set) var sex: String?
        private(set) var choseNotSet = false
        var weightEdit: String?
        var baseline: OnboardingCoordinator.AboutYouBaseline
        var consentRequest: ConsentRequest?
        var consentBusy = false
        var consentFailed = false
        var saving = false
        /// "Skip" or "Not now" started the save: that button shows the work.
        var quietSave = false
        var saveFailed = false

        init(baseline: OnboardingCoordinator.AboutYouBaseline, page: DirectionAboutYouPage = .birthYear) {
            self.page = page
            year = baseline.birthYear
            sex = baseline.sex?.rawValue
            self.baseline = baseline
        }

        func weight(locale: Locale) -> String {
            weightEdit ?? baseline.weightKg?.formatted(.number.locale(locale).grouping(.never).servedPrecision(.fractionLength(0 ... 1))) ?? ""
        }

        mutating func prefillWeight(_ kg: Double, source: WeightSource?) {
            guard weightEdit == nil, baseline.weightKg == nil else { return }
            baseline.weightKg = kg
            baseline.weightSource = source
        }

        var canClearWeight: Bool {
            baseline.weightSource == .manual && baseline.weightKg.map(BodyWeight.isValid) == true
        }

        var canClearSex: Bool { baseline.sex != nil }

        mutating func chooseSex(_ answer: String?) {
            guard answer != nil || canClearSex else { return }
            sex = answer
            choseNotSet = answer == nil
        }

        mutating func skipSex() {
            sex = baseline.sex?.rawValue
            choseNotSet = false
        }

        /// Only edits cross the trip to Goal. Don't keep an Apple Health prefill, a live consent request,
        /// a previous error or any in-flight work. The baseline on return comes from the current account.
        func forGoal(locale: Locale) -> Draft {
            var saved = Draft(baseline: .init(birthYear: baseline.birthYear, sex: nil))
            saved.scope = scope
            saved.year = year
            guard scope?.editingVersion != nil else { return saved }
            // The snapshot omits the stored answer. Keep an explicit clear apart from its nil baseline,
            // then validate it against the current saved answer in restore(_:).
            if choseNotSet || sex != baseline.sex?.rawValue {
                saved.sex = sex
                saved.choseNotSet = choseNotSet
            }
            if weightEdit == "", canClearWeight {
                saved.weightEdit = ""
            } else if let weightEdit, let kg = BodyWeight.parse(weightEdit, locale: locale),
                      kg != baseline.weightKg.map({ ($0 * 10).rounded() / 10 }) {
                // A plain decimal point is accepted by BodyWeight in every locale, including after a locale switch.
                saved.weightEdit = String(kg)
            }
            return saved
        }

        mutating func restore(_ saved: Draft) {
            guard let scope, let previous = saved.scope, scope.sameSession(as: previous) else { return }
            page = .birthYear
            if saved.year != saved.baseline.birthYear { year = saved.year }
            guard scope == previous, scope.editingVersion != nil else { return }
            if saved.choseNotSet || saved.sex != nil { chooseSex(saved.sex) }
            if saved.weightEdit != "" || canClearWeight { weightEdit = saved.weightEdit }
        }
    }

    init(model: OnboardingCoordinator, header: DirectionGateHeader, isCurrent: @escaping () -> Bool) {
        self.model = model
        self.header = header
        self.isCurrent = isCurrent
        _draft = State(initialValue: Self.draft(for: model))
    }

    /// The account's values on the first page, or on the last one when the person comes back from the next step.
    private static func draft(for model: OnboardingCoordinator) -> Draft {
        let pages = DirectionAboutYouPager.pages(servesBodyFields: model.user?.servesBodyFields == true,
                                                 consented: model.directionBodyDetailsEditingVersion != nil)
        let baseline = model.directionBodyDetailsEditingVersion == nil
            ? OnboardingCoordinator.AboutYouBaseline(birthYear: model.user?.birthYear, sex: nil)
            : model.directionAboutYouBaseline
        let returning = model.aboutYouBaseline != nil && model.directionAboutYouDraft == nil
        return Draft(baseline: baseline, page: DirectionAboutYouPager.initialPage(returning: returning, pages: pages))
    }

    private var offersBodyDetails: Bool { model.user?.servesBodyFields == true }
    private var weight: String { draft.weight(locale: locale) }
    private var weightKg: Double? { BodyWeight.parse(weight, locale: locale) }
    private var editIsInvalid: Bool { draft.weightEdit.map { !$0.isEmpty && BodyWeight.parse($0, locale: locale) == nil } ?? false }
    private var editingVersion: String? { model.directionBodyDetailsEditingVersion }
    private var canSave: Bool { draft.year != nil && (editingVersion == nil || !editIsInvalid) }
    private var busy: Bool { draft.saving || draft.consentBusy || model.isWorking }
    private var isCurrentAboutYou: Bool {
        isCurrent() && model.ownsCurrentAccount && model.flowStep == .aboutYou && model.directionMilestone == nil
    }
    private var scope: Scope {
        let version = editingVersion
        return Scope(userID: model.user?.id, accountChanges: env.auth.accountChanges, policy: model.policyVersion,
                     editingVersion: version, grantedAt: version == nil ? nil : model.user?.consent?.grantedAt,
                     agreementAt: version == nil ? nil : env.consent.agreement?.at, withdrawal: env.consent.withdrawalRevision)
    }
    private var pages: [DirectionAboutYouPage] {
        DirectionAboutYouPager.pages(servesBodyFields: offersBodyDetails, consented: editingVersion != nil)
    }
    private var currentPage: DirectionAboutYouPage { DirectionAboutYouPager.resolved(draft.page, in: pages) }

    var body: some View {
        let scope = self.scope
        let draftScope = draft.scope
        let sameSession = draftScope.map { scope.sameSession(as: $0) } ?? true
        let showsBody = scope.editingVersion != nil && scope == draftScope
        let pages = self.pages
        let page = DirectionAboutYouPager.resolved(draft.page, in: pages)
        let year = Binding<Int?>(get: { sameSession ? draft.year : nil }, set: {
            if canAct(on: .birthYear, in: scope) { draft.year = $0 }
        })
        let estimate = DirectionAboutYouEstimate(maxHeartRate: year.wrappedValue.map { model.aboutYouMaxHeartRate(for: $0) },
                                                 sleepMinutes: model.user.map { _ in model.bodySettings.sleepBase })
        DirectionAboutYouGate(page: page, showsProgress: !header.isSheet, back: back(from: page, in: pages, scope: scope),
                              years: model.bodySettings.birthYears, year: year, estimate: estimate,
                              sex: showsBody ? sexChoice : nil, weight: showsBody ? weightChoice : nil,
                              error: error(on: page), busy: busy, quietBusy: draft.saving && draft.quietSave,
                              canContinue: canContinue(page), openPolicy: { if canAct(on: .consent, in: scope) { openPolicy() } },
                              proceed: { if canAct(on: page, in: scope) { proceed(from: page, in: pages) } },
                              skip: { if canAct(on: page, in: scope) { skip(page, in: pages) } })
            .safariSheet($legal)
            .task(id: offersBodyDetails) {
                if offersBodyDetails, isCurrentAboutYou { await model.loadPolicyIfMissing() }
            }
            .task(id: draftScope) {
                guard draftScope == scope, scope == self.scope, model.directionBodyDetailsGrantVersion != nil, isCurrentAboutYou,
                      let kg = await model.bodyDetailsPrefillWeight(), !Task.isCancelled, isCurrentAboutYou,
                      scope == self.scope, draft.scope == scope, model.directionBodyDetailsGrantVersion != nil else { return }
                draft.prefillWeight(kg, source: model.bodySettings.weightSource)
            }
            .onChange(of: page, initial: true) { _, page in
                requestConsent(on: page)
            }
            .onChange(of: scope, initial: true) { _, new in refreshDraft(in: new) }
    }

    private func refreshDraft(in scope: Scope) {
        guard isCurrentAboutYou, scope == self.scope, scope != draft.scope else { return }
        var fresh = Self.draft(for: model)
        fresh.scope = scope
        if let old = draft.scope {
            if scope.sameSession(as: old) {
                fresh.year = draft.year
                // Allow can finish by changing the grant before its awaiting task resumes.
                fresh.page = draft.page == .consent && old.policy == scope.policy && scope.editingVersion != nil
                    ? .sex : .birthYear
            }
        } else if let saved = model.directionAboutYouDraft {
            fresh.restore(saved)
        }
        model.directionAboutYouDraft = nil
        draft = fresh
        legal = nil
        requestConsent(on: currentPage)
    }

    /// The form uses kilograms even when the phone's activity distance uses miles.
    static func units(locale: Locale) -> String {
        let key = ActivityFormat.usesMiles(locale) ? "metric" : "metric_from_your_iphone"
        return DirectionUnwiredNotice.localized(key, locale: locale)
    }

    /// The ends of the scale in tenths of a kilogram, read from `BodyWeight`'s own check: the page names no second range.
    static let weightBounds: ClosedRange<Int> = {
        let valid = (0...10_000).filter { BodyWeight.isValid(Double($0) / 10) }
        return (valid.first ?? 0)...(valid.last ?? 0)
    }()

    /// A weight as `BodyWeight.parse` reads it: plain digits and the locale's decimal separator.
    static func entry(tenths: Int, locale: Locale) -> String {
        "\(tenths / 10)\(locale.decimalSeparator ?? ".")\(tenths % 10)"
    }

    /// The coordinator's sentence for a birth year the platform refused (`saveAboutYou`): the one failure that belongs to
    /// the first page.
    static func refusesBirthYear(_ message: String?, now: Date) -> Bool {
        message == String(localized: "Choose a year between 1920 and \(OnboardingCoordinator.latestBirthYear(now: now)).")
    }

    // MARK: inputs

    private var sexChoice: DirectionAboutYouSex {
        let scope = self.scope
        return DirectionAboutYouSex(options: Sex.allCases.map { .init(id: $0.rawValue, label: Text($0.title)) },
                                    selection: Binding(get: { draft.sex }, set: {
                                        if canAct(on: .sex, in: scope) { draft.chooseSex($0) }
                                    }), notSetSelected: draft.choseNotSet, canClear: draft.canClearSex)
    }

    /// The weight on screen is the edit, or the account's or Apple Health's value until then. Only an edit is ever sent.
    /// The binding reads the draft as it is, so two steps before the next draw are two tenths.
    private var weightChoice: DirectionAboutYouWeight {
        let scope = self.scope
        let tenths = Binding<Int?>(get: { weightKg.map { Int(($0 * 10).rounded()) } }, set: { value in
            guard canAct(on: .weight, in: scope) else { return }
            if let value {
                draft.weightEdit = Self.entry(tenths: value, locale: locale)
            } else if draft.canClearWeight {
                draft.weightEdit = ""
            }
        })
        let spoken = weightKg.map { Text("\(BodyWeight.number($0, locale: locale)) kilograms") }
            ?? Text("about_you_not_set", tableName: "Direction")
        return DirectionAboutYouWeight(tenths: tenths, bounds: Self.weightBounds, spoken: spoken,
                                       units: Self.units(locale: locale), canClear: draft.canClearWeight)
    }

    private func canContinue(_ page: DirectionAboutYouPage) -> Bool {
        DirectionAboutYouPager.canContinue(page, year: draft.year, sex: draft.sex, hasWeight: weightKg != nil,
                                           clearsSex: draft.choseNotSet,
                                           clearsWeight: draft.canClearWeight && draft.weightEdit == "")
    }

    private func error(on page: DirectionAboutYouPage) -> DirectionGateError {
        draft.saveFailed || (page == .consent && draft.consentFailed) ? saveError : .init(message: nil)
    }

    private var saveError: DirectionGateError {
        model.errorMessage == nil
            ? DirectionGateError(message: DirectionUnwiredNotice.localized("about_you_save_failed", locale: locale))
            : model.directionGateError
    }

    // MARK: pages

    private func canAct(on page: DirectionAboutYouPage, in scope: Scope) -> Bool {
        isCurrentAboutYou && !busy && scope == draft.scope && scope == self.scope && page == currentPage
    }

    /// Keep edits only after the coordinator actually moved to Goal. A stale Back must never replace a new draft.
    private func back(from page: DirectionAboutYouPage, in pages: [DirectionAboutYouPage], scope: Scope) -> (() -> Void)? {
        if let previous = DirectionAboutYouPager.previous(before: page, in: pages) {
            return { if canAct(on: page, in: scope) { show(previous) } }
        }
        guard let back = header.back else { return nil }
        return {
            guard canAct(on: .birthYear, in: scope) else { return }
            let saved = draft.forGoal(locale: locale)
            back()
            guard isCurrent(), model.ownsCurrentAccount, model.directionMilestone == .goal, scope == self.scope else { return }
            model.directionAboutYouDraft = saved
        }
    }

    private func show(_ page: DirectionAboutYouPage) {
        if page != .consent { closeConsent() }
        draft.saveFailed = false
        draft.page = page
    }

    private func proceed(from page: DirectionAboutYouPage, in pages: [DirectionAboutYouPage]) {
        guard canContinue(page) else { return }
        if page == .consent {
            allow()
        } else if let next = DirectionAboutYouPager.next(after: page, in: pages) {
            show(next)
        } else {
            submit()
        }
    }

    private func skip(_ page: DirectionAboutYouPage, in pages: [DirectionAboutYouPage]) {
        switch page {
        case .birthYear:
            return
        case .consent:
            deferConsent()
            return
        // "Skip" leaves what the account holds: the draft returns to it, so nothing is sent and nothing is cleared.
        case .sex:
            draft.skipSex()
        case .weight:
            draft.weightEdit = nil
        }
        if let next = DirectionAboutYouPager.next(after: page, in: pages) {
            show(next)
        } else {
            submit(quiet: true)
        }
    }

    // MARK: consent for sex and weight

    /// The consent page is on screen: its request names the policy version shown, as the sheet's did when it opened.
    private func requestConsent(on page: DirectionAboutYouPage) {
        guard page == .consent, currentPage == page, draft.consentRequest == nil, isCurrentAboutYou, offersBodyDetails else { return }
        draft.consentFailed = false
        draft.consentRequest = ConsentRequest(version: model.policyVersion)
    }

    private func isCurrentConsent(_ request: ConsentRequest) -> Bool {
        isCurrentAboutYou && draft.scope == scope && draft.consentRequest == request && model.policyVersion == request.version
    }

    private func openPolicy() {
        guard let request = draft.consentRequest, isCurrentConsent(request) else { return }
        legal = model.policyPage
    }

    private func allow() {
        guard let request = draft.consentRequest, isCurrentConsent(request), !draft.consentBusy, !draft.saving,
              !model.isWorking else { return }
        draft.consentBusy = true
        draft.consentFailed = false
        draft.saveFailed = false
        Task {
            guard isCurrentConsent(request) else { return }
            let saved: Bool
            if let version = request.version {
                saved = await model.prepareDirectionBodyDetails(shown: version, isCurrent: { isCurrentConsent(request) })
            } else {
                await model.loadPolicyIfMissing()
                saved = false
            }
            guard isCurrentConsent(request) else { return }
            draft.consentBusy = false
            draft.consentFailed = !saved
            if saved {
                draft.consentRequest = nil
                draft.page = .sex
            }
        }
    }

    /// "Not now": no consent is recorded, sex and weight are passed over, and the step ends with the birth year.
    private func deferConsent() {
        guard let request = draft.consentRequest, isCurrentConsent(request), !draft.consentBusy, !model.isWorking else { return }
        draft.consentFailed = false
        legal = nil
        submit(quiet: true)
    }

    private func closeConsent() {
        draft.consentRequest = nil
        draft.consentBusy = false
        draft.consentFailed = false
        legal = nil
    }

    // MARK: save

    private func submit(quiet: Bool = false) {
        guard isCurrentAboutYou, canSave, !draft.saving, !draft.consentBusy, !model.isWorking else { return }
        var sent = draft
        if sent.weightEdit == nil, BodyWeight.parse(sent.weight(locale: locale), locale: locale) == nil {
            // An account or Apple Health weight the scale cannot show was never on screen: it is neither confirmed nor cleared.
            sent.baseline.weightKg = nil
        }
        let version = editingVersion
        draft.saving = true
        draft.quietSave = quiet
        draft.saveFailed = false
        Task {
            guard isCurrentAboutYou, sent.scope == scope else { return }
            let saved = await Self.save(model: model, isCurrent: isCurrent, locale: locale, year: sent.year,
                                        sex: sent.sex, weight: sent.weight(locale: locale), baseline: sent.baseline, consentVersion: version)
            guard isCurrent(), sent.scope == draft.scope, sent.scope == scope else { return }
            draft.saving = false
            draft.quietSave = false
            draft.saveFailed = !saved
            if !saved, Self.refusesBirthYear(model.errorMessage, now: env.clock.now()) {
                closeConsent()
                draft.page = .birthYear
            }
        }
    }

    @discardableResult
    static func save(model: OnboardingCoordinator, isCurrent: () -> Bool, locale: Locale,
                     year: Int?, sex: String?, weight: String, baseline: OnboardingCoordinator.AboutYouBaseline? = nil,
                     consentVersion: String? = nil) async -> Bool {
        guard let year, isCurrent(), model.ownsCurrentAccount, model.flowStep == .aboutYou, model.directionMilestone == nil, !model.isWorking,
              consentVersion == nil || consentVersion == model.directionBodyDetailsEditingVersion else { return false }
        var baseline = baseline ?? model.directionAboutYouBaseline
        // The displayed weight is rounded to a tenth. A HealthKit value with more precision is still the same prefill.
        baseline.weightKg = baseline.weightKg.map { ($0 * 10).rounded() / 10 }
        let sex = sex.flatMap(Sex.init(rawValue:))
        let kg = BodyWeight.parse(weight, locale: locale)
        guard consentVersion == nil || weight.isEmpty || kg != nil else { return false }
        return await model.saveAboutYou(birthYear: year, sex: sex, weightKg: kg, baseline: baseline,
                                        bodyDetailsVersion: consentVersion, finishesOnSave: true)
    }
}
