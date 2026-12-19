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
    let analytics: Text?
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
    let saving: Bool
    let permission: DirectionProfileAction?
    let note: String?
    let edits: [DirectionProfileEdit]
    let failure: String?
    let retry: DirectionProfileAction?
    let load: () async -> Void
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
    let body: [DirectionProfileEdit]
    let baselines: [DirectionProfileEdit]
    let bodyNote: String?
    let goals: [DirectionProfileEdit.Option]
    let goalSelection: String?
    let goalSaving: Bool
    let goalFailure: String?
    let retryGoal: DirectionProfileAction?
    let selectGoal: (String) -> Void
    let accountNameTitle: Text?
    let timeZone: DirectionProfileEdit
    let signInMethods: DirectionProfileAction?
    let logOut: DirectionProfileAction
    let logOutHoldReason: String?
    let accountError: String?
    let accountDetails: String?
    let privacy: DirectionProfilePrivacy
    let notifications: DirectionProfileNotifications
    let notificationsEnabled: Bool?
    let bedtime: Int?
    let wake: Int?
    let bedtimeSummary: String?
    let schedule: [DirectionProfileEdit]
    let scheduleNote: String?
    let turnOffSchedule: DirectionProfileScheduleExit?
    let units: String
    let language: String
    let numerals: DirectionProfileEdit
    let training: DirectionProfileTraining
    var developerFlags: (() -> Void)?
    var journal: ((@escaping () -> Void) -> AnyView)?
    var contactSupport: ((String) -> Void)?
    var shareSyncLog: (() -> Void)?
}

