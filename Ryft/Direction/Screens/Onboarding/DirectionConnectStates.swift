import SwiftUI

/// 209:2097. The data card is the app-owned view underneath the system authentication sheet.
struct DirectionConnectSignIn: View {
    let choice: DirectionWearable
    let signIn: () -> Void
    let proceed: () -> Void
    let back: () -> Void

    var body: some View {
        DirectionDirectTrackerGate(choice: choice, signIn: signIn, proceed: proceed, back: back)
    }
}

/// 209:2178
struct DirectionConnectConnecting: View {
    private let metrics = DirectionOnboardingMetrics.self

    var body: some View {
        DirectionOnboardingFrame(route: .direct, title: Text("finishing_the_connection", tableName: "Direction"),
                                 lead: Text("takes_a_moment_keep_open", tableName: "Direction"),
                                 reservesTwoTitleLines: true, detailGap: metrics.connectDotsTop) {
            HStack(spacing: metrics.connectDotGap) {
                ForEach([DirectionColor.carbon, DirectionColor.muted, DirectionColor.hairline], id: \.self) { color in
                    Circle().fill(color).frame(width: metrics.connectDot, height: metrics.connectDot)
                }
            }
            .accessibilityHidden(true)
        } actions: {
            EmptyView()
        }
    }
}

/// 209:2256
struct DirectionConnectConnected: View {
    @Environment(\.locale) private var locale
    var title = Text("garmin_is_connected", tableName: "Direction")
    var lead = Text("garmin_connected_lead", tableName: "Direction")
    var delivery: String?
    let proceed: () -> Void

    var body: some View {
        DirectionOnboardingFrame(route: .direct, title: title, lead: lead, actionBottomInset: DirectionOnboardingMetrics.connectSingleActionInset) {
            DirectionOnboardingRows(items: [
                .init("connected", .check, subtitle: delivery ?? String(localized: "arrives_on_garmin_schedule", table: "Direction", locale: locale)),
                .init("from_today_on", .calendar, subtitle: String(localized: "history_from_apple_health", table: "Direction", locale: locale),
                      iconSize: DirectionOnboardingMetrics.garminCalendarGlyph),
                .init("disconnect_at_any_time", .x, subtitle: String(localized: "in_profile_devices_and_sync", table: "Direction", locale: locale)),
            ])
        } actions: {
            DirectionPrimaryButton("continue", action: proceed)
        }
    }
}

/// 209:2337
struct DirectionConnectNotConnected: View {
    var title = Text("garmin_not_connected", tableName: "Direction")
    let back: () -> Void
    let retry: () -> Void
    let proceed: () -> Void

    var body: some View {
        DirectionOnboardingFrame(route: .direct, title: title, lead: Text("connect_cancelled_note", tableName: "Direction"),
                                 back: back, reservesTwoTitleLines: true) {
            EmptyView()
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionPrimaryButton("try_again", action: retry)
                DirectionQuietButton("use_apple_health_instead", action: proceed)
            }
        }
    }
}

/// 209:2411
struct DirectionConnectFull: View {
    var title = Text("garmin_connections_full", tableName: "Direction")
    var lead = Text("connections_full_note", tableName: "Direction")
    let back: () -> Void
    let proceed: () -> Void

    var body: some View {
        DirectionOnboardingFrame(route: .direct, title: title, lead: lead, back: back,
                                 actionBottomInset: DirectionOnboardingMetrics.connectSingleActionInset) {
            EmptyView()
        } actions: {
            DirectionPrimaryButton("continue_with_apple_health", action: proceed)
        }
    }
}

#if DEBUG
#Preview("Connect 2 · Under the system browser") {
    DirectionConnectSignIn(choice: .garmin, signIn: {}, proceed: {}, back: {})
        .environment(\.locale, Locale(identifier: "en")).directionPresented()
}

#Preview("Connect 3 · Connecting") {
    DirectionConnectConnecting().environment(\.locale, Locale(identifier: "en")).directionPresented()
}

#Preview("Connect 4 · Garmin connected") {
    DirectionConnectConnected(proceed: {}).environment(\.locale, Locale(identifier: "en")).directionPresented()
}

#Preview("Connect 4 · Suunto connected") {
    DirectionConnectConnected(title: Text(verbatim: "Suunto is connected"),
                              lead: Text(verbatim: "New nights and workouts now arrive straight from Suunto. Next, allow Apple Health for your history."),
                              delivery: "Data arrives on Suunto’s schedule.", proceed: {})
        .environment(\.locale, Locale(identifier: "en")).directionPresented()
}

#Preview("Connect 5 · Not connected") {
    DirectionConnectNotConnected(back: {}, retry: {}, proceed: {})
        .environment(\.locale, Locale(identifier: "en")).directionPresented()
}

#Preview("Connect 6 · Provider is full") {
    DirectionConnectFull(back: {}, proceed: {}).environment(\.locale, Locale(identifier: "en")).directionPresented()
}
#endif
