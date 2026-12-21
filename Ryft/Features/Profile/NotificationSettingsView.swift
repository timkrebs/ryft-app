import SwiftUI
import UIKit
import UserNotifications

/// Profile → Notifications. Wrapper builds the model from the screen models.
struct NotificationSettingsView: View {
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        NotificationSettingsScreen(model: NotificationSettingsViewModel(state: state, push: screens.push), journal: screens.journal)
            .analyticsScreen(.notificationSettings)
    }
}

/// Profile → Notifications in Nocturne (PR 6 C §4.7): what RYFT may tell the user, and when not to.
///
/// - Rolling out (`push.enabled` off for the account): a notice and the four server categories as rows to read; with
///   `notifications.reminders` on, "No new data" is a switch instead (the on-device fallback sends it already).
/// - Otherwise "Notify me about" (a switch per category, its sentence under the title) and "Quiet hours" (a switch, then
///   From and Until as time chips while it's on; from AX1 the chips go under their titles). The values are the account's as
///   last loaded (`AppState.user`), so the page reads the same offline. A server save disables those switches and chips
///   (35 %, §4.7). A change RYFT refuses or that can't be sent (offline) goes back, and a notice under
///   its group says so, with the status and request ID as its caption.
/// - Not asked yet: a notice and the pinned "Allow notifications". Off in iOS Settings: a notice (the switches stay, the
///   choices are kept) and the pinned "Open Settings".
private struct NotificationSettingsScreen: View {
    @State var model: NotificationSettingsViewModel
    let journal: JournalStore
    /// The switch whose change is on its way: a category's raw value, or `quietKey`.
    @State private var pending: String?
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    private static let quietKey = "quietHours"

