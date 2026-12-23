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
        return DirectionProfileNotifications(categories: categories, windDown: reminder(owner), saving: notifications.saving,
                                             permission: notificationPermission(owner), note: outbox.note(fields, locale: locale) ?? note,
                                             failure: notifications.draftFailure?.message, retry: retry,
                                             load: { if isCurrent(owner) { await notifications.load() } })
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
