import SwiftUI

extension DirectionLiveProfile {
    static let wireGoals: [(DirectionProfileGoal, UserGoal)] = [
        (.healthy, .health), (.endurance, .endurance), (.strength, .strength), (.bodyComposition, .bodyComposition), (.performance, .performance),
    ]
    private static let wireDetails: [DirectionProfileGoal: String] = [
        .fitter: "get_fitter", .strength: "strength", .event: "event", .sleep: "sleep_recovery", .healthy: "health",
    ]

    static func goalChoice(for user: User?) -> DirectionProfileGoal? {
        if user?.servesGoalDetail == true { return detailChoice(user?.goalDetail) }
        return wireGoals.first { $0.1 == user?.goal }?.0
    }

    private static func detailChoice(_ detail: String?) -> DirectionProfileGoal? {
        wireDetails.first { $0.value == detail }?.key
    }

    static func goalPatch(for choice: DirectionProfileGoal, user: User?) -> UserPatch? {
        if user?.servesGoalDetail == true {
            return wireDetails[choice].map { UserPatch(goalDetail: .some($0)) }
        }
        return wireGoals.first { $0.0 == choice }.map { UserPatch(goal: .some($0.1)) }
    }

    var goalOptions: [DirectionProfileEdit.Option] {
        var choices: [DirectionProfileGoal]
        if state.user?.servesGoalDetail == true {
            choices = DirectionProfileGoal.prototypeChoices
            if state.user?.goalDetail == nil, state.user?.goal == .bodyComposition { choices.append(.bodyComposition) }
        } else {
            guard state.user?.servesBodyFields == true else { return [] }
            choices = Self.wireGoals.map(\.0)
        }
        return choices.map { .init(id: $0.rawValue, title: Text($0.title, tableName: "Direction")) }
            + [.init(id: "clear", title: Text("Skip for now"))]
    }

    private var goal: DirectionProfileGoal? {
        if state.user?.servesGoalDetail == true {
            if let detail = accountSettings.goalDetail { return Self.detailChoice(detail) }
            return !accountSettings.isClearingGoalDetail && state.user?.goal == .bodyComposition ? .bodyComposition : nil
        }
        return Self.wireGoals.first { $0.1 == accountSettings.goal }?.0
    }

    var goalID: String? {
        if let goal { return goal.rawValue }
        if state.user?.servesGoalDetail == true {
            return accountSettings.isClearingGoalDetail || (accountSettings.goalDetail == nil && state.user?.goal == nil) ? "clear" : nil
        }
        return accountSettings.goal == nil && state.user?.servesBodyFields == true ? "clear" : nil
    }

    func chooseGoal(_ id: String, owner: AccountBinding) {
        guard isCurrent(owner) else { return }
        if id == "clear" {
            let patch = state.user?.servesGoalDetail == true ? UserPatch(goalDetail: .some(nil)) : UserPatch(goal: .some(nil))
            accountSettings.setGoal(patch, for: owner)
        } else if let choice = DirectionProfileGoal(rawValue: id), let patch = Self.goalPatch(for: choice, user: state.user) {
            accountSettings.setGoal(patch, for: owner)
        }
    }

    func retryGoal(_ owner: AccountBinding) -> DirectionProfileAction? {
        guard accountSettings.goalFailure != nil else { return nil }
        return .init(title: Text("Retry"), disabled: accountSettings.isSaving) {
            if isCurrent(owner) { accountSettings.retryGoal(for: owner) }
        }
    }

    func preferences(_ owner: AccountBinding) -> Binding<DirectionProfilePreferences> {
        Binding(get: { currentPreferences }, set: { updated in
            guard isCurrent(owner) else { return }
            let old = currentPreferences
            if old.goal != updated.goal {
                chooseGoal(updated.goal?.rawValue ?? "clear", owner: owner)
            }
            if old.anonymousUsage != updated.anonymousUsage { env.analytics.setOptIn(updated.anonymousUsage) }
            if old.crashReports != updated.crashReports { env.crashReporting.setEnabled(updated.crashReports) }
            if old.largeNumbers != updated.largeNumbers { env.settings.heroNumerals = updated.largeNumbers ? .dots : .thin }
        })
    }

