import SwiftUI

struct DirectionProfileAction {
    let title: Text
    var disabled = false
    let run: () -> Void
}

struct DirectionProfilePrivacy {
    let consent: String
    let detail: String?
    let consentActions: [DirectionProfileAction]
    let withdraw: DirectionProfileAction
    let analyticsDetail: String
    let crashReports: Text
    let crashDetail: String
    let export: DirectionProfileAction
    let delete: DirectionProfileAction
    let policy: DirectionProfileAction
    let error: String?
    let errorDetails: String?
    let exportError: String?
}

struct DirectionProfileNotifications {
    struct Category: Identifiable {
        let id: String
        let title: Text
        let detail: String
        let isOn: Binding<Bool>?
    }

    let categories: [Category]
    let quietHours: ProfileQuietHoursInput?
    let windDown: DirectionProfileReminder?
    let saving: Bool
    let permission: DirectionProfileAction?
    let note: String?
    let failure: String?
    let retry: DirectionProfileAction?
    let load: () async -> Void
}

struct DirectionProfileReminder {
    let minutes: Int
    let isOn: Bool
    let set: (Bool) async -> String?
}

struct DirectionProfileSchedule {
    let bedtime: Int?
    let bedtimeEdit: DirectionProfileEdit?
    let wake: DirectionProfileEdit
    let reminder: DirectionProfileReminder?
    let alarm: DirectionProfileEdit?
    let hasPerDayWake: Bool
    let scheduleEditor: () -> AnyView
    let setWake: (Int) -> Void
    let sleepForDialAdjustment: (Duration) async throws -> Void
    let note: String?
    let turnOff: DirectionProfileScheduleExit?
}

/// Keep opt-outs reachable while the planner is disabled.
struct DirectionProfilePausedSchedule {
    let reminder: DirectionProfileReminder?
    let alarm: DirectionProfileEdit?
}

struct DirectionProfileScheduleExit {
    let rowTitle: Text
    let action: DirectionProfileAction
}

struct DirectionProfileTraining {
    let autoAdvance: Binding<Bool>
    let autoAdvanceDetail: String
    let layout: DirectionProfileEdit
    let export: Binding<Bool>
    let exportHelp: DirectionProfileAction?

    // swiftlint:disable:next unneeded_synthesized_initializer
    init(autoAdvance: Binding<Bool>, autoAdvanceDetail: String, layout: DirectionProfileEdit,
         export: Binding<Bool>, exportHelp: DirectionProfileAction?) {
        self.autoAdvance = autoAdvance
        self.autoAdvanceDetail = autoAdvanceDetail
        self.layout = layout
        self.export = export
        self.exportHelp = exportHelp
    }
}

struct DirectionProfileLivePages {
    let isCurrentAccount: @MainActor () -> Bool
    let body: [DirectionProfileEdit]
    let baselines: [DirectionProfileEdit]
    let bodyNote: String?
    let goals: [DirectionProfileEdit.Option]
    let goalSelection: String?
    let confirmedGoalID: String?

    /// A selected radio row can still be a failed, queued, or pending draft.
    func acknowledgedGoal(_ requested: String?) -> String? {
        guard let requested, !goalSaving, goalFailure == nil, requested == goalSelection,
              requested == confirmedGoalID else { return nil }
        return requested
    }
    let goalSaving: Bool
    let goalFailure: String?
    let retryGoal: DirectionProfileAction?
    let selectGoal: (String) -> Void
    let timeZone: DirectionProfileEdit
    let signInMethods: DirectionProfileAction?
    let loadSignInMethods: () async -> Void
    let logOut: DirectionProfileAction
    let logOutHoldReason: String?
    let accountError: String?
    let accountDetails: String?
    let privacy: DirectionProfilePrivacy
    let notifications: DirectionProfileNotifications
    let notificationsEnabled: Bool?
    let bedtimeSummary: String?
    let schedule: DirectionProfileSchedule?
    let units: String
    let language: String
    let training: DirectionProfileTraining
    var developerFlags: (() -> Void)?
    var journal: ((@escaping () -> Void) -> AnyView)?
    var pausedSchedule: DirectionProfilePausedSchedule?
}

