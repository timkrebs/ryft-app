import SwiftUI

extension EnvironmentValues {
    @Entry var directionProfileInitials = ""
}

extension View {
    func directionTabScroll(refresh: DirectionRefreshTarget? = nil) -> some View {
        let scroll = ScrollView { self }.scrollIndicators(.hidden).directionPullToRefresh(refresh)
        return Group {
            if #available(iOS 26, *) { scroll.scrollEdgeEffectHidden(true, for: .top) } else { scroll }
        }
        .background { DirectionPageBackground() }
    }
}

/// Shared by the four tab roots, including the live diary with its own selected day.
struct DirectionTabPage<Content: View>: View {
    private let header: DirectionTabHeader
    private let content: Content

    init(_ tab: DirectionTab, day: Date, calendar: Calendar = DirectionDetailFormat.utcCalendar,
         showsWeek: Bool = false, status: DirectionSyncStatus? = nil, catchUp: DirectionCatchUpData? = nil,
         @ViewBuilder content: () -> Content) {
        header = DirectionTabHeader(tab: tab, day: day, calendar: calendar, showsWeek: showsWeek, status: status, catchUp: catchUp)
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            content
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }
}

struct DirectionTabHeader: View {
    struct Diary {
        let open: (() -> Void)?
        let busy: Bool
        let swipe: (DragGesture.Value) -> Void
    }

    let tab: DirectionTab
    let day: Date
    let calendar: Calendar
    var showsWeek = false
    var status: DirectionSyncStatus?
    var catchUp: DirectionCatchUpData?
    var diary: Diary?

