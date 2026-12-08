import SwiftUI

struct TodayCompactSleep: Equatable {
    let performance: Int?
    let isEstimated: Bool

    init(score: DailyScore?) {
        performance = score?.sleepPerformance
        isEstimated = performance != nil && score?.sleepEstimated == true
    }

    var value: String { performance.map(String.init) ?? Fmt.placeholder }
    var unit: String? { performance == nil ? nil : "%" }

    var spoken: String {
        guard let performance else { return String(localized: "No data") }
        // The served share of need (C-2), as Sleep's caption speaks it.
        return String(localized: "\(performance)\u{00A0}percent of your need",
                      comment: "VoiceOver: the caption under Sleep's numeral (\"94 percent of your need\").")
    }
}

struct TodayCompactTiles: View {
    let content: TodayTilesContent
    let sleep: TodayCompactSleep
    var reduceTransparency: Bool?
    let open: (AppTab) -> Void
    let explain: (ScoreGuideSection) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    var body: some View {
        let layout = TodayLayout.Compact.stacksTiles(at: typeSize)
            ? AnyLayout(VStackLayout(spacing: TodayLayout.Compact.tileGap))
            : AnyLayout(CompactTodayTileRow())
        layout {
            tile(title: "Recovery", metric: Theme.recovery, value: content.recoveryText,
                 unit: content.recovery == nil ? nil : "%",
                 caption: content.recovery == nil || content.recoveryConfidence != nil ? content.recoveryCaption : content.caption,
                 spoken: content.recoverySpoken, hint: "Opens Insights", section: .recovery, destination: .insights)
            tile(title: "Sleep", metric: Theme.metricSleep, value: sleep.value, unit: sleep.unit,
                 caption: content.caption,
                 detail: sleep.isEstimated ? String(localized: "Estimated", bundle: .strings(for: locale), locale: locale) : nil,
                 spoken: sleep.spoken, hint: "Opens Sleep", section: .sleep, destination: .sleep)
            tile(title: "Strain", metric: Theme.metricStrain, value: content.strainText,
                 unit: TodayStrainBand.scaleOnly, caption: content.caption,
                 spoken: content.strainSpoken, hint: "Opens Strain", section: .strain, destination: .strain)
        }
    }

    private func tile(title: LocalizedStringKey, metric: Color, value: String, unit: String?, caption: String?,
                      detail: String? = nil, spoken: String, hint: LocalizedStringKey, section: ScoreGuideSection,
                      destination: AppTab) -> some View {
        Button { open(destination) } label: {
            GlowTile(metric, kind: .twoUp, minHeight: TodayLayout.Compact.tileHeight, reduceTransparency: reduceTransparency) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .ryftGlowLabelStyle(.caption)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .minimumScaleFactor(0.7)
                        .padding(.trailing, 14)
                        .fixedSize(horizontal: false, vertical: true)
                    if let caption {
                        Text(verbatim: caption).ryftGlowLabelStyle(.axis)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let detail {
                        Text(verbatim: detail).ryftGlowLabelStyle(.axis)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                    valueLine(value, unit: unit)
                }
                .frame(maxWidth: .infinity, maxHeight: typeSize.isAccessibilitySize ? nil : .infinity, alignment: .leading)
            }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: [spoken, section == .sleep ? caption : nil, detail]
            .compactMap { $0 }.joined(separator: ", ")))
        .accessibilityHint(Text(hint))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("today.tile.\(section.rawValue)")
        .accessibilityAction(named: Text(verbatim: section.about)) { explain(section) }
        .accessibilitySortPriority(1)
        .overlay(alignment: .topTrailing) {
            ScoreGuideButton(section: section, alignment: .trailing) { explain(section) }
                .padding(.trailing, 8)
        }
        .accessibilityElement(children: .contain)
    }

    private func valueLine(_ value: String, unit: String?) -> some View {
        let amount = Text(verbatim: value).font(.ryft(.metric))
            .lineLimit(1).minimumScaleFactor(0.65)
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: TodayLayout.unitGap) {
                amount.fixedSize()
                if let unit { Text(verbatim: unit).ryftGlowLabelStyle(.axis).fixedSize() }
            }
            VStack(alignment: .leading, spacing: 0) {
                amount
                if let unit {
                    Text(verbatim: unit).ryftGlowLabelStyle(.axis)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct CompactTodayTileRow: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let gap = TodayLayout.Compact.tileGap
        let width: CGFloat
        if let proposedWidth = proposal.width, proposedWidth.isFinite {
            width = proposedWidth
        } else {
            let idealWidth = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
            width = idealWidth * CGFloat(subviews.count) + gap * CGFloat(max(0, subviews.count - 1))
        }
        let tile = ProposedViewSize(width: TodayLayout.Compact.tileWidth(contentWidth: width), height: nil)
        let height = subviews.map { $0.sizeThatFits(tile).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let width = TodayLayout.Compact.tileWidth(contentWidth: bounds.width)
        for (index, tile) in subviews.enumerated() {
            let x = bounds.minX + CGFloat(index) * (width + TodayLayout.Compact.tileGap)
            tile.place(at: CGPoint(x: x, y: bounds.minY), anchor: .topLeading,
                       proposal: ProposedViewSize(width: width, height: bounds.height))
        }
    }
}
