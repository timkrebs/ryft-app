import SwiftUI

struct DirectionLiveAboutYou: View {
    @Environment(\.locale) private var locale
    @State private var draft: Draft
    @State private var legal: LegalPage?
    let model: OnboardingCoordinator
    let header: DirectionGateHeader
    let isCurrent: () -> Bool

    struct ConsentRequest: Identifiable, Equatable {
        let id = UUID()
        let field: DirectionAboutYouField
        let version: String?
    }

    struct Draft {
        var year: Int?
        var sex: String?
        var weightEdit: String?
        var baseline: OnboardingCoordinator.AboutYouBaseline
        var consentRequest: ConsentRequest?
        var consentBusy = false
        var consentFailed = false
        var openAfterConsent: ConsentRequest?
        var openedField: DirectionAboutYouField?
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
    private var weightIsInvalid: Bool { !weight.isEmpty && weightKg == nil }
    private var editingVersion: String? { model.directionBodyDetailsEditingVersion }
    private var canSave: Bool { draft.year != nil && (editingVersion == nil || !weightIsInvalid) }
    private var isCurrentAboutYou: Bool { isCurrent() && model.ownsCurrentAccount && model.flowStep == .aboutYou }

    var body: some View {
        DirectionAboutYouGate(header: header, years: model.bodySettings.birthYears, year: $draft.year,
                              bodyDetails: offersBodyDetails ? bodyDetails : nil, units: Self.units(locale: locale),
                              maxHeartRate: draft.year.map { model.aboutYouMaxHeartRate(for: $0) },
                              sleepMinutes: model.user.map { _ in model.bodySettings.sleepBase },
                              error: draft.saveFailed ? saveError : .init(message: nil), continueTitle: DirectionGateCopy.continueTitle,
                              busy: draft.saving || model.isWorking, canSave: canSave, save: submit)
            .sheet(item: $draft.consentRequest, onDismiss: openConsentedField) { request in
                DirectionBodyDetailsConsentSheet(busy: draft.consentBusy || model.isWorking,
                                                 error: draft.consentFailed ? saveError : .init(message: nil),
                                                 openPolicy: { if isCurrentConsent(request) { legal = model.policyPage } },
                                                 allow: { allow(request) }, deferConsent: { deferConsent(request) })
                    .safariSheet($legal)
                    .directionPresented()
                    .presentedRoot()
            }
            .task(id: offersBodyDetails) {
                if offersBodyDetails, isCurrentAboutYou { await model.loadPolicyIfMissing() }
            }
            .task(id: model.directionBodyDetailsGrantVersion) {
                guard let version = model.directionBodyDetailsGrantVersion, isCurrentAboutYou,
                      let kg = await model.bodyDetailsPrefillWeight(), !Task.isCancelled, isCurrentAboutYou,
                      version == model.directionBodyDetailsGrantVersion else { return }
                draft.prefillWeight(kg, source: model.bodySettings.weightSource)
            }
            .onChange(of: model.policyVersion) { _, _ in
                clearConsentPresentation()
            }
            // The page can be built while the coordinator still holds the previous account's user (class 3):
            // another account's /me replaces the whole draft, never merges into it.
            .onChange(of: model.user?.id) { _, _ in
                draft = Draft(baseline: model.directionAboutYouBaseline)
                legal = nil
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
                                  canEdit: editingVersion != nil, openedField: $draft.openedField, open: open)
    }

    private func open(_ field: DirectionAboutYouField) {
        guard isCurrentAboutYou, offersBodyDetails, !model.isWorking, !draft.saving, draft.consentRequest == nil else { return }
        if editingVersion != nil {
            draft.openedField = field
        } else {
            draft.consentFailed = false
            draft.consentRequest = ConsentRequest(field: field, version: model.policyVersion)
        }
    }

    private func isCurrentConsent(_ request: ConsentRequest) -> Bool {
        isCurrentAboutYou && draft.consentRequest == request && model.policyVersion == request.version
    }

    private func allow(_ request: ConsentRequest) {
        guard isCurrentConsent(request), !draft.consentBusy, !model.isWorking else { return }
        draft.consentBusy = true
        draft.consentFailed = false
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
                draft.openAfterConsent = request
                draft.consentRequest = nil
            }
        }
    }

    private func deferConsent(_ request: ConsentRequest) {
        guard isCurrentConsent(request), !draft.consentBusy, !model.isWorking else { return }
        clearConsentPresentation()
    }

    private func clearConsentPresentation() {
        draft.consentRequest = nil
        draft.consentBusy = false
        draft.consentFailed = false
        draft.openAfterConsent = nil
        draft.openedField = nil
        legal = nil
    }

    private func openConsentedField() {
        guard let request = draft.openAfterConsent else { return }
        draft.openAfterConsent = nil
        if isCurrentAboutYou, let version = request.version, editingVersion == version {
            draft.openedField = request.field
        }
    }

    private var saveError: DirectionGateError {
        model.errorMessage == nil
            ? DirectionGateError(message: String(localized: "about_you_save_failed", table: "Direction", locale: locale))
            : model.directionGateError
    }

    private func submit() {
        guard isCurrentAboutYou, canSave, !draft.saving, !model.isWorking, draft.consentRequest == nil else { return }
        let sent = draft
        let version = editingVersion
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
        guard let year, isCurrent(), model.ownsCurrentAccount, model.flowStep == .aboutYou, !model.isWorking,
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
