import SwiftUI

/// Insights in Nocturne (docs/work/2026-11-16-nocturne/design.md §P5-5; build plan F4, F5, F7): the title with the range control,
/// the attention cards (notices and warnings), the recovery tile with the first insight, the other insights, Behaviors, the
/// trend cards (the board's three, then "More trends") and the wellness note last. Layout only: everything shown comes from
/// `InsightsViewModel` through `InsightsPageContent`.
struct InsightsView: View {
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showsAge = false
    @State private var showsAgeProfile = false
    @State private var ageReload = 0

    private var model: InsightsViewModel { screens.insights }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                InsightsPage(content: InsightsPageContent(model), range: Bindable(model).range, actions: actions,
                             structureV2: state.structureV2)
                    .navigationDestination(isPresented: $showsAge) {
                        if let presentation = model.age.presentation {
                            RyftAgeView(presentation: presentation, openProfile: { showsAgeProfile = true })
                        }
                    }
                    // A deep link to a metric: open its card and scroll it into view.
                    .task(id: model.focusedMetric) {
                        guard let metric = model.openFocused() else { return }
                        withAnimation(Theme.Motion.respecting(reduceMotion, Theme.Motion.standard)) {
                            proxy.scrollTo(metric, anchor: .top)
                        }
                    }
                    // The behavior-impact insight, or a link to /insights/behaviors.
                    .task(id: model.focusesBehaviors) {
                        guard model.focusesBehaviors else { return }
                        withAnimation(Theme.Motion.respecting(reduceMotion, Theme.Motion.standard)) {
                            proxy.scrollTo(InsightsViewModel.behaviorsAnchor, anchor: .top)
                        }
                        model.focusesBehaviors = false
                    }
            }
        }
        .task(id: TaskKey(range: model.range, refreshed: state.lastUpdated)) { await model.load() }
        .task(id: AgeTaskKey(enabled: state.env.ageEnabled, hasDataSource: state.hasDataSource,
                            online: state.isDemo || state.env.connectivity.isOnline, refreshed: state.lastUpdated,
                            basis: model.age.currentBasis, reload: ageReload)) {
            if state.hasDataSource { await model.age.load() } else { model.age.forget() }
        }
        .onChange(of: model.age.presentation != nil && state.hasDataSource) { _, canShow in
            if !canShow { showsAge = false }
        }
        .sheet(isPresented: $showsAgeProfile, onDismiss: { ageReload += 1 }) {
            ProfileView(initialRoute: .body, onDone: { showsAgeProfile = false }).presentedRoot()
        }
    }

    private struct TaskKey: Equatable {
        let range: TrendRange
        let refreshed: Date?
    }

    private struct AgeTaskKey: Equatable {
        let enabled: Bool
        let hasDataSource: Bool
        let online: Bool
        let refreshed: Date?
        /// The account, a withdrawal, the consent and the confirmed birth year: a change clears the answer and reloads.
        let basis: RyftAgeViewModel.Basis
        let reload: Int
    }

    private func refresh() async {
        let lastUpdated = state.lastUpdated
        await screens.pullToRefresh()
        // When the shared refresh changed the timestamp, the task above already reloads the card. Otherwise nudge
        // that same task: one request at a time, and the spinner doesn't wait for RYFT Age.
        if state.lastUpdated == lastUpdated, state.hasDataSource, state.env.ageEnabled { ageReload += 1 }
    }

    private var actions: InsightsPageActions {
        InsightsPageActions(
            dismiss: { model.dismiss($0) },
            open: { insight in
                model.route(for: insight).map { route -> () -> Void in { Task { await screens.router.open(route) } } }
            },
            toggle: { model.toggle($0) },
            retry: { await refresh() },
            signIn: { await model.signIn() },
            openAge: {
                showsAge = true
                ageReload += 1
            },
            openAgeProfile: { showsAgeProfile = true })
    }
}

/// What the page shows, as values: previews and tests build every state from it.
struct InsightsPageContent {
    var hasDataSource = true
    var isDemo = false
    /// The shared error card under the header; the cards below keep their cached data.
    var issue: RefreshIssue?
    /// Offline (never with `issue`): Strain's offline line in the card's place, "As of" on the cards.
    var isOffline = false
    var arrangement: InsightsArrangement
    /// "Nothing stands out today…" / "All caught up for today." when no insight is visible.
    var emptyMessage: String?
    var impacts: BehaviorImpacts?
    var age: RyftAgePresentation?
    var boardCards: [TrendCardContent]
    var moreCards: [TrendCardContent]
    var expanded: Set<TrendMetric> = []

