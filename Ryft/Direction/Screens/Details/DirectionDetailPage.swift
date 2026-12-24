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
    private let info: LocalizedStringKey?
    @State private var showInfo = false
    @AccessibilityFocusState private var titleFocused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.directionPageVisible) private var visible
    private let back: (() -> Void)?
    private let statusTint: Color?
    private let date: String?
    private let section: LocalizedStringKey?
    private let trailing: DirectionIcon?
    private let trailingAction: (() -> Void)?
    private let content: Content
    private let refresh: DirectionRefreshTarget?
    @Environment(\.directionDetailBackdrop) private var isBackdrop
    @Environment(\.directionDetailRoute) private var route
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss

    init(_ title: LocalizedStringKey, info: LocalizedStringKey? = nil, date: String? = nil, statusTint: Color? = nil, section: LocalizedStringKey? = nil,
         trailing: DirectionIcon? = nil, back: (() -> Void)? = nil,
         refresh: DirectionRefreshTarget? = nil, trailingAction: (() -> Void)? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.info = info
        self.back = back
        self.statusTint = statusTint
        self.date = date
        self.section = section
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
            if let info {
                detailHeader(info)
            } else {
                header
            }
            if refresh != nil { DirectionSyncBannerSlot() }
            VStack(spacing: DirectionSpacing.cardGap) { content }
                .environment(\.directionPageVisible, visible && !showInfo && !isBackdrop)
        }.padding(.horizontal, DirectionSpacing.cardPadding)
    }

    private func detailHeader(_ explanation: LocalizedStringKey) -> some View {
        HStack(spacing: DirectionSpacing.cardGap) {
            DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud) {
                withTransaction(\.disablesAnimations, reduceMotion) { if let back { back() } else { dismiss() } }
            }
            .accessibilityIdentifier("direction.load.back", isEnabled: route == .strainDetail)
            Text(title, tableName: "Direction")
                .directionText(.button).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
                .directionRefreshAccessibilityAction()
            DirectionCircleButton(.info, label: "info", backdrop: DirectionColor.cloud) { showInfo = true }
                .accessibilityIdentifier("direction.detail.info")
        }
        .padding(.bottom, DirectionSpacing.cardGap)
        .modifier(DirectionDetailEntrance(index: -1))
        .onAppear { if !isBackdrop { titleFocused = true } }
        .sheet(isPresented: $showInfo) {
            ScrollView {
                VStack(alignment: .leading, spacing: DirectionSpacing.cardPadding) {
                    HStack {
                        Text(title, tableName: "Direction").directionText(.titleSection).accessibilityAddTraits(.isHeader)
                        Spacer()
                        DirectionCircleButton(.x, label: "close", backdrop: DirectionColor.cloud) { showInfo = false }
                    }
                    Text(explanation, tableName: "Direction").directionText(.bodyLParagraph)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(DirectionSpacing.cardPadding)
            }
            .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
            .presentationDragIndicator(.visible)
            .directionPresented()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                if section != nil { Text(title, tableName: "Direction").directionText(.button) }
                HStack {
                    DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud) {
                        withTransaction(\.disablesAnimations, reduceMotion) { if let back { back() } else { dismiss() } }
                    }
                    .accessibilityIdentifier("direction.load.back", isEnabled: route == .trainLoad)
                    Spacer()
                    if let trailing, let trailingAction {
                        let label: LocalizedStringKey = .init(trailing.rawValue)
                        DirectionCircleButton(trailing, label: label, backdrop: DirectionColor.cloud, action: trailingAction)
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

private struct DirectionDetailEntrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.directionDetailBackdrop) private var backdrop
    @Environment(\.directionDetailRoute) private var route
    @Environment(\.directionQuietMotion) private var quiet
    @State private var appeared = false
    let index: Int
    var reveal = false

    func body(content: Content) -> some View {
        let final = appeared || reduceMotion || quiet || backdrop
        let timing = index < 0 ? DirectionMotion.detailHeader : DirectionMotion.detailGroup(index: index, focus: route?.focusMetric != nil)
        Group {
            if reveal {
                content.mask { Rectangle().scaleEffect(x: final ? 1 : 0, anchor: .leading) }
            } else {
                content.opacity(final ? 1 : 0).offset(y: final || index < 0 ? 0 : 10)
            }
        }
        .animation(reduceMotion ? nil : (quiet || backdrop ? nil : (reveal ? DirectionMotion.detailReveal : timing)), value: appeared)
        .onAppear { appeared = true }
    }
}

extension View {
    func directionDetailGroup(_ index: Int) -> some View { modifier(DirectionDetailEntrance(index: index)) }
    func directionDetailReveal() -> some View { modifier(DirectionDetailEntrance(index: 0, reveal: true)) }
}