extension DirectionProfilePage {
    @ViewBuilder func liveContent(_ live: DirectionProfileLivePages) -> some View {
        switch route {
        case .body:
            group("about_you") { editRows(live.body) }
            group("baselines") { editRows(live.baselines) }.padding(.top, metrics.detailSectionGap)
            profileError(live.bodyNote)
        case .goal:
            if live.goals.isEmpty { DirectionUnwiredNotice(comingSoon: false) } else { liveGoals(live) }
        case .account:
            liveAccount(live)
        case .privacy:
            livePrivacy(live)
        case .notifications:
            liveNotifications(live.notifications)
        case .bedtime:
            if live.schedule.isEmpty { DirectionUnwiredNotice(comingSoon: true) } else { liveBedtime(live) }
        case .units:
            units
        case .legal:
            DirectionGateLink(title: live.privacy.policy.title, action: live.privacy.policy.run)
                .accessibilityIdentifier("direction.profile.policy")
        case .devices:
            if let data = profile.devices { liveDevices(data) }
        case .appleHealth:
            if let data = profile.devices { liveAppleHealth(data) }
        case .help:
            help
        case .training:
            liveTraining(live.training)
        case .journal, .advanced, .whatsNew, .scores, .appIcon:
            DirectionUnwiredNotice(comingSoon: false)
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
        VStack(spacing: metrics.textInset) {
            ForEach(live.goals) { goal in
                DirectionSelectRow(text: goal.title, kind: .radio, selected: live.goalSelection == goal.id) { live.selectGoal(goal.id) }
                    .disabled(live.goalSaving)
                    .accessibilityIdentifier("direction.profile.goal." + goal.id)
            }
            profileError(live.goalFailure, retry: live.retryGoal)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
    }

    private func liveAccount(_ live: DirectionProfileLivePages) -> some View {
        VStack(spacing: metrics.detailSectionGap) {
            group {
                if let title = live.accountNameTitle {
                    DirectionSettingsRow(text: title, formattedValue: values.name, accessory: .readout)
                        .directionProfileDivider()
                }
                if let email = values.email {
                    DirectionSettingsRow("email", formattedValue: email, accessory: .readout)
                        .accessibilityIdentifier("direction.profile.email")
                        .directionProfileDivider()
                }
                liveEditorRow(live.timeZone)
                if let signIn = live.signInMethods {
                    actionRow(signIn, id: "signInMethods", value: values.signInProviders)
                }
            }
            group {
                actionRow(live.logOut, id: "logOut")
                    .accessibilityHint(Text(String(live.logOutHoldReason ?? "")))
                    .directionProfileDivider()
                actionRow(live.privacy.delete, id: "deleteAccount")
            }
            if let reason = live.logOutHoldReason {
                Text(String(reason)).directionText(.caption).accessibilityHidden(true)
            }
            profileError(live.accountError, details: live.accountDetails)
        }
    }

    private func livePrivacy(_ live: DirectionProfileLivePages) -> some View {
        let privacy = live.privacy
        return VStack(alignment: .leading, spacing: metrics.detailSectionGap) {
            group("consent") {
                DirectionSettingsRow("health_data_processing", formattedValue: privacy.consent, accessory: .readout)
                    .accessibilityIdentifier("direction.profile.consent")
                    .directionProfileDivider()
                ForEach(privacy.consentActions.indices, id: \.self) { index in
                    actionRow(privacy.consentActions[index], id: "consentAction.\(index)").directionProfileDivider()
                }
                actionRow(privacy.withdraw, id: "withdrawConsent").directionProfileDivider()
                actionRow(privacy.policy, id: "policy")
            }
            if let detail = privacy.detail { DirectionGateNote(text: Text(String(detail))).padding(.horizontal, metrics.textInset) }
            profileError(privacy.error, details: privacy.errorDetails)
            group {
                if let analytics = privacy.analytics {
                    liveToggle(analytics, detail: privacy.analyticsDetail, binding: profile.preferences.anonymousUsage, id: "analytics")
                        .directionProfileDivider()
                }
                liveToggle(privacy.crashReports, detail: privacy.crashDetail, binding: profile.preferences.crashReports, id: "crashReports")
            }
            group("your_data") {
                actionRow(privacy.export, id: "export").directionProfileDivider()
                actionRow(privacy.delete, id: "deleteAccount")
            }
            profileError(privacy.exportError)
            profileError(live.accountError, details: live.accountDetails)
        }
    }

    private func liveNotifications(_ notifications: DirectionProfileNotifications) -> some View {
        VStack(alignment: .leading, spacing: metrics.detailSectionGap) {
            if let permission = notifications.permission {
                group { actionRow(permission, id: "notificationsPermission") }
            }
            if let note = notifications.note { DirectionGateNote(text: Text(String(note))).padding(.horizontal, metrics.textInset) }
            if !notifications.categories.isEmpty {
                group {
                    ForEach(notifications.categories) { category in
                        let id = "notification." + category.id
                        Group {
                            if let isOn = category.isOn {
                                liveToggle(category.title, detail: category.detail, binding: isOn, id: id)
                                    .disabled(notifications.saving)
                            } else {
                                DirectionSettingsRow(text: category.title, subtitle: category.detail, accessory: .readout)
                            }
                        }
                        .directionProfileDivider(after: category.id != notifications.categories.last?.id)
                    }
                }
            }
            if !notifications.edits.isEmpty { group { editRows(notifications.edits) } }
            profileError(notifications.failure, retry: notifications.retry)
        }
        .task { await notifications.load() }
    }

    private func liveBedtime(_ live: DirectionProfileLivePages) -> some View {
        VStack(alignment: .leading, spacing: metrics.dialGap) {
            if let bedtime = live.bedtime, let wake = live.wake {
                DirectionCard {
                    DirectionSleepDial(bedtime: .constant(bedtime), wake: .constant(wake), inBed: true, isEditable: false)
                        .frame(maxWidth: .infinity).padding(.vertical, metrics.dialInset)
                }
            }
            group {
                DirectionSettingsRow("bedtime", formattedValue: live.bedtime.map { DirectionDetailFormat.clock(minutes: $0) },
                                     accessory: .readout)
                    .directionProfileDivider()
                if let wake = live.wake {
                    DirectionSettingsRow("wake", formattedValue: DirectionDetailFormat.clock(minutes: wake), accessory: .readout)
                        .directionProfileDivider()
                }
                editRows(live.schedule)
            }
            if let note = live.scheduleNote { DirectionGateNote(text: Text(String(note))).padding(.horizontal, metrics.textInset) }
            if let turnOff = live.turnOffSchedule {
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

    private func actionRow(_ action: DirectionProfileAction, id: String, value: String? = nil) -> some View {
        DirectionSettingsRow(text: action.title, formattedValue: value, accessory: .chevron(action.run))
            .disabled(action.disabled)
            .accessibilityIdentifier("direction.profile." + id)
    }

    private func liveToggle(_ title: Text, detail: String, binding: Binding<Bool>, id: String) -> some View {
        DirectionSettingsRow(text: title, subtitle: detail, accessory: .toggle(binding))
            .accessibilityIdentifier("direction.profile." + id)
    }

    @ViewBuilder private func profileError(_ message: String?, details: String? = nil, retry: DirectionProfileAction? = nil) -> some View {
        if let message {
            DirectionGateError(message: message, details: details, detailsTitle: Text("profile_details", tableName: "Direction"))
                .accessibilityIdentifier("direction.profile.error")
            if let retry { DirectionGateButton(title: retry.title, style: .secondary, action: retry.run).disabled(retry.disabled) }
        }
    }
}