    @Environment(\.reviewLink) private var review
    @Environment(\.trailLink) private var trail
    @State private var disclosure = SyncDisclosure()
    @State private var atTop = true
    @State private var settling: Date?
    @State private var keepPanel = false
    private static let foldSeconds = 0.48
    @AccessibilityFocusState private var chipFocused: Bool
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.directionDetailBackdrop) private var backdrop
    @Environment(\.directionLaunchCovered) private var covered
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    private var motion = DirectionLoadingMotion()
    @Environment(\.trainingWeekOpen) private var showWeek
    @Environment(\.healthNavigation) private var navigation
    @Environment(\.directionPullTarget) private var pullTarget
    @Environment(\.directionSyncHeader) private var syncHeader
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone

    private var line: DirectionSyncLine? {
        guard tab != .today || trail == nil else { return nil }
        return syncHeader?.pulse(on: pullTarget)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if tab == .today, let trail {
                if trail.visible {
                    if trail.model.complete, let review {
                        ReviewInvitation(link: review)
                    } else {
                        TrailCompact(link: trail)
                    }
                }
            } else if let syncHeader {
                pulseSlot(syncHeader)
            } else if catchUp != nil {
                DirectionSyncBannerSlot(fallback: catchUp)
            }
            if tab == .today, trail == nil, let review { ReviewInvitation(link: review) }
        }
        .foregroundStyle(DirectionColor.carbon)
    }

    private var reduceMotion: Bool { motion.paused }
    private var active: Bool { visible && !backdrop && !covered && scene == .active }

    private func signal(_ line: DirectionSyncLine) -> SyncSignal {
        SyncSignal(line: line, phase: syncHeader?.phase, interrupted: disclosure.interrupted)
    }

    private func togglePulse() {
        disclosure.toggle()
        if !disclosure.expanded && voiceOver { chipFocused = true }
    }

    private func pulseSlot(_ header: DirectionSyncHeader) -> some View {
        let line = self.line
        let shown = disclosure.expanded && line != nil
        let close = active && !voiceOver ? disclosure.completion : nil
        return SyncFold(fraction: shown ? 1 : 0) {
            // A folded chip needs no second copy of the labels, retry button or waveform.
            if let line, shown || keepPanel {
                SyncPulse(signal: signal(line), now: header.now(), expanded: shown, settling: settling, toggle: togglePulse,
                          retry: header.canRetry ? header.retry : nil, scoreCheck: header.scoreCheck)
                    .padding(.bottom, 12)
                    .opacity(shown ? 1 : 0)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.30), value: shown)
            }
        }
        .frame(maxWidth: .infinity)
        .clipped()
        .allowsHitTesting(shown)
        .accessibilityHidden(!shown)
        .animation(reduceMotion ? nil : .timingCurve(0.22, 0.85, 0.30, 1, duration: Self.foldSeconds), value: shown)
        .task(id: shown) {
            // Keep the full panel in the layout until it has folded away. Reopening cancels removal.
            if shown {
                keepPanel = true
            } else if keepPanel {
                if !reduceMotion {
                    do { try await Task.sleep(for: .seconds(Self.foldSeconds)) } catch { return }
                }
                if !Task.isCancelled { keepPanel = false }
            }
        }
        .onChange(of: PulseInput(kind: line?.kind, active: active && atTop), initial: true) { _, input in
            disclosure.receive(input.kind, visible: input.active, now: .now, claim: header.claimPulse)
            settling = motion.paused ? nil : disclosure.completion
        }
        .task(id: settling) {
            guard let start = settling else { return }
            try? await Task.sleep(for: .milliseconds(700))
            if !Task.isCancelled && settling == start { settling = nil }
        }
        .task(id: close) {
            guard let close else { return }
            try? await Task.sleep(for: .milliseconds(2400))
            if !Task.isCancelled { disclosure.close(close) }
        }
    }

    private struct PulseInput: Equatable {
        let kind: DirectionSyncLine.Kind?
        let active: Bool
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                DirectionWordmarkView(width: 74)
                    .modifier(D3HeaderInk(today: tab == .today))
                    .overlay(alignment: .bottomLeading) { DirectionPullStroke().offset(y: 5) }
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                if let header = syncHeader, let line {
                    SyncPulse(signal: signal(line), now: header.now(), compact: true, expanded: disclosure.expanded, toggle: togglePulse)
                        .accessibilityFocused($chipFocused)
                }
                DirectionProfileAvatar()
            }
            .padding(.trailing, DirectionTodayMetrics.avatarInset)
            VStack(alignment: .leading, spacing: 0) {
                Group {
                    if let status, status.showsInHeader(sync: syncHeader, catchUp: catchUp) {
                        DirectionDetailState(status.text(locale: locale, timeZone: timeZone), tint: status.tint,
                                             style: .label, spacing: DirectionStateMetrics.statusGap)
                    } else {
                        Text(String(DirectionDetailFormat.dayLabel(day, locale: locale, calendar: calendar)))
                            .directionText(.label).foregroundStyle(DirectionColor.muted)
                    }
                }
                .padding(.top, DirectionTodayMetrics.headerGap)
                .frame(minHeight: DirectionTodayMetrics.dateHeight, alignment: .topLeading)
                HStack(alignment: .top, spacing: DirectionSurfaceMetrics.iconGap) {
                    let title = diary == nil ? tab.label : Text("fuel_home_title", tableName: "Direction")
                    title.directionText(.titleScreen).accessibilityAddTraits(.isHeader).directionRefreshAccessibilityAction()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    calendarButton
                }
            }
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 28).onEnded { diary?.swipe($0) }, isEnabled: diary?.open != nil)
        }
        .padding(.leading, DirectionTodayMetrics.titleInset)
        .frame(minHeight: DirectionTodayMetrics.headerHeight, alignment: .topLeading)
        .onScrollVisibilityChange(threshold: 0.92) { atTop = $0 }
    }

    @ViewBuilder private var calendarButton: some View {
        if tab == .train, let showWeek {
            calendarControl("train_weekly_active_time", id: "direction.train.calendar") { showWeek(.minutes) }
        } else if tab == .health, showsWeek, let navigation {
            calendarControl("health_my_week", id: "direction.health.calendar") { navigation.week.wrappedValue = true }
        } else if tab == .fuel, let diary, let open = diary.open {
            calendarControl("fuel_home_calendar", id: "fuel.calendar", action: open).disabled(diary.busy)
        }
    }

    private func calendarControl(_ label: LocalizedStringKey, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            DirectionIconView(.calendar, size: 20)
                .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
                .background(DirectionColor.pure, in: Circle())
                .padding(.bottom, DirectionTodayMetrics.headerGap)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityIdentifier(id)
    }
}

