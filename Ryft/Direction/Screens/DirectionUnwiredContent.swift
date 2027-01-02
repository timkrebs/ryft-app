import SwiftUI

enum DirectionShellContent {
    case screens(DirectionContent)
    case unwired(DirectionUnwiredContent, profile: DirectionProfileInput? = nil, measurements: DirectionMeasurements? = nil)

    var profileInitials: String {
        switch self {
        case .screens(let content): content.data.profile.initials
        case .unwired(_, let profile, _): profile?.data.initials ?? ""
        }
    }

    var profileInput: DirectionProfileInput? {
        switch self {
        case .screens(let content): content.profile
        case .unwired(_, let profile, _): profile
        }
    }

    var quickAdd: DirectionQuickAddData? {
        if case .screens(let content) = self { return content.data.quickAdd }
        return nil
    }
}

/// The shell can describe the state of a screen before its data source is connected.
struct DirectionUnwiredContent: Equatable {
    let day: Date
    let calendar: Calendar
    let staleSince: Date?
    let requestID: String?
    let offline: Bool
    let catchUp: DirectionCatchUpData?

    init(day: Date, calendar: Calendar, staleSince: Date?, requestID: String?, offline: Bool = false,
         catchUp: DirectionCatchUpData? = nil) {
        self.day = day
        self.calendar = calendar
        self.staleSince = staleSince
        self.requestID = requestID
        self.offline = offline
        self.catchUp = catchUp
    }
}

struct DirectionUnwiredTab: View {
    @Environment(\.directionPageVisible) private var visible
    let tab: DirectionTab
    let data: DirectionUnwiredContent
    let state: DirectionShellState
    let actions: DirectionShellActions
    let connected: Bool
    @Environment(\.directionLiveAge) private var age
    @Environment(\.directionOpen) private var open

    init(tab: DirectionTab, data: DirectionUnwiredContent, state: DirectionShellState, actions: DirectionShellActions, connected: Bool = false) {
        self.tab = tab
        self.data = data
        self.state = state
        self.actions = actions
        self.connected = connected
    }

    var body: some View {
        let screen = connected && (state.screen == .device || state.screen.usesNoDeviceFrames) ? .empty : state.screen
        DirectionTabPage(tab, day: data.day, calendar: data.calendar, catchUp: tab == .today ? data.catchUp : nil) {
            VStack(spacing: DirectionSpacing.cardGap) {
                DirectionReadStatus(state: screen, data: data, seconds: state.busySecondsRemaining, unwired: !connected) {
                    if let screen = DirectionLoadingScreen(rawValue: tab.rawValue) { actions.retry(screen) }
                }
                .accessibilityIdentifier(connected ? "direction.live.\(tab.rawValue).status" : "direction.unwired.\(tab.rawValue)")
                if connected && tab == .today {
                    TodayPanorama(calendar: data.calendar, subtitle: "", visible: visible)
                    DirectionTodayWeek()
                    TodaySummaryCards()
                }
                if !connected { DirectionUnwiredNotice(comingSoon: tab == .fuel && state.comingSoon.contains(.fuel)) }
                if tab == .health, age?.visibility == .available {
                    DirectionSettingsRow("ryft_age", accessory: .chevron { open(.ryftAge) })
                        .accessibilityIdentifier("direction.health.trends")
                }
            }
        }
    }
}

extension EnvironmentValues {
    @Entry var directionShowsReadStatus = true
}

struct DirectionReadStatus: View {
    @Environment(\.directionShowsReadStatus) private var showsReadStatus
    @Environment(\.directionSyncHeader) private var syncHeader
    @Environment(\.locale) private var locale
    let state: DirectionScreenState
    let data: DirectionUnwiredContent
    let seconds: Int
    var keepsValues = false
    var unwired = false
    let retry: () -> Void

    private var screen: DirectionScreenState { data.offline && !unwired ? .offline : state }

