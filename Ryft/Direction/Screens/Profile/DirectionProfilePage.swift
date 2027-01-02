import SwiftUI

struct DirectionProfileHeading: View {
    private let title: LocalizedStringKey
    init(_ title: LocalizedStringKey) { self.title = title }

    var body: some View {
        Text(title, tableName: "Direction").directionText(.labelMedium)
            .foregroundStyle(DirectionColor.muted)
            .padding(.leading, DirectionProfileMetrics.textInset)
            .frame(minHeight: DirectionProfileMetrics.headingSlot, alignment: .topLeading)
            .accessibilityAddTraits(.isHeader)
            .directionRefreshAccessibilityAction()
    }
}

extension View {
    func directionProfileDivider(after visible: Bool = true, leading: CGFloat = DirectionSpacing.controlPadding) -> some View {
        overlay(alignment: .bottom) {
            if visible {
                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                    .padding(.leading, leading).padding(.trailing, DirectionSpacing.controlPadding)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
    }
}

struct DirectionProfilePage: View {
    #if DEBUG
    @Environment(\.ritualSwitch) var ritualSwitch
    #endif
    let profile: DirectionProfileInput
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss
    private var motion = DirectionInteractionMotion()
    @Environment(\.locale) var locale
    @Environment(\.timeZone) var timeZone
    @Environment(\.directionSyncHeader) var syncHeader
    @Environment(\.directionComingSoon) var comingSoon
    let route: DirectionProfileRoute
    let metrics = DirectionProfileMetrics.self
    var values: DirectionProfileData { profile.data }
    var appIcons: DirectionAppIconPicker { profile.appIcons }
    var settings: DirectionProfilePreferences { profile.settings }

    let push: (DirectionProfileRoute) -> Void
    @State var scorePage: DirectionIntroPage? = .welcome
    @State var presentation: DirectionProfilePresentation?
    @State var isRescoring = false
    @State var connectingHealth = false
    @State var healthConnectionFailed = false
    @State var editor: DirectionProfileEdit?
    @State var confirmsScheduleExit = false
    @State var showsConsentActions = false
    @State var showsScheduleEditor = false
    @State var showsTrackerPicker = false
    @State var garminWaiting = false
    @State var draftDialWake: Int?
    @State var savingWindDown = false
    @State var windDownFailure: String?
    @Environment(\.profileActionAnchor) private var anchor
    @Environment(\.profileLinks) private var links
    @AccessibilityFocusState var focusedAction: String?
    @State var optionsShown = false
    @State private var iconFailed = false
    @State var requestedGoalID: String?

    func finishGoalSelection() {
        requestedGoalID = nil
        closePage()
    }

    init(_ route: DirectionProfileRoute, profile: DirectionProfileInput, push: @escaping (DirectionProfileRoute) -> Void = { _ in }) {
        self.route = route
        self.profile = profile
        self.push = push
    }

    private var refresh: DirectionRefreshTarget? {
        switch route {
        case .body: .profileBody
        case .devices: .devices
        case .appleHealth: .appleHealth
        default: nil
        }
    }

    var body: some View {
        // A pushed destination can still hold its original input while the account's stack is being replaced.
        if profile.live?.isCurrentAccount() != false {
            if route == .scores, let scorePage, let intro = profile.resources?.intro {
                intro(scorePage) { self.scorePage = $0 }
            } else if route == .journal, let journal = profile.live?.journal {
                journal { withTransaction(\.disablesAnimations, motion.reduceMotion) { dismiss() } }
            } else {
                standardPage
            }
        }
    }

    private func closePage() {
        withTransaction(\.disablesAnimations, motion.reduceMotion) { dismiss() }
    }

    // Only the passive timestamp duplicates the devices card. Keep pending, offline and retry banners.
    private var showsSync: Bool {
        guard refresh != nil else { return false }
        if route == .devices, profile.live != nil, profile.devices != nil,
           case .stale(let date?) = syncHeader?.line, date == profile.resources?.syncDate { return false }
        return true
    }

    private var standardPage: some View {
        VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader(route.title, back: true, showsSync: showsSync, close: closePage)
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) { content }
                        .padding(.horizontal, DirectionSpacing.cardPadding)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .directionEscape(closePage)
                }
                .scrollIndicators(.hidden)
                .directionPullToRefresh(refresh)
                .task(id: anchor) {
                    guard let id = anchor?.controlID, profile.live?.isCurrentAccount() == true else { return }
                    await Task.yield()
                    guard !Task.isCancelled else { return }
                    reader.scrollTo(id, anchor: .center)
                    focusedAction = id
                }
            }
            if route == .appleHealth, profile.devices != nil || profile.live == nil {
                DirectionSecondaryButton("open_health", action: profile.devices?.openHealth ?? {})
                    .padding(.horizontal, DirectionSpacing.controlPadding)
                    .padding(.bottom, metrics.healthButtonBottom)
                    .accessibilityIdentifier("direction.appleHealth.open")
            }
        }
        // The cover header's banner sits beside the scroll view that owns the pull.
        .environment(\.directionPullTarget, refresh)
        .directionCoverSurface()
        .directionEscape(closePage)
        // Consume the entrance even when goals are unavailable. Later replies and returning from a sheet stay still.
        .onAppear {
            if route == .goal || route == .appIcon { optionsShown = true }
        }
        .sheet(item: $editor) { edit in
            if profile.live?.isCurrentAccount() != false {
                DirectionProfileEditor(edit: edit).directionPresented()
            }
        }
        .sheet(item: $presentation) { destination in
            if profile.live?.isCurrentAccount() != false {
                profile.resources?.destination(destination).directionPresented()
            }
        }
        .task(id: route == .appleHealth && scenePhase == .active) {
            if route == .appleHealth, scenePhase == .active { await profile.resources?.refreshHealthStatus() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, route == .appIcon || route == .units { appIcons.refresh() }
        }
    }

    @ViewBuilder private var content: some View {
        if let live = profile.live, route != .appIcon {
            liveContent(live)
        } else {
            prototypeContent
        }
        let targets = related.filter { links.available.contains($0) }
        if !targets.isEmpty {
            group {
                ForEach(targets) { item in
                    DirectionSettingsRow(text: Text(String(DirectionDetailFormat.text(item.profileTitleKey, locale: locale))),
                                         icon: item.profileIcon, tile: item.profileTint, accessory: .chevron {
                        if let route = item.route { push(route) } else if item == .buddy { links.buddy?() }
                    })
                    .directionProfileDivider(after: item != targets.last)
                    .accessibilityIdentifier("direction.profile.related." + item.rawValue)
                }
            }.padding(.vertical, DirectionSpacing.cardPadding)
        }
    }

    private var related: [ProfileSearchID] {
        switch route {
        case .account: [.body, .goal, .privacy]
        case .bedtime: [.alerts]
        case .notifications: [.buddy]
        case .privacy: [.health, .legal]
        case .advanced: [.units, .training, .journal, .privacy]
        case .training: [.health]
        default: []
        }
    }

    @ViewBuilder private var prototypeContent: some View {
        switch route {
        case .body: baselines
        case .goal: goals
        case .account: account
        case .notifications: notifications
        case .units: units
        case .appIcon: appIcon
        case .training: training
        case .journal: journal
        case .bedtime: bedtime
        case .devices: devices
        case .advanced: advanced
        case .appleHealth: appleHealth
        case .privacy: privacy
        case .whatsNew: whatsNew
        case .scores: scores
        case .help: help
        case .legal: legal
        }
    }

    func group(_ title: LocalizedStringKey? = nil, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title { DirectionProfileHeading(title) }
            DirectionCard(radius: 23) { VStack(spacing: 0) { rows() } }
        }
    }

    func note(_ title: LocalizedStringKey) -> some View {
        Text(title, tableName: "Direction").directionText(.caption)
            .foregroundStyle(DirectionColor.muted).padding(metrics.textInset)
    }

    // Both 349 pt text boxes in 138:1507 and 138:1768 leave a single word on the last line.
    // Fit that break with the current font, language and width. Narrower layouts wrap normally.
    func wrappingNote(_ key: String) -> some View {
        let copy = DirectionDetailFormat.text(key, locale: locale)
        return ViewThatFits(in: .horizontal) {
            Text(String(copy)).fixedSize()
            if let space = copy.lastIndex(of: " ") {
                Text(String(copy[..<space] + "\n" + copy[copy.index(after: space)...])).fixedSize()
            }
            Text(String(copy)).fixedSize(horizontal: false, vertical: true)
        }
        .directionText(.caption).foregroundStyle(DirectionColor.muted)
        .frame(maxWidth: .infinity, alignment: .leading).padding(metrics.textInset)
        .accessibilityLabel(Text(String(copy)))
    }

    func toggle(_ title: LocalizedStringKey, _ key: WritableKeyPath<DirectionProfilePreferences, Bool>, detail: String? = nil) -> some View {
        let preferences = profile.preferences
        let binding = Binding(get: { preferences.wrappedValue[keyPath: key] }, set: { preferences.wrappedValue[keyPath: key] = $0 })
        return DirectionSettingsRow(title, subtitle: detail, accessory: .toggle(binding))
    }

    private var windDown: some View {
        toggle("wind_down_reminder", \.windDown, detail: DirectionDetailFormat.text("minutes_before_bedtime", locale: locale, values.windDownMinutes.formatted()))
    }

    private var baselines: some View {
        VStack(alignment: .leading, spacing: 0) {
            group("about_you") {
                let year = values.birthYear?.formatted(IntegerFormatStyle<Int>(locale: locale).grouping(.never))
                DirectionSettingsRow("birth_year", formattedValue: year, accessory: .readout)
                    .directionProfileDivider()
                DirectionSettingsRow("sex", value: "male", accessory: .readout).directionProfileDivider()
                DirectionSettingsRow("weight", formattedValue: values.weight.map { DirectionDetailFormat.text("weight_kg", locale: locale, $0.formatted()) },
                                     accessory: .readout)
            }
            group("baselines") {
                DirectionSettingsRow("max_heart_rate", subtitle: DirectionDetailFormat.text("estimated_from_your_age", locale: locale),
                                     formattedValue: values.heartRate.map { DirectionDetailFormat.text("heart_rate_bpm", locale: locale, $0.formatted()) },
                                     accessory: .readout)
                    .directionProfileDivider()
                DirectionSettingsRow("sleep_need", subtitle: DirectionDetailFormat.text("adjusts_as_ryft_learns_your_nights", locale: locale),
                                     formattedValue: values.sleepNeed.map { DirectionDetailFormat.duration(minutes: $0, locale: locale) },
                                     accessory: .readout)
            }.padding(.top, metrics.detailSectionGap)
            note("used_for_heart_rate_zones_your_sleep_need_an")
        }
    }

    private var goals: some View {
        VStack(alignment: .leading, spacing: 0) {
            goalIntro
            VStack(spacing: metrics.textInset) {
                let choices = DirectionProfileGoal.prototypeChoices
                ForEach(Array(choices.enumerated()), id: \.element) { index, goal in
                    DirectionSelectRow(goal.title, kind: .radio, selected: settings.goal == goal) {
                        profile.preferences.wrappedValue.goal = goal
                        if profile.preferences.wrappedValue.goal == goal { finishGoalSelection() }
                    }
                        .accessibilityIdentifier("direction.profile.goal." + goal.rawValue)
                        .directionStaggeredAppear(index: index, count: choices.count, active: optionsShown)
                }
            }.padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
        }
    }

    var goalIntro: some View {
        Text("ryft_shapes_your_daily_recommendation_around", tableName: "Direction").directionText(.label)
            .foregroundStyle(DirectionColor.muted).padding(.horizontal, metrics.textInset)
            .padding(.bottom, DirectionSpacing.controlPadding)
            .frame(minHeight: metrics.goalIntroHeight, alignment: .top)
    }

    private var account: some View {
        VStack(spacing: metrics.detailSectionGap) {
            group {
                DirectionSettingsRow("email", formattedValue: values.email,
                                     accessory: .readout).directionProfileDivider()
                DirectionSettingsRow("time_zone", formattedValue: values.timeZone, accessory: .readout).directionProfileDivider()
                DirectionSettingsRow("sign_in_methods", formattedValue: values.signInProviders, accessory: .readout)
            }
            group {
                DirectionSettingsRow("log_out", accessory: .readout).directionProfileDivider()
                DirectionSettingsRow("delete_account", subtitle: DirectionDetailFormat.text("permanent_asks_you_to_confirm", locale: locale), accessory: .readout)
            }
        }
    }

    @ViewBuilder private var notifications: some View {
        group("daily") {
            toggle("morning_summary", \.morning, detail: DirectionDetailFormat.text("when_your_scores_are_ready", locale: locale)).directionProfileDivider()
            windDown
        }
        group("activity") {
            toggle("workout_summary", \.workout, detail: DirectionDetailFormat.text("after_a_workout_is_saved", locale: locale)).directionProfileDivider()
            toggle("new_data", \.newData, detail: DirectionDetailFormat.text("when_your_device_has_synced", locale: locale))
        }.padding(.top, metrics.detailSectionGap)
        note("sounds_and_banners_are_managed_in_ios_settin")
    }

    @ViewBuilder var units: some View {
        group("follows_your_iphone") {
            DirectionSettingsRow("units", value: profile.live == nil ? "metric" : nil, formattedValue: profile.live?.units, accessory: .readout)
                .directionProfileDivider()
            DirectionSettingsRow("language", value: profile.live == nil ? "english" : nil, formattedValue: profile.live?.language, accessory: .readout)
        }
        if profile.live == nil || appIcons.isSupported {
            group("display") {
                if profile.live == nil {
                    toggle("large_numbers", \.largeNumbers, detail: DirectionDetailFormat.text("on_today_sleep_and_train", locale: locale))
                        .directionProfileDivider(after: appIcons.isSupported)
                }
                if appIcons.isSupported {
                    DirectionSettingsRow("app_icon", value: appIcons.active.map { .init($0.titleKey) }, accessory: .chevron { push(.appIcon) })
                        .accessibilityIdentifier("direction.profile.row.app_icon")
                }
            }.padding(.top, metrics.detailSectionGap)
        }
    }

    private var appIcon: some View {
        VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.rowGap) {
            let choices = DirectionAppIconChoice.allCases
            ForEach(Array(choices.enumerated()), id: \.element) { index, choice in
                DirectionSelectRow(.init(choice.titleKey), kind: .radio, selected: appIcons.active == choice,
                                   preview: Image(choice.previewName)) {
                    iconFailed = false
                    Task { await appIcons.selectIcon(choice) { iconFailed = true } }
                }
                .disabled(appIcons.isChanging)
                .accessibilityIdentifier("direction.profile.icon." + choice.rawValue)
                .directionStaggeredAppear(index: index, count: choices.count, active: optionsShown)
            }
            if iconFailed {
                DirectionGateError(message: DirectionUnwiredNotice.localized("app_icon_failed", locale: locale))
                    .accessibilityIdentifier("direction.profile.icon.failure")
            }
            Text("changes_the_icon_on_your_home_screen", tableName: "Direction").directionText(.labelParagraph)
                .foregroundStyle(DirectionColor.muted)
                .padding(metrics.textInset)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
    }

    private var training: some View {
        group {
            toggle("auto_advance", \.autoAdvance, detail: DirectionDetailFormat.text("move_to_the_next_exercise_after_a_set", locale: locale)).directionProfileDivider()
            DirectionSettingsRow("session_layout", value: "compact", accessory: .readout).directionProfileDivider()
            toggle("save_to_apple_health", \.saveWorkouts, detail: DirectionDetailFormat.text("strength_workouts", locale: locale))
        }
    }

    @ViewBuilder private var journal: some View {
        group("evening_questions") {
            toggle("caffeine", \.caffeine).directionProfileDivider()
            toggle("alcohol", \.alcohol).directionProfileDivider()
            toggle("late_meal", \.lateMeal).directionProfileDivider()
            toggle("stress", \.stress).directionProfileDivider()
            toggle("screen_before_bed", \.screen)
        }
        group {
            DirectionSettingsRow("reminder", formattedValue: DirectionDetailFormat.clock(minutes: values.reminder), accessory: .readout)
        }.padding(.top, metrics.detailSectionGap)
        note("skipping_a_day_is_fine")
    }

    @ViewBuilder private var bedtime: some View {
        DirectionCard {
            DirectionSleepDial(bedtime: profile.preferences.bedtime, wake: profile.preferences.wake, inBed: true)
                .frame(maxWidth: .infinity).padding(.vertical, metrics.dialInset)
        }
        group {
            DirectionSettingsRow("bedtime", formattedValue: DirectionDetailFormat.clock(minutes: settings.bedtime), accessory: .readout)
                .directionProfileDivider()
            DirectionSettingsRow("wake", formattedValue: DirectionDetailFormat.clock(minutes: settings.wake), accessory: .readout).directionProfileDivider()
            windDown
        }.padding(.top, metrics.dialGap)
        wrappingNote("suggested_from_your_sleep_need_drag_the_hand")
    }
}

#if DEBUG
#Preview("Body and baselines") { DirectionProfilePage(.body, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Goal") { DirectionProfilePage(.goal, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Account") { DirectionProfilePage(.account, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Notifications") { DirectionProfilePage(.notifications, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("App icon") { DirectionProfilePage(.appIcon, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Units and display") { DirectionProfilePage(.units, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Training") { DirectionProfilePage(.training, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Journal") { DirectionProfilePage(.journal, profile: DirectionProfileStore().input()).directionPresented() }
#Preview("Bedtime and wake") { DirectionProfilePage(.bedtime, profile: DirectionProfileStore().input()).directionPresented() }
#endif