    init(hasDataSource: Bool = true, isDemo: Bool = false, issue: RefreshIssue? = nil, isOffline: Bool = false,
         arrangement: InsightsArrangement, emptyMessage: String? = nil, impacts: BehaviorImpacts? = nil,
         boardCards: [TrendCardContent], moreCards: [TrendCardContent], expanded: Set<TrendMetric> = [],
         age: RyftAgePresentation? = nil) {
        self.hasDataSource = hasDataSource
        self.isDemo = isDemo
        self.issue = issue
        self.isOffline = isOffline
        self.arrangement = arrangement
        self.emptyMessage = emptyMessage
        self.impacts = impacts
        self.age = age
        self.boardCards = boardCards
        self.moreCards = moreCards
        self.expanded = expanded
    }

    @MainActor
    init(_ model: InsightsViewModel) {
        self.init(hasDataSource: model.hasDataSource, isDemo: model.isDemo, issue: model.refreshIssue,
                  isOffline: model.isOffline, arrangement: model.arrangement, emptyMessage: model.emptyMessage, impacts: model.impacts,
                  boardCards: model.boardCards, moreCards: model.moreCards, expanded: model.expanded,
                  age: model.age.presentation)
    }

    /// The page's blocks under the header, in order (§P5-5.1 rows 2–7).
    var blocks: [InsightsLayout.Block] {
        guard hasDataSource else { return [] }
        var blocks: [InsightsLayout.Block] = []
        // The refresh card, or offline the status line in its place.
        if issue != nil || isOffline { blocks.append(.issue) }
        if !arrangement.attention.isEmpty { blocks.append(.attention) }
        if arrangement.tile != nil { blocks.append(.tile) }
        if arrangement.isEmpty, emptyMessage != nil { blocks.append(.empty) }
        if !arrangement.more.isEmpty { blocks.append(.more) }
        if age != nil { blocks.append(.age) }
        if impacts != nil { blocks.append(.behaviors) }
        blocks.append(.trends)
        if !moreCards.isEmpty { blocks.append(.moreTrends) }
        return blocks
    }

    /// The tile is the only insight block and Behaviors is not there: the board's 12 between the tile and the trend cards.
    var tileOnly: Bool {
        arrangement.tile != nil && arrangement.attention.isEmpty && arrangement.more.isEmpty && impacts == nil && age == nil
    }
}

/// What the page's controls do.
struct InsightsPageActions {
    var dismiss: (Insight) -> Void = { _ in }
    /// The insight's link, or `nil` when it leads nowhere.
    var open: (Insight) -> (() -> Void)? = { _ in nil }
    var toggle: (TrendMetric) -> Void = { _ in }
    var retry: () async -> Void = {}
    var signIn: () async -> Void = {}
    var openAge: () -> Void = {}
    var openAgeProfile: () -> Void = {}
}

/// The page: the header, the blocks with their gaps, the footer.
struct InsightsPage: View {
    let content: InsightsPageContent
    @Binding var range: TrendRange
    var actions = InsightsPageActions()
    var structureV2 = false
    /// Previews and tests; `nil` follows the system.
    var reduceTransparency: Bool?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScreenScaffold(showsHeader: false, refresh: actions.retry, lightArea: .insights) {
            VStack(spacing: 0) {
                header
                if content.hasDataSource {
                    let blocks = content.blocks
                    ForEach(Array(blocks.enumerated()), id: \.element) { index, block in
                        self.block(block)
                            .padding(.top, InsightsLayout.gap(above: block, below: index == 0 ? .header : blocks[index - 1],
                                                              tileOnly: content.tileOnly))
                    }
                } else {
                    Card {
                        Text("Connect a data source to see trends.", comment: "Insights without a signed-in account or a server.")
                            .font(.ryft(.callout))
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityIdentifier("insights.notSetUp")
                    .padding(.top, InsightsLayout.headerToFirstBlock)
                }
                InsightsWellnessFooter()
                    .accessibilityIdentifier("insights.disclaimer")
                    .padding(.top, InsightsLayout.sectionGap)
            }
        }
    }

    // MARK: row 1

    @ViewBuilder private var header: some View {
        if structureV2 {
            ScreenHeader(title: Text(AppTab.insights.title)) { HeaderActions() }
            if content.hasDataSource {
                rangePicker(width: .fill)
                    .padding(.top, ScreenHeaderSpec.stackedGap)
            }
        } else {
            ScreenHeader(title: Text("Insights"), trailingLayout: .wide) {
                if content.hasDataSource { rangePicker(width: .content) }
            }
        }
    }