extension DirectionProfilePage {
    @ViewBuilder func liveContent(_ live: DirectionProfileLivePages) -> some View {
        switch route {
        case .body:
            group("about_you") { editRows(live.body) }
            group("baselines") { editRows(live.baselines) }.padding(.top, metrics.detailSectionGap)
            note("used_for_heart_rate_zones_your_sleep_need_an")
            profileError(live.bodyNote)
        case .goal:
            if live.goals.isEmpty { note("live_not_available") } else { liveGoals(live) }
        case .account:
            liveAccount(live)
        case .privacy:
            livePrivacy(live)
        case .notifications:
            liveNotifications(live.notifications)
        case .bedtime:
            if let schedule = live.schedule {
                liveBedtime(schedule)
            } else if let paused = live.pausedSchedule {
                pausedBedtime(paused)
            } else {
                note("live_not_available")
            }
        case .units:
            units
        case .legal:
            legal
        case .whatsNew:
            whatsNew
        case .scores:
            scores
        case .help:
            help
        case .advanced:
            advanced
        case .devices:
            if let data = profile.devices { liveDevices(data) }
        case .appleHealth:
            if let data = profile.devices { liveAppleHealth(data) }
        case .training:
            liveTraining(live.training)
        case .journal, .appIcon:
            EmptyView() // The journal and icon picker use their own pages.
        }
    }

    @ViewBuilder private func liveTraining(_ training: DirectionProfileTraining) -> some View {
        group {
            liveToggle(Text("auto_advance", tableName: "Direction"),
                       detail: training.autoAdvanceDetail, binding: training.autoAdvance, id: "training.autoAdvance").directionProfileDivider()
            liveEditorRow(training.layout).directionProfileDivider()
            liveToggle(Text("save_to_apple_health", tableName: "Direction"), detail: DirectionDetailFormat.text("strength_workouts"),
                       binding: training.export, id: "training.export")
        }
        if let help = training.exportHelp {
            DirectionGateLink(title: help.title, action: help.run)
        }
    }