    var body: some View {
        SubpageScaffold(Text("Notifications")) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                if model.showsSwitches {
                    permission
                    if model.remindersEnabled { reminders }
                    categories
                    if let failure = model.failure, !failure.quietHours { notice(failure) }
                    quietHours
                    if let failure = model.failure, failure.quietHours { notice(failure) }
                } else {
                    rollout
                }
            }
            .animation(Theme.Motion.respecting(reduceMotion), value: model.backgroundHint != nil)
            .animation(Theme.Motion.respecting(reduceMotion), value: journal.availability)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { pinned }
        .task(id: model.journalLoadKey(journal)) { await model.loadJournalIfNeeded(journal) }
        .task { await model.load() }
        .onChange(of: model.pagePermission) { previous, current in
            if previous == .denied && current != .denied { model.announcesDenial = false }
        }
    }

    // MARK: permission

    @ViewBuilder
    private var permission: some View {
        switch model.pagePermission {
        case .allowed, nil:
            EmptyView()
        case .notAsked:
            InlineMessage(message: String(localized: "RYFT hasn’t asked for notification permission yet."), systemImage: "bell",
                          caption: model.remindersEnabled ? String(localized: "Allow notifications to receive the updates you choose below.") : nil,
                          announces: false, readsAsOne: true)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("notifications.notAsked")
        case .denied:
            InlineMessage(message: String(localized: "Notifications are turned off in iOS Settings"), systemImage: "bell.slash",
                          caption: String(localized: "We’ll keep your choices even if you turn notifications off."),
                          announces: model.remindersEnabled && model.announcesDenial, readsAsOne: true)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("notifications.denied")
        }
    }

    /// The page's one action, pinned: ask now, or go to iOS Settings.
    @ViewBuilder
    private var pinned: some View {
        switch model.pagePermission {
        case .notAsked:
            PinnedActionBar {
                PillButton(Text("Allow notifications"), systemImage: "bell") { await model.allow() }
                    .accessibilityIdentifier("notifications.allow")
            }
        case .denied:
            PinnedActionBar {
                PillButton(Text("Open Settings"), systemImage: PillButton.Icon.linkOut) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
                .accessibilityHint(model.remindersEnabled ? GroupedRow.outsideLinkHint : Text(verbatim: ""))
                .accessibilityIdentifier("notifications.openSettings")
            }
        case .allowed, nil:
            EmptyView()
        }
    }

    // MARK: rolling out

    /// `push.enabled` is off for this account: what will come, as a list to read.
    private var rollout: some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
            if model.remindersEnabled { permission }
            InlineMessage(message: String(localized: "We’re rolling out notifications gradually"), systemImage: "bell",
                          caption: String(localized: "You’ll see a message here when notifications are available."),
                          announces: false, readsAsOne: true)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("notifications.rollingOut")
            if model.remindersEnabled { reminders }
            // What this iPhone can already send ("No new data", the on-device fallback): a switch, as when rolled out.
            if !model.rolloutSwitches.isEmpty {
                GroupedCard(Text("Notify me about")) {
                    ForEach(model.rolloutSwitches) { categoryToggle($0) }
                }
                if let failure = model.failure { notice(failure) }
            }
            GroupedCard(Text("You'll get")) {
                ForEach(model.rolloutRows) { category in
                    RolloutRow(title: Text(NotificationSettingsViewModel.title(category)),
                               detail: Text(NotificationSettingsViewModel.detail(category)))
                }
            }
        }
    }

    // MARK: reminders

    @ViewBuilder private var reminders: some View {
        if let backgroundHint = model.backgroundHint {
            backgroundNotice(backgroundHint)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("notifications.background")
                .transition(.opacity)
        }
        if journal.availability == .live {
            journalReminder.transition(.opacity)
        }
    }

    private func backgroundNotice(_ hint: BackgroundHint) -> InlineMessage {
        switch hint {
        case .refreshOff:
            InlineMessage(message: String(localized: "Background App Refresh is off for RYFT"),
                          systemImage: "arrow.triangle.2.circlepath",
                          caption: String(localized:
                              "RYFT may not sync while it’s closed. Turn on Background App Refresh in iOS Settings or open RYFT to sync."),
                          action: (String(localized: "Open Settings"), {
                              if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                          }), actionIdentifier: "notifications.background.openSettings", actionLinkHint: GroupedRow.outsideLinkHint,
                          severity: .attention, announces: false, readsAsOne: false)
        case .restricted:
            InlineMessage(message: String(localized: "Background App Refresh is restricted on this iPhone"),
                          systemImage: "arrow.triangle.2.circlepath",
                          caption: String(localized: "Screen Time or a device profile limits Background App Refresh. Open RYFT to sync your data."),
                          announces: false, readsAsOne: false)
        case .lowPower:
            InlineMessage(message: String(localized: "Low Power Mode is on"), systemImage: "battery.25percent",
                          caption: String(localized: "iOS pauses background refresh while it's on, so RYFT may sync less often. Background refresh resumes when you turn Low Power Mode off."),
                          announces: false, readsAsOne: false)
        }
    }

    private var journalReminder: some View {
        GroupedCard(Text("Journal")) {
            // Reads as the category switches do: title and detail as the label, then on or off. Local: never waits for a
            // server save.
            GroupedRow.toggle(Text("Journal reminder"), detail: Text("Asks about yesterday, if you haven't answered yet."),
                              identifier: "notifications.journalReminder",
                              isOn: Binding(get: { model.journalReminderOn }, set: { model.setJournalReminder(on: $0) }))
            if model.journalReminderOn {
                ValueChipRow(Text("Remind me at"), role: .row) {
                    ValueChip(Text("Remind me at"), date: Binding(get: { model.journalReminderTime },
                                                                set: { model.setJournalReminderTime($0) }),
                              displayedComponents: .hourAndMinute)
                }
                .accessibilityIdentifier("notifications.journalReminder.time")
                if journal.enabledBehaviors.isEmpty {
                    JournalReminderNote(message: Text("No habits chosen yet, so nothing is sent."), systemImage: "checklist",
                                        identifier: "notifications.journalReminder.noHabits", choosesHabits: true)
                } else if let end = model.journalQuietHoursEnd {
                    let time = end.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale))
                    JournalReminderNote(message: Text("We’ll remind you at \(time), when quiet hours end."), systemImage: "moon",
                                        identifier: "notifications.journalReminder.quiet")
                }
            }
        }
    }

    // MARK: switches

    /// A change is on its way: nothing else can change meanwhile (the model rolls a refused one back to what was saved).
    private var inFlight: Bool { pending != nil || model.saving }

    private func notice(_ failure: NotificationSettingsFailure) -> some View {
        InlineMessage(message: failure.message, systemImage: "exclamationmark.circle", caption: failure.details)
            .textSelection(.enabled)
    }

    /// One switch per category the last `GET /v1/me` served (`NotificationPrefs.shownCategories`), never the app's own list:
    /// "Plan changes" (`COACH_GUARDRAIL`) only while the account is served it.
    private var categories: some View {
        GroupedCard(Text("Notify me about")) {
            ForEach(model.shownCategories) { categoryToggle($0) }
        }
    }

    private func categoryToggle(_ category: NotificationCategory) -> some View {
        GroupedRow.toggle(Text(NotificationSettingsViewModel.title(category)),
                          detail: Text(NotificationSettingsViewModel.detail(category)),
                          identifier: "notifications.\(category.rawValue)",
                          isOn: change(category.rawValue, get: { model.isOn(category) },
                                       set: { await model.set(category, on: $0) }))
            .disabled(inFlight)
    }

    private var quietHours: some View {
        GroupedCard(Text("Quiet hours"),
                    footer: Text("Times are local. Choose the same start and end time to turn quiet hours off. A later start than end means quiet hours run overnight.")) {
            GroupedRow.toggle(Text("Pause at night"),
                              detail: Text("Quiet hours don’t affect bedtime or wake-up alerts. Your morning summary may arrive afterwards."),
                              identifier: "notifications.quietHours",
                              isOn: change(Self.quietKey, get: { model.quietHoursOn }, set: { await model.setQuietHours(on: $0) }))
                .disabled(inFlight)
            if model.quietHoursOn {
                ValueChipRow(Text("From"), role: .row) {
                    timeChip(Text("From"), get: { model.quietFrom }, set: { await model.setQuietFrom($0) })
                }
                ValueChipRow(Text("Until"), role: .row) {
                    timeChip(Text("Until"), get: { model.quietTo }, set: { await model.setQuietTo($0) })
                }
            }
        }
    }

    /// A time chip: each value the wheel stops on is saved; only the latest save's answer shows (the model). Disabled and at
    /// 35 % while a change is on its way, as the switches are.
    private func timeChip(_ label: Text, get: @escaping () -> Date, set: @escaping (Date) async -> Void) -> some View {
        ValueChip(label, date: Binding(get: get, set: { date in Task { await set(date) } }), displayedComponents: .hourAndMinute)
            .disabled(inFlight)
            .opacity(inFlight ? GroupedListSpec.disabledOpacity : 1)
    }

    /// A switch's binding: the model's value; a change marks the switch pending while it's saved. One change at a time
    /// (the model rolls a refused change back to the values before it), so a tap on another switch meanwhile does nothing.
    private func change(_ key: String, get: @escaping () -> Bool, set: @escaping (Bool) async -> Void) -> Binding<Bool> {
        Binding(get: get, set: { on in
            guard pending == nil, !model.saving else { return }
            pending = key
            Task {
                await set(on)
                pending = nil
            }
        })
    }
}