    private func rangePicker(width: SegmentedPickerSpec.Width) -> some View {
        SegmentedPicker(selection: $range, options: TrendRange.allCases, look: .inkFill, width: width,
                        spokenTitle: InsightsViewModel.rangeTitle, title: InsightsViewModel.rangeShortTitle)
            .accessibilityIdentifier("insights.range")
    }

    // MARK: rows 2–6

    @ViewBuilder
    private func block(_ block: InsightsLayout.Block) -> some View {
        switch block {
        case .issue:
            if let issue = content.issue {
                RefreshIssueCard(issue: issue, isDemo: content.isDemo, retry: actions.retry, signIn: actions.signIn)
            } else if content.isOffline {
                // Strain's offline line (`StrainStatus`'s `.line(.offline)`): the cards keep their copies, "As of" their day.
                SyncStatusLineView(line: .offline, retry: actions.retry, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .attention:
            insightCards(content.arrangement.attention)
        case .tile:
            if let insight = content.arrangement.tile {
                InsightTile(insight: insight, onDismiss: { dismiss(insight) }, onOpen: actions.open(insight),
                            reduceTransparency: reduceTransparency)
                    .id(insight.id)
                    .transition(.opacity)
            }
        case .empty:
            if let message = content.emptyMessage {
                Card {
                    Text(message)
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityIdentifier("insights.empty")
            }
        case .more:
            insightCards(content.arrangement.more)
        case .age:
            if let age = content.age {
                AgeEntryCard(presentation: age, openAge: actions.openAge, openProfile: actions.openAgeProfile)
            }
        case .behaviors:
            if let impacts = content.impacts {
                BehaviorsSection(impacts: impacts)
                    .id(InsightsViewModel.behaviorsAnchor)
            }
        case .trends:
            trendCards(content.boardCards)
        case .moreTrends:
            VStack(alignment: .leading, spacing: InsightsLayout.labelToCards) {
                Text("More trends", comment: "Insights: the label above the other trend cards.")
                    .ryftLabelStyle()
                    .accessibilityAddTraits(.isHeader)
                trendCards(content.moreCards)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .header, .footer:
            EmptyView()
        }
    }

    private func insightCards(_ insights: [Insight]) -> some View {
        VStack(spacing: InsightsLayout.cardGap) {
            ForEach(insights) { insight in
                InsightCard(insight: insight, onDismiss: { dismiss(insight) }, onOpen: actions.open(insight))
                    .transition(.opacity)
            }
        }
    }

    private func trendCards(_ cards: [TrendCardContent]) -> some View {
        VStack(spacing: InsightsLayout.trendCardGap) {
            ForEach(cards) { card in
                TrendCard(content: card, isExpanded: content.expanded.contains(card.metric)) {
                    withAnimation(Theme.Motion.respecting(reduceMotion)) { actions.toggle(card.metric) }
                }
                .id(card.metric)
            }
        }
    }

    private func dismiss(_ insight: Insight) {
        withAnimation(Theme.Motion.respecting(reduceMotion)) { actions.dismiss(insight) }
    }
}

struct InsightsWellnessFooter: View {
    var body: some View {
        Label("RYFT is a wellness tool, not a medical device. Talk to a doctor about health concerns.", systemImage: "stethoscope")
            .font(.ryft(.caption))
            .foregroundStyle(Theme.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: previews (dark only)

/// The page's states on the demo data, without the network.
enum InsightsPreview {
    /// Every insight's link shows, as on the screen (where each leads to its chart, Behaviors or the session); taps do nothing.
    static let actions = InsightsPageActions(open: { _ in {} })

    /// - Parameters:
    ///   - loading: nothing cached, this page's read in flight (pending cards).
    ///   - notLoaded: nothing cached, and the read answered with nothing (offline, or it failed): "Not loaded".
    ///   - bands: `false` gives the banded cards 6 days of history: "Usual range needs 7 days of data".
    ///   - offline: airplane mode (no refresh card then): the offline line, "As of" on the cards.
    static func content(range: TrendRange = .month, insights: [Insight] = MockData.insights, dismissedAll: Bool = false,
                        loading: Bool = false, notLoaded: Bool = false, hrvSeries: TrendSeries?? = nil, bands: Bool = true,
                        issue: RefreshIssue? = nil, offline: Bool = false, hasDataSource: Bool = true,
                        expanded: Set<TrendMetric> = []) -> InsightsPageContent {
        let today = Date.now
        func card(_ metric: TrendMetric) -> TrendCardContent {
            let series: TrendSeries? = loading || notLoaded ? nil
                : metric == .hrv ? (hrvSeries ?? MockData.trend(metric, range: range)) : MockData.trend(metric, range: range)
            var monthly = series == nil ? nil : MockData.trend(metric, range: .month)
            if !bands { monthly?.points = Array(MockData.trend(metric, range: .month).points.suffix(7)) }
            return .make(metric, range: range, series: series, monthly: metric.hasBand ? monthly : nil, isLoading: loading,
                         isStale: issue != nil || offline, today: today)
        }
        let visible = dismissedAll ? [] : insights
        let empty = visible.isEmpty
            ? (insights.isEmpty ? String(localized: "Nothing stands out today. Insights appear when your data shifts.")
                                : String(localized: "All caught up for today."))
            : nil
        return InsightsPageContent(hasDataSource: hasDataSource, issue: offline ? nil : issue, isOffline: offline,
                                   arrangement: InsightsArrangement(visible),
                                   emptyMessage: empty, boardCards: TrendMetric.boardOrder.map(card),
                                   moreCards: TrendMetric.moreOrder.map(card), expanded: expanded)
    }

    static let onlyTile = MockData.insights.filter { $0.severity == .info }

    /// Online, but the platform hasn't answered for a while: no response since 14:05 (the refresh card; offline has none).
    static var unreachable: RefreshIssue {
        let at = Calendar.current.date(bySettingHour: 14, minute: 7, second: 0, of: .now) ?? .now
        let error = ResourceError(kind: .transient, status: nil, code: nil, requestID: nil, transport: "timedOut", attempts: 3,
                                  at: at)
        return RefreshIssue(reason: .unreachable, resource: .trends, dataFrom: at.addingTimeInterval(-120), failures: 3,
                            error: error)
    }
}

private struct InsightsPagePreview: View {
    let content: InsightsPageContent
    var reduceTransparency: Bool?
    @State private var range = TrendRange.month

    var body: some View {
        InsightsPage(content: content, range: $range, actions: InsightsPreview.actions, reduceTransparency: reduceTransparency)
            .previewEnvironment()
    }
}

#Preview("Insights") {
    InsightsView().previewEnvironment()
}

#Preview("Insights · scored") {
    InsightsPagePreview(content: InsightsPreview.content())
}

#Preview("Insights · AX3") {
    InsightsPagePreview(content: InsightsPreview.content())
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Insights · only the tile") {
    InsightsPagePreview(content: InsightsPreview.content(insights: InsightsPreview.onlyTile))
}

#Preview("Insights · no insights") {
    InsightsPagePreview(content: InsightsPreview.content(insights: []))
}

#Preview("Insights · loading") {
    InsightsPagePreview(content: InsightsPreview.content(loading: true))
}

#Preview("Insights · no data for HRV") {
    InsightsPagePreview(content: InsightsPreview.content(
        hrvSeries: .some(TrendSeries(metric: "hrv", range: "30d", points: [], avg: nil, min: nil, max: nil, baseline: nil))))
}

#Preview("Insights · calibrating band") {
    InsightsPagePreview(content: InsightsPreview.content(bands: false))
}