    private var currentPreferences: DirectionProfilePreferences {
        let calendar = planner.calendar
        let now = env.clock.now()
        let wake = planner.draft.nextWake(after: now, calendar: calendar)
        var preferences = DirectionProfilePreferences(
            goal: goal, yearly: false, morning: notifications.isOn(.morningScore), windDown: planner.draft.reminderOn,
            workout: notifications.isOn(.sessionScored), newData: notifications.isOn(.syncStale),
            largeNumbers: env.settings.heroNumerals == .dots, autoAdvance: false, demoData: env.isDemo,
            anonymousUsage: env.analytics.optIn == .optedIn, saveWorkouts: false, caffeine: false, alcohol: false,
            lateMeal: false, stress: false, screen: false,
            bedtime: planner.bedtime.map { NotificationSettingsViewModel.minutes($0, calendar: calendar) } ?? 0,
            wake: NotificationSettingsViewModel.minutes(wake, calendar: calendar))
        preferences.crashReports = env.crashReporting.isEnabled
        return preferences
    }

    func timeZone(_ owner: AccountBinding) -> DirectionProfileEdit {
        let draft = model.timezone ?? ""
        return DirectionProfileEdit(
            id: "timeZone", title: Text("Time zone"), value: model.timezone, detail: model.timezoneDetail,
            busy: accountSettings.isSaving,
            field: .choices {
                var zones = Set(TimeZone.knownTimeZoneIdentifiers)
                if !draft.isEmpty { zones.insert(draft) }
                return zones.sorted().map { .init(id: $0, title: Text(verbatim: $0)) }
            }, draft: draft
        ) { zone in
            guard isCurrent(owner) else { return nil }
            return await accountSettings.setTimeZone(zone, for: owner)?.saveMessage
        }
    }

    func training(_ owner: AccountBinding, openHealth: @escaping () -> Void,
                  export: WorkoutHealthExport? = nil) -> DirectionProfileTraining {
        let export = export ?? .shared
        let autoAdvance = Binding(get: { isCurrent(owner) && env.settings.jumpToNextExercise }, set: {
            if isCurrent(owner) { env.settings.jumpToNextExercise = $0 }
        })
        let allowsLayout = model.showsSessionLayout
        let stored = env.settings.sessionLayout
        let shown = SessionLayout.effective(flagOn: allowsLayout, stored: stored)
        var layout = DirectionProfileEdit(id: "training.sessionLayout", title: Text("session_layout", tableName: "Direction"), value: shown.title,
                                          field: .choices { SessionLayout.allCases.map { .init(id: $0.rawValue, title: Text(verbatim: $0.title)) } },
                                          draft: shown.rawValue)
        if allowsLayout {
            layout.save = { raw in
                if isCurrent(owner), model.showsSessionLayout, let value = SessionLayout(rawValue: raw) { env.settings.sessionLayout = value }
                return nil
            }
        }
        let exportBinding = Binding(get: { isCurrent(owner) && export.isWriting }, set: { enabled in
            guard isCurrent(owner) else { return }
            if enabled {
                Task {
                    guard isCurrent(owner) else { return }
                    await export.turnOn(ifCurrent: { isCurrent(owner) })
                }
            } else {
                export.turnOff()
            }
        })
        let help = export.needsAccess ? DirectionProfileAction(title: Text("open_health", tableName: "Direction"), run: openHealth) : nil
        let detail = String(localized: "Jumps to the next set when you finish an exercise.", locale: locale)
        return DirectionProfileTraining(autoAdvance: autoAdvance, autoAdvanceDetail: detail, layout: layout, export: exportBinding, exportHelp: help)
    }

    func numerals(_ owner: AccountBinding) -> DirectionProfileEdit {
        DirectionProfileEdit(id: "numerals", title: Text("Hero numbers"), value: env.settings.heroNumerals.title,
                             detail: String(localized: "Large numbers on Today, Sleep and Strain.", locale: locale),
                             field: .choices { HeroNumerals.allCases.map { .init(id: $0.rawValue, title: Text(verbatim: $0.title)) } },
                             draft: env.settings.heroNumerals.rawValue) { raw in
            if let value = HeroNumerals(rawValue: raw) { preferences(owner).wrappedValue.largeNumbers = value == .dots }
            return nil
        }
    }
}
