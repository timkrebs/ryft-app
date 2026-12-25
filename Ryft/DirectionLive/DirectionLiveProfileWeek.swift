import Foundation

extension DirectionLiveProfile {
    /// Never address a person by their email, sign-in provider, handle, or a guessed initial.
    static func givenName(_ identity: ProfileIdentity?) -> String? {
        guard let identity, identity.source == .name, !identity.title.contains("@"),
              let components = PersonNameComponentsFormatter().personNameComponents(from: identity.title),
              let first = components.givenName?.trimmingCharacters(in: .whitespacesAndNewlines),
              first.filter(\.isLetter).count > 1, first.allSatisfy({ $0.isLetter || "-’' ".contains($0) }),
              identity.title.split(whereSeparator: \.isWhitespace).contains(where: { $0 == first })
        else { return nil }
        return first
    }

    /// The editor can hold a rejected or queued draft. Summary views use only the last confirmed choice.
    func confirmedGoalID(_ user: User?) -> String? {
        guard let user else { return nil }
        if user.servesGoalDetail, user.goalDetail == nil, user.goal == .bodyComposition {
            return DirectionProfileGoal.bodyComposition.rawValue
        }
        if let choice = Self.goalChoice(for: user) { return choice.rawValue }
        guard user.servesGoalDetail || user.servesBodyFields, user.goalDetail == nil, user.goal == nil else { return nil }
        return "clear"
    }

    func confirmedGoalTitle(_ user: User?) -> String? {
        guard let key = confirmedGoalID(user), key != "clear" else { return nil }
        return DirectionUnwiredNotice.localized(key, locale: locale)
    }

    private var canShowWeek: Bool {
        guard env.reads.ownsRecord, state.user != nil else { return false }
        if env.isDemo { return true }
        return env.auth.isSignedIn && !env.auth.isLeaving && !env.auth.isDeletingAccount
            && model.consentIsCurrent && !model.consentAwaitsConfirmation && !model.withdrawingConsent
            && !env.consent.withdrawalInFlight && env.consent.withdrawnAt == nil && env.consent.withdrawalUnresolvedSince == nil
    }

    func profileWeek(user: User?, goalTitle: String?) -> ProfileWeekData {
        guard user != nil, canShowWeek else { return ProfileWeekData(goalTitle: goalTitle) }
        let boundary = state.pickerDayBoundary
        let calendar = boundary.phoneCalendar
        let today = boundary.today
        let dates = (-6...0).map { DayFormat.shift(today, days: $0, calendar: calendar) }
        let days = dates.map { date in
            let key = DayFormat.string(from: date, calendar: calendar)
            let score = state.repository.latestScore(key)
            return ProfileWeekData.Day(date: date, minutes: score?.day == key ? score?.activeMin : nil)
        }
        _ = env.reads.revision
        var retry: (() async -> Void)?
        if env.reads.states[.history]?.lastError != nil, let first = dates.first {
            let owner = AccountBinding(env)
            retry = {
                guard self.isCurrent(owner), self.canShowWeek, !Task.isCancelled,
                      calendar.isDate(self.env.clock.now(), inSameDayAs: today) else { return }
                try? await self.state.repository.refreshHistory(from: first, to: today, mode: .latest, userInitiated: true)
            }
        }
        return ProfileWeekData(days: days, calendar: calendar, goalTitle: goalTitle, retry: retry)
    }
}
