import SwiftUI

extension DirectionLiveProfile {
    func bodyEdits(isCurrent: @escaping () -> Bool) -> (aboutYou: [DirectionProfileEdit], baselines: [DirectionProfileEdit]) {
        let editor = model.bodySettings
        var rows = [birthYear(editor, isCurrent)]
        if editor.servesBodyFields {
            rows += [sex(editor, isCurrent), weight(editor, isCurrent)]
        }
        return (rows, [maxHeartRate(editor, isCurrent), sleepNeed(editor, isCurrent)])
    }

    private func birthYear(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let year = shownYear.map(String.init)
        return DirectionProfileEdit(id: "birthYear", title: Text("Birth year"), value: year ?? notSet,
                                    field: .choices {
                                        editor.birthYears.map { .init(id: String($0), title: Text(verbatim: String($0))) }
                                    }, draft: year ?? "", allowUnchanged: outbox.value(.year) != nil) { text in
            guard isCurrent(), let year = Int(text) else { return nil }
            let saved = await saveForAccount(.year(year)) { await editor.setBirthYear(year) }
            return saved || !isCurrent() ? nil : editor.birthYearError ?? SettingsWriteFailure.refused.saveMessage
        }
    }

    private func sex(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let sex = outbox.value(.sex)?.patch?.sex ?? editor.sex
        var edit = DirectionProfileEdit(id: "sex", title: Text("Sex"), value: sex.map { String(localized: $0.word, locale: locale) } ?? notSet,
                                    busy: editor.isSavingSex,
                                    field: .choices { Sex.allCases.map { .init(id: $0.rawValue, title: Text($0.title)) } },
                                    draft: sex?.rawValue ?? "", allowUnchanged: editor.holdsSex || outbox.value(.sex) != nil,
                                    reset: sex == nil && outbox.value(.sex) == nil ? nil : Text("Remove")) { text in
            guard isCurrent() else { return nil }
            let saved = await saveForAccount(.sex(Sex(rawValue: text))) { await editor.setSex(Sex(rawValue: text)) }
            return bodyResult(saved: saved, holds: editor.holdsSex, editor, isCurrent)
        }
        edit.authorization = bodyAuthorization(isCurrent)
        return edit
    }

    private func weight(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let weight = shownWeight.map { BodyWeight.number($0, locale: locale) }
        let value = weight.map { String(localized: "\($0) kg", locale: locale) } ?? notSet
        var edit = DirectionProfileEdit(id: "weight", title: Text("Weight"), value: value,
                                    unit: Text("workout_kg", tableName: "Direction"), busy: editor.isSavingWeight,
                                    field: .number(.decimalPad), draft: weight ?? "",
                                    allowUnchanged: editor.weightSource == .healthkit || editor.holdsWeight || outbox.value(.weight) != nil,
                                    reset: editor.weightSource == .manual || outbox.value(.weight) != nil ? Text("Remove") : nil) { text in
            guard isCurrent() else { return nil }
            let kg = BodyWeight.parse(text, locale: locale)
            guard kg != nil || text.isEmpty else { return BodyWeight.rangeMessage }
            // A weight that waits on this phone isn't the account's: saving it again tries to send it (review 3, finding 1).
            guard kg == nil || kg.map(BodyWeight.isValid) == true else { return BodyWeight.rangeMessage }
            guard outbox.value(.weight) != nil || kg != editor.weightKg || editor.holdsWeight || (kg != nil && editor.weightSource == .healthkit) else { return nil }
            let owner = AccountBinding(env)
            let saved = await saveForAccount(.weight(kg)) { await editor.setWeight(kg) }
            if saved, outbox.value(.weight) == nil, editor.savedWeight, isCurrent() {
                Task {
                    guard isCurrent(), env.isDemo || env.consent.coversBodyDetails(of: state.user) else { return }
                    if owner.demo {
                        await editor.rescore()
                    } else {
                        try? await env.auth.withBoundAccount(owner) { await editor.rescore() }
                    }
                }
            }
            return bodyResult(saved: saved, holds: editor.holdsWeight, editor, isCurrent)
        }
        edit.authorization = bodyAuthorization(isCurrent)
        return edit
    }