struct DirectionPullStroke: View {
    @Environment(\.directionPullProgress) private var pull

    var body: some View {
        Capsule().fill(DirectionColor.recovery)
            .frame(height: 2)
            .scaleEffect(x: pull?.fraction ?? 0, anchor: .leading)
    }
}

struct DirectionPageBackground: View {
    var body: some View {
        DirectionColor.cloud.overlay(alignment: .topLeading) {
            Ellipse().fill(DirectionColor.pure)
                .frame(width: DirectionTodayMetrics.lightSize.width, height: DirectionTodayMetrics.lightSize.height)
                .blur(radius: DirectionTodayMetrics.lightBlur)
                .offset(x: DirectionTodayMetrics.lightOrigin.x, y: DirectionTodayMetrics.lightOrigin.y)
        }.ignoresSafeArea()
    }
}

struct DirectionProfileAvatar: View {
    @Environment(\.directionProfileInitials) private var initials

    var body: some View {
        Group {
            if initials.isEmpty {
                DirectionIconView(.user, size: DirectionControlMetrics.tabIcon)
            } else {
                Text(String(initials)).directionText(.captionStrong)
            }
        }
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(minWidth: DirectionSurfaceMetrics.bannerTile, minHeight: DirectionSurfaceMetrics.bannerTile)
            .background(DirectionTodayMetrics.avatar, in: Circle())
            .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
            .contentShape(Rectangle())
            .accessibilityLabel(Text("profile", tableName: "Direction"))
            .directionRoute(.profile, id: "direction.profile.avatar")
    }
}

struct DirectionJournalBadge: View {
    private let value: String
    @Environment(\.dynamicTypeSize) private var typeSize
    private let energyMinWidth: CGFloat?
    private var energy: Bool { energyMinWidth != nil }
    private let dot: Color?

    init(_ value: String, energyMinWidth: CGFloat? = nil, dot: Color? = nil) {
        self.value = value
        self.energyMinWidth = energyMinWidth
        self.dot = dot
    }

    var body: some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .firstTextBaseline : .center, spacing: DirectionControlMetrics.tickGap) {
            if let dot { DirectionStateDot(dot, alignedTo: .microMedium) }
            Text(String(value)).directionText(energy ? .smallStrong : .microMedium)
        }
        .padding(.horizontal, energy ? DirectionSpacing.cardGap : DirectionSurfaceMetrics.iconGap)
        .padding(.vertical, energy ? DirectionControlMetrics.tabLabelGap : DirectionControlMetrics.tickGap)
        .frame(minWidth: energyMinWidth, minHeight: energy ? DirectionFuelMetrics.mealBadgeHeight : nil)
        .background(energy ? DirectionColor.volt : DirectionColor.cloud, in: Capsule())
    }
}

#if DEBUG
#Preview("Tab headers · Sync") {
    let day = DirectionDeviceFixtures.device.day
    ScrollView {
        VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(DirectionTab.allCases, id: \.self) { tab in
                DirectionTabHeader(tab: tab, day: day, calendar: DirectionDetailFormat.utcCalendar, showsWeek: true,
                                   diary: tab == .fuel ? .init(open: {}, busy: false, swipe: { _ in }) : nil)
            }
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }
    .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
    .environment(\.directionSyncHeader, DirectionSyncHeader(line: .synced(day), now: { day }))
    .environment(\.trainingWeekOpen, { _ in })
    .environment(\.healthNavigation, HealthNavigation(focusDay: .constant(nil), week: .constant(false), reveal: {}))
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
