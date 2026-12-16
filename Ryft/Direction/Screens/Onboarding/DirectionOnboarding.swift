import SwiftUI

#if DEBUG
struct DirectionOnboarding: View {
    private let data: DirectionOnboardingData
    @Binding private var flow: DirectionOnboardingFlow
    private let signInFailed: Bool
    private let actions: DirectionOnboardingActions

    /// - Parameters:
    ///   - flow: where the onboarding is and what was chosen; its `run` starts it again at its first page.
    ///   - signInFailed: the account page shows that the last sign-in didn't complete.
    init(data: DirectionOnboardingData, flow: Binding<DirectionOnboardingFlow>, signInFailed: Bool = false,
         actions: DirectionOnboardingActions = DirectionOnboardingActions()) {
        self.data = data
        _flow = flow
        self.signInFailed = signInFailed
        self.actions = actions
    }

    var body: some View {
        NavigationStack(path: $flow.path) {
            page(.welcome)
                .navigationDestination(for: DirectionOnboardingRoute.self) { route in
                    page(route).background {
                        if route != .allSet { DirectionBackSwipe().allowsHitTesting(false) }
                    }
                }
        }
        .id(flow.run)
        .modifier(DirectionHostControlsModifier())
    }

    private func page(_ route: DirectionOnboardingRoute) -> some View {
        DirectionOnboardingPage(route: route, data: data, flow: $flow, signInFailed: signInFailed, handlers: actions)
            .toolbar(.hidden, for: .navigationBar)
    }
}

struct DirectionOnboardingPage: View {
    let route: DirectionOnboardingRoute
    let data: DirectionOnboardingData
    @Binding var flow: DirectionOnboardingFlow
    let signInFailed: Bool
    /// What finishing and moving on from a failed sign-in do (`actions` is the page's buttons).
    let handlers: DirectionOnboardingActions
    let metrics = DirectionOnboardingMetrics.self
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.locale) var locale
    @Environment(\.directionComingSoon) var comingSoon

    init(route: DirectionOnboardingRoute, data: DirectionOnboardingData, flow: Binding<DirectionOnboardingFlow>, signInFailed: Bool,
         handlers: DirectionOnboardingActions) {
        self.route = route
        self.data = data
        _flow = flow
        self.signInFailed = signInFailed
        self.handlers = handlers
    }

    var body: some View {
        let back: (() -> Void)? = route == .allSet ? nil : {
            withTransaction(\.disablesAnimations, reduceMotion) {
                if signInFailed { handlers.clearSignInError() }
                flow.back()
            }
        }
        DirectionOnboardingFrame(route: route, back: back) {
            if route == .welcome {
                DirectionOnboardingWelcome(page: $flow.welcomePage)
            } else {
                details
            }
        } actions: {
            actions
        }
    }

    func caption(_ title: String, height: CGFloat) -> some View {
        Text(LocalizedStringKey(title), tableName: "Direction")
            .directionText(.caption)
            .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.center)
            .padding(.horizontal, metrics.subtitleInset - DirectionSpacing.controlPadding)
            .frame(maxWidth: .infinity, minHeight: height, alignment: .top)
    }

    @ViewBuilder private var details: some View {
        switch route {
        case .welcome: EmptyView()
        case .account: DirectionOnboardingRows(items: data.promises)
        case .consent, .goal, .aboutYou, .wear: DirectionOnboardingChoices(route: route, data: data, flow: $flow)
        case .direct: DirectionOnboardingRows(items: data.garmin)
        case .noDevice: DirectionOnboardingRows(items: data.noDevice)
        case .appleHealth: DirectionOnboardingHealth()
        case .connected:
            DirectionOnboardingRows(items: data.connected)
            Text(String(DirectionDetailFormat.text("scores_sharpen_over_first_nights", data.nights)))
                .directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
                .multilineTextAlignment(.center).padding(.horizontal, metrics.subtitleInset - DirectionSpacing.controlPadding)
                .padding(.top, DirectionSpacing.controlPadding)
        case .notifications:
            VStack(spacing: metrics.sampleGap) {
                ForEach(data.notifications.indices, id: \.self) { index in
                    let sample = data.notifications[index]
                    DirectionNotificationPreview(sample.title, message: sample.message, time: "now",
                                                 monogram: DirectionDetailFormat.text("ryft_monogram"), monogramTop: metrics.notificationMonogramTop)
                }
            }.padding(.horizontal, DirectionSpacing.controlPadding)
        case .allSet: DirectionOnboardingTimeline(timeline: data.timeline)
        }
    }

}
#endif

