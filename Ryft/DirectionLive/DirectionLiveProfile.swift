import SwiftUI

/// Maps Profile's views to the account that owns this render and to the existing settings models.
@MainActor
struct DirectionLiveProfile {
    let state: AppState
    let screens: ScreenModels
    let locale: Locale
    var openToday: (() -> Void)?

    var env: AppEnvironment { state.env }
    var outbox: ProfileOutbox { ProfileOutbox.box(in: state) }
    var shownYear: Int? { outbox.value(.year)?.patch?.birthYear ?? model.bodySettings.birthYear }
    var shownWeight: Double? { outbox.value(.weight)?.patch?.weightKg ?? model.bodySettings.weightKg }
    var model: ProfileViewModel { screens.profile }
    var accountSettings: ProfileAccountSettings { screens.profileAccountSettings }
    var notifications: NotificationSettingsViewModel { screens.profileNotifications }
    var planner: BedtimePlanner { screens.bedtime }
    var isLoadingAccount: Bool {
        _ = env.reads.revision
        return state.user == nil && state.isLoadingProfile && env.reads.states[.me]?.lastError == nil && model.accountError == nil
    }

    func input(prompts: ProfilePrompts, appIcons: DirectionAppIconPicker, policy: @escaping () -> Void,
               signInMethods: @escaping () -> Void, developerFlags: (() -> Void)? = nil, openHealth: @escaping () -> Void = {},
               rate: @escaping () -> Void = {}, contact: @escaping (URL) -> Void = { _ in },
               workoutExport: DirectionLiveWorkoutExport? = nil, syncLine: DirectionSyncLine? = nil) -> DirectionProfileInput {
        let owner = AccountBinding(env)
        let isCurrent = { self.isCurrent(owner) }
        // Training and Apple Health share one switch state, so neither's late permission answer replaces the other's edit.
        let workoutExport = workoutExport ?? DirectionLiveWorkoutExport()
        let logOut = DirectionProfileAction(title: Text("Log out"), disabled: !model.isSignedIn || model.isWorking || model.withdrawingConsent
                || model.loggingOut || prompts.checkingSignInMethods || prompts.sendsFirst) {
            if isCurrent(), model.isSignedIn, !model.withdrawingConsent, !model.loggingOut, !prompts.sendsFirst {
                prompts.requestLogOut(model)
            }
        }
        let privacy = privacy(prompts: prompts, policy: policy, isCurrent: isCurrent, owner: owner)
        let schedule = scheduleInput(owner)
        let summary = if let bedtime = schedule?.bedtime, let wake = schedule.flatMap({ Int($0.wake.draft) }) {
            DirectionDetailFormat.text("sleep_time_range", DirectionDetailFormat.clock(minutes: bedtime), DirectionDetailFormat.clock(minutes: wake))
        } else { BedtimePlanner.summary(planner.schedule, locale: locale, calendar: planner.calendar) }
        let unitsKey: String.LocalizationValue = ActivityFormat.usesMiles(locale) ? "profile_imperial" : "metric"
        let body = bodyEdits(isCurrent: isCurrent)
        let notifications = notificationInput(owner)
        // A wind-down reminder kept while the planner is off sets nothing on iOS, so it doesn't count.
        let notificationsEnabled = screens.push.isAllowed
            && ((planner.isEnabled && notifications.windDown?.isOn == true) || notifications.categories.contains { $0.isOn?.wrappedValue == true })
        let pages = DirectionProfileLivePages(
            isCurrentAccount: { owner.isCurrent(in: env) },
            body: body.aboutYou, baselines: body.baselines, bodyNote: outbox.note([.year, .sex, .weight, .heart, .sleep], locale: locale)
                ?? model.bodySettings.bodyDetailsMessage ?? model.bodySettings.rescoreStatus,
            goals: goalOptions, goalSelection: goalID, confirmedGoalID: confirmedGoalID(state.user),
            goalSaving: accountSettings.isSaving,
            goalFailure: accountSettings.goalFailure?.saveMessage ?? outbox.note([.goal], locale: locale), retryGoal: retryGoal(owner),
            selectGoal: { chooseGoal($0, owner: owner) },
            timeZone: timeZone(owner),
            signInMethods: model.isSignedIn ? DirectionProfileAction(title: Text("Sign-in methods"), run: signInMethods) : nil,
            loadSignInMethods: { if isCurrent(), model.isSignedIn { await env.auth.loadSignInMethods() } },
            logOut: logOut, logOutHoldReason: model.withdrawingConsent ? ProfileViewModel.withdrawalHoldReason : nil,
            accountError: model.accountError, accountDetails: model.accountErrorDetails, privacy: privacy,
            notifications: notifications, notificationsEnabled: notificationsEnabled, bedtimeSummary: summary,
            schedule: schedule,
            units: String(localized: unitsKey, table: "Direction", locale: locale),
            language: locale.localizedString(forLanguageCode: locale.language.languageCode?.identifier ?? "en") ?? "",
            training: training(owner, openHealth: openHealth, export: workoutExport), developerFlags: developerFlags, journal: { close in
                AnyView(DirectionLiveJournalSettings(adapter: DirectionLiveJournal(store: screens.journal, notifications: screens.profileNotifications),
                                                     isCurrentAccount: isCurrent, close: close))
            }, pausedSchedule: pausedSchedule(owner))
        let devices = DirectionLiveDevices(state: state, model: model, locale: locale)
        // A direct connection starts under the gate every health upload passes (first run's Wear step asks the same one).
        let deviceInput = devices.input(openHealth: openHealth, syncLine: syncLine,
                                        directGate: { screens.onboarding.uploadGate(for: .healthKit) })
        var resources = resources(devices, owner: owner, rate: rate, contact: contact, workoutExport: workoutExport)
        resources.intro = { page, select in
            guard isCurrent() else { return AnyView(EmptyView()) }
            return AnyView(DirectionIntro(values: DirectionLiveIntro.values(state: state, screens: screens, locale: locale),
                                          page: page, select: { if isCurrent() { select($0) } }, finish: {
                                              guard isCurrent() else { return }
                                              state.showsProfile = false
                                              if let openToday { openToday() } else { state.selectedTab = .today }
                                          }, close: { if isCurrent() { select(nil) } }).presentedRoot())
        }
        return DirectionProfileInput(data: data(devices, sourceCount: deviceInput.sources?.count ?? 0,
                                                showsBedtime: schedule != nil || pages.pausedSchedule != nil),
                                     preferences: preferences(owner), appIcons: appIcons, live: pages, devices: deviceInput, resources: resources)
    }