    var body: some View {
        let lastUpdate = syncHeader == nil && (keepsValues || unwired) ? data.staleSince : nil
        let requestID = [DirectionScreenState.busy, .syncError, .pageError].contains(screen) ? data.requestID : nil
        if showsReadStatus, statusKey != nil || lastUpdate != nil || offersRetry || requestID != nil {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                if let key = statusKey {
                    Text(key, tableName: "Direction").directionText(.label)
                }
                if screen == .busy {
                    let wait = Duration.seconds(seconds).formatted(.units(allowed: [.seconds], width: .wide).locale(locale))
                    Text(String(format: DirectionUnwiredNotice.localized("live_busy_wait", locale: locale), wait)).directionText(.label)
                }
                if let date = lastUpdate {
                    let time = date.formatted(.dateTime.month().day().hour().minute().locale(locale))
                    Text(String(format: DirectionUnwiredNotice.localized("live_stale_since", locale: locale), time))
                        .directionText(.label).accessibilityIdentifier("direction.staleSince")
                }
                if offersRetry {
                    DirectionSecondaryButton("try_again", action: retry)
                }
                if let requestID {
                    Text(String(DirectionDetailFormat.text("request_id_value", requestID))).directionText(.caption)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var offersRetry: Bool {
        if syncHeader?.ownsStatus == true, screen == .offline || screen == .syncError { return false }
        return screen == .syncError || screen == .pageError || (screen == .offline && !unwired)
    }

    private var statusKey: LocalizedStringKey? {
        if syncHeader?.ownsStatus == true, screen == .offline || screen == .syncError { return nil }
        if syncHeader?.line != nil, screen == .loading { return nil }
        if keepsValues, screen == .loading || screen == .calibrating || screen == .empty || screen.usesNoDeviceFrames { return nil }
        return switch screen {
        case .loading: "live_loading"
        case .offline: "live_offline"
        case .calibrating: "calibrating"
        case .empty: "live_empty"
        case .noDevice, .noDeviceCheckedIn: "live_no_device"
        case .syncError: "live_sync_error"
        case .pageError: "couldn_t_load_this_page"
        case .busy: "ryft_is_busy_right_now"
        case .device: nil
        }
    }
}

struct DirectionUnwiredRoute: View {
    let route: DirectionRoute
    let state: DirectionShellState
    let actions: DirectionShellActions
    let back: (() -> Void)?

    init(_ route: DirectionRoute, state: DirectionShellState,
         actions: DirectionShellActions, back: (() -> Void)? = nil) {
        self.route = route
        self.state = state
        self.actions = actions
        self.back = back
    }

    var body: some View {
        DirectionDetailPage(title, back: back) {
            DirectionUnwiredNotice(comingSoon: comingSoon)
            if route == .profile {
                #if DEBUG
                if let developerFlags = actions.developerFlags {
                    DirectionSecondaryButton("profile_feature_flags", action: developerFlags)
                }
                #endif
                DirectionSecondaryButton("log_out", action: actions.logOut)
            }
        }
    }

    private var comingSoon: Bool {
        switch route {
        case .nutritionScore, .nutritionQuality: state.comingSoon.contains(.nutrition)
        case .ryftAge: state.comingSoon.contains(.ryftAge)
        default: false
        }
    }

    private var title: LocalizedStringKey {
        switch route {
        case .profile: "profile"
        case .addSleep: "add_sleep"
        case .morningCheckIn: "morning_check_in"
        case .enteredSleep: "sleep"
        case .effort: "live_effort"
        case .bedtime: "bedtime"
        case .devices: "devices_and_sync"
        case .advanced: "advanced"
        case .appleHealth: "apple_health"
        case .nutritionQuality: "food_quality"
        default: DirectionLoadingScreen(rawValue: route.rawValue)?.title ?? "live_unwired_title"
        }
    }
}

struct DirectionUnwiredNotice: View {
    static let titleKey = "live_unwired_title"
    static let messageKey = "live_unwired_message"

    @Environment(\.locale) private var locale
    var comingSoon = false

    var body: some View {
        let message = Text(LocalizedStringKey(Self.messageKey), tableName: "Direction")
        if comingSoon {
            DirectionEmptyState(title: Text("coming_soon", tableName: "Direction"), message: message, icon: .info, layout: .error)
        } else {
            DirectionEmptyState(title: Text(LocalizedStringKey(Self.titleKey), tableName: "Direction"),
                                message: message, icon: .info, layout: .error)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(String(Self.accessibilityLabel(locale: locale))))
                .accessibilityIdentifier("direction.notConnected")
        }
    }

    static func accessibilityLabel(locale: Locale) -> String {
        [localized(titleKey, locale: locale), localized(messageKey, locale: locale)].joined(separator: ". ")
    }

    // Reuse the two immutable resource bundles. The explicit localizations API reopens the table
    // for every lookup. Keep its fallback for missing keys and other language preferences.
    private static let catalogs = ["de", "en"].reduce(into: [String: Bundle]()) { result, language in
        if let url = Bundle.main.url(forResource: language, withExtension: "lproj") {
            result[language] = Bundle(url: url)
        }
    }

    static func localized(_ key: String, locale: Locale) -> String {
        if let language = locale.language.languageCode?.identifier, let catalog = catalogs[language] {
            let value = catalog.localizedString(forKey: key, value: nil, table: "Direction")
            if value != key { return value }
        }
        return Bundle.main.localizedString(forKey: key, value: nil, table: "Direction", localizations: [locale.language])
    }
}