    /// What the sex or weight editor says after a save: nothing when the account holds it, the failure when it didn't
    /// go, and the editor's word when this field's value waits on this phone (`holds`: kept in memory because the consent
    /// in force doesn't name them, or held for a consent, a `403 consent_required` included). That value isn't the
    /// account's, and a relaunch forgets it, so the editor stays open and says so (PR #255 device test: the weight closed
    /// as saved and was "Not set" after the relaunch).
    private func bodyResult(saved: Bool, holds: Bool, _ editor: BodySettingsEditor, _ isCurrent: () -> Bool) -> String? {
        guard isCurrent() else { return nil }
        guard saved else { return editor.bodyDetailsMessage ?? SettingsWriteFailure.refused.saveMessage }
        return holds ? editor.bodyDetailsMessage : nil
    }

    private func maxHeartRate(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let patch = outbox.value(.heart)?.patch
        let value = state.user.map { String(patch?.maxHr ?? $0.maxHr) }
        let shown = patch?.maxHrManual == false ? editor.usesMaxHREstimateTitle : value.map { "\($0) bpm" } ?? notSet
        let detail = state.user?.maxHrSource == .estimated
            ? DirectionUnwiredNotice.localized("estimated_from_your_age", locale: locale) : editor.maxHRSourceText
        return DirectionProfileEdit(id: "maxHR", title: Text("Max heart rate"), value: shown,
                                    detail: outbox.note([.heart], locale: locale) ?? detail, unit: Text("unit_bpm", tableName: "Direction"),
                                    busy: editor.isWriting(.maxHR), draft: patch?.maxHrManual == false ? "" : value ?? "",
                                    allowUnchanged: !editor.canUseMaxHREstimate || patch != nil,
                                    reset: editor.canUseMaxHREstimate || patch != nil ? Text(verbatim: editor.usesMaxHREstimateTitle) : nil) { text in
            guard isCurrent() else { return nil }
            let saved: Bool
            if text.isEmpty {
                saved = await saveForAccount(.heart(nil)) { await editor.useMaxHREstimate() }
            } else if let bpm = Int(text), BodySettingsEditor.maxHRRange.contains(bpm) {
                saved = await saveForAccount(.heart(bpm)) { await editor.setMaxHR(bpm) }
            } else {
                return String(localized: "RYFT takes a maximum heart rate between 100 and 230\u{00A0}bpm.", locale: locale)
            }
            return saved || !isCurrent() ? nil : editor.error ?? SettingsWriteFailure.refused.saveMessage
        }
    }

    private func sleepNeed(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let patch = outbox.value(.sleep)?.patch
        let minutes = patch?.sleepBaseMin ?? state.user?.sleepBaseMin
        let shown = patch?.sleepBaseManual == false ? editor.usesLearnedTitle : minutes.map { Fmt.duration(minutes: $0) } ?? notSet
        let detail = if editor.sleepBaseSource == .learned || editor.sleepBaseSource == .default {
            DirectionUnwiredNotice.localized("adjusts_as_ryft_learns_your_nights", locale: locale)
        } else { editor.sleepBaseSourceText }
        return DirectionProfileEdit(id: "sleepNeed", title: Text("sleep_need", tableName: "Direction"),
                                    value: shown,
                                    detail: outbox.note([.sleep], locale: locale) ?? detail, busy: editor.isWriting(.sleepBase),
                                    field: .duration(BodySettingsEditor.sleepBaseRange),
                                    draft: patch?.sleepBaseManual == false ? "" : String(minutes ?? BodySettingsEditor.defaultSleepBase),
                                    allowUnchanged: !editor.canUseLearnedBase || patch != nil,
                                    reset: editor.canUseLearnedBase || patch != nil ? Text(verbatim: editor.usesLearnedTitle) : nil) { text in
            guard isCurrent() else { return nil }
            let saved: Bool
            if text.isEmpty {
                saved = await saveForAccount(.sleep(nil)) { await editor.useLearnedSleepBase() }
            } else if let value = Int(text), BodySettingsEditor.sleepBaseRange.contains(value) {
                saved = await saveForAccount(.sleep(value)) { await editor.setSleepBase(value) }
            } else {
                let message = LocalizedStringResource("RYFT takes a baseline between 4 and 12\u{00A0}hours.", locale: locale)
                return String(localized: message)
            }
            return saved || !isCurrent() ? nil : editor.error ?? SettingsWriteFailure.refused.saveMessage
        }
    }