#Preview("Insights · offline") {
    InsightsPagePreview(content: InsightsPreview.content(offline: true))
}

#Preview("Insights · offline, not loaded") {
    InsightsPagePreview(content: InsightsPreview.content(notLoaded: true, offline: true))
}

#Preview("Insights · platform unreachable") {
    InsightsPagePreview(content: InsightsPreview.content(issue: InsightsPreview.unreachable))
}

#Preview("Insights · expanded card") {
    InsightsPagePreview(content: InsightsPreview.content(insights: [], expanded: [.readiness]))
}

#Preview("Insights · 7 D") {
    InsightsPagePreview(content: InsightsPreview.content(range: .week))
}

#Preview("Insights · 90 D") {
    InsightsPagePreview(content: InsightsPreview.content(range: .quarter))
}

#Preview("Insights · not set up") {
    InsightsPagePreview(content: InsightsPreview.content(hasDataSource: false))
}

#Preview("Insights · Reduce Transparency") {
    InsightsPagePreview(content: InsightsPreview.content(insights: InsightsPreview.onlyTile), reduceTransparency: true)
}

struct InsightsAgePreview: View {
    var showsCard = true

    var body: some View {
        let state = AppState.preview(online: false, flags: [.ageEnabled: showsCard])
        InsightsView().previewEnvironment(state)
    }
}

#Preview("Insights · RYFT Age") { InsightsAgePreview() }
#Preview("Insights · RYFT Age hidden") { InsightsAgePreview(showsCard: false) }