    private func liveGoals(_ live: DirectionProfileLivePages) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            goalIntro
            VStack(spacing: metrics.textInset) {
                ForEach(Array(live.goals.enumerated()), id: \.element.id) { index, goal in
                    DirectionSelectRow(text: goal.title, kind: .radio, selected: live.goalSelection == goal.id) {
                        guard live.isCurrentAccount(), !live.goalSaving else { return }
                        requestedGoalID = goal.id
                        live.selectGoal(goal.id)
                    }
                    .disabled(live.goalSaving)
                    .accessibilityIdentifier("direction.profile.goal." + goal.id)
                    .directionStaggeredAppear(index: index, count: live.goals.count, active: optionsShown)
                }
                profileError(live.goalFailure, retry: live.retryGoal.map { retry in
                    DirectionProfileAction(title: retry.title, disabled: retry.disabled) {
                        guard live.isCurrentAccount(), !live.goalSaving else { return }
                        requestedGoalID = live.goalSelection
                        retry.run()
                    }
                })
            }
            .padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
        }
        .onChange(of: live.acknowledgedGoal(requestedGoalID)) { _, acknowledged in
            guard let acknowledged, acknowledged == requestedGoalID, live.isCurrentAccount() else { return }
            finishGoalSelection()
        }
        .onDisappear { requestedGoalID = nil }
    }

    private func liveAccount(_ live: DirectionProfileLivePages) -> some View {
        VStack(spacing: metrics.detailSectionGap) {
            group {
                DirectionSettingsRow("email", formattedValue: values.email ?? "—", accessory: .readout)
                    .accessibilityIdentifier("direction.profile.email")
                    .directionProfileDivider()
                liveEditorRow(live.timeZone).directionProfileDivider()
                if let signIn = live.signInMethods {
                    actionRow(signIn, id: "signInMethods", value: values.signInProviders ?? "—")
                }
            }
            group {
                actionRow(live.logOut, id: "logOut")
                    .accessibilityHint(Text(String(live.logOutHoldReason ?? "")))
                    .directionProfileDivider()
                actionRow(live.privacy.delete, id: "deleteAccount", detail: "permanent_asks_you_to_confirm")
            }
            if let reason = live.logOutHoldReason {
                Text(String(reason)).directionText(.caption).accessibilityHidden(true)
            }
            profileError(live.accountError, details: live.accountDetails)
        }
        .task { await live.loadSignInMethods() }
    }

    private func livePrivacy(_ live: DirectionProfileLivePages) -> some View {
        let privacy = live.privacy
        return VStack(alignment: .leading, spacing: metrics.detailSectionGap) {
            group("consent") {
                DirectionSettingsRow("health_data_processing", formattedValue: privacy.consent,
                                     accessory: .chevron { showsConsentActions = true })
                    .accessibilityActions {
                        if !privacy.withdraw.disabled {
                            Button(action: privacy.withdraw.run) { privacy.withdraw.title }
                        }
                    }
                    .accessibilityIdentifier("direction.profile.consent")
                    .directionProfileDivider()
                    .confirmationDialog(Text("health_data_processing", tableName: "Direction"), isPresented: $showsConsentActions,
                                        titleVisibility: .visible) {
                        ForEach(privacy.consentActions.indices, id: \.self) { index in
                            let action = privacy.consentActions[index]
                            if !action.disabled { Button(action: action.run) { action.title } }
                        }
                        if !privacy.withdraw.disabled {
                            Button(role: .destructive) {
                                showsConsentActions = false
                                Task { @MainActor in
                                    await Task.yield()
                                    privacy.withdraw.run()
                                }
                            } label: { privacy.withdraw.title }
                            .accessibilityIdentifier("direction.profile.withdrawConsent")
                        }
                        Button(action: privacy.policy.run) { privacy.policy.title }
                    }
                liveToggle(Text("anonymous_usage_data", tableName: "Direction"), detail: privacy.analyticsDetail,
                           binding: profile.preferences.anonymousUsage, id: "analytics")
                    .directionProfileDivider()
                liveToggle(privacy.crashReports, detail: privacy.crashDetail, binding: profile.preferences.crashReports, id: "crashReports")
            }
            note("withdrawing_consent_stops_all_syncing")
            if let detail = privacy.detail { DirectionGateNote(text: Text(String(detail))).padding(.horizontal, metrics.textInset) }
            profileError(privacy.error, details: privacy.errorDetails)
            group("your_data") {
                actionRow(privacy.export, id: "export", detail: "a_copy_of_everything_ryft_stores").directionProfileDivider()
                actionRow(privacy.delete, id: "deleteAccount", detail: "permanent_asks_you_to_confirm")
            }
            profileError(privacy.exportError)
            profileError(live.accountError, details: live.accountDetails)
        }
    }

    private func liveNotifications(_ notifications: DirectionProfileNotifications) -> some View {
        let morning = notifications.categories.first { $0.id == "MORNING_SCORE" }
        let workout = notifications.categories.first { $0.id == "SESSION_SCORED" }
        let other = notifications.categories.filter { $0.id != morning?.id && $0.id != workout?.id }
        return VStack(alignment: .leading, spacing: metrics.detailSectionGap) {
            if morning != nil || notifications.windDown != nil {
                group("daily") {
                    if let morning {
                        categoryRow(morning, saving: notifications.saving).directionProfileDivider(after: notifications.windDown != nil)
                    }
                    if let reminder = notifications.windDown { windDownRow(reminder) }
                }
            }
            if let workout {
                group("activity") { categoryRow(workout, saving: notifications.saving) }
            }
            note("sounds_and_banners_are_managed_in_ios_settin")
            if !other.isEmpty {
                group {
                    ForEach(other) { category in
                        categoryRow(category, saving: notifications.saving).directionProfileDivider(after: category.id != other.last?.id)
                    }
                }
            }
            if let quiet = notifications.quietHours {
                ProfileQuietHours(input: quiet, saving: notifications.saving)
            }
            if let permission = notifications.permission {
                group { actionRow(permission, id: "notificationsPermission") }
            }
            if let note = notifications.note { DirectionGateNote(text: Text(String(note))).padding(.horizontal, metrics.textInset) }
            profileError(windDownFailure)
            profileError(notifications.failure, retry: notifications.retry)
        }
        .task { await notifications.load() }
    }

    @ViewBuilder private func categoryRow(_ category: DirectionProfileNotifications.Category, saving: Bool) -> some View {
        let id = "notification." + category.id
        if let isOn = category.isOn {
            liveToggle(category.title, detail: category.detail, binding: isOn, id: id).disabled(saving)
        } else {
            DirectionSettingsRow(text: category.title, subtitle: category.detail, formattedValue: "—", accessory: .readout)
                .accessibilityIdentifier("direction.profile." + id)
        }
    }

    private func windDownRow(_ reminder: DirectionProfileReminder) -> some View {
        liveToggle(Text("wind_down_reminder", tableName: "Direction"),
                   detail: DirectionDetailFormat.text("minutes_before_bedtime", locale: locale,
                                                      DirectionDetailFormat.integer(reminder.minutes, locale: locale)),
                   binding: Binding(get: { reminder.isOn }, set: { on in
                       guard !savingWindDown else { return }
                       savingWindDown = true
                       Task {
                           windDownFailure = await reminder.set(on)
                           savingWindDown = false
                       }
                   }), id: "windDown")
            .disabled(savingWindDown)
    }

    private func liveBedtime(_ schedule: DirectionProfileSchedule) -> some View {
        VStack(alignment: .leading, spacing: metrics.dialGap) {
            if let bedtime = schedule.bedtime, let wake = Int(schedule.wake.draft) {
                DirectionCard {
                    if schedule.hasPerDayWake {
                        Button { showsScheduleEditor = true } label: {
                            DirectionSleepDial(bedtime: .constant(bedtime), wake: .constant(wake), inBed: true, isEditable: false)
                                .frame(maxWidth: .infinity).padding(.vertical, metrics.dialInset)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("bedtime_and_wake", tableName: "Direction"))
                        .accessibilityValue(Text(String(DirectionDetailFormat.text("sleep_time_range", locale: locale,
                                                                                 DirectionDetailFormat.clock(minutes: bedtime),
                                                                                 DirectionDetailFormat.clock(minutes: wake)))))
                    } else {
                        liveSleepDial(bedtime: bedtime, wake: wake, schedule: schedule)
                            .frame(maxWidth: .infinity).padding(.vertical, metrics.dialInset)
                    }
                }
            }
            group {
                let hasTrailingRow = schedule.reminder != nil || schedule.alarm != nil
                if let bedtime = schedule.bedtimeEdit, !schedule.hasPerDayWake {
                    liveEditorRow(bedtime).directionProfileDivider()
                } else {
                    DirectionSettingsRow("bedtime", formattedValue: schedule.bedtimeEdit?.value ?? "—",
                                         accessory: .chevron { showsScheduleEditor = true })
                        .accessibilityIdentifier("direction.profile.bedtime")
                        .directionProfileDivider()
                }
                if schedule.hasPerDayWake {
                    DirectionSettingsRow("wake", formattedValue: schedule.wake.value, accessory: .chevron { showsScheduleEditor = true })
                        .accessibilityIdentifier("direction.profile.wake")
                        .directionProfileDivider(after: hasTrailingRow)
                } else {
                    liveEditorRow(schedule.wake).directionProfileDivider(after: hasTrailingRow)
                }
                if let reminder = schedule.reminder {
                    windDownRow(reminder).directionProfileDivider(after: schedule.alarm != nil)
                }
                if let alarm = schedule.alarm { liveEditorRow(alarm) }
            }
            if schedule.bedtime != nil, Int(schedule.wake.draft) != nil, !schedule.hasPerDayWake {
                wrappingNote("suggested_from_your_sleep_need_drag_the_hand")
            }
            profileError(schedule.note)
            profileError(windDownFailure)
            if let turnOff = schedule.turnOff {
                group {
                    DirectionSettingsRow(text: turnOff.rowTitle, accessory: .chevron { confirmsScheduleExit = true })
                        .accessibilityIdentifier("direction.profile.turnOffSchedule")
                        .sheet(isPresented: $confirmsScheduleExit) {
                            DirectionConfirmSheet(copy: .turnOff, action: {
                                confirmsScheduleExit = false
                                turnOff.action.run()
                            }, cancel: { confirmsScheduleExit = false })
                                .directionPresented()
                        }
                }
            }
        }
        .sheet(isPresented: $showsScheduleEditor) { schedule.scheduleEditor().directionPresented() }
    }

    private func pausedBedtime(_ paused: DirectionProfilePausedSchedule) -> some View {
        VStack(alignment: .leading, spacing: metrics.dialGap) {
            group {
                if let reminder = paused.reminder {
                    windDownRow(reminder).directionProfileDivider(after: paused.alarm != nil)
                }
                if let alarm = paused.alarm { liveEditorRow(alarm) }
            }
            profileError(windDownFailure)
        }
    }

    private func liveSleepDial(bedtime: Int, wake: Int, schedule: DirectionProfileSchedule) -> some View {
        let need = DirectionSleepClock.duration(from: bedtime, to: wake)
        let wakeBinding = Binding(get: { draftDialWake ?? wake }, set: { draftDialWake = $0 })
        let bedtimeBinding = Binding(get: { DirectionSleepClock.wrapped(wakeBinding.wrappedValue - need) },
                                     set: { wakeBinding.wrappedValue = DirectionSleepClock.wrapped($0 + need) })
        return DirectionSleepDial(bedtime: bedtimeBinding, wake: wakeBinding, inBed: true, sleepForAdjustment: schedule.sleepForDialAdjustment) {
            if let minute = draftDialWake, minute != wake { schedule.setWake(minute) }
            draftDialWake = nil
        }
    }

    func liveEditorRow(_ edit: DirectionProfileEdit) -> some View {
        DirectionSettingsRow(text: edit.title, subtitle: edit.detail, formattedValue: edit.value,
                             accessory: edit.canEdit ? .chevron { editor = edit } : .readout)
            .accessibilityIdentifier("direction.profile." + edit.id)
            .disabled(edit.busy)
    }

    private func editRows(_ edits: [DirectionProfileEdit]) -> some View {
        ForEach(edits) { edit in
            liveEditorRow(edit).directionProfileDivider(after: edit.id != edits.last?.id)
        }
    }

    private func actionRow(_ action: DirectionProfileAction, id: String, value: String? = nil, detail: String? = nil) -> some View {
        DirectionSettingsRow(text: action.title, subtitle: detail.map { DirectionDetailFormat.text($0, locale: locale) },
                             formattedValue: value, accessory: .chevron(action.run))
            .disabled(action.disabled)
            .id(id).accessibilityFocused($focusedAction, equals: id)
            .accessibilityIdentifier("direction.profile." + id)
    }

    private func liveToggle(_ title: Text, detail: String, binding: Binding<Bool>, id: String) -> some View {
        DirectionSettingsRow(text: title, subtitle: detail, accessory: .toggle(binding))
            .accessibilityIdentifier("direction.profile." + id)
    }

    @ViewBuilder func profileError(_ message: String?, details: String? = nil, retry: DirectionProfileAction? = nil) -> some View {
        if let message {
            DirectionGateError(message: message, details: details, detailsTitle: Text("profile_details", tableName: "Direction"))
                .accessibilityIdentifier("direction.profile.error")
            if let retry { DirectionGateButton(title: retry.title, style: .secondary, action: retry.run).disabled(retry.disabled) }
        }
    }
}