extension AnyTransition {
    static func directionOnboarding(back: Bool, reduceMotion: Bool) -> Self {
        guard !reduceMotion else { return .identity }
        return .asymmetric(insertion: .move(edge: back ? .leading : .trailing),
                           removal: .move(edge: back ? .trailing : .leading))
    }
}

struct DirectionOnboardingFrame<Details: View, Actions: View>: View {
    let route: DirectionOnboardingRoute
    var title: Text?
    var lead: Text?
    var back: (() -> Void)?
    var backDisabled = false
    var showsProgress = true
    var progressStep: Int?
    var headingID: String?
    var connectionConfirmed = true
    @ViewBuilder let details: () -> Details
    @ViewBuilder let actions: () -> Actions
    private let metrics = DirectionOnboardingMetrics.self
    @Environment(\.locale) private var locale

    var body: some View {
        GeometryReader { viewport in
            ScrollView {
                VStack(spacing: 0) {
                    if route == .welcome {
                        details()
                    } else {
                        header
                        intro
                        details().padding(.horizontal, DirectionSpacing.controlPadding)
                    }
                    Spacer(minLength: metrics.rowGap)
                    actions().padding(.horizontal, DirectionSpacing.controlPadding)
                }
                .frame(minHeight: viewport.size.height)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .padding(.top, route == .welcome ? 0 : -DirectionCoverMetrics.headerLift)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
    }

    private var header: some View {
        ZStack {
            if showsProgress, let step = progressStep ?? route.progress { DirectionOnboardingProgress(step: step) }
            if let back {
                DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud, action: back)
                    .disabled(backDisabled)
                    .accessibilityIdentifier("firstRun.back")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, DirectionSpacing.cardPadding)
            }
        }
        .frame(minHeight: DirectionHeight.hitArea)
    }

    private var intro: some View {
        let layout = metrics.intro(route)
        return VStack(spacing: 0) {
            hero.frame(minHeight: layout.title - metrics.headerBottom, alignment: .top)
            Group {
                if let title {
                    title.directionText(.titleLarge)
                } else {
                    pageText(route.heading, style: .titleLarge, fitsLastWord: [.consent, .goal, .noDevice, .appleHealth].contains(route))
                }
            }
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(headingID ?? "direction.onboarding." + route.rawValue)
            .padding(.horizontal, metrics.titleInset)
            .padding(.bottom, metrics.titleSubtitleGap)
            Group {
                if let lead {
                    lead.directionText(.bodyLParagraph)
                } else {
                    pageText(route.subtitle, style: .bodyLParagraph, fitsLastWord: route == .aboutYou)
                }
            }
            .foregroundStyle(DirectionColor.muted)
            .padding(.horizontal, metrics.subtitleInset)
            .padding(.bottom, layout.detailGap)
        }
        .multilineTextAlignment(.center)
    }

    private var completionColor: Color {
        if route == .allSet { return DirectionColor.volt }
        return connectionConfirmed ? DirectionColor.recovery : DirectionColor.pure
    }

    @ViewBuilder private var hero: some View {
        switch route {
        case .account, .notifications, .appleHealth:
            DirectionIconView(route == .account ? .shield : (route == .notifications ? .bell : .heart), size: metrics.introGlyph)
                .foregroundStyle(route == .appleHealth ? DirectionColor.strain : DirectionColor.carbon)
                .frame(width: metrics.introTile, height: metrics.introTile)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.field, style: .circular))
                .padding(.top, metrics.rowGap).accessibilityHidden(true)
        case .connected, .allSet:
            DirectionIconView(route == .connected && !connectionConfirmed ? .info : .check, size: metrics.doneGlyph)
                .foregroundStyle(route == .connected && connectionConfirmed ? DirectionColor.pure : DirectionColor.carbon)
                .frame(width: metrics.doneTile, height: metrics.doneTile)
                .background(completionColor, in: Circle())
                .padding(.top, metrics.doneTop).accessibilityHidden(true)
        case .direct:
            HStack(spacing: metrics.deviceGap) {
                DirectionIconView(.watch, size: metrics.deviceTile / 2)
                    .frame(width: metrics.deviceTile, height: metrics.deviceTile)
                    .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: metrics.deviceRadius, style: .circular))
                Text("ryft_monogram", tableName: "Direction").directionText(.titleSheet).foregroundStyle(DirectionColor.volt)
                    .frame(minWidth: metrics.deviceTile, minHeight: metrics.deviceTile)
                    .background(DirectionColor.carbon, in: RoundedRectangle(cornerRadius: metrics.deviceRadius, style: .circular))
            }
            .overlay {
                DirectionIconView(.link, size: metrics.linkTile / 2).frame(width: metrics.linkTile, height: metrics.linkTile)
                    .background(DirectionColor.volt, in: Circle())
                    .overlay { Circle().strokeBorder(DirectionColor.cloud, lineWidth: metrics.linkRim) }
            }
            .padding(.top, metrics.rowGap)
            .accessibilityElement(children: .ignore).accessibilityLabel(Text("connect_garmin_directly", tableName: "Direction"))
        default: Color.clear.frame(height: 0)
        }
    }

}