/// A neutral note at the foot of the Journal card, with a separate accessibility element for its link.
private struct JournalReminderNote: View {
    let message: Text
    let systemImage: String
    let identifier: String
    var choosesHabits = false

    @ScaledMetric(relativeTo: .callout) private var glyphSize = InlineMessageSpec.glyphSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: InlineMessageSpec.glyphGap) {
                Image(systemName: systemImage)
                    .font(.system(size: glyphSize))
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
                message
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(identifier)
            if choosesHabits {
                NavigationLink(value: ProfileRoute.journal) { Text("Choose habits") }
                    .ryftLink()
                    .accessibilityRemoveTraits(.isButton)
                    .accessibilityAddTraits(.isLink)
                    .accessibilityHint(Text("Opens Journal in Profile"))
                    .accessibilityIdentifier("notifications.journalReminder.chooseHabits")
            }
        }
        .padding(.horizontal, GroupedListSpec.rowInset)
        .padding(.vertical, GroupedListSpec.textPadding / 2)
        .frame(maxWidth: .infinity, minHeight: GroupedListSpec.rowMinHeight, alignment: .leading)
        .groupedRowHairline()
    }
}

/// A category while notifications are being rolled out: its title and its sentence as a row to read, one element that
/// VoiceOver reads title first (no switch, nothing to tap).
private struct RolloutRow: View {
    let title: Text
    let detail: Text

    var body: some View {
        GroupedRowLabel(title, detail: detail)
            .groupedRowHairline()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(detail)
            .accessibilityAddTraits(.isStaticText)
    }
}

// MARK: - previews (dark only)

