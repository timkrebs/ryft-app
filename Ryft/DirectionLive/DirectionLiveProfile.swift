import SwiftUI

/// Maps Profile's views to the account that owns this render and to the existing settings models.
@MainActor
struct DirectionLiveProfile {
    let state: AppState
    let screens: ScreenModels
    let locale: Locale
    var openSupportURL: ((URL) -> Void)?
    var shareSyncLog: (() -> Void)?

    var env: AppEnvironment { state.env }
    var model: ProfileViewModel { screens.profile }
    var accountSettings: ProfileAccountSettings { screens.profileAccountSettings }
    var notifications: NotificationSettingsViewModel { screens.profileNotifications }
    var planner: BedtimePlanner { screens.bedtime }

    func input(prompts: ProfilePrompts, appIcons: DirectionAppIconPicker, policy: @escaping () -> Void,
               signInMethods: @escaping () -> Void, developerFlags: (() -> Void)? = nil, openHealth: @escaping () -> Void = {}) -> DirectionProfileInput {
        let owner = AccountBinding(env)
        let isCurrent = { self.isCurrent(owner) }
        let logOut = DirectionProfileAction(title: Text("Log out"), disabled: !model.isSignedIn || model.isWorking || model.withdrawingConsent
                || model.loggingOut || prompts.checkingSignInMethods || prompts.sendsFirst) {
            if isCurrent(), model.isSignedIn, !model.withdrawingConsent, !model.loggingOut, !prompts.sendsFirst {
                prompts.requestLogOut(model)
            }
        }
        let privacy = privacy(prompts: prompts, policy: policy, isCurrent: isCurrent, owner: owner)
        let bedtime = planner.bedtime.map { NotificationSettingsViewModel.minutes($0, calendar: planner.calendar) }
        let wake = planner.schedule.map { NotificationSettingsViewModel.minutes($0.nextWake(after: env.clock.now(), calendar: planner.calendar),
                                                                                calendar: planner.calendar) }
        let summary = if let bedtime, let wake {
            DirectionDetailFormat.text("sleep_time_range", DirectionDetailFormat.clock(minutes: bedtime), DirectionDetailFormat.clock(minutes: wake))
        } else { BedtimePlanner.summary(planner.schedule, locale: locale, calendar: planner.calendar) }
        let unitsKey: String.LocalizationValue = ActivityFormat.usesMiles(locale) ? "profile_imperial" : "metric"
        let body = bodyEdits(isCurrent: isCurrent)
        var pages = DirectionProfileLivePages(
            body: body.aboutYou, baselines: body.baselines, bodyNote: model.bodySettings.bodyDetailsMessage ?? model.bodySettings.rescoreStatus,
            goals: goalOptions, goalSelection: goalID, goalSaving: accountSettings.isSaving,
            goalFailure: accountSettings.goalFailure?.saveMessage, retryGoal: retryGoal(owner),
            selectGoal: { chooseGoal($0, owner: owner) },
            accountNameTitle: model.identity.source == .name ? Text("Name") : nil, timeZone: timeZone(owner),
            signInMethods: model.isSignedIn ? DirectionProfileAction(title: Text("Sign-in methods"), run: signInMethods) : nil,
            logOut: logOut, logOutHoldReason: model.withdrawingConsent ? ProfileViewModel.withdrawalHoldReason : nil,
            accountError: model.accountError, accountDetails: model.accountErrorDetails, privacy: privacy,
            notifications: notificationInput(owner), notificationsEnabled: notificationsEnabled, bedtime: bedtime, wake: wake, bedtimeSummary: summary,
            schedule: planner.isEnabled ? scheduleEdits(owner) : [], scheduleNote: scheduleNote,
            turnOffSchedule: turnOffSchedule(owner),
            units: String(localized: unitsKey, table: "Direction", locale: locale),
            language: locale.localizedString(forLanguageCode: locale.language.languageCode?.identifier ?? "en") ?? "",
            numerals: numerals(owner), training: training(owner, openHealth: openHealth), developerFlags: developerFlags, journal: { close in
                AnyView(DirectionLiveJournalSettings(adapter: DirectionLiveJournal(store: screens.journal, notifications: notifications),
                                                     isCurrentAccount: isCurrent, close: close))
            }, contactSupport: supportAction(owner), shareSyncLog: shareSyncLog.map { share in { if isCurrent() { share() } } })
        #if DEBUG
        pages.debugImport = DirectionProfileAction(title: DirectionImportCopy.label("Training import (debug)")) {
            guard isCurrent() else { return }
            let importer = screens.importer
            guard importer.isEnabled else {
                importer.showsUnavailable = true
                return
            }
            if importer.showsResumeRow { importer.resume() } else { importer.start() }
        }
        #endif
        return DirectionProfileInput(data: data, preferences: preferences(owner), appIcons: appIcons, live: pages,
                                     devices: DirectionLiveDevices(state: state, model: model, locale: locale).input(openHealth: openHealth))
    }

