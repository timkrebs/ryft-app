import Foundation
import Testing
import UserNotifications
@testable import Ryft

@MainActor
struct NotificationsReminderPageTests {
    @Test func toggleAndTimeUpdateScheduledJournalRequests() async throws {
        let rig = ReminderPageRig()
        await rig.model.load()

        rig.model.setJournalReminder(on: false)
        #expect(rig.store.current == JournalReminderSettings(on: false, minute: 9 * 60))
        try await rig.afterDebounce { rig.journalRequests.isEmpty }

        rig.model.setJournalReminder(on: true)
        #expect(rig.store.current == .default)
        try await rig.afterDebounce { rig.journalRequests.count == 3 }
        let request = try #require(rig.journalRequests.first)
        #expect((request.trigger as? UNCalendarNotificationTrigger)?.dateComponents.hour == 9)

        let time = NotificationSettingsViewModel.date(10 * 60 + 17, now: rig.clock.now())
        rig.model.setJournalReminderTime(time)
        #expect(rig.store.current == JournalReminderSettings(on: true, minute: 10 * 60 + 17))
        try await rig.afterDebounce {
            rig.journalRequests.count == 3 && rig.journalRequests.allSatisfy {
                let time = ($0.trigger as? UNCalendarNotificationTrigger)?.dateComponents
                return time?.hour == 10 && time?.minute == 17
            }
        }
        #expect(rig.journalRequests.contains { $0.identifier == request.identifier })

        rig.model.setJournalReminder(on: false)
        #expect(rig.store.current == JournalReminderSettings(on: false, minute: 10 * 60 + 17))
        try await rig.afterDebounce { rig.journalRequests.isEmpty }
    }

    @Test func freshStoreReadsSavedReminder() {
        let env = AppEnvironment.test()
        let settings = JournalReminderSettings(on: false, minute: 11 * 60 + 12)
        #expect(JournalReminderStore(env: env).set(settings))
        #expect(JournalReminderStore(env: env).current == settings)
    }

    @Test func demoReminderPersistsSeparatelyWithoutScheduling() async throws {
        let accountEnv = AppEnvironment.test()
        let account = try #require(accountEnv.auth.accountID)
        let accountSettings = JournalReminderSettings(on: false, minute: 7 * 60)
        #expect(JournalReminderStore(env: accountEnv).set(accountSettings))
        let accountKey = JournalReminderStore.key(account)
        let accountData = try #require(accountEnv.defaults.data(forKey: accountKey))

        let notifier = MockNotifier()
        notifier.status = .authorized
        let state = AppState.preview(flags: [.notificationsReminders: true], notifier: notifier, defaults: accountEnv.defaults)
        let scheduler = state.reminders
        let journal = journalPreviewStore(state)
        scheduler.connect(journal: journal)
        let store = scheduler.journalSettings
        #expect(store.current == .default)

        let onChange = store.onChange
        var changes = 0
        store.onChange = {
            changes += 1
            onChange?()
        }
        let demoSettings = JournalReminderSettings(on: true, minute: 10 * 60 + 17)
        #expect(store.set(demoSettings))
        #expect(changes == 0)
        #expect(state.env.defaults.data(forKey: accountKey) == accountData)
        let demoData = try #require(state.env.defaults.data(forKey: "notifications.journalDemo"))
        #expect(try JSONDecoder().decode(JournalReminderSettings.self, from: demoData) == demoSettings)
        #expect(JournalReminderStore(env: state.env).current == demoSettings)

        await scheduler.rescheduleNow()
        #expect(notifier.adds == 0)
        JournalReminderStore.wipe(defaults: state.env.defaults)
        #expect(state.env.defaults.data(forKey: accountKey) == nil)
        #expect(state.env.defaults.data(forKey: "notifications.journalDemo") == demoData)
    }

    @Test(arguments: [UNAuthorizationStatus.notDetermined, .denied, .provisional])
    func flagOffKeepsRolloutWithoutPinnedPermission(_ status: UNAuthorizationStatus) async {
        let notifier = MockNotifier()
        notifier.status = status
        let env = AppEnvironment.test(notifier: notifier, flags: [.notificationsReminders: false, .pushEnabled: false])
        let model = NotificationSettingsViewModel(state: AppState(env: env), push: PushRegistrar(env: env))
        await model.load()

        #expect(model.mode == .rollingOut)
        #expect(!model.showsSwitches)
        #expect(model.pagePermission == nil)
    }

    @Test func rolloutUsesProvisionalPermissionAndSavesBeforeAsking() async throws {
        let notifier = MockNotifier()
        notifier.status = .provisional
        notifier.grants = false
        let env = AppEnvironment.test(notifier: notifier, flags: [.notificationsReminders: true, .pushEnabled: false])
        let state = AppState(env: env)
        let model = NotificationSettingsViewModel(state: state, push: PushRegistrar(env: env))
        await model.load()
        #expect(model.mode == .rollingOut && model.pagePermission == .notAsked)

        model.setJournalReminder(on: false)
        #expect(notifier.authorizationPrompts == 0)
        model.setJournalReminder(on: true)
        #expect(state.reminders.journalSettings.current?.on == true)
        #expect(notifier.authorizationPrompts == 0)
        try #require(await eventually { model.pagePermission == .denied })
        #expect(notifier.authorizationPrompts == 1)
        #expect(state.reminders.journalSettings.current?.on == true)
    }
}

@MainActor
private final class ReminderPageRig {
    let clock: TestClock
    let notifier: MockNotifier
    let state: AppState
    let journal: JournalStore
    let model: NotificationSettingsViewModel

    init() {
        let now = Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 22, hour: 8)) ?? .now
        let clock = TestClock(now: now)
        let notifier = MockNotifier()
        notifier.status = .authorized
        let env = AppEnvironment.test(clock: clock, notifier: notifier, flags: [.notificationsReminders: true])
        env.persistence.saveDocument(MockJournal.behaviors, key: JournalStore.behaviorsKey, at: now)
        let state = AppState(env: env)
        let journal = JournalStore(state: state)
        self.clock = clock
        self.notifier = notifier
        self.state = state
        self.journal = journal
        model = NotificationSettingsViewModel(state: state, push: PushRegistrar(env: env))
        state.reminders.connect(journal: journal)
    }

    var store: JournalReminderStore { state.reminders.journalSettings }

    var journalRequests: [UNNotificationRequest] {
        notifier.requests.filter { $0.identifier.hasPrefix(ReminderKind.journal.prefix) }
    }

    func afterDebounce(_ settled: () -> Bool) async throws {
        let passes = state.reminders.passes
        try #require(await eventually { clock.pendingSleeps > 0 })
        clock.advance(by: ReminderScheduler.debounce)
        try #require(await eventually { state.reminders.passes > passes && settled() })
    }
}
