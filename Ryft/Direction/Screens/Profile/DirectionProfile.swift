import SwiftUI

enum DirectionProfileEntry: EnvironmentKey {
    case top, path([DirectionProfileRoute])

    static let defaultValue: Self = .top
}

private enum DirectionLogOutKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var directionLogOut: () -> Void {
        get { self[DirectionLogOutKey.self] }
        set { self[DirectionLogOutKey.self] = newValue }
    }

    var directionProfileEntry: DirectionProfileEntry {
        get { self[DirectionProfileEntry.self] }
        set { self[DirectionProfileEntry.self] = newValue }
    }
}

struct DirectionProfile: View {
    let profile: DirectionProfileInput
    var onClose: (() -> Void)?
    @Environment(\.directionProfileEntry) private var entry

    var body: some View {
        if profile.live?.isCurrentAccount() != false {
            DirectionProfileContent(entry: entry, profile: profile, onClose: onClose)
        }
    }
}

private struct DirectionProfileContent: View {
    private let profile: DirectionProfileInput
    private let onClose: (() -> Void)?
    @Environment(\.directionLogOut) private var logOut
    @Environment(\.directionLoading) private var loading
    @Environment(\.directionComingSoon) private var comingSoon
    @Environment(\.directionHostControls) private var hostControls
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    private enum Destination: Hashable {
        case more
        case page(DirectionProfileRoute)
    }

    @State private var path: [Destination]
    @State private var presentation: DirectionProfilePresentation?
    @State private var plus = false
    @State private var position = ScrollPosition(edge: .top)
    @State private var overviewHeight: CGFloat = 0
    private let metrics = DirectionProfileMetrics.self

    private var data: DirectionProfileData { profile.data }
    private var settings: DirectionProfilePreferences { profile.settings }

    init(entry: DirectionProfileEntry, profile: DirectionProfileInput, onClose: (() -> Void)?) {
        self.onClose = onClose
        self.profile = profile
        switch entry {
        case .top: _path = State(initialValue: [])
        case let .path(routes): _path = State(initialValue: routes.map(Destination.page))
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if profile.resources?.accountLoading == true {
                    DirectionLoadingPage(screen: .profile, status: .liveUpdating(syncedTo: nil), close: close)
                        .directionPullToRefresh(.profile)
                } else {
                    root
                }
            }
            // The cover header's banner sits beside the scroll view that owns the pull.
            .environment(\.directionPullTarget, .profile)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Destination.self) { destination in
                Group {
                    switch destination {
                    case .more: more
                    case let .page(route): DirectionProfilePage(route, profile: profile, push: push)
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
                .background { DirectionBackSwipe().allowsHitTesting(false) }
            }
        }
        .sheet(item: $presentation) { destination in
            profile.resources?.destination(destination).directionPresented()
        }
        .task(id: profile.resources?.accountLoaded) {
            if profile.resources?.accountLoaded == true { await profile.resources?.refreshHealthStatus() }
        }
        .fullScreenCover(isPresented: $plus) {
            DirectionRyftPlus(profile: profile, comingSoon: comingSoon.contains(.plus))
                .environment(\.directionLoading, loading)
                .modifier(DirectionHostControlsModifier())
                .environment(\.directionHostControls, hostControls)
                .directionPresented()
        }
    }

