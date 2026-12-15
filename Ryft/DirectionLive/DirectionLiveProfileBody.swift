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
        let year = editor.birthYear.map(String.init)
        return DirectionProfileEdit(id: "birthYear", title: Text("Birth year"), value: year ?? notSet,
                                    field: .choices {
                                        editor.birthYears.map { .init(id: String($0), title: Text(verbatim: String($0))) }
                                    }, draft: year ?? "") { text in
            guard isCurrent(), let year = Int(text) else { return nil }
            let saved = await saveForAccount { await editor.setBirthYear(year) }
            return saved || !isCurrent() ? nil : editor.birthYearError ?? SettingsWriteFailure.refused.saveMessage
        }
    }

    private func sex(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let sex = editor.sex
        return DirectionProfileEdit(id: "sex", title: Text("Sex"), value: sex.map { String(localized: $0.word, locale: locale) } ?? notSet,
                                    busy: editor.isSavingSex,
                                    field: .choices { Sex.allCases.map { .init(id: $0.rawValue, title: Text($0.title)) } },
                                    draft: sex?.rawValue ?? "", reset: sex == nil ? nil : Text("Remove")) { text in
            guard isCurrent() else { return nil }
            let saved = await saveForAccount { await editor.setSex(Sex(rawValue: text)) }
            return saved || !isCurrent() ? nil : editor.bodyDetailsMessage ?? SettingsWriteFailure.refused.saveMessage
        }
    }

    private func weight(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let weight = editor.weightKg.map { BodyWeight.number($0, locale: locale) }
        let value = weight.map { String(localized: "\($0) kg", locale: locale) } ?? notSet
        return DirectionProfileEdit(id: "weight", title: Text("Weight"), value: value, busy: editor.isSavingWeight,
                                    field: .number(.decimalPad), draft: weight ?? "",
                                    allowUnchanged: editor.weightSource == .healthkit,
                                    reset: editor.weightSource == .manual ? Text("Remove") : nil) { text in
            guard isCurrent() else { return nil }
            let kg = BodyWeight.parse(text, locale: locale)
            guard kg != nil || text.isEmpty else { return BodyWeight.rangeMessage }
            guard kg != editor.weightKg || (kg != nil && editor.weightSource == .healthkit) else { return nil }
            let owner = AccountBinding(env)
            let saved = await saveForAccount { await editor.setWeight(kg) }
            if saved, editor.savedWeight, isCurrent() {
                Task {
                    guard isCurrent(), env.isDemo || env.consent.coversBodyDetails(of: state.user) else { return }
                    if owner.demo {
                        await editor.rescore()
                    } else {
                        try? await env.auth.withBoundAccount(owner) { await editor.rescore() }
                    }
                }
            }
            return saved || !isCurrent() ? nil : editor.bodyDetailsMessage ?? SettingsWriteFailure.refused.saveMessage
        }
    }

    private func maxHeartRate(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let value = state.user.map { String($0.maxHr) }
        return DirectionProfileEdit(id: "maxHR", title: Text("Max heart rate"), value: value.map { "\($0) bpm" } ?? notSet,
                                    detail: editor.maxHRSourceText, busy: editor.isWriting(.maxHR), draft: value ?? "",
                                    allowUnchanged: !editor.canUseMaxHREstimate,
                                    reset: editor.canUseMaxHREstimate ? Text(verbatim: editor.usesMaxHREstimateTitle) : nil) { text in
            guard isCurrent() else { return nil }
            let saved: Bool
            if text.isEmpty {
                saved = await saveForAccount { await editor.useMaxHREstimate() }
            } else if let bpm = Int(text), BodySettingsEditor.maxHRRange.contains(bpm) {
                saved = await saveForAccount { await editor.setMaxHR(bpm) }
            } else {
                return String(localized: "RYFT takes a maximum heart rate between 100 and 230\u{00A0}bpm.", locale: locale)
            }
            return saved || !isCurrent() ? nil : editor.error ?? SettingsWriteFailure.refused.saveMessage
        }
    }

    private func sleepNeed(_ editor: BodySettingsEditor, _ isCurrent: @escaping () -> Bool) -> DirectionProfileEdit {
        let minutes = state.user?.sleepBaseMin
        return DirectionProfileEdit(id: "sleepNeed", title: Text("Baseline sleep need"),
                                    value: minutes.map { DirectionDetailFormat.duration(minutes: $0, locale: locale) } ?? notSet,
                                    detail: editor.sleepBaseSourceText, inputTitle: Text("Minutes"), busy: editor.isWriting(.sleepBase),
                                    field: .number(.numberPad), draft: String(minutes ?? BodySettingsEditor.defaultSleepBase),
                                    allowUnchanged: !editor.canUseLearnedBase,
                                    reset: editor.canUseLearnedBase ? Text(verbatim: editor.usesLearnedTitle) : nil) { text in
            guard isCurrent() else { return nil }
            let saved: Bool
            if text.isEmpty {
                saved = await saveForAccount { await editor.useLearnedSleepBase() }
            } else if let value = Int(text), BodySettingsEditor.sleepBaseRange.contains(value) {
                saved = await saveForAccount { await editor.setSleepBase(value) }
            } else {
                return String(localized: "RYFT takes a baseline between 4 and 12\u{00A0}hours.", locale: locale)
            }
            return saved || !isCurrent() ? nil : editor.error ?? SettingsWriteFailure.refused.saveMessage
        }
    }

    private func saveForAccount(_ save: () async -> Bool) async -> Bool {
        let owner = AccountBinding(env)
        if owner.demo { return await save() }
        return (try? await env.auth.withBoundAccount(owner, operation: save)) == true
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
