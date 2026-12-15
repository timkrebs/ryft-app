import SwiftUI

extension EnvironmentValues {
    @Entry var directionProfileInitials = ""
}

extension View {
    func directionTabScroll() -> some View {
        let scroll = ScrollView { self }.scrollIndicators(.hidden)
        return Group {
            if #available(iOS 26, *) { scroll.scrollEdgeEffectHidden(true, for: .top) } else { scroll }
        }
        .background { DirectionPageBackground() }
    }
}

/// The three journal roots share this layout in the scroll view and behind the glass.
struct DirectionTabPage<Content: View>: View {
    private let status: DirectionSyncStatus?
    private let tab: DirectionTab
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    private let day: Date
    private let calendar: Calendar
    private let content: Content

    /// - Parameters:
    ///   - day: the calendar day under the wordmark, unless a status line replaces it.
    init(_ tab: DirectionTab, day: Date, calendar: Calendar = DirectionDetailFormat.utcCalendar,
         status: DirectionSyncStatus? = nil, @ViewBuilder content: () -> Content) {
        self.status = status
        self.tab = tab
        self.day = day
        self.calendar = calendar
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

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                DirectionWordmark().frame(width: DirectionWordmark.size.width, height: DirectionWordmark.size.height).accessibilityHidden(true)
                Spacer()
                DirectionProfileAvatar()
            }
            .padding(.trailing, DirectionTodayMetrics.avatarInset)
            Group {
                if let status {
                    DirectionDetailState(status.text(locale: locale, timeZone: timeZone), tint: status.tint,
                                         style: .label, spacing: DirectionStateMetrics.statusGap)
                } else {
                    Text(String(DirectionDetailFormat.dayLabel(day, locale: locale, calendar: calendar)))
                        .directionText(.label).foregroundStyle(DirectionColor.muted)
                }
            }
                .padding(.top, DirectionTodayMetrics.headerGap)
                .frame(minHeight: DirectionTodayMetrics.dateHeight, alignment: .topLeading)
            tab.label.directionText(.titleScreen).accessibilityAddTraits(.isHeader)
        }
        .padding(.leading, DirectionTodayMetrics.titleInset)
        .frame(minHeight: DirectionTodayMetrics.headerHeight, alignment: .topLeading)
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
