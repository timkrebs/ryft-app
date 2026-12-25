import SwiftUI

extension DirectionLiveProfile {
    func notificationInput(_ owner: AccountBinding) -> DirectionProfileNotifications {
        let shown = state.user == nil ? [] : notifications.shownCategories
        let switches = state.user == nil ? [] : notifications.switchCategories
        let featured: [NotificationCategory] = [.morningScore, .sessionScored]
        let categories = (featured + shown.filter { !featured.contains($0) }).map { category in
            let title: Text
            let detail: String
            switch category {
            case .morningScore:
                title = Text("morning_summary", tableName: "Direction")
                detail = DirectionUnwiredNotice.localized("when_your_scores_are_ready", locale: locale)
            case .sessionScored:
                title = Text("workout_summary", tableName: "Direction")
                detail = DirectionUnwiredNotice.localized("after_a_workout_is_saved", locale: locale)
            default:
                title = Text(verbatim: NotificationSettingsViewModel.title(category, locale: locale))
                detail = NotificationSettingsViewModel.detail(category, locale: locale)
            }
            return DirectionProfileNotifications.Category(id: category.rawValue, title: title, detail: detail,
                                                          isOn: switches.contains(category) ? notificationBinding(category, owner: owner) : nil)
        }
        let retry = notifications.canRetry ? DirectionProfileAction(title: Text("Retry"), disabled: notifications.saving) {
            Task { if isCurrent(owner) { await notifications.retry() } }
        } : nil
        let note: String? = if notifications.mode == .rollingOut {
            String(localized: LocalizedStringResource("We’re rolling out notifications gradually", locale: locale))
        } else if notifications.pagePermission == .denied {
            String(localized: "Notifications are turned off in iOS Settings", locale: locale)
        } else {
            nil
        }
        let fields = Set(NotificationCategory.allCases.map { ProfileChange.Field.category($0.rawValue) }).union([.quiet])
        return DirectionProfileNotifications(categories: categories, quietHours: quietInput(owner),
                                             windDown: reminder(owner), saving: notifications.saving,
                                             permission: notificationPermission(owner), note: outbox.note(fields, locale: locale) ?? note,
                                             failure: notifications.draftFailure?.message, retry: retry,
                                             load: { if isCurrent(owner) { await notifications.load() } })
    }

    private func quietInput(_ owner: AccountBinding) -> ProfileQuietHoursInput? {
        func window(_ quiet: QuietHours) -> ProfileQuietWindow? {
            guard let from = QuietWindow.minutes(quiet.from), let to = QuietWindow.minutes(quiet.to) else { return nil }
            return ProfileQuietWindow(from: from, to: to).active
        }
        guard state.user != nil, notifications.showsSwitches,
              let proposed = window(NotificationSettingsViewModel.defaultQuietHours) else { return nil }
        return ProfileQuietHoursInput(current: notifications.prefs.quietHours.flatMap(window), suggested: proposed) { selection in
            guard isCurrent(owner), state.user != nil, notifications.showsSwitches, !notifications.saving else { return }
            func clock(_ minute: Int) -> String { String(format: "%02d:%02d", minute / 60, minute % 60) }
            if let selection, !(0..<1440).contains(selection.from) || !(0..<1440).contains(selection.to) { return }
            await notifications.setQuietHours(selection?.active.map { QuietHours(from: clock($0.from), to: clock($0.to)) })
        }
    }

    private func notificationPermission(_ owner: AccountBinding) -> DirectionProfileAction? {
        switch notifications.pagePermission {
        case .notAsked:
            return .init(title: Text("Allow notifications")) {
                Task { if isCurrent(owner) { await notifications.allow() } }
            }
        case .denied:
            return .init(title: Text("Open Settings")) {
                if isCurrent(owner), let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
            }
        case .allowed, nil: return nil
        }
    }

    private func notificationBinding(_ category: NotificationCategory, owner: AccountBinding) -> Binding<Bool> {
        Binding(get: { isCurrent(owner) && notifications.isOn(category) }, set: { on in
            Task {
                guard isCurrent(owner), notifications.switchCategories.contains(category), notifications.isOn(category) != on else { return }
                await notifications.set(category, on: on)
            }
        })
    }
}