    private var root: some View {
        VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader("profile", showsSync: true, close: close)
            GeometryReader { viewport in
                ScrollView {
                    VStack(spacing: 0) {
                        overview
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { overviewHeight = $0 }
                        if profile.resources == nil {
                            continuation.frame(minHeight: viewport.size.height, alignment: .top)
                        }
                    }
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                    .directionEscape(close)
                }
                .scrollIndicators(.hidden)
                .scrollPosition($position)
                .directionPullToRefresh(.profile)
            }
        }
        .directionCoverSurface()
        .directionEscape(close)
    }

    private var more: some View {
        VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader("profile", showsSync: true, close: close)
            ScrollView {
                continuation.padding(.horizontal, DirectionSpacing.cardPadding)
                    .directionEscape(close)
            }
            .scrollIndicators(.hidden)
            .directionPullToRefresh(.profile)
        }
        .directionCoverSurface()
        .directionEscape(close)
    }

    private func close() {
        withTransaction(\.disablesAnimations, reduceMotion) { if let onClose { onClose() } else { dismiss() } }
    }

    private func push(_ route: DirectionProfileRoute) {
        withTransaction(\.disablesAnimations, reduceMotion) { path.append(.page(route)) }
    }

    private func showMore() {
        if profile.resources == nil {
            scroll(to: overviewHeight)
        } else {
            withTransaction(\.disablesAnimations, reduceMotion) { path.append(.more) }
        }
    }

    private func showOverview() {
        if profile.resources == nil {
            scroll(to: 0)
        } else {
            withTransaction(\.disablesAnimations, reduceMotion) { _ = path.popLast() }
        }
    }

    private func scroll(to y: CGFloat) {
        withAnimation(reduceMotion ? nil : .easeInOut) { position.scrollTo(y: y) }
    }

    private var overview: some View {
        VStack(spacing: 0) {
            identity
            banner(comingSoon: comingSoon.contains(.plus)).padding(.top, DirectionSpacing.cardGap)
            section("you", items: data.you)
            section("general", items: data.general, action: showMore)
            Button(action: showMore) {
                Color.clear.frame(height: metrics.moreHeight)
                    .padding(.top, metrics.moreTop)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("more", tableName: "Direction"))
            .accessibilityIdentifier("direction.profile.more")
        }
    }

    private var continuation: some View {
        VStack(spacing: 0) {
            section("data", items: data.data, first: true, action: showOverview)
            section("resources", items: data.resources)
            section("legal", items: data.legal)
            DirectionSecondaryButton("log_out", action: profile.live?.logOut.run ?? logOut)
                .disabled(profile.live?.logOut.disabled == true)
                .accessibilityHint(Text(String(profile.live?.logOutHoldReason ?? "")))
                .accessibilityIdentifier("direction.profile.logOut")
                .padding(.horizontal, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
                .padding(.top, metrics.sectionGap)
            if let reason = profile.live?.logOutHoldReason {
                Text(String(reason)).directionText(.caption).accessibilityHidden(true)
                    .padding(.top, DirectionControlMetrics.tickGap)
            }
        }
    }

    private var identity: some View {
        DirectionCard {
            HStack(alignment: .top, spacing: metrics.identityGap) {
                Text(String(data.initials)).directionText(.button)
                    .frame(minWidth: metrics.identityAvatar, minHeight: metrics.identityAvatar)
                    .background(DirectionColor.cloud, in: Circle()).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(String(data.name)).directionText(.headline)
                        .frame(minHeight: metrics.identityNameSlot, alignment: .topLeading)
                    if let status = data.syncStatus { DirectionDetailState(status, tint: DirectionColor.recovery, style: .caption, textColor: DirectionColor.muted) }
                }
                .padding(.top, metrics.identityNameTop - DirectionSpacing.controlPadding)
            }
            .padding(DirectionSpacing.controlPadding)
            .frame(minHeight: metrics.identityHeight)
            .accessibilityElement(children: .combine)
        }
    }

    private func banner(comingSoon: Bool) -> some View {
        Button {
            withTransaction(\.disablesAnimations, reduceMotion) { plus = true }
        } label: { bannerFace(comingSoon: comingSoon).contentShape(Rectangle()) }
        .buttonStyle(.plain)
        .accessibilityIdentifier("direction.profile.plus")
    }

    private func bannerFace(comingSoon: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: metrics.textInset) {
                HStack(spacing: DirectionSpacing.cardGap) {
                    Text("plus", tableName: "Direction").directionText(.smallStrong)
                        .foregroundStyle(DirectionColor.carbon)
                        .frame(minWidth: metrics.bannerChip.width, minHeight: metrics.bannerChip.height)
                        .background(DirectionColor.volt, in: Capsule())
                        .accessibilityHidden(comingSoon)
                    Text("ryft_plus", tableName: "Direction").directionText(.cardTitle)
                }
                Text("coach_note_weekly_review_and_ask", tableName: "Direction").directionText(.caption)
                    .foregroundStyle(metrics.bannerDetailTint)
                if comingSoon {
                    DirectionComingSoonTag()
                        .padding(.horizontal, DirectionControlMetrics.dotGap)
                        .padding(.vertical, DirectionStroke.hairline)
                        .background(DirectionColor.cloud, in: Capsule())
                }
            }
            .padding(.vertical, comingSoon ? DirectionControlMetrics.tickGap : 0)
            Spacer()
            if !comingSoon { DirectionIconView(.right).accessibilityHidden(true) }
        }
        .foregroundStyle(DirectionColor.pure)
        .padding(.leading, DirectionSpacing.controlPadding).padding(.trailing, metrics.dialGap)
        .frame(minHeight: metrics.bannerHeight)
        .background(DirectionColor.carbon, in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
    }

    private func section(_ title: LocalizedStringKey, items: [DirectionProfileItem], first: Bool = false, action: (() -> Void)? = nil) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            let heading = DirectionProfileHeading(title)
            if let action {
                Button(action: action) {
                    heading.frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea, alignment: first ? .topLeading : .bottomLeading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(first ? .bottom : .top, metrics.headingSlot - DirectionHeight.hitArea)
                .zIndex(1)
            } else { heading }
            DirectionCard {
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        row(item)
                            .directionProfileDivider(after: item.id != items.last?.id, leading: DirectionSpacing.cardPadding + DirectionHeight.hitArea)
                    }
                }
            }
        }
        .padding(.top, first ? 0 : metrics.sectionGap)
    }

    private func row(_ item: DirectionProfileItem) -> some View {
        let formatted: String? = switch item.route {
        case .goal where profile.resources?.accountLoaded == false: "—"
        case .bedtime where profile.live != nil: profile.live?.bedtimeSummary
        case .units: profile.live?.units
        case .bedtime:
            DirectionDetailFormat.text("sleep_time_range", DirectionDetailFormat.clock(minutes: settings.bedtime),
                                       DirectionDetailFormat.clock(minutes: settings.wake))
        case .whatsNew: profile.releaseVersion
        default: nil
        }
        let (value, stateDot): (LocalizedStringKey?, Color?) = switch item.route {
        case .goal: (settings.goal?.summary, nil)
        case .units: (profile.live == nil ? "metric" : nil, nil)
        case .notifications:
            if let enabled = profile.live?.notificationsEnabled {
                (enabled ? "on" : "off", nil)
            } else {
                settings.notificationsEnabled ? ("on", DirectionColor.recovery) : ("off", DirectionColor.inactive)
            }
        case .appleHealth:
            if let resources = profile.resources {
                resources.appleHealthConnected ? ("connected", nil) : (nil, nil)
            } else { ("connected", DirectionColor.recovery) }
        default: (nil, nil)
        }
        let accessory: DirectionSettingsRow.DirectionAccessory
        if let route = item.route {
            accessory = .chevron { push(route) }
        } else if let resources = profile.resources {
            switch item.id {
            case "rate_ryft": accessory = .chevron(resources.rate)
            case "terms": accessory = .chevron { presentation = .terms }
            case "licences": accessory = .chevron { presentation = .licences }
            default: accessory = .readout
            }
        } else {
            accessory = .readout
        }
        return DirectionSettingsRow(item.label, icon: item.icon, subtitle: item.route == .devices ? data.lastSync : nil,
                                    value: value, formattedValue: formatted ?? appleHealthStatus(item), stateDot: stateDot,
                                    tint: item.tint ?? DirectionColor.carbon,
                                    tile: item.tint?.opacity(DirectionSurfaceMetrics.factorTileOpacity) ?? DirectionColor.cloud,
                                    accessory: accessory)
            .accessibilityIdentifier("direction.profile.row." + item.id)
    }

    private func appleHealthStatus(_ item: DirectionProfileItem) -> String? {
        guard item.route == .appleHealth, let resources = profile.resources, !resources.appleHealthConnected else { return nil }
        return resources.appleHealthStatus ?? "—"
    }
}

#if DEBUG
#Preview {
    let profile = DirectionProfileStore()
    DirectionProfile(profile: profile.input(DirectionProfileFixtures.data)).directionPresented()
}
#endif