@MainActor
private func notificationsPreview(_ status: UNAuthorizationStatus, rolledOut: Bool = true, quietHours: Bool = false,
                                  planChanges: Bool = false, size: DynamicTypeSize = .large) -> some View {
    let notifier = MockNotifier()
    notifier.status = status
    // The account's page: Demo data never shows the iOS permission.
    // Without the local reminders (`reminderPreview` shows them).
    let state = AppState.preview(flags: [.pushEnabled: rolledOut, .notificationsReminders: false], notifier: notifier, demo: false)
    if let api = state.env.api as? MockPlatformAPI {
        let config = api.remoteConfig
        var flags = config.flags
        flags[FeatureFlag.todayRecommendation.rawValue] = planChanges
        api.remoteConfig = RemoteConfig(flags: flags, evaluatedAt: config.evaluatedAt, ttlSec: config.ttlSec,
                                        privacyPolicyVersion: config.privacyPolicyVersion, privacyPolicyUrl: config.privacyPolicyUrl)
        if quietHours {
            api.prefs = NotificationPrefs(categories: api.prefs.categories, quietHours: NotificationSettingsViewModel.defaultQuietHours)
        }
    }
    return NavigationStack { NotificationSettingsView() }
        .previewEnvironment(state)
        .toggleStyle(.ryft)
        .dynamicTypeSize(size)
}

#Preview("Notifications · allowed") { notificationsPreview(.authorized) }
#Preview("Notifications · rolling out") { notificationsPreview(.authorized, rolledOut: false) }
#Preview("Notifications · off in iOS") { notificationsPreview(.denied) }
#Preview("Notifications · not asked") { notificationsPreview(.notDetermined) }
#Preview("Notifications · AX3") { notificationsPreview(.authorized, size: .accessibility3) }
#Preview("Notifications · quiet hours") { notificationsPreview(.authorized, quietHours: true) }
#Preview("Notifications · quiet hours · AX3") { notificationsPreview(.authorized, quietHours: true, size: .accessibility3) }
#Preview("Notifications · plan changes") { notificationsPreview(.authorized, planChanges: true) }
#Preview("Notifications · plan changes · AX3") {
    notificationsPreview(.authorized, planChanges: true, size: .accessibility3)
}
#Preview("Notifications · plan changes · German") {
    notificationsPreview(.authorized, planChanges: true).environment(\.locale, Locale(identifier: "de_DE"))
}
#Preview("Notifications · plan changes, rolling out") {
    notificationsPreview(.authorized, rolledOut: false, planChanges: true)
}

#if DEBUG
@MainActor
private func reminderPreview(_ status: UNAuthorizationStatus = .authorized, rolledOut: Bool = true,
                             on: Bool = true, noHabits: Bool = false, quietHours: Bool = false,
                             background: BackgroundAvailability? = nil, size: DynamicTypeSize = .large) -> some View {
    let notifier = MockNotifier()
    notifier.status = status
    let minute = quietHours ? 6 * 60 + 30 : JournalReminderSettings.default.minute
    // Simultaneous previews seed different choices without sharing a defaults key.
    let defaults = UserDefaults(suiteName: "ryft.preview.notifications.\(on).\(minute)")
    let state = AppState.preview(flags: [.pushEnabled: rolledOut, .notificationsReminders: true], notifier: notifier,
                                 background: background ?? .fixed(), defaults: defaults, demo: false)
    state.reminders.journalSettings.set(JournalReminderSettings(on: on, minute: minute))
    if quietHours, let api = state.env.api as? MockPlatformAPI {
        api.prefs = NotificationPrefs(categories: api.prefs.categories, quietHours: NotificationSettingsViewModel.defaultQuietHours)
        state.user?.notifications = api.prefs
    }
    let journal = journalPreviewStore(state, behaviors: noHabits ? MockJournal.noneEnabled : MockJournal.behaviors)
    let model = NotificationSettingsViewModel(state: state, push: PushRegistrar(env: state.env))
    return NavigationStack {
        NotificationSettingsScreen(model: model, journal: journal)
            .navigationDestination(for: ProfileRoute.self) { _ in JournalSettingsView(store: journal) }
    }
    .previewEnvironment(state)
    .toggleStyle(.ryft)
    .dynamicTypeSize(size)
}

#Preview("Notifications · journal reminder on") { reminderPreview() }
#Preview("Notifications · journal reminder off") { reminderPreview(on: false) }
#Preview("Notifications · no habits") { reminderPreview(noHabits: true) }
#Preview("Notifications · reminder in quiet hours") { reminderPreview(quietHours: true) }
#Preview("Notifications · rolling out · not asked") { reminderPreview(.notDetermined, rolledOut: false) }
#Preview("Notifications · refresh off") { reminderPreview(background: .fixed(refresh: .denied)) }
#Preview("Notifications · refresh restricted") { reminderPreview(background: .fixed(refresh: .restricted)) }
#Preview("Notifications · Low Power Mode") { reminderPreview(background: .fixed(lowPower: true)) }
#Preview("Notifications · refresh off · AX5") {
    reminderPreview(.denied, background: .fixed(refresh: .denied), size: .accessibility5)
}
#endif
