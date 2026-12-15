import SwiftUI

extension DirectionLiveProfile {
    func notificationInput(_ owner: AccountBinding) -> DirectionProfileNotifications {
        let categories = notifications.shownCategories.map { category in
            let editable = notifications.showsSwitches || notifications.rolloutSwitches.contains(category)
            return DirectionProfileNotifications.Category(
                id: category.rawValue, title: Text(verbatim: NotificationSettingsViewModel.title(category)),
                detail: NotificationSettingsViewModel.detail(category), isOn: editable ? notificationBinding(category, owner: owner) : nil)
        }
        let retry = notifications.canRetry ? DirectionProfileAction(title: Text("Retry"), disabled: notifications.saving) {
            Task { if isCurrent(owner) { await notifications.retry() } }
        } : nil
        let note: String? = switch (notifications.mode, notifications.pagePermission) {
        case (_, .denied): String(localized: "Notifications are off in iOS Settings", locale: locale)
        case (.rollingOut, _): String(localized: "Notifications are being rolled out", locale: locale)
        default: nil
        }
        return DirectionProfileNotifications(
            categories: categories, saving: notifications.saving, permission: notificationPermission(owner), note: note,
            edits: notifications.showsSwitches ? quietHours(owner) : [], failure: notifications.draftFailure?.message, retry: retry,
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
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
            }
        case .allowed, nil: return nil
        }
    }

    private func notificationBinding(_ category: NotificationCategory, owner: AccountBinding) -> Binding<Bool> {
        Binding(get: { notifications.isOn(category) }, set: { changeCategory(category, on: $0, owner: owner) })
    }

    private func changeCategory(_ category: NotificationCategory, on: Bool, owner: AccountBinding) {
        guard notifications.showsSwitches || notifications.rolloutSwitches.contains(category) else { return }
        Task {
            guard isCurrent(owner), notifications.isOn(category) != on else { return }
            await notifications.set(category, on: on)
        }
    }

    private func quietHours(_ owner: AccountBinding) -> [DirectionProfileEdit] {
        let active = notifications.quietHoursOn
        let onOff: [DirectionProfileEdit.Option] = [.init(id: "off", title: Text("Off")), .init(id: "on", title: Text("On"))]
        let hours = DirectionProfileEdit(id: "quietHours", title: Text("Quiet hours"), value: active
            ? String(localized: "On", locale: locale) : String(localized: "Off", locale: locale),
            busy: notifications.saving, field: .choices { onOff }, draft: active ? "on" : "off") { raw in
            guard isCurrent(owner), !notifications.saving else { return nil }
            await notifications.setQuietHours(on: raw == "on")
            return notifications.draftFailure?.message
        }
        guard active else { return [hours] }
        return [hours, quietTime(Text("From"), id: "quietFrom", date: notifications.quietFrom, owner: owner, save: notifications.setQuietFrom),
                quietTime(Text("To"), id: "quietTo", date: notifications.quietTo, owner: owner, save: notifications.setQuietTo)]
    }

    private func quietTime(_ title: Text, id: String, date: Date, owner: AccountBinding,
                           save: @escaping (Date) async -> Void) -> DirectionProfileEdit {
        let minute = NotificationSettingsViewModel.minutes(date)
        return DirectionProfileEdit(id: id, title: title, value: DirectionDetailFormat.clock(minutes: minute), busy: notifications.saving,
                                    field: .time, draft: String(minute)) { raw in
            guard isCurrent(owner), !notifications.saving, let selected = Int(raw) else { return nil }
            await save(NotificationSettingsViewModel.date(selected, now: env.clock.now()))
            return notifications.draftFailure?.message
        }
    }
}
