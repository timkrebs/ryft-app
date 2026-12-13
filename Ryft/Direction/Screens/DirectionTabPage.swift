#if DEBUG
import SwiftUI

/// Scroll container for the three device journals. The shell keeps each mounted across tab changes.
struct DirectionTabPage<Content: View>: View {
    private let tab: DirectionTab
    @Environment(\.locale) private var locale
    private let fixture: DirectionDeviceFixtures
    private let content: Content

    init(_ tab: DirectionTab, fixture: DirectionDeviceFixtures, @ViewBuilder content: () -> Content) {
        self.tab = tab
        self.fixture = fixture
        self.content = content()
    }

    var body: some View {
        let scroll = ScrollView {
            VStack(spacing: 0) {
                header
                content
            }
            .foregroundStyle(DirectionColor.carbon)
            .padding(.horizontal, DirectionSpacing.cardPadding)
        }
        .scrollIndicators(.hidden)
        Group {
            if #available(iOS 26, *) { scroll.scrollEdgeEffectHidden(true, for: .top) } else { scroll }
        }
        .background {
            DirectionColor.cloud.overlay(alignment: .topLeading) {
                Ellipse().fill(DirectionColor.pure)
                    .frame(width: DirectionTodayMetrics.lightSize.width, height: DirectionTodayMetrics.lightSize.height)
                    .blur(radius: DirectionTodayMetrics.lightBlur)
                    .offset(x: DirectionTodayMetrics.lightOrigin.x, y: DirectionTodayMetrics.lightOrigin.y)
            }
            .ignoresSafeArea()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                DirectionWordmark().frame(width: DirectionWordmark.size.width, height: DirectionWordmark.size.height).accessibilityHidden(true)
                Spacer()
                DirectionProfileAvatar()
            }
            .padding(.trailing, DirectionTodayMetrics.avatarInset)
            Text(String(fixture.dateLabel(locale: locale))).directionText(.label).foregroundStyle(DirectionColor.muted)
                .padding(.top, DirectionTodayMetrics.headerGap)
                .frame(minHeight: DirectionTodayMetrics.dateHeight, alignment: .topLeading)
            tab.label.directionText(.titleScreen).accessibilityAddTraits(.isHeader)
        }
        .padding(.leading, DirectionTodayMetrics.titleInset)
        .frame(minHeight: DirectionTodayMetrics.headerHeight, alignment: .topLeading)
    }
}

struct DirectionProfileAvatar: View {
    var body: some View {
        Text("avatar_initials", tableName: "Direction").directionText(.captionStrong)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(minWidth: DirectionSurfaceMetrics.bannerTile, minHeight: DirectionSurfaceMetrics.bannerTile)
            .background(DirectionTodayMetrics.avatar, in: Circle())
            .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
            .contentShape(Rectangle())
            .accessibilityLabel(Text("profile", tableName: "Direction"))
    }
}

struct DirectionStateDot: View {
    private let tint: Color
    private let style: DirectionTextStyle
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.directionTypeface) private var typeface

    init(_ tint: Color, alignedTo style: DirectionTextStyle) {
        self.tint = tint
        self.style = style
    }

    var body: some View {
        let dot = Circle().fill(tint)
            .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot)
            .accessibilityHidden(true)
        if typeSize.isAccessibilitySize {
            let font = style.uiFont(typeface, scaledSize: style.scaledSize(for: typeSize))
            dot.alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + font.capHeight / 2 }
        } else {
            dot
        }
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
#endif
