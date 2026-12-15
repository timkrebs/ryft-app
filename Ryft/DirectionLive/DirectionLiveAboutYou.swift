import SwiftUI

struct DirectionLiveAboutYou: View {
    @Environment(\.locale) private var locale
    @State private var draft: Draft
    @State private var legal: LegalPage?
    let model: OnboardingCoordinator
    let header: DirectionGateHeader
    let isCurrent: () -> Bool

    struct Draft {
        var year: Int?
        var sex: String?
        var weightEdit: String?
        var baseline: OnboardingCoordinator.AboutYouBaseline
        var consentVersion: String?
        var saving = false
        var saveFailed = false

        init(baseline: OnboardingCoordinator.AboutYouBaseline) {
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
    }

    init(model: OnboardingCoordinator, header: DirectionGateHeader, isCurrent: @escaping () -> Bool) {
        self.model = model
        self.header = header
        self.isCurrent = isCurrent
        _draft = State(initialValue: Draft(baseline: model.directionAboutYouBaseline))
    }

    private var offersBodyDetails: Bool { model.user?.servesBodyFields == true }
    private var weight: String { draft.weight(locale: locale) }
    private var weightKg: Double? { BodyWeight.parse(weight, locale: locale) }
    private var weightIsInvalid: Bool { offersBodyDetails && !weight.isEmpty && weightKg == nil }
    private var consentVersion: String? { draft.consentVersion == model.policyVersion ? draft.consentVersion : nil }
    private var canSave: Bool { draft.year != nil && (consentVersion == nil || !weightIsInvalid) }

    var body: some View {
        DirectionAboutYouGate(header: header, years: model.bodySettings.birthYears, year: $draft.year,
                              bodyDetails: offersBodyDetails ? bodyDetails : nil, units: Self.units(locale: locale),
                              maxHeartRate: draft.year.map { model.aboutYouMaxHeartRate(for: $0) },
                              sleepMinutes: model.user.map { _ in model.bodySettings.sleepBase },
                              keepsBodyDetailsOnDevice: offersBodyDetails && model.bodySettings.keepsBodyDetailsOnDevice,
                              error: error, continueTitle: DirectionGateCopy.continueTitle,
                              busy: draft.saving || model.isWorking, canSave: canSave, save: submit)
            .safariSheet($legal)
            .task(id: offersBodyDetails) {
                guard offersBodyDetails, isCurrent() else { return }
                if let kg = await model.bodyDetailsPrefillWeight(), !Task.isCancelled, isCurrent() {
                    draft.prefillWeight(kg, source: model.bodySettings.weightSource)
                }
                if !Task.isCancelled, isCurrent() { await model.loadPolicyIfMissing() }
            }
            .onChange(of: model.policyVersion) { _, _ in draft.consentVersion = nil }
            // The page can be built while the coordinator still holds the previous account's user (class 3):
            // another account's /me replaces the whole draft, never merges into it.
            .onChange(of: model.user?.id) { old, new in
                if old != new { draft = Draft(baseline: model.directionAboutYouBaseline) }
            }
    }

    /// The form uses kilograms even when the phone's activity distance uses miles.
    static func units(locale: Locale) -> String {
        let key: String.LocalizationValue = ActivityFormat.usesMiles(locale) ? "metric" : "metric_from_your_iphone"
        return String(localized: key, table: "Direction", locale: locale)
    }

    private var bodyDetails: DirectionBodyDetailsDraft {
        DirectionBodyDetailsDraft(sexOptions: Sex.allCases.map { .init(id: $0.rawValue, label: Text($0.title)) }, sex: $draft.sex,
                                  weight: Binding(get: { weight }, set: { draft.weightEdit = $0 }),
                                  weightSpoken: weightKg.map { Text("\(BodyWeight.number($0, locale: locale)) kilograms") }
                                      ?? (weight.isEmpty ? Text("about_you_not_set", tableName: "Direction") : Text(verbatim: weight)),
                                  weightError: weightIsInvalid ? BodyWeight.rangeMessage : nil,
                                  consentVersionAvailable: model.policyVersion != nil, consentsToBodyDetails: consentVersion != nil,
                                  toggleConsent: { draft.consentVersion = consentVersion == nil ? model.policyVersion : nil },
                                  openPolicy: { if isCurrent() { legal = model.policyPage } })
    }

    private var error: DirectionGateError {
        if draft.saveFailed, model.errorMessage == nil {
            return DirectionGateError(message: String(localized: "about_you_save_failed", table: "Direction", locale: locale))
        }
        return model.directionGateError
    }

    private func submit() {
        guard isCurrent(), canSave, !draft.saving, !model.isWorking else { return }
        let sent = draft
        let version = consentVersion
        draft.saving = true
        draft.saveFailed = false
        Task {
            let saved = await Self.save(model: model, isCurrent: isCurrent, locale: locale, year: sent.year,
                                        sex: sent.sex, weight: sent.weight(locale: locale), baseline: sent.baseline, consentVersion: version)
            guard isCurrent() else { return }
            draft.saving = false
            draft.saveFailed = !saved
        }
    }

    @discardableResult
    static func save(model: OnboardingCoordinator, isCurrent: () -> Bool, locale: Locale,
                     year: Int?, sex: String?, weight: String, baseline: OnboardingCoordinator.AboutYouBaseline? = nil,
                     consentVersion: String? = nil) async -> Bool {
        guard let year, isCurrent(), model.ownsCurrentAccount, model.flowStep == .aboutYou, !model.isWorking else { return false }
        var baseline = baseline ?? model.directionAboutYouBaseline
        // The displayed weight is rounded to a tenth. A HealthKit value with more precision is still the same prefill.
        baseline.weightKg = baseline.weightKg.map { ($0 * 10).rounded() / 10 }
        let includesBodyDetails = model.user?.servesBodyFields == true && consentVersion != nil
        let sex = sex.flatMap(Sex.init(rawValue:))
        let kg = BodyWeight.parse(weight, locale: locale)
        if includesBodyDetails {
            guard weight.isEmpty || kg != nil else { return false }
            let addsBodyDetails = (sex != nil && sex != baseline.sex) || (kg != nil && kg != baseline.weightKg)
            if addsBodyDetails, let consentVersion {
                guard await model.prepareDirectionBodyDetails(shown: consentVersion, isCurrent: isCurrent), isCurrent() else { return false }
            }
        }
        return await model.saveAboutYou(birthYear: year, sex: sex, weightKg: kg, baseline: baseline,
                                        bodyDetailsVersion: includesBodyDetails ? consentVersion : nil, finishesOnSave: true)
    }
}
