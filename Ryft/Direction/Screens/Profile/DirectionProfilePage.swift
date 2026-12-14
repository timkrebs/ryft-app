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
    let profile: DirectionProfileInput
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) var locale
    @Environment(\.directionComingSoon) var comingSoon
    private let route: DirectionProfileRoute
    let metrics = DirectionProfileMetrics.self
    var values: DirectionProfileData { profile.data }
    var appIcons: DirectionAppIconPicker { profile.appIcons }
    var settings: DirectionProfilePreferences { profile.settings }

    let push: (DirectionProfileRoute) -> Void

    init(_ route: DirectionProfileRoute, profile: DirectionProfileInput, push: @escaping (DirectionProfileRoute) -> Void = { _ in }) {
        self.route = route
        self.profile = profile
        self.push = push
    }

    var body: some View {
        VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader(route.title, back: true) {
                withTransaction(\.disablesAnimations, reduceMotion) { dismiss() }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) { content }
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.scrollIndicators(.hidden)
            if route == .appleHealth {
                DirectionSecondaryButton("open_health") {}
                    .padding(.horizontal, DirectionSpacing.controlPadding)
                    .padding(.bottom, metrics.healthButtonBottom)
            }
        }
        .directionCoverSurface()
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, route == .appIcon || route == .units { appIcons.refresh() }
        }
    }

    @ViewBuilder private var content: some View {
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
            DirectionCard { VStack(spacing: 0) { rows() } }
        }
    }

    func note(_ title: LocalizedStringKey) -> some View {
        Text(title, tableName: "Direction").directionText(.caption)
            .foregroundStyle(DirectionColor.muted).padding(metrics.textInset)
    }

    // Both 349 pt text boxes in 138:1507 and 138:1768 leave a single word on the last line.
    // Fit that break with the current font, language and width. Narrower layouts wrap normally.
    func wrappingNote(_ key: String.LocalizationValue) -> some View {
        let copy = String(localized: key, table: "Direction", locale: locale)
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
        toggle("wind_down_reminder", \.windDown, detail: DirectionDetailFormat.text("minutes_before_bedtime", values.windDownMinutes.formatted()))
    }

    private var baselines: some View {
        VStack(alignment: .leading, spacing: 0) {
            group("about_you") {
                DirectionSettingsRow("birth_year", formattedValue: values.birthYear.formatted(IntegerFormatStyle<Int>(locale: locale).grouping(.never)),
                                     accessory: .chevron {})
                    .directionProfileDivider()
                DirectionSettingsRow("sex", value: "male", accessory: .chevron {}).directionProfileDivider()
                DirectionSettingsRow("weight", formattedValue: DirectionDetailFormat.text("weight_kg", values.weight.formatted()), accessory: .chevron {})
            }
            group("baselines") {
                DirectionSettingsRow("max_heart_rate", subtitle: DirectionDetailFormat.text("estimated_from_your_age"),
                                     formattedValue: DirectionDetailFormat.text("heart_rate_bpm", values.heartRate.formatted()), accessory: .chevron {})
                    .directionProfileDivider()
                DirectionSettingsRow("sleep_need", subtitle: DirectionDetailFormat.text("adjusts_as_ryft_learns_your_nights"),
                                     formattedValue: DirectionDetailFormat.duration(minutes: values.sleepNeed, locale: locale), accessory: .chevron {})
            }.padding(.top, metrics.detailSectionGap)
            note("used_for_heart_rate_zones_your_sleep_need_an")
        }
    }

    private var goals: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("ryft_shapes_your_daily_recommendation_around", tableName: "Direction").directionText(.label)
                .foregroundStyle(DirectionColor.muted).padding(.horizontal, metrics.textInset)
                .padding(.bottom, DirectionSpacing.controlPadding)
                .frame(minHeight: metrics.goalIntroHeight, alignment: .top)
            VStack(spacing: metrics.textInset) {
                ForEach(DirectionProfileGoal.allCases, id: \.self) { goal in
                    DirectionSelectRow(goal.title, kind: .radio, selected: settings.goal == goal) { profile.preferences.wrappedValue.goal = goal }
                        .accessibilityIdentifier("direction.profile.goal." + goal.rawValue)
                }
            }.padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
        }
    }

    private var account: some View {
        VStack(spacing: metrics.detailSectionGap) {
            group {
                DirectionSettingsRow("email", formattedValue: values.email,
                                     accessory: .readout).directionProfileDivider()
                DirectionSettingsRow("time_zone", formattedValue: values.timeZone, accessory: .chevron {}).directionProfileDivider()
                DirectionSettingsRow("sign_in_methods", formattedValue: values.signInProviders, accessory: .chevron {})
            }
            group {
                DirectionSettingsRow("log_out", accessory: .chevron {}).directionProfileDivider()
                DirectionSettingsRow("delete_account", subtitle: DirectionDetailFormat.text("permanent_asks_you_to_confirm"), accessory: .chevron {})
            }
        }
    }

    @ViewBuilder private var notifications: some View {
        group("daily") {
            toggle("morning_summary", \.morning, detail: DirectionDetailFormat.text("when_your_scores_are_ready")).directionProfileDivider()
            windDown
        }
        group("activity") {
            toggle("workout_summary", \.workout, detail: DirectionDetailFormat.text("after_a_workout_is_saved")).directionProfileDivider()
            toggle("new_data", \.newData, detail: DirectionDetailFormat.text("when_your_device_has_synced"))
        }.padding(.top, metrics.detailSectionGap)
        note("sounds_and_banners_are_managed_in_ios_settin")
    }

    @ViewBuilder private var units: some View {
        group("follows_your_iphone") {
            DirectionSettingsRow("units", value: "metric", accessory: .readout).directionProfileDivider()
            DirectionSettingsRow("language", value: "english", accessory: .readout)
        }
        group("display") {
            toggle("large_numbers", \.largeNumbers, detail: DirectionDetailFormat.text("on_today_sleep_and_train"))
                .directionProfileDivider(after: appIcons.isSupported)
            if appIcons.isSupported {
                DirectionSettingsRow("app_icon", value: appIcons.active.map { .init($0.titleKey) }, accessory: .chevron { push(.appIcon) })
                    .accessibilityIdentifier("direction.profile.row.app_icon")
            }
        }.padding(.top, metrics.detailSectionGap)
    }

    private var appIcon: some View {
        VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.rowGap) {
            ForEach(DirectionAppIconChoice.allCases, id: \.self) { choice in
                DirectionSelectRow(.init(choice.titleKey), kind: .radio, selected: appIcons.active == choice,
                                   preview: Image(choice.previewName)) {
                    Task { await appIcons.selectIcon(choice) }
                }
                .disabled(appIcons.isChanging)
                .accessibilityIdentifier("direction.profile.icon." + choice.rawValue)
            }
            Text("changes_the_icon_on_your_home_screen", tableName: "Direction").directionText(.labelParagraph)
                .foregroundStyle(DirectionColor.muted)
                .padding(metrics.textInset)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
    }

    private var training: some View {
        group {
            toggle("auto_advance", \.autoAdvance, detail: DirectionDetailFormat.text("move_to_the_next_exercise_after_a_set")).directionProfileDivider()
            DirectionSettingsRow("session_layout", value: "compact", accessory: .chevron {}).directionProfileDivider()
            toggle("save_to_apple_health", \.saveWorkouts, detail: DirectionDetailFormat.text("strength_workouts"))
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
            DirectionSettingsRow("reminder", formattedValue: DirectionDetailFormat.clock(minutes: values.reminder), accessory: .chevron {})
        }.padding(.top, metrics.detailSectionGap)
        note("skipping_a_day_is_fine")
    }

    @ViewBuilder private var bedtime: some View {
        DirectionCard {
            DirectionSleepDial(bedtime: profile.preferences.bedtime, wake: profile.preferences.wake, inBed: true)
                .frame(maxWidth: .infinity).padding(.vertical, metrics.dialInset)
        }
        group {
            DirectionSettingsRow("bedtime", formattedValue: DirectionDetailFormat.clock(minutes: settings.bedtime), accessory: .chevron {})
                .directionProfileDivider()
            DirectionSettingsRow("wake", formattedValue: DirectionDetailFormat.clock(minutes: settings.wake), accessory: .chevron {}).directionProfileDivider()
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
