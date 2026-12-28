import SwiftUI

/// 253:3281 and 253:3429. The selection is the draft's. Only saving the activity changes stored recents.
struct DirectionSportPicker: View {
    let selection: DirectionSportSelection
    var didChoose: (String) -> Void = { _ in }
    @State var query = ""
    @State private var filter: String?
    @State private var listOrigin: CGFloat = 0
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var size
    @FocusState private var focused: Bool
    private let metrics = DirectionCoverMetrics.self

    var body: some View {
        let data = selection.catalog(query, filter)
        VStack(spacing: 0) {
            DirectionCoverHeader("activity_sport", back: true) { dismiss() }
            ScrollView {
                VStack(spacing: 0) {
                    if data.groups.isEmpty {
                        empty(data)
                    } else {
                        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { chips(data) }
                        groups(data)
                            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("sports")).minY } action: { listOrigin = $0 }
                    }
                }
                .directionEscape { dismiss() }
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) { search(data) }
            .coordinateSpace(name: "sports")
        }
        .padding(.top, DirectionSpacing.controlPadding)
        .foregroundStyle(DirectionColor.carbon)
        .background { DirectionPageBackground() }
        .directionEscape { dismiss() }
        .toolbar(.hidden, for: .navigationBar)
        .background { DirectionBackSwipe().allowsHitTesting(false) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sportPicker")
    }

    private func chips(_ data: DirectionActivityData) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: metrics.filterGap) {
                ForEach(data.chips.indices, id: \.self) { index in
                    let chip = data.chips[index]
                    DirectionFilterChip(chip.title, selected: filter == chip.id, width: chip.width, large: true) {
                        filter = filter == chip.id ? nil : chip.id
                    }
                }
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .directionEscape { dismiss() }
        }
        .scrollIndicators(.hidden)
        .padding(.top, metrics.filterTop)
    }

    private func groups(_ data: DirectionActivityData) -> some View {
        VStack(spacing: 0) {
            ForEach(data.groups.indices, id: \.self) { index in
                let group = data.groups[index]
                Text(group.title, tableName: "Direction").directionText(.labelMedium)
                    .foregroundStyle(DirectionColor.muted)
                    .padding(.leading, DirectionSpacing.titlePadding)
                    .frame(maxWidth: .infinity, minHeight: metrics.groupLabel, alignment: .topLeading)
                    .accessibilityAddTraits(.isHeader)
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(group.rows.indices, id: \.self) { item in
                            let sport = group.rows[item]
                            if let id = sport.id {
                                row(sport, id: id)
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
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
                .padding(.bottom, DirectionProfileMetrics.detailSectionGap)
            }
        }
        .padding(.top, DirectionSpacing.cardPadding)
    }

    private func row(_ sport: DirectionActivity, id: String) -> some View {
        let selected = id == selection.current
        let name = sport.formattedTitle ?? id
        let title = Text(String(name))
        let mark = DirectionIconView(selected ? .check : .right, size: DirectionSurfaceMetrics.smallIcon)
            .foregroundStyle(selected ? DirectionColor.carbon : DirectionColor.chevron)
        return Button { choose(id) } label: {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                    sport.tile(ink: sport.tint)
                    title.directionText(.bodyLMedium).fixedSize()
                    Spacer(minLength: 0)
                    mark
                }
                VStack(alignment: .leading, spacing: DirectionControlMetrics.supportingGap) {
                    HStack {
                        sport.tile(ink: sport.tint)
                        Spacer()
                        mark
                    }
                    // A long single name (Mobilitätstraining) gets the full card before it scales.
                    title.directionText(.bodyLMedium)
                        .lineLimit(name.contains(" ") ? nil : 1)
                        .minimumScaleFactor(0.7)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .padding(.vertical, DirectionSpacing.cardGap)
            .frame(minHeight: DirectionHeight.listRow)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("sportPicker.sport.\(id)")
    }

    private func empty(_ data: DirectionActivityData) -> some View {
        VStack(spacing: DirectionSpacing.cardPadding) {
            Text(String(query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? DirectionUnwiredNotice.localized("sports_no_match", locale: locale) : selection.noMatch(query))).directionText(.bodyLMedium)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("sportPicker.noResults")
            if filter != nil {
                DirectionQuietButton("training_reset") { filter = nil }
                    .accessibilityIdentifier("sportPicker.resetFilter")
            }
            if data.offersOther {
                DirectionSecondaryButton("use_other") { choose("other") }
                    .accessibilityIdentifier("sportPicker.useOther")
            }
        }
        .padding(.horizontal, metrics.scaleInset)
        .padding(.top, focused || size.isAccessibilitySize ? metrics.questionTop : DirectionActivityMetrics.noResultsTop)
    }

    private func choose(_ id: String) {
        focused = false
        selection.choose(id)
        if id != selection.current { didChoose(id) }
        dismiss()
    }

    private func search(_ data: DirectionActivityData) -> some View {
        let prompt = Text("activity_search", tableName: "Direction")
        return HStack(spacing: metrics.searchGap) {
            DirectionIconView(.search, size: DirectionControlMetrics.circleIcon)
                .foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
            ZStack(alignment: .leading) {
                if query.isEmpty, !focused {
                    prompt.foregroundStyle(DirectionColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
                TextField(text: $query, prompt: Text(String())) { prompt }
                    .focused($focused)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .accessibilityIdentifier("sportPicker.search")
            }
            .directionText(.bodyL)
            .frame(minHeight: DirectionHeight.hitArea)
            .contentShape(Rectangle())
            .onTapGesture { focused = true }
            if !query.isEmpty {
                Button { query = "" } label: {
                    DirectionIconView(.x, size: DirectionControlMetrics.circleIcon)
                        .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("train_clear_search", tableName: "Direction"))
            }
        }
        .padding(.horizontal, size.isAccessibilitySize ? DirectionSpacing.titlePadding : metrics.searchInset)
        .padding(.vertical, size.isAccessibilitySize ? DirectionSpacing.cardGap : 0)
        .frame(minHeight: metrics.searchHeight)
        .directionEffect(metrics.search, backdrop: GeometryReader { proxy in
            let origin = proxy.frame(in: .named("sports")).origin
            DirectionColor.cloud.overlay(alignment: .topLeading) {
                if !data.groups.isEmpty {
                    groups(data)
                        .frame(width: proxy.size.width - 2 * metrics.search.backdropOutset + 2 * DirectionSpacing.controlPadding)
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(x: -origin.x, y: listOrigin - origin.y)
                }
            }
            // Blur the heading and cloud together. An opaque blur on the text alone fills its transparent bounds.
            .clipped()
            .compositingGroup()
        }, in: Capsule(), shadowUnderFill: true)
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.bottom, DirectionSpacing.cardGap)
    }
}

extension DirectionActivity {
    func tile(ink: Color) -> some View {
        DirectionIconView(icon, size: DirectionSurfaceMetrics.settingsIcon).foregroundStyle(ink)
            .frame(width: DirectionSurfaceMetrics.settingsTile, height: DirectionSurfaceMetrics.settingsTile)
            .background(tint.opacity(DirectionSurfaceMetrics.factorTileOpacity),
                        in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileSmall, style: .circular))
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Change sport") {
    DirectionSportPicker(selection: DirectionActivityForm.samplePicker).directionPresented()
}
#endif
