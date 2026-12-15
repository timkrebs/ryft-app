import SwiftUI

extension DirectionLiveProfile {
    static let wireGoals: [(DirectionProfileGoal, UserGoal)] = [
        (.healthy, .health), (.endurance, .endurance), (.strength, .strength), (.bodyComposition, .bodyComposition), (.performance, .performance),
    ]

    var goalOptions: [DirectionProfileEdit.Option] {
        guard state.user?.servesBodyFields == true else { return [] }
        return Self.wireGoals.map { .init(id: $0.0.rawValue, title: Text($0.0.title, tableName: "Direction")) }
            + [.init(id: "clear", title: Text("Skip for now"))]
    }

    private var goal: DirectionProfileGoal? { Self.wireGoals.first { $0.1 == accountSettings.goal }?.0 }

    var goalID: String? {
        if let goal { return goal.rawValue }
        return accountSettings.goal == nil && state.user?.servesBodyFields == true ? "clear" : nil
    }

    func chooseGoal(_ id: String, owner: AccountBinding) {
        guard id == "clear" || Self.wireGoals.contains(where: { $0.0.rawValue == id }) else { return }
        preferences(owner).wrappedValue.goal = DirectionProfileGoal(rawValue: id)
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
                let wire = Self.wireGoals.first { $0.0 == updated.goal }?.1
                accountSettings.setGoal(wire, for: owner)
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
