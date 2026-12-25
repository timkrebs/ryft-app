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
    private var motion = DirectionInteractionMotion()
    @Environment(\.locale) private var locale
    private enum Destination: Hashable {
        case more, buddy, progress
        case anchor(ProfileSearchID)
        case page(DirectionProfileRoute)
    }

    @State private var path: [Destination]
    @State private var presentation: DirectionProfilePresentation?
    @State private var plus = false
    @State private var overviewSearch = ProfileSearchState()
    @State private var settingsSearch = ProfileSearchState()
    @State private var shown = false
    #if DEBUG
    @Environment(\.companionSample) private var companion
    @State private var showCompanion = false
    #else
    private let showCompanion = false
    #endif
    private let metrics = DirectionProfileMetrics.self

    private var data: DirectionProfileData { profile.data }
    private var settings: DirectionProfilePreferences { profile.settings }

    init(entry: DirectionProfileEntry, profile: DirectionProfileInput, onClose: (() -> Void)?) {
        self.onClose = onClose
        self.profile = profile
        switch entry {
        case .top: _path = State(initialValue: [])
        case let .path(routes):
            var stack = routes.map(Destination.page)
            // Direct entries into a live secondary section return through the same parent as a tap.
            if profile.resources != nil, let first = routes.first {
                let data = profile.data
                let secondary = data.data + data.resources + data.legal
                if secondary.contains(where: { $0.route == first }) { stack.insert(.more, at: 0) }
            }
            _path = State(initialValue: stack)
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
                    case .progress:
                        localPage("profile_week_title") {
                            ProfileWeekPage(data: weekData, openGoal: { push(.goal) }, openCompanion: buddy)
                                .environment(\.directionPageVisible, path.last == .progress && uncovered)
                        }
                    case .buddy:
                        #if DEBUG
                        localPage("cabin_buddy") {
                            VStack(spacing: metrics.contentTop) {
                                ProfileCabinBuddy().environment(\.directionPageVisible, path.last == .buddy && uncovered)
                                if let settings = profile.live?.notifications, let quiet = settings.quietHours {
                                    ProfileQuietHours(input: quiet, saving: settings.saving)
                                        .task { await settings.load() }
                                    if let note = settings.note { DirectionGateNote(text: Text(String(note))) }
                                    if let failure = settings.failure {
                                        DirectionGateError(message: failure, details: nil, detailsTitle: Text("profile_details", tableName: "Direction"))
                                        if let retry = settings.retry {
                                            DirectionGateButton(title: retry.title, style: .secondary, action: retry.run).disabled(retry.disabled)
                                        }
                                    }
                                }
                            }
                        }
                        #else
                        EmptyView()
                        #endif
                    case .anchor(let id):
                        DirectionProfilePage(id == .logout ? .account : .privacy, profile: profile, push: push)
                            .environment(\.profileActionAnchor, id)
                    case let .page(route): DirectionProfilePage(route, profile: profile, push: push)
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
                .environment(\.profileLinks, ProfileLinks(available: available, buddy: buddy))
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

    private var current: Bool { profile.live?.isCurrentAccount() != false }
    private var uncovered: Bool { current && !plus && presentation == nil && !showCompanion }
    private var items: [DirectionProfileItem] { data.you + data.general + data.data + data.resources + data.legal }

    private var buddy: (() -> Void)? {
        #if DEBUG
        if companion != nil { return { navigate(.buddy) } }
        #endif
        return nil
    }

    private var weekData: ProfileWeekData {
        #if DEBUG
        if profile.live == nil { return .preview }
        #endif
        return data.week
    }

    private var goalTitle: String? {
        if profile.live == nil { return settings.goal.map { DirectionDetailFormat.text($0.rawValue, locale: locale) } }
        return data.goalTitle
    }

    private var available: [ProfileSearchID] {
        guard current else { return [] }
        var result = Set(items.compactMap { $0.route.flatMap(ProfileSearchID.init(route:)) })
        if result.contains(.devices) { result.insert(.advanced) }
        if result.contains(.units), profile.appIcons.isSupported { result.insert(.icon) }
        if result.contains(.privacy), profile.live != nil { result.formUnion([.delete, .export]) }
        if result.contains(.account), profile.live != nil { result.insert(.logout) }
        if buddy != nil { result.insert(.buddy) }
        result.formUnion([.progress, .plus])
        return ProfileSearchID.allCases.filter { result.contains($0) }
    }

    private var root: some View {
        VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader("profile", showsSync: true, close: close)
                .overlay(alignment: .topTrailing) {
                    Button(action: showMore) {
                        ProfileGear().frame(width: 20, height: 20)
                            .frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("profile_all", tableName: "Direction"))
                    .accessibilityIdentifier("direction.profile.gear")
                    .padding(.trailing, DirectionSpacing.cardPadding)
                }
            ProfileSearchList(state: $overviewSearch, settings: false, available: available, title: title,
                              visible: path.isEmpty && uncovered, demo: profile.live == nil,
                              open: openFromSearch, allSettings: showMore) {
                ProfileCabinHero(name: data.firstName ?? (profile.live == nil ? data.name : nil), initials: data.initials == "—" ? nil : data.initials,
                                 goal: goalTitle, edit: { push(.account) }, buddy: buddy,
                                 spokenName: data.firstName == nil ? nil : data.name)
                    .environment(\.directionPageVisible, path.isEmpty && uncovered)
            } content: {
                overview
            } row: { id, action in
                menuRow(id, action: action)
            }
        }
        .directionCoverSurface()
        .directionEscape(close)
    }

    private var more: some View {
        VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader("profile_settings", back: true, showsSync: true, close: pop)
            ProfileSearchList(state: $settingsSearch, settings: true, available: available, title: title,
                              visible: path.last == .more && uncovered, demo: profile.live == nil,
                              open: openFromSearch, allSettings: {}) {
                EmptyView()
            } content: {
                continuation
            } row: { id, action in
                menuRow(id, action: action)
            }
        }
        .environment(\.directionPullTarget, .profile)
        .directionCoverSurface()
        .directionEscape(pop)
    }

    private func localPage(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: metrics.contentTop) {
            DirectionCoverHeader(title, back: true, close: pop)
            ScrollView {
                content().padding(.horizontal, DirectionSpacing.cardPadding)
            }
        }.directionCoverSurface().directionEscape(pop)
    }

    private func close() {
        withTransaction(\.disablesAnimations, motion.reduceMotion) { if let onClose { onClose() } else { dismiss() } }
    }

    private func pop() {
        guard !path.isEmpty else { return }
        withTransaction(\.disablesAnimations, motion.reduceMotion) { _ = path.popLast() }
    }

    private func navigate(_ destination: Destination) {
        guard current, path.last != destination else { return }
        withTransaction(\.disablesAnimations, motion.reduceMotion) {
            if let index = path.firstIndex(of: destination) { path.removeSubrange((index + 1)..<path.count) } else { path.append(destination) }
        }
    }

    private func push(_ route: DirectionProfileRoute) { navigate(.page(route)) }

    private func showMore() {
        guard path.isEmpty else { return }
        settingsSearch = ProfileSearchState()
        navigate(.more)
    }

    private func openFromSearch(_ id: ProfileSearchID) {
        guard uncovered, available.contains(id) else { return }
        switch id {
        case .buddy: buddy?()
        case .progress: navigate(.progress)
        case .plus: plus = true
        case .delete, .export, .logout: navigate(.anchor(id))
        default: if let route = id.route { push(route) }
        }
    }

    private var overview: some View {
        VStack(spacing: 12) {
            ProfileWeekCards(data: weekData, openWeek: { navigate(.progress) }, openCompanion: buddy)
                .environment(\.directionPageVisible, path.isEmpty && uncovered)
                .profileRise(0, shown: shown, reduceMotion: motion.reduceMotion)
            group(nil, [.goal, .buddy, .devices])
                .profileRise(0.09, shown: shown, reduceMotion: motion.reduceMotion)
            group("profile_settings", [.alerts, .privacy], all: true)
                .profileRise(0.16, shown: shown, reduceMotion: motion.reduceMotion)
            banner
            #if DEBUG
            if let companion {
                Button { showCompanion = true } label: {
                    Text("profile_preview_tools", tableName: "Direction").directionText(.captionStrong).frame(minHeight: 44)
                }
                .accessibilityIdentifier("companion.profile")
                .sheet(isPresented: $showCompanion) { CompanionPanel(sample: companion).directionPresented() }
            }
            #endif
        }.onAppear { shown = true }
    }

    private var continuation: some View {
        VStack(spacing: 16) {
            group("profile_everyday", [.alerts, .sleep, .training, .journal])
            group("profile_personal", [.account, .body, .goal, .buddy, .progress])
            group("profile_apps", [.devices, .health, .units, .icon])
            group("profile_controls", [.privacy, .plus, .advanced])
            group("profile_about_help", [.scores, .about, .help, .legal])
            let extra = items.filter { $0.route == nil || ["terms", "licences"].contains($0.id) }
            if !extra.isEmpty {
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(extra) { item in
                            row(item).directionProfileDivider(after: item.id != extra.last?.id)
                        }
                    }
                }
            }
            DirectionSecondaryButton("log_out", action: profile.live?.logOut.run ?? logOut)
                .disabled(profile.live?.logOut.disabled == true)
                .accessibilityHint(Text(String(profile.live?.logOutHoldReason ?? "")))
                .accessibilityIdentifier("direction.profile.logOut")
            if let reason = profile.live?.logOutHoldReason {
                Text(String(reason)).directionText(.caption)
            }
        }
    }

    @ViewBuilder private func group(_ heading: LocalizedStringKey?, _ ids: [ProfileSearchID], all: Bool = false) -> some View {
        let options = ids.filter { available.contains($0) }
        if !options.isEmpty || all {
            VStack(alignment: .leading, spacing: 6) {
                if let heading {
                    Text(heading, tableName: "Direction").directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                }
                DirectionCard(radius: 23) {
                    VStack(spacing: 0) {
                        ForEach(options) { id in
                            menuRow(id) { openFromSearch(id) }
                                .accessibilityIdentifier("direction.profile.row." + (id.route?.rawValue ?? id.rawValue))
                                .directionProfileDivider(after: all || options.last != id, leading: 54)
                        }
                        if all {
                            DirectionSettingsRow("profile_all", icon: .sliders, tile: DirectionColor.volt.opacity(0.45),
                                                 accessory: .chevron(showMore))
                                .accessibilityIdentifier("direction.profile.more")
                        }
                    }
                }
            }
        }
    }

    private func title(_ id: ProfileSearchID) -> String {
        DirectionDetailFormat.text(id.profileTitleKey, locale: locale)
    }

    private func menuRow(_ id: ProfileSearchID, action: @escaping () -> Void) -> some View {
        let item = items.first { $0.route != nil && $0.route == id.route }
        return DirectionSettingsRow(text: Text(String(title(id))), icon: item?.icon ?? id.profileIcon,
                                    formattedValue: summary(id), tile: id.profileTint, accessory: .chevron(action))
            .frame(minHeight: 51)
    }

    private func summary(_ id: ProfileSearchID) -> String? {
        func text(_ key: String) -> String { DirectionDetailFormat.text(key, locale: locale) }
        switch id {
        case .goal: return goalTitle ?? (profile.resources?.accountLoaded == false ? "—" : text("cabin_goal"))
        case .buddy:
            #if DEBUG
            if let sample = companion?.wrappedValue, sample.mode != .off { return sample.kind?.name }
            #endif
            return text("off")
        case .devices: return data.lastSync(locale: locale)
        case .alerts:
            if let live = profile.live { return live.notificationsEnabled.map { text($0 ? "on" : "off") } ?? "—" }
            return text(settings.notificationsEnabled ? "on" : "off")
        case .units: return profile.live?.units ?? (profile.live == nil ? text("metric") : nil)
        case .about: return profile.releaseVersion
        case .sleep:
            if let live = profile.live { return live.bedtimeSummary }
            return DirectionDetailFormat.text("sleep_time_range", locale: locale, DirectionDetailFormat.clock(minutes: settings.bedtime),
                                              DirectionDetailFormat.clock(minutes: settings.wake))
        case .health:
            if let resources = profile.resources {
                return resources.appleHealthConnected ? text("connected") : resources.appleHealthStatus ?? "—"
            }
            return profile.live == nil ? text("connected") : nil
        case .icon: return profile.appIcons.active.map { text($0.titleKey) }
        default: return nil
        }
    }

    private var banner: some View {
        Button { openFromSearch(.plus) } label: {
            HStack {
                DirectionIconView(.sparkle).accessibilityHidden(true)
                Text("ryft_plus", tableName: "Direction").directionText(.cardTitle)
                Spacer(minLength: 4)
                if comingSoon.contains(.plus) { DirectionComingSoonTag() }
                DirectionIconView(.right, size: 15).accessibilityHidden(true)
            }
            .foregroundStyle(DirectionColor.carbon)
            .padding(16).background(DirectionColor.nightDuration, in: RoundedRectangle(cornerRadius: 23))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("direction.profile.plus")
    }

    private func row(_ item: DirectionProfileItem) -> some View {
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
        return DirectionSettingsRow(item.label, icon: item.icon, accessory: accessory)
            .accessibilityIdentifier("direction.profile.row." + item.id)
    }
}

#if DEBUG
#Preview {
    let profile = DirectionProfileStore()
    DirectionProfile(profile: profile.input(DirectionProfileFixtures.data)).directionPresented()
}
#endif
