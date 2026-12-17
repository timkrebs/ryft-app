import SwiftUI

struct DirectionSelectActivity: View {
    private let data: DirectionActivityData
    private let effort: DirectionEffortData
    /// What the search found nothing for, when `noResults`.
    private let query: String
    private let noResults: Bool
    private let close: (() -> Void)?

    private let metrics = DirectionCoverMetrics.self
    @State private var path: [DirectionRoute] = []
    @State private var selected: Int?
    @State private var listOrigin: CGFloat = 0
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(data: DirectionActivityData, effort: DirectionEffortData, query: String, noResults: Bool = false, close: (() -> Void)? = nil) {
        self.data = data
        self.effort = effort
        self.query = query
        self.noResults = noResults
        self.close = close
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 0) {
                    DirectionCoverHeader("select_activity") { if let close { close() } else { dismiss() } }
                    chips
                    if noResults {
                        emptyResult.padding(.top, DirectionStateMetrics.resultsGap)
                    } else {
                        groups.onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("activity-cover")).minY } action: { listOrigin = $0 }
                    }
                }
                .padding(.bottom, metrics.searchHeight + metrics.searchBottom)
            }
            .scrollIndicators(.hidden)
            .overlay(alignment: .bottom) { search }
            .coordinateSpace(name: "activity-cover")
            .ignoresSafeArea(.container, edges: .bottom)
            .directionCoverSurface()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: DirectionRoute.self) { _ in
                DirectionEffort(data: effort)
                    .toolbar(.hidden, for: .navigationBar)
                    .background { DirectionBackSwipe().allowsHitTesting(false) }
            }
        }
    }

    private var emptyResult: some View {
        let title = DirectionDetailFormat.text("no_results_for_query", query)
        return DirectionEmptyState(title: Text(String(title)), message: Text("try_another_word_or_log_it_as_other", tableName: "Direction"),
                                  icon: .search, layout: .results, onGround: true,
                                  action: ("use_other", { withTransaction(\.disablesAnimations, reduceMotion) { path.append(.effort) } }))
    }

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: metrics.filterGap) {
                ForEach(data.chips.indices, id: \.self) { index in
                    let item = data.chips[index]
                    DirectionFilterChip(item.title, selected: selected == index, width: item.width, large: true) { if !noResults { selected = index } }
                }
            }.padding(.horizontal, DirectionSpacing.controlPadding)
        }.scrollIndicators(.hidden).padding(.top, metrics.filterTop)
    }

    private var groups: some View {
        VStack(spacing: 0) {
            ForEach(data.groups.indices, id: \.self) { index in
                let group = data.groups[index]
                Text(group.title, tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
                    .padding(.leading, DirectionSpacing.titlePadding)
                    .frame(maxWidth: .infinity, minHeight: metrics.groupLabel, alignment: .topLeading)
                    .accessibilityAddTraits(.isHeader)
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(group.rows.indices, id: \.self) { item in
                            let row = group.rows[item]
                            DirectionSettingsRow(row.title, icon: row.icon, tint: row.tint, tile: row.tint.opacity(DirectionSurfaceMetrics.factorTileOpacity),
                                                 accessory: .chevron {
                                                     if index == 0 { withTransaction(\.disablesAnimations, reduceMotion) { path.append(.effort) } }
                                                 })
                                .overlay(alignment: .bottom) {
                                    if item < group.rows.count - 1 {
                                        DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                            .padding(.leading, DirectionSpacing.cardPadding + DirectionHeight.hitArea)
                                            .padding(.trailing, DirectionSpacing.controlPadding)
                                    }
                                }
                        }
                    }
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
                .padding(.bottom, metrics.groupTop + DirectionCoverMetrics.selectedStroke)
            }
        }.padding(.top, DirectionSpacing.cardPadding)
    }

    private var search: some View {
        Button {} label: {
            HStack(spacing: metrics.searchGap) {
                DirectionIconView(.search, size: DirectionControlMetrics.circleIcon)
                    .foregroundStyle(noResults ? DirectionColor.carbon : DirectionColor.muted).accessibilityHidden(true)
                if noResults {
                    Text(String(query)).directionText(.bodyL).foregroundStyle(DirectionColor.carbon)
                    Spacer()
                    DirectionIconView(.x, size: DirectionControlMetrics.circleIcon).accessibilityHidden(true)
                } else { Text("search_activities", tableName: "Direction").directionText(.bodyL) }
            }
            .padding(.leading, metrics.searchInset)
            .padding(.trailing, noResults ? DirectionSpacing.controlPadding : metrics.searchInset)
            .frame(maxWidth: .infinity, minHeight: metrics.searchHeight, alignment: .leading)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain).foregroundStyle(DirectionColor.muted)
        .directionEffect(metrics.search, backdrop: GeometryReader { proxy in
            let origin = proxy.frame(in: .named("activity-cover")).origin
            DirectionColor.cloud.overlay(alignment: .topLeading) {
                if !noResults {
                    groups
                        .frame(width: proxy.size.width - 2 * metrics.search.backdropOutset + 2 * DirectionSpacing.controlPadding)
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(x: -origin.x, y: listOrigin - origin.y)
                }
            }.allowsHitTesting(false).accessibilityHidden(true)
        }, in: Capsule())
        .padding(.horizontal, DirectionSpacing.controlPadding).padding(.bottom, metrics.searchBottom)
    }
}

#if DEBUG
#Preview {
    let device = DirectionDeviceFixtures.device
    DirectionSelectActivity(data: device.activityData, effort: device.effortData, query: DirectionStateFixtures.data.searchQuery)
        .directionPresented()
}
#endif