    private func data(_ devices: DirectionLiveDevices, sourceCount: Int, showsBedtime: Bool) -> DirectionProfileData {
        let user = devices.user()
        let identity = user.map { _ in model.identity }
        let goalTitle = confirmedGoalTitle(user)
        var seen = Set<String>()
        let names = (user?.sources ?? []).map(\.name).filter { !$0.isEmpty && seen.insert($0).inserted }
        let syncTime = devices.lastSyncAt.map { NotificationSettingsViewModel.minutes($0, calendar: planner.calendar) }
        return DirectionProfileData(
            you: [.init(.body, .user), .init(.goal, .target)],
            general: [.init(.account, .lock), .init(.notifications, .bell), .init(.units, .sliders), .init(.training, .dumbbell),
                      .init(.journal, .note)] + (showsBedtime ? [.init(.bedtime, .moon)] : []),
            data: [.init(.devices, .watch, tint: DirectionColor.recovery), .init(.appleHealth, .heart, tint: DirectionColor.strain),
                   .init(.privacy, .shield, tint: DirectionColor.sleep)],
            resources: [.init(.whatsNew, .sparkle), .init(.scores, .info), .init(.help, .chat), .init(nil, .star, title: "rate_ryft")],
            legal: [.init(.legal, .doc), .init(nil, .doc, title: "terms"), .init(nil, .book, title: "licences")],
            features: DirectionLiveSummit(profile: self).current.features,
            birthYear: shownYear, weight: shownWeight, heartRate: outbox.value(.heart)?.patch?.maxHr ?? user?.maxHr,
            sleepNeed: outbox.value(.sleep)?.patch?.sleepBaseMin ?? user?.sleepBaseMin,
            reminder: NotificationSettingsViewModel.minutes(notifications.journalReminderTime, calendar: .current),
            windDownMinutes: planner.draft.windDownMin, syncTime: syncTime, sourceCount: Int64(sourceCount),
            name: identity?.title ?? "—", initials: identity?.initials ?? "—", syncSources: names.joined(separator: ", "),
            email: user == nil ? nil : model.accountEmail, timeZone: user == nil ? nil : accountSettings.zone,
            signInProviders: model.isSignedIn ? signInProviders : nil, firstName: Self.givenName(identity),
            goalTitle: goalTitle, week: profileWeek(user: user, goalTitle: goalTitle))
    }

