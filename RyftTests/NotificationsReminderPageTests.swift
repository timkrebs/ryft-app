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

    // MARK: Codex #167 round 1

    /// (1) The toggle's first pass reads "not asked" while the system alert is up; the grant then schedules the reminder
    /// without an app active, with `push.enabled` off. (2) It asks for local permission only: no APNs registration.
    @Test func grantAfterTheTogglesFirstPassSchedulesTheReminder() async throws {
        let rig = ReminderPageRig(status: .notDetermined, pushEnabled: false)
        rig.store.set(JournalReminderSettings(on: false, minute: 9 * 60))
        await rig.model.load()
        var passedWhileAsking = false
        rig.notifier.beforeAnswer = {
            rig.notifier.beforeAnswer = nil
            await rig.state.reminders.rescheduleNow()
            passedWhileAsking = true
        }

        rig.model.setJournalReminder(on: true)
        try #require(await eventually { passedWhileAsking })
        #expect(rig.journalRequests.isEmpty)
        // No app active: only the page's own trigger after the answer. The clock moves until its debounced pass ran.
        try #require(await eventually {
            rig.clock.advance(by: ReminderScheduler.debounce)
            return rig.journalRequests.count == 3
        })
        #expect(rig.notifier.authorizationPrompts == 1)
        #expect(!rig.notifier.registeredForRemote)
    }

    /// (2) Demo data never prompts, never offers the prompt, and leaves the installation's permission as it is.
    @Test func demoDataNeverAsksForPermission() async {
        let notifier = MockNotifier()
        let state = AppState.preview(flags: [.notificationsReminders: true, .pushEnabled: true], notifier: notifier)
        #expect(state.isDemo)
        let model = NotificationSettingsViewModel(state: state, push: PushRegistrar(env: state.env))
        await model.load()
        #expect(model.pagePermission == nil)

        model.setJournalReminder(on: false)
        model.setJournalReminder(on: true)
        await model.allow()
        await Task.yield()
        #expect(notifier.authorizationPrompts == 0)
        #expect(notifier.status == .notDetermined && !notifier.registeredForRemote)
    }

    /// (3) The journal load follows the effective flag: a rollout that arrives while the page is open loads it.
    @Test func lateRolloutLoadsTheJournal() async {
        let env = AppEnvironment.test(flags: [.notificationsReminders: false])
        let state = AppState(env: env)
        let journal = JournalStore(state: state)
        let model = NotificationSettingsViewModel(state: state, push: PushRegistrar(env: env))
        let before = model.journalLoadKey(journal)
        await model.loadJournalIfNeeded(journal)
        #expect(journal.availability == .unknown)

        (env.flags as? StaticFlags)?.overrides[.notificationsReminders] = true
        #expect(model.journalLoadKey(journal) != before)
        await model.loadJournalIfNeeded(journal)
        #expect(journal.availability != .unknown)
    }

    /// Copilot #167: a first read offline, with no cache, leaves the journal unknown (no reminder row); back online, the
    /// page's load key changes and the journal is asked again.
    @Test func reconnectingRetriesAnUnknownJournal() async {
        let env = AppEnvironment.test(flags: [.notificationsReminders: true], online: false)
        let state = AppState(env: env)
        let journal = JournalStore(state: state)
        let model = NotificationSettingsViewModel(state: state, push: PushRegistrar(env: env))
        let offline = model.journalLoadKey(journal)
        await model.loadJournalIfNeeded(journal)
        #expect(journal.availability == .unknown)

        env.connectivityMonitor.update(true)
        #expect(model.journalLoadKey(journal) != offline)
        await model.loadJournalIfNeeded(journal)
        #expect(journal.availability != .unknown)
    }
}

/// (4) Spring-forward in Europe/Berlin (2027-03-28, 02:00 → 03:00): a skipped minute fires at the time after the gap, and
/// that time is checked against quiet hours once more.
@MainActor
struct ReminderDSTGapTests {
    let berlin: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        return calendar
    }()
    let gapDay = DateComponents(year: 2027, month: 3, day: 28)

    @Test func reminderTimeInTheGapFiresAfterIt() throws {
        let fire = try #require(QuietWindow.firstAllowed(day: gapDay, minute: 2 * 60 + 30, quiet: nil, daytime: nil,
                                                         calendar: berlin))
        #expect(fire == DateComponents(year: 2027, month: 3, day: 28, hour: 3, minute: 30))
    }

    @Test func gapTimeResolvedIntoQuietHoursMovesToTheirEnd() throws {
        let quiet = QuietHours(from: "03:00", to: "07:00")
        let fire = try #require(QuietWindow.firstAllowed(day: gapDay, minute: 2 * 60 + 30, quiet: quiet, daytime: nil,
                                                         calendar: berlin))
        #expect(fire == DateComponents(year: 2027, month: 3, day: 28, hour: 7, minute: 0))
    }

    @Test func quietHoursEndingInTheGapFireAfterIt() throws {
        let quiet = QuietHours(from: "22:00", to: "02:30")
        let fire = try #require(QuietWindow.firstAllowed(day: gapDay, minute: 1 * 60, quiet: quiet, daytime: nil,
                                                         calendar: berlin))
        #expect(fire == DateComponents(year: 2027, month: 3, day: 28, hour: 3, minute: 30))
    }

    @Test func journalPlanTriggersMatchARealMinute() throws {
        let now = try #require(berlin.date(from: DateComponents(year: 2027, month: 3, day: 27, hour: 12)))
        let wish = JournalReminderPlan.wish(JournalReminderSettings(on: true, minute: 2 * 60 + 15), habits: true,
                                            answered: { _ in nil }, allowed: true, quiet: nil, account: "a", now: now,
                                            calendar: berlin)
        guard case .these(let reminders) = wish else { Issue.record("unknown wish"); return }
        let gap = try #require(reminders.first { $0.fire.day == 28 })
        #expect(gap.fire.hour == 3 && gap.fire.minute == 15)
        let trigger = try #require(gap.request.trigger as? UNCalendarNotificationTrigger)
        #expect(trigger.dateComponents.hour == 3 && trigger.dateComponents.minute == 15)
    }
}

@MainActor
private final class ReminderPageRig {
    let clock: TestClock
    let notifier: MockNotifier
    let state: AppState
    let journal: JournalStore
    let model: NotificationSettingsViewModel

    init(status: UNAuthorizationStatus = .authorized, pushEnabled: Bool = false) {
        let now = Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 22, hour: 8)) ?? .now
        let clock = TestClock(now: now)
        let notifier = MockNotifier()
        notifier.status = status
        let env = AppEnvironment.test(clock: clock, notifier: notifier,
                                      flags: [.notificationsReminders: true, .pushEnabled: pushEnabled])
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
