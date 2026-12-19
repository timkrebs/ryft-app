import SwiftUI

/// The glass dock samples the same scrolled content as the visible destination.
private enum DirectionDetailBackdropKey: EnvironmentKey {
    static let defaultValue = false
}

private enum DirectionDetailRouteKey: EnvironmentKey {
    static let defaultValue: DirectionRoute? = nil
}

extension EnvironmentValues {
    var directionDetailRoute: DirectionRoute? {
        get { self[DirectionDetailRouteKey.self] }
        set { self[DirectionDetailRouteKey.self] = newValue }
    }

    var directionDetailBackdrop: Bool {
        get { self[DirectionDetailBackdropKey.self] }
        set { self[DirectionDetailBackdropKey.self] = newValue }
    }
}

struct DirectionDetailBounds: PreferenceKey {
    static let defaultValue: [DirectionRoute: CGRect] = [:]
    static func reduce(value: inout [DirectionRoute: CGRect], nextValue: () -> [DirectionRoute: CGRect]) {
        value.merge(nextValue()) { _, new in new }
    }
}

struct DirectionDetailPage<Content: View>: View {
    private let title: LocalizedStringKey
    private let back: (() -> Void)?
    private let statusTint: Color?
    private let date: String?
    private let section: LocalizedStringKey?
    private let calendarBack: Bool
    private let trailing: DirectionIcon?
    private let trailingAction: (() -> Void)?
    private let content: Content
    private let refresh: DirectionRefreshTarget?
    @Environment(\.directionDetailBackdrop) private var isBackdrop
    @Environment(\.directionDetailRoute) private var route
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss

    init(_ title: LocalizedStringKey, date: String? = nil, statusTint: Color? = nil, section: LocalizedStringKey? = nil,
         calendarBack: Bool = false, trailing: DirectionIcon? = nil, back: (() -> Void)? = nil,
         refresh: DirectionRefreshTarget? = nil, trailingAction: (() -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.back = back
        self.statusTint = statusTint
        self.date = date
        self.section = section
        self.calendarBack = calendarBack
        self.trailing = trailing
        self.trailingAction = trailingAction
        self.content = content()
        self.refresh = refresh
    }

    var body: some View {
        Group {
            if isBackdrop {
                // The glass samples this copy: it lays out like the page, so the same pull hides its "Updating".
                pageContent.environment(\.directionPullTarget, refresh)
            } else {
                ScrollView {
                    pageContent.background {
                        GeometryReader { proxy in
                            if let route {
                                Color.clear.preference(key: DirectionDetailBounds.self, value: [route: proxy.frame(in: .named("DirectionShell"))])
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .directionPullToRefresh(refresh)
                .clipped()
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.top, isBackdrop ? 0 : -DirectionDetailMetrics.headerLift)
        .background { DirectionPageBackground() }
    }

    private var pageContent: some View {
        VStack(spacing: 0) {
            header
            if refresh != nil { DirectionSyncBannerSlot() }
            VStack(spacing: DirectionSpacing.cardGap) { content }
        }.padding(.horizontal, DirectionSpacing.cardPadding)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                if section != nil { Text(title, tableName: "Direction").directionText(.button) }
                HStack {
                    DirectionCircleButton(calendarBack ? .calendar : .left, label: calendarBack ? "calendar" : "back", backdrop: DirectionColor.cloud) {
                        withTransaction(\.disablesAnimations, reduceMotion) { if let back { back() } else { dismiss() } }
                    }
                    .accessibilityIdentifier("direction.load.back", isEnabled: calendarBack)
                    Spacer()
                    if let trailing {
                        let label: LocalizedStringKey = .init(trailing.rawValue)
                        DirectionCircleButton(trailing, label: label, backdrop: DirectionColor.cloud, action: trailingAction ?? {})
                    }
                }
            }
            if let date {
                Group {
                    if let statusTint {
                        DirectionDetailState(date, tint: statusTint, style: .label, spacing: DirectionStateMetrics.statusGap)
                    } else { Text(String(date)).directionText(.label).foregroundStyle(DirectionColor.muted) }
                }
                .padding(.top, DirectionDetailMetrics.dateInset)
                .padding(.leading, DirectionTodayMetrics.titleInset)
            }
            if date != nil || section == nil {
                Text(title, tableName: "Direction").directionText(.titleScreen)
                    .padding(.top, date == nil ? DirectionDetailMetrics.compactTitleInset : 0)
                    .padding(.leading, DirectionTodayMetrics.titleInset).accessibilityAddTraits(.isHeader)
                    .directionRefreshAccessibilityAction()
            }
            if let section {
                Text(section, tableName: "Direction").directionText(.titleSection).accessibilityAddTraits(.isHeader)
                    .padding(.leading, DirectionTodayMetrics.titleInset).padding(.top, DirectionDetailMetrics.compactTitleInset)
            }
        }
        .frame(minHeight: section == nil ? DirectionDetailMetrics.largeHeader : DirectionDetailMetrics.compactHeader, alignment: .top)
    }
}

struct DirectionDetailCard<Content: View>: View {
    private let height: CGFloat
    private let content: Content
    init(height: CGFloat, @ViewBuilder content: () -> Content) {
        self.height = height
        self.content = content()
    }

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(.horizontal, DirectionDetailMetrics.cardInset)
                .padding(.top, DirectionDetailMetrics.cardTop)
                .frame(maxWidth: .infinity, minHeight: height, alignment: .topLeading)
        }
    }
}

struct DirectionDetailHeading: View {
    private let title: LocalizedStringKey
    private let note: String?
    private let style: DirectionTextStyle
    private let noteStyle: DirectionTextStyle?
    init(
        _ title: LocalizedStringKey,
        note: String? = nil,
        style: DirectionTextStyle = .cardTitle,
        noteStyle: DirectionTextStyle? = nil
    ) {
        self.title = title
        self.note = note
        self.style = style
        self.noteStyle = noteStyle
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.iconGap) {
            Text(title, tableName: "Direction").directionText(style).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let note {
                Text(String(note)).directionText(noteStyle ?? (style == .titleSection ? .label : .caption))
                    .foregroundStyle(DirectionColor.muted).multilineTextAlignment(.trailing)
            }
        }
    }
}

struct DirectionDetailPair<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: DirectionDetailMetrics.sectionGap)) :
            AnyLayout(HStackLayout(alignment: .top, spacing: DirectionSpacing.cardGap))
        layout { content }
    }
}

extension DirectionMetricTile {
    init(_ metric: DirectionDetailMetric) {
        self.init(metric.title, icon: metric.icon, value: metric.value, unit: metric.unit, delta: metric.delta, state: metric.state,
                  numericValue: metric.numericValue)
    }
}
