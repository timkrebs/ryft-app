import SwiftUI

struct DirectionSelectActivity: View {
    private let fixture: DirectionActivityData?
    private let effort: DirectionEffortData?
    private let catalog: ((String, String?) -> DirectionActivityData?)?
    private let choose: ((String) -> Void)?
    /// What the search found nothing for, when `noResults`.
    @State private var query: String
    private let fixtureNoResults: Bool
    private let close: (() -> Void)?

    private let metrics = DirectionCoverMetrics.self
    @State private var path: [DirectionRoute] = []
    @Environment(\.locale) private var locale
    @State private var selected: String?
    @State private var listOrigin: CGFloat = 0
    @FocusState private var searchFocused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(data: DirectionActivityData, effort: DirectionEffortData, query: String, noResults: Bool = false, close: (() -> Void)? = nil) {
        fixture = data
        self.effort = effort
        catalog = nil
        choose = nil
        _query = State(initialValue: noResults ? query : "")
        fixtureNoResults = noResults
        self.close = close
    }

    init(catalog: @escaping (String, String?) -> DirectionActivityData?, choose: @escaping (String) -> Void,
         close: @escaping () -> Void) {
        fixture = nil
        effort = nil
        self.catalog = catalog
        self.choose = choose
        _query = State(initialValue: "")
        fixtureNoResults = false
        self.close = close
    }

    private var data: DirectionActivityData? {
        guard let catalog else { return fixture }
        return catalog(query, selected)
    }

