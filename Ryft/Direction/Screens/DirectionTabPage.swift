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

/// The three journal roots share this layout in the scroll view and behind the glass.
struct DirectionTabPage<Content: View>: View {
    private let status: DirectionSyncStatus?
    @Environment(\.trainingWeekOpen) private var showWeek
    @Environment(\.healthNavigation) private var navigation
    private let tab: DirectionTab
    @Environment(\.directionSyncHeader) private var syncHeader
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    private let day: Date
    private let calendar: Calendar
    private let catchUp: DirectionCatchUpData?
    private let showsWeek: Bool
    private let content: Content

    /// - Parameters:
    ///   - day: the calendar day under the wordmark, unless a prototype status replaces it.
    ///   - catchUp: the banner outside the live shell; inside it the shell's sync state owns the banner.
    init(_ tab: DirectionTab, day: Date, calendar: Calendar = DirectionDetailFormat.utcCalendar,
         showsWeek: Bool = false, status: DirectionSyncStatus? = nil, catchUp: DirectionCatchUpData? = nil, @ViewBuilder content: () -> Content) {
        self.showsWeek = showsWeek
        self.status = status
        self.tab = tab
        self.day = day
        self.calendar = calendar
        self.catchUp = catchUp
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            if tab == .health, let navigation, showsWeek {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(DirectionDetailFormat.dayLabel(day, locale: locale, calendar: calendar)))
                            .directionText(.label).foregroundStyle(DirectionColor.muted)
                        tab.label.directionText(.titleScreen).accessibilityAddTraits(.isHeader).directionRefreshAccessibilityAction()
                    }
                    Spacer()
                    Button { navigation.week.wrappedValue = true } label: {
                        DirectionIconView(.calendar).frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("health_my_week", tableName: "Direction"))
                    .accessibilityIdentifier("direction.health.calendar")
                    DirectionProfileAvatar()
                }.padding(.vertical, 9)
            } else { header }
            if tab != .fuel {
                DirectionSyncBannerSlot(fallback: catchUp)
                    .accessibilityHidden(tab == .health && navigation?.active == false)
            }
            content
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.horizontal, DirectionSpacing.cardPadding)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                DirectionWordmarkView()
                    .modifier(D3HeaderInk(today: tab == .today))
                    .overlay(alignment: .bottomLeading) { DirectionPullStroke().offset(y: 5) }
                    .accessibilityHidden(true)
                Spacer()
                DirectionProfileAvatar()
            }
            .padding(.trailing, DirectionTodayMetrics.avatarInset)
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
            HStack {
                tab.label.directionText(.titleScreen).accessibilityAddTraits(.isHeader).directionRefreshAccessibilityAction()
                if tab == .train, let showWeek {
                    Spacer()
                    Button { showWeek(.minutes) } label: {
                        DirectionIconView(.calendar, size: 20).frame(width: 44, height: 44).background(DirectionColor.pure, in: Circle())
                    }
                    .accessibilityLabel(Text("train_weekly_active_time", tableName: "Direction"))
                    .accessibilityIdentifier("direction.train.calendar")
                }
            }
        }
        .padding(.leading, DirectionTodayMetrics.titleInset)
        .frame(minHeight: DirectionTodayMetrics.headerHeight, alignment: .topLeading)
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