    private func supportAction(_ owner: AccountBinding) -> ((String) -> Void)? {
        guard let openSupportURL else { return nil }
        return { subject in
            guard isCurrent(owner) else { return }
            var mail = URLComponents()
            mail.scheme = "mailto"
            mail.path = DirectionUnwiredNotice.localized("profile_support_email", locale: locale)
            mail.queryItems = [URLQueryItem(name: "subject", value: subject)]
            if let url = mail.url { openSupportURL(url) }
        }
    }

    private var notificationsEnabled: Bool? {
        guard state.user != nil else { return nil }
        let categories = notifications.showsSwitches ? notifications.shownCategories : notifications.rolloutSwitches
        let reminderOn = planner.isEnabled && planner.draft.reminderOn
        guard !categories.isEmpty || reminderOn else { return nil }
        return screens.push.isAllowed && (reminderOn || categories.contains { notifications.isOn($0) })
    }

    private var data: DirectionProfileData {
        let body = model.bodySettings
        let identity = model.identity
        return DirectionProfileData(
            you: [.init(.body, .user), .init(.goal, .target)],
            general: [.init(.account, .lock), .init(.notifications, .bell), .init(.units, .sliders), .init(.training, .dumbbell),
                      .init(.journal, .note), .init(.bedtime, .moon)],
            data: [.init(.devices, .watch, tint: DirectionColor.recovery), .init(.appleHealth, .heart, tint: DirectionColor.strain),
                   .init(.privacy, .shield, tint: DirectionColor.sleep)],
            resources: [.init(.whatsNew, .sparkle), .init(.scores, .info), .init(.help, .chat), .init(.advanced, .sliders)],
            legal: [.init(.legal, .doc)], features: [],
            birthYear: body.birthYear, weight: body.weightKg, heartRate: state.user?.maxHr, sleepNeed: state.user?.sleepBaseMin,
            reminder: 0, windDownMinutes: planner.draft.windDownMin, syncTime: nil, sourceCount: 0, version: 0, build: 0,
            policyDay: env.clock.now(), healthReads: [],
            requestID: model.syncDetails.requests.lazy.compactMap(\.requestID).first ?? "", deviceID: "",
            name: identity.title, initials: identity.initials ?? "", syncSources: "", email: model.accountEmail,
            timeZone: model.timezone, signInProviders: socialProvider)
    }

    func isCurrent(_ owner: AccountBinding) -> Bool {
        owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
    }

    private var socialProvider: String? {
        guard let provider = model.provider, provider == "apple" || provider == "google" else { return nil }
        return SignInMethodsView.title(provider)
    }

    private func privacy(prompts: ProfilePrompts, policy: @escaping () -> Void, isCurrent: @escaping () -> Bool,
                         owner: AccountBinding) -> DirectionProfilePrivacy {
        var actions: [DirectionProfileAction] = []
        if model.consentAwaitsConfirmation {
            actions.append(.init(title: Text("Check with RYFT"), disabled: !model.canCheckConsent || model.checkingConsent) {
                Task { if isCurrent() { await model.checkConsent() } }
            })
        } else if model.consentNeedsAttention {
            actions.append(.init(title: Text("Review and agree")) {
                if isCurrent() { model.reviewConsent() }
            })
        }
        return DirectionProfilePrivacy(
            consent: model.consentText, detail: model.consentDetail, consentActions: actions,
            withdraw: .init(title: Text("Withdraw consent"), disabled: !model.showsAccountConsent || !canWithdraw) {
                if isCurrent(), canWithdraw { prompts.showWithdrawConfirm = true }
            },
            analytics: env.analytics.showsToggle ? Text("Share usage analytics") : nil,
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
            export: .init(title: model.exporting ? Text("Preparing export…") : Text("Export data"), disabled: model.exporting || !model.canExport) {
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
        return state.user?.consent != nil || model.consentAwaitsConfirmation
    }
}