    var body: some View {
        if let data {
            let noResults = fixtureNoResults || data.groups.isEmpty
            NavigationStack(path: $path) {
                ScrollView {
                    VStack(spacing: 0) {
                        DirectionCoverHeader(data.logging ? "training_log" : "select_activity", close: closePicker)
                        chips(data)
                        if !data.available {
                            Text("train_activity_unavailable", tableName: "Direction")
                                .directionText(.bodyL)
                                .padding(DirectionSpacing.controlPadding)
                        } else if noResults {
                            emptyResult(offersOther: data.offersOther).padding(.top, DirectionStateMetrics.resultsGap)
                        } else {
                            groups(data).onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("activity-cover")).minY } action: { listOrigin = $0 }
                        }
                    }
                    .padding(.bottom, metrics.searchHeight + metrics.searchBottom)
                    .directionEscape(closePicker)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .overlay(alignment: .bottom) {
                    if data.available { search(data, noResults: noResults) }
                }
                .coordinateSpace(name: "activity-cover")
                .ignoresSafeArea(.container, edges: .bottom)
                .directionCoverSurface()
                .directionEscape(closePicker)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: DirectionRoute.self) { _ in
                    if let effort {
                        DirectionEffort(data: effort)
                            .toolbar(.hidden, for: .navigationBar)
                            .background { DirectionBackSwipe().allowsHitTesting(false) }
                    }
                }
            }
        } else {
            DirectionLoadingPage(screen: .selectActivity, status: .liveUpdating(syncedTo: nil), close: closePicker)
        }
    }

    private func closePicker() {
        if let close { close() } else { dismiss() }
    }

    private func select(_ id: String?) {
        if let choose, let id {
            searchFocused = false
            choose(id)
        } else if effort != nil {
            withTransaction(\.disablesAnimations, reduceMotion) { path.append(.effort) }
        }
    }

    private func emptyResult(offersOther: Bool) -> some View {
        let title = query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? DirectionUnwiredNotice.localized("sports_no_match", locale: locale)
            : DirectionDetailFormat.text("no_results_for_query", locale: locale, query)
        let message: LocalizedStringKey = offersOther ? "try_another_word_or_log_it_as_other" : "train_try_another_search"
        return DirectionEmptyState(title: Text(String(title)), message: Text(message, tableName: "Direction"),
                                  icon: .search, layout: .results, onGround: true,
                                  action: offersOther ? ("use_other", { select("other") }) : nil)
    }

    private func chips(_ data: DirectionActivityData) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: metrics.filterGap) {
                ForEach(data.chips.indices, id: \.self) { index in
                    let item = data.chips[index]
                    let key = item.id ?? String(index)
                    DirectionFilterChip(item.title, selected: selected == key, width: item.width, large: true) {
                        if !fixtureNoResults { selected = selected == key ? nil : key }
                    }
                }
            }.padding(.horizontal, DirectionSpacing.controlPadding)
                .directionEscape(closePicker)
        }.scrollIndicators(.hidden).padding(.top, metrics.filterTop)
    }

    private func groups(_ data: DirectionActivityData) -> some View {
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
                            let title = row.formattedTitle.map { Text(String($0)) } ?? Text(row.title, tableName: "Direction")
                            HStack(spacing: 0) {
                                DirectionSettingsRow(text: title, icon: row.icon, subtitle: row.modeTitle, tint: row.tint,
                                                     tile: row.tint.opacity(DirectionSurfaceMetrics.factorTileOpacity), accessory: .chevron {
                                                         if catalog != nil || index == 0 { select(row.id) }
                                                     })
                                    .accessibilityIdentifier(row.id.map { "direction.activity.\($0)" } ?? "")
                                if let setFavorite = data.setFavorite, let id = row.id {
                                    favorite(row, title: title, id: id, setFavorite: setFavorite)
                                }
                            }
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

    private func favorite(_ row: DirectionActivity, title: Text, id: String, setFavorite: @escaping (String, Bool) -> Void) -> some View {
        let label: LocalizedStringKey = row.isFavorite ? "train_unpin_sport" : "train_pin_sport"
        return Button {
            setFavorite(id, !row.isFavorite)
        } label: {
            DirectionIconView(.star, size: DirectionControlMetrics.circleIcon)
                .foregroundStyle(row.isFavorite ? DirectionColor.carbon : DirectionColor.muted)
                .frame(width: DirectionHeight.chip, height: DirectionHeight.chip)
                .background(row.isFavorite ? DirectionColor.volt : DirectionColor.pure, in: Circle())
                .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, DirectionSpacing.cardPadding)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(title)
        .accessibilityAddTraits(row.isFavorite ? .isSelected : [])
        .accessibilityIdentifier("direction.favorite.\(id)")
    }

    private func search(_ data: DirectionActivityData, noResults: Bool) -> some View {
        HStack(spacing: metrics.searchGap) {
            DirectionIconView(.search, size: DirectionControlMetrics.circleIcon)
                .accessibilityHidden(true)
            if catalog != nil {
                TextField(text: $query, prompt: Text("search_activities", tableName: "Direction")) {
                    Text("search_activities", tableName: "Direction")
                }
                .focused($searchFocused)
                .directionText(.bodyL)
                .accessibilityIdentifier("direction.activity.search")
                .autocorrectionDisabled()
            } else if noResults {
                Text(String(query)).directionText(.bodyL)
                Spacer()
            } else {
                Text("search_activities", tableName: "Direction").directionText(.bodyL)
            }
            if !query.isEmpty {
                Button { query = "" } label: {
                    DirectionIconView(.x, size: DirectionControlMetrics.circleIcon)
                        .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("train_clear_search", tableName: "Direction"))
            }
        }
        .padding(.leading, metrics.searchInset)
        .padding(.trailing, noResults ? DirectionSpacing.controlPadding : metrics.searchInset)
        .frame(maxWidth: .infinity, minHeight: metrics.searchHeight, alignment: .leading)
        .foregroundStyle(noResults ? DirectionColor.carbon : DirectionColor.muted)
        .directionEffect(metrics.search, backdrop: GeometryReader { proxy in
            let origin = proxy.frame(in: .named("activity-cover")).origin
            DirectionColor.cloud.overlay(alignment: .topLeading) {
                if !noResults {
                    groups(data)
                        .frame(width: proxy.size.width - 2 * metrics.search.backdropOutset + 2 * DirectionSpacing.controlPadding)
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(x: -origin.x, y: listOrigin - origin.y)
                }
            }.allowsHitTesting(false).accessibilityHidden(true)
        }, in: Capsule(), shadowUnderFill: true)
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