    func isCurrent(_ owner: AccountBinding) -> Bool {
        owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
    }

    private var signInProviders: String? {
        let linked = env.auth.signInMethods.map(\.provider)
        let providers = linked.isEmpty ? [env.auth.provider ?? model.provider].compactMap { $0 } : linked
        return providers.isEmpty ? nil : providers.map { $0 == "apple" ? "Apple" : SignInMethodsView.title($0) }.joined(separator: ", ")
    }

    private func privacy(prompts: ProfilePrompts, policy: @escaping () -> Void, isCurrent: @escaping () -> Bool,
                         owner: AccountBinding) -> DirectionProfilePrivacy {
        var actions: [DirectionProfileAction] = []
        if model.consentAwaitsConfirmation {
            actions.append(.init(title: Text("Check with RYFT"), disabled: !model.canCheckConsent || model.checkingConsent) {
                Task { if isCurrent() { await model.checkConsent() } }
            })
        } else if state.user != nil, model.consentNeedsAttention {
            actions.append(.init(title: Text("Review and agree")) {
                if isCurrent() { model.reviewConsent() }
            })
        }
        let consent = if state.user == nil, model.showsAccountConsent, !model.consentAwaitsConfirmation {
            "—"
        } else if model.consentIsCurrent, !model.consentAwaitsConfirmation {
            DirectionUnwiredNotice.localized("granted", locale: locale)
        } else {
            model.consentText
        }
        let detail = env.isDemo || model.withdrawingConsent || model.consentAwaitsConfirmation ? model.consentDetail : nil
        return DirectionProfilePrivacy(consent: consent, detail: detail, consentActions: actions,
            withdraw: .init(title: Text(String(localized: LocalizedStringResource("Withdraw consent", locale: locale))),
                            disabled: !model.showsAccountConsent || !canWithdraw) {
                if isCurrent(), canWithdraw { prompts.showWithdrawConfirm = true }
            },
            analyticsDetail: String(localized: """
                                               Screens used, food search, food logging, syncs and errors shown. No health data. \
                                               Turning it off stops sending now and resets your random ID.
                                               """, locale: locale),
            crashReports: Text("Crash reports"),
            crashDetail: String(localized: """
                                           When RYFT crashes, freezes or hits an error, it sends a report to Sentry in the EU: \
                                           where it failed in the code, the screens just before it (without their contents), \
                                           the app version, the device model and the iOS version. Never your health data, your account or your e-mail.
                                           """, locale: locale),
            export: .init(title: model.exporting ? Text("Preparing export…") : Text("export_my_data", tableName: "Direction"),
                          disabled: model.exporting || !model.canExport) {
                Task { if isCurrent() { await model.export() } }
            },
            delete: .init(title: Text("Delete account"), disabled: !model.isSignedIn || model.isWorking) {
                if isCurrent() { prompts.deleteConfirmation = owner }
            },
            policy: .init(title: Text("Read the policy"), run: policy),
            error: model.consentError ?? model.consentCheckMessage,
            errorDetails: model.consentErrorDetails ?? model.consentCheckDetails,
            exportError: model.exportError)
    }

    private var canWithdraw: Bool {
        guard !model.withdrawingConsent, !model.checkingConsent, !model.loggingOut, !model.exporting else { return false }
        // A missing account read leaves consent unknown. The withdrawal endpoint is idempotent.
        return model.showsAccountConsent && env.reads.ownsRecord
            && (state.user?.consent != nil || model.consentAwaitsConfirmation || (state.user == nil && !isLoadingAccount))
    }
}