struct DirectionConnectedCounts: View {
    let rows: [DirectionOnboardingRow]
    let complete: Bool
    @Environment(\.locale) private var locale

    init(rows: [DirectionOnboardingRow], complete: Bool) {
        self.rows = rows
        self.complete = complete
    }

    var body: some View {
        DirectionOnboardingRows(items: rows)
        VStack(spacing: DirectionOnboardingMetrics.smallGap) {
            Text(String(DirectionDetailFormat.text("scores_sharpen_over_first_nights", locale: locale, Int64(7))))
                .directionText(.labelParagraph)
            if !complete {
                Text("import_counts_pending", tableName: "Direction").directionText(.labelParagraph)
            }
        }
        .foregroundStyle(DirectionColor.muted)
        .multilineTextAlignment(.center)
        .padding(.top, DirectionSpacing.controlPadding)
    }

    static func rows(sleepNights: Int, workouts: Int, heartRateDays: Int, complete: Bool) -> [DirectionOnboardingRow] {
        [
            .init("nights_of_sleep", .moon, count: sleepNights, tint: DirectionColor.sleep, countIsPartial: !complete),
            .init("profile_workouts", .dumbbell, count: workouts, tint: DirectionColor.strain, countIsPartial: !complete),
            .init("days_of_heart_rate", .heart, count: heartRateDays, tint: DirectionColor.recovery, countIsPartial: !complete),
        ]
    }
}

struct DirectionOnboardingRows: View {
    let items: [DirectionOnboardingRow]
    private let metrics = DirectionOnboardingMetrics.self
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionCard {
            VStack(spacing: 0) {
                ForEach(items.indices, id: \.self) { index in
                    readout(items[index])
                        .directionProfileDivider(after: index < items.count - 1, leading: metrics.listTextInset)
                }
            }
        }
    }

    @ViewBuilder private func readout(_ row: DirectionOnboardingRow) -> some View {
        let view = DirectionSettingsRow(row.title, icon: row.icon, subtitle: row.subtitle, formattedValue: row.countText(locale: locale),
                                        tint: row.tint ?? DirectionColor.carbon, tile: row.tint?.opacity(metrics.listTintOpacity) ?? DirectionColor.cloud,
                                        accessory: .readout)
        if let count = row.spokenCount(locale: locale) {
            view.accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(row.title, tableName: "Direction"))
                .accessibilityValue(Text(String(count)))
        } else {
            view
        }
    }
}

extension DirectionOnboardingFrame {
    // The six English frame boxes leave one word on their last line. Fit that break
    // at the proposed width, allowing the entire translation to reflow at larger sizes.
    @ViewBuilder func pageText(_ key: String, style: DirectionTextStyle, fitsLastWord: Bool) -> some View {
        let label = Text(LocalizedStringKey(key), tableName: "Direction")
        if fitsLastWord, locale.language.languageCode == .english {
            let copy = String(localized: String.LocalizationValue(key), table: "Direction", locale: locale)
            ViewThatFits(in: .horizontal) {
                label.directionText(style).fixedSize()
                if let space = copy.lastIndex(of: " ") {
                    Text(String(copy[..<space] + "\n" + copy[copy.index(after: space)...])).directionText(style).fixedSize()
                }
                label.directionText(style).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityLabel(label)
        } else {
            label.directionText(style)
        }
    }
}
