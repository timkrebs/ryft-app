#if DEBUG
import SwiftUI

struct DirectionOnboarding: View {
    private let store: DirectionScenarioStore
    @State private var controls = false
    @State private var shakeRearm = 0
    @Environment(\.directionTypeface) private var typeface

    init(store: DirectionScenarioStore) {
        self.store = store
    }

    var body: some View {
        @Bindable var state = store.onboarding
        NavigationStack(path: $state.path) {
            page(.welcome)
                .navigationDestination(for: DirectionOnboardingRoute.self) { route in
                    page(route).background {
                        if route != .allSet { DirectionBackSwipe().allowsHitTesting(false) }
                    }
                }
        }
        .id(ObjectIdentifier(state))
        .background {
            DirectionShakeResponder(rearm: shakeRearm) { controls = true }
                .allowsHitTesting(false).accessibilityHidden(true)
        }
        .sheet(isPresented: $controls, onDismiss: { shakeRearm += 1 }) {
            DirectionControlsSheet(store: store)
                .environment(\.directionTypeface, typeface)
                .directionPresented()
        }
    }

    private func page(_ route: DirectionOnboardingRoute) -> some View {
        DirectionOnboardingPage(route: route, store: store)
            .toolbar(.hidden, for: .navigationBar)
    }
}

struct DirectionOnboardingPage: View {
    let route: DirectionOnboardingRoute
    let store: DirectionScenarioStore
    var state: DirectionOnboardingState { store.onboarding }
    let metrics = DirectionOnboardingMetrics.self
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.locale) var locale

    init(route: DirectionOnboardingRoute, store: DirectionScenarioStore) {
        self.route = route
        self.store = store
    }

    var body: some View {
        GeometryReader { viewport in
            ScrollView {
                VStack(spacing: 0) {
                    if route == .welcome {
                        DirectionOnboardingWelcome()
                    } else {
                        header
                        intro
                        details.padding(.horizontal, DirectionSpacing.controlPadding)
                    }
                    Spacer(minLength: metrics.rowGap)
                    actions.padding(.horizontal, DirectionSpacing.controlPadding)
                }
                .frame(minHeight: viewport.size.height)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.top, route == .welcome ? 0 : -DirectionCoverMetrics.headerLift)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
    }

    private var header: some View {
        ZStack {
            if let step = route.progress { DirectionOnboardingProgress(step: step) }
            if route != .allSet {
                DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud) {
                    withTransaction(\.disablesAnimations, reduceMotion) { state.back() }
                }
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
            pageText(route.heading, style: .titleLarge, fitsLastWord: [.consent, .goal, .noDevice, .appleHealth].contains(route))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("direction.onboarding." + route.rawValue)
                .padding(.horizontal, metrics.titleInset)
                .padding(.bottom, metrics.titleSubtitleGap)
            pageText(route.subtitle, style: .bodyLParagraph, fitsLastWord: route == .aboutYou)
                .foregroundStyle(DirectionColor.muted)
                .padding(.horizontal, metrics.subtitleInset)
                .padding(.bottom, layout.detailGap)
        }
        .multilineTextAlignment(.center)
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
            DirectionIconView(.check, size: metrics.doneGlyph)
                .foregroundStyle(route == .connected ? DirectionColor.pure : DirectionColor.carbon)
                .frame(width: metrics.doneTile, height: metrics.doneTile)
                .background(route == .connected ? DirectionColor.recovery : DirectionColor.volt, in: Circle())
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

    @ViewBuilder private var details: some View {
        switch route {
        case .welcome: EmptyView()
        case .account: rows(DirectionOnboardingFixtures.promises)
        case .consent, .goal, .aboutYou, .wear: DirectionOnboardingChoices(route: route, state: state)
        case .direct: rows(DirectionOnboardingFixtures.garmin)
        case .noDevice: rows(DirectionOnboardingFixtures.noDevice)
        case .appleHealth: DirectionOnboardingHealth()
        case .connected:
            rows(DirectionOnboardingFixtures.connected)
            Text(String(DirectionDetailFormat.text("your_scores_sharpen_over_your_first_7_nights", DirectionOnboardingFixtures.nights)))
                .directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
                .multilineTextAlignment(.center).padding(.horizontal, metrics.subtitleInset - DirectionSpacing.controlPadding)
                .padding(.top, DirectionSpacing.controlPadding)
        case .notifications:
            VStack(spacing: metrics.sampleGap) {
                ForEach(DirectionOnboardingFixtures.notifications.indices, id: \.self) { index in
                    let sample = DirectionOnboardingFixtures.notifications[index]
                    DirectionNotificationPreview(sample.title, message: sample.message, time: "now",
                                                 monogram: DirectionDetailFormat.text("ryft_monogram"), monogramTop: metrics.notificationMonogramTop)
                }
            }.padding(.horizontal, DirectionSpacing.controlPadding)
        case .allSet: DirectionOnboardingTimeline()
        }
    }

    private func rows(_ items: [DirectionOnboardingFixtures.DirectionRow]) -> some View {
        DirectionCard {
            VStack(spacing: 0) {
                ForEach(items.indices, id: \.self) { index in
                    let row = items[index]
                    DirectionSettingsRow(row.title, icon: row.icon, subtitle: row.subtitle, formattedValue: row.count?.formatted(),
                                         tint: row.tint ?? DirectionColor.carbon, tile: row.tint?.opacity(metrics.listTintOpacity) ?? DirectionColor.cloud,
                                         accessory: .readout)
                        .directionProfileDivider(after: index < items.count - 1, leading: metrics.listTextInset)
                }
            }
        }
    }
}
#endif
