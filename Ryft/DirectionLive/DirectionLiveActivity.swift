import SwiftUI

/// Capture the owner when the user chooses the sport. A stale presentation or a retained action must never
/// acquire the next account's preferences, store or Train session.
@MainActor
struct DirectionLiveActivity: Identifiable {
    let id: UUID
    private let model: AddActivityModel
    private let isCurrent: () -> Bool
    private let localOnly: Bool
    private let trainEnabled: () -> Bool
    private let logInTrain: () -> Bool
    private let waitForMinute: () async throws -> Void

    init(model: AddActivityModel, env: AppEnvironment, startTrain: @escaping () async -> Void) {
        id = model.id
        self.model = model
        switch model.mode {
        case .add: localOnly = !env.isDemo && !env.api.publishesActivities
        case .edit(let id): localOnly = env.activities.snapshot(id: id)?.localOnly == true
        }
        let owner = AccountBinding(env)
        let current = {
            owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount && model.enabled
        }
        isCurrent = current
        // Respect both the visible flag and a pending kill switch, including the gap before the first answer.
        let enabled = { env.flags.isOn(.trainEnabled) && env.flags.known(.trainEnabled) == true }
        trainEnabled = enabled
        logInTrain = {
            guard current(), enabled() else { return false }
            Task { @MainActor in
                guard current(), enabled() else { return }
                await startTrain()
            }
            return true
        }
        waitForMinute = { [clock = env.clock] in
            try await clock.sleep(untilUptime: clock.uptime() + .seconds(60))
        }
    }

    func form(locale: Locale) -> DirectionActivityForm? {
        guard isCurrent() else { return nil }
        let fields = Bindable(model)
        let issues = model.issues
        let timeIssues = issues.filter { $0 != .distanceInvalid && $0 != .notesTooLong }
        let count = model.notes.count
        let limit = AddActivityModel.notesLimit
        return DirectionActivityForm(
            editing: model.mode != .add, sport: DirectionLiveTrain.activity(model.sport, locale: locale, changingSport: true),
            picker: model.sportLocked ? nil : selection(locale), strength: strength(locale), logInTrain: logInTrain,
            measured: model.editsTreadmill ? DirectionDetailFormat.text("recording_treadmill_edit", locale: locale)
                : model.measured ? copy("Measured by RYFT. Times and distance can't be changed.", locale) : nil,
            start: Binding(get: { model.start }, set: { if isCurrent() { model.moveStart(to: $0) } }),
            end: Binding(get: { model.end }, set: { if isCurrent(), !model.measured, !model.isSaving, !model.didSave { model.end = $0 } }),
            range: model.earliest...model.now, duration: model.duration,
            durationMinutes: model.measured ? nil : Binding(get: { Int((model.duration / 60).rounded(.toNearestOrEven)) }, set: {
                if isCurrent() { model.setDuration(minutes: $0) }
            }),
            durationRange: AddActivityModel.durationMinutes,
            nextDay: endsNextDay ? copy("(next day)", locale) : nil,
            timeIssues: timeIssues.map { .init(id: "addActivity.issue.\($0)", text: AddActivityModel.message($0)) },
            distance: model.showsDistance ? distance(locale, issues: issues) : nil,
            effort: fields.effort, spokenEffort: EffortScale.spokenValue(model.effort), notes: fields.notes,
            notesCount: count >= 400 ? "\(count) / \(limit)" : nil,
            notesMessage: count >= limit ? AddActivityModel.message(.notesTooLong) : nil,
            footer: footer(locale), validation: issues.map(AddActivityModel.message),
            canSave: model.canSave, saving: model.isSaving, save: save, failure: AddActivitySheet.saveErrorMessage,
            recordedActive: model.recordedActive, waitForMinute: waitForMinute
        )
    }

    private var endsNextDay: Bool {
        let calendar = Calendar.current
        let next = DayFormat.shift(calendar.startOfDay(for: model.start), days: 1, calendar: calendar)
        return model.end > model.start && calendar.isDate(model.end, inSameDayAs: next)
    }

    private func save() -> DirectionActivityForm.SaveResult {
        guard isCurrent(), !(model.suggestsTrain && trainEnabled()) else { return .ignored }
        guard model.canSave else { return model.issues.isEmpty ? .ignored : .invalid }
        return model.save() ? .saved : .failed
    }

    private func selection(_ locale: Locale) -> DirectionSportSelection {
        let sports = model.sports
        let recents = model.recents
        return DirectionSportSelection(current: model.sport.rawValue, catalog: { query, filter in
            guard isCurrent() else { return .init(chips: [], groups: [], available: false, offersOther: false) }
            let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
            return DirectionLiveTrain.catalog(recents: recents, query: term, filter: term.isEmpty ? filter : nil,
                                              locale: locale, sports: sports, purpose: .change)
        }, noMatch: { query in
            String(format: copy("No sport matches “%@”", locale), locale: locale, query)
        }, choose: { id in
            guard isCurrent(), !model.sportLocked, let sport = Sport(rawValue: id), model.sports.contains(sport) else { return }
            model.sport = sport
        })
    }

    private func distance(_ locale: Locale, issues: [AddActivityModel.Issue]) -> DirectionActivityForm.Distance {
        var warning: DirectionActivityForm.Issue?
        if issues.contains(.distanceInvalid) {
            warning = .init(id: "addActivity.issue.distanceInvalid", text: AddActivityModel.message(.distanceInvalid))
        } else if model.isTooFast {
            warning = .init(id: "addActivity.tooFast", text: copy("That's faster than expected for this sport. Check the distance.", locale))
        }
        return .init(value: Bindable(model).distanceText, unit: ActivityFormat.distanceSymbol(locale),
                     spokenUnit: AddActivitySheet.unitName(locale), placeholder: copy("Optional", locale),
                     measuredValue: model.measured && !model.editsTreadmill ? Fmt.distance(meters: model.draft.distanceM, locale: locale) : nil,
                     warning: warning, treadmill: model.editsTreadmill)
    }

    private func strength(_ locale: Locale) -> DirectionActivityForm.Strength? {
        guard trainEnabled() else { return nil }
        if model.suggestsTrain {
            return .suggestion(copy("Strength is best logged in Train. Your sets, reps and load count toward muscular load.", locale)) {
                if isCurrent() { model.addsStrengthHere = true }
            }
        }
        guard model.mode == .add, model.sport == .strength else { return nil }
        return .reminder(copy("Strength is best logged in Train.", locale))
    }

    private func footer(_ locale: Locale) -> String? {
        if localOnly { return DirectionUnwiredNotice.localized("activity_local_save", locale: locale) }
        guard model.sport != .strength, !model.editsTreadmill else { return nil }
        return copy(model.effortMakesStrain
            ? "Strain comes from the heart rate your tracker syncs for this time. Without it, your effort rating is used."
            : "Without heart rate there is no strain for this activity.", locale)
    }

    private func copy(_ key: String, _ locale: Locale) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: nil, localizations: [locale.language])
    }
}
