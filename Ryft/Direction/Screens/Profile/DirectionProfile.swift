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

    var body: some View { DirectionProfileContent(entry: entry, profile: profile, onClose: onClose) }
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
    @State private var path: [DirectionProfileRoute]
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
        case let .path(routes): _path = State(initialValue: routes)
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: metrics.contentTop) {
                DirectionCoverHeader("profile", showsSync: true) {
                    withTransaction(\.disablesAnimations, reduceMotion) { if let onClose { onClose() } else { dismiss() } }
                }
                GeometryReader { viewport in
                    ScrollView {
                        VStack(spacing: 0) {
                            overview
                                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { overviewHeight = $0 }
                            continuation
                                .frame(minHeight: viewport.size.height, alignment: .top)
                        }
                        .padding(.horizontal, DirectionSpacing.cardPadding)
                    }
                    .scrollIndicators(.hidden)
                    .scrollPosition($position)
                    .directionPullToRefresh(.profile)
                }
            }
            // The cover header's banner sits beside the scroll view that owns the pull.
            .environment(\.directionPullTarget, .profile)
            .directionCoverSurface()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: DirectionProfileRoute.self) { route in
                DirectionProfilePage(route, profile: profile, push: push)
                    .toolbar(.hidden, for: .navigationBar)
                    .background { DirectionBackSwipe().allowsHitTesting(false) }
            }
        }
        .fullScreenCover(isPresented: $plus) {
            DirectionRyftPlus(profile: profile)
                .environment(\.directionLoading, loading)
                .modifier(DirectionHostControlsModifier())
                .environment(\.directionHostControls, hostControls)
                .directionPresented()
        }
    }

    private func push(_ route: DirectionProfileRoute) {
        withTransaction(\.disablesAnimations, reduceMotion) { path.append(route) }
    }

    private func scroll(to y: CGFloat) {
        withAnimation(reduceMotion ? nil : .easeInOut) { position.scrollTo(y: y) }
    }

    private var overview: some View {
        VStack(spacing: 0) {
            identity
            banner(comingSoon: comingSoon.contains(.plus)).padding(.top, DirectionSpacing.cardGap)
            section("you", items: data.you)
            section("general", items: data.general) { scroll(to: overviewHeight) }
            Button { scroll(to: overviewHeight) } label: {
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
            section("data", items: data.data, first: true) { scroll(to: 0) }
            section("resources", items: data.resources)
            section("legal", items: data.legal)
            #if DEBUG
            if let developerFlags = profile.live?.developerFlags {
                DirectionSecondaryButton("profile_feature_flags", action: developerFlags)
                if let debugImport = profile.live?.debugImport {
                    DirectionActionButton(text: debugImport.title, fill: DirectionColor.pure, ink: DirectionColor.carbon, bordered: true,
                                          action: debugImport.run)
                        .accessibilityIdentifier("direction.profile.debugImport")
                        .padding(.top, DirectionSpacing.cardGap)
                }
            }
            #endif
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
                    if let status = data.syncStatus { DirectionDetailState(status, tint: DirectionColor.recovery, style: .caption) }
                }
                .padding(.top, metrics.identityNameTop - DirectionSpacing.controlPadding)
            }
            .padding(DirectionSpacing.controlPadding)
            .frame(minHeight: metrics.identityHeight)
            .accessibilityElement(children: .combine)
        }
    }

    private func banner(comingSoon: Bool) -> some View {
        Group {
            if comingSoon {
                bannerFace(comingSoon: true)
                    .accessibilityElement(children: .combine)
            } else {
                Button {
                    withTransaction(\.disablesAnimations, reduceMotion) { plus = true }
                } label: { bannerFace(comingSoon: false) }
                    .buttonStyle(.plain)
            }
        }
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
        case .bedtime where profile.live != nil: profile.live?.bedtimeSummary
        case .units: profile.live?.units
        case .bedtime:
            DirectionDetailFormat.text("sleep_time_range", DirectionDetailFormat.clock(minutes: settings.bedtime),
                                       DirectionDetailFormat.clock(minutes: settings.wake))
        case .whatsNew where profile.live == nil: data.version.formatted(.number.served(digits: 1).locale(locale))
        default: nil
        }
        let (value, stateDot): (LocalizedStringKey?, Color?) = switch item.route {
        case .goal: (settings.goal?.summary, nil)
        case .units: (profile.live == nil ? "metric" : nil, nil)
        case .notifications:
            if let enabled = profile.live == nil ? settings.notificationsEnabled : profile.live?.notificationsEnabled {
                enabled ? ("on", DirectionColor.recovery) : ("off", DirectionColor.inactive)
            } else { (nil, nil) }
        case .appleHealth: profile.live == nil ? ("connected", DirectionColor.recovery) : (nil, nil)
        default: (nil, nil)
        }
        return DirectionSettingsRow(item.label, icon: item.icon, subtitle: item.route == .devices ? data.lastSync : nil,
                                    value: value, formattedValue: formatted, stateDot: stateDot, tint: item.tint ?? DirectionColor.carbon,
                                    tile: item.tint?.opacity(DirectionSurfaceMetrics.factorTileOpacity) ?? DirectionColor.cloud, accessory: .chevron {
                                        if let route = item.route {
                                            push(route)
                                        }
                                    })
            .accessibilityIdentifier("direction.profile.row." + item.id)
    }
}

#if DEBUG
#Preview {
    let profile = DirectionProfileStore()
    DirectionProfile(profile: profile.input(DirectionProfileFixtures.data)).directionPresented()
}
#endif