    private func bodyAuthorization(_ isCurrent: @escaping () -> Bool) -> () -> ((@escaping () -> Void) -> AnyView)? {
        let onboarding = screens.onboarding
        return {
            guard isCurrent(), !env.isDemo, onboarding.directionBodyDetailsEditingVersion == nil else { return nil }
            return { proceed in
                AnyView(DirectionLiveProfileBodyConsent(model: onboarding, editor: screens.bodySettings, isCurrent: isCurrent, proceed: proceed))
            }
        }
    }

    private func saveForAccount(_ change: ProfileChange, _ save: () async -> Bool) async -> Bool {
        let owner = AccountBinding(env)
        if owner.demo { return await save() }
        let editor = model.bodySettings
        guard !editor.isBusy else { return false }
        let held = (change.field == .weight && editor.holdsWeight) || (change.field == .sex && editor.holdsSex)
        if !held, outbox.shouldQueue(change.field) { return outbox.enqueue(change) }
        let before = state.user
        let withdrawal = env.consent.withdrawalRevision
        if (try? await env.auth.withBoundAccount(owner, operation: save)) == true { return true }
        guard !held, isCurrent(owner), !Task.isCancelled, let before, withdrawal == env.consent.withdrawalRevision else { return false }
        // The shared editor exposes only its displayed failure. Never persist a refusal or a held consent draft.
        let message: String? = switch change.field {
        case .year: editor.birthYearError
        case .sex, .weight: editor.bodyDetailsMessage
        default: editor.error
        }
        guard message == SettingsWriteFailure.offline.saveMessage || message == SettingsWriteFailure.noAnswer.saveMessage else { return false }
        return outbox.enqueue(change, begun: before)
    }

    private var notSet: String { String(localized: "Not set", locale: locale) }
}

private extension Sex {
    var word: String.LocalizationValue {
        switch self {
        case .female: "Female"
        case .male: "Male"
        case .unspecified: "Prefer not to say"
        }
    }
}

private struct DirectionLiveProfileBodyConsent: View {
    let model: OnboardingCoordinator
    let editor: BodySettingsEditor
    let isCurrent: () -> Bool
    let proceed: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var policy: LegalPage?

    var body: some View {
        let version = model.policyVersion
        // Allow records the version on screen: with none known it waits (loading) or offers Try again (the read failed);
        // Not now stays either way.
        let policyFailed = version == nil && model.policyRead == .failed
        let error = policyFailed ? DirectionUnwiredNotice.localized("consent_policy_load_failed", locale: locale) : editor.profileBodyConsentError
        DirectionBodyDetailsConsentSheet(busy: editor.isConfirmingProfileBodyConsent || model.isWorking,
                                         error: .init(message: error), canAllow: version != nil,
                                         loadingPolicy: version == nil && !policyFailed,
                                         retryPolicy: policyFailed ? { Task { if isCurrent() { await model.loadPolicyIfMissing() } } } : nil,
                                         openPolicy: { if isCurrent() { policy = model.policyPage } },
                                         allow: { allow(version) }, deferConsent: { dismiss() })
            .safariSheet($policy)
            .task {
                guard isCurrent() else { return }
                editor.beginProfileBodyConsent()
                await model.loadPolicyIfMissing()
            }
            .onChange(of: version) { old, _ in if old != nil { dismiss() } }
    }

    private func allow(_ version: String?) {
        guard let version else { return }
        Task {
            if await editor.confirmProfileBodyConsent(shown: version, using: model, isCurrent: isCurrent),
               isCurrent(), model.policyVersion == version {
                proceed()
            }
        }
    }
}
