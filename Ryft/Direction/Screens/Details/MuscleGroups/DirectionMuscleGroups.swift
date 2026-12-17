import SwiftUI

struct DirectionMuscleGroups: View {
    /// The two views of 133:1101, and the one it opens on.
    static let segments: [LocalizedStringKey] = ["muscular_load", "muscle_freshness"]
    static let initialSegment = 1
    /// The filter chips: a title, the state dot and the drawn width.
    private static let chips: [(title: LocalizedStringKey, color: Color?, width: CGFloat)] = [
        ("all", nil, 44), ("fresh", DirectionColor.recovery, 73), ("recovering", DirectionColor.sleep, 108), ("loaded", DirectionColor.strain, 85),
    ]

    private let data: DirectionMuscleData
    private let metrics = DirectionCoverMetrics.self
    @State private var segment = Self.initialSegment
    @State private var chip = 0
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    init(data: DirectionMuscleData) { self.data = data }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                DirectionCoverHeader("muscle_groups", more: true) { dismiss() }
                DirectionSegmentedSwitch(Self.segments, selection: $segment)
                    .padding(.horizontal, DirectionSpacing.controlPadding).padding(.top, metrics.filterTop)
                HStack(spacing: metrics.bodyGap) {
                    DirectionBodyFigure(.front).accessibilityLabel(Text("body_front", tableName: "Direction"))
                    DirectionBodyFigure(.back).accessibilityLabel(Text("body_back", tableName: "Direction"))
                }
                .frame(maxWidth: 2 * metrics.bodyWidth + metrics.bodyGap, maxHeight: metrics.bodyHeight)
                .padding(.horizontal, DirectionSpacing.controlPadding).padding(.top, metrics.bodyTop)
                chips
                pager
                listHeader
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(data.rows.indices, id: \.self) { index in row(data.rows[index]) }
                    }.frame(minHeight: metrics.muscleListHeight, alignment: .top)
                }.padding(.horizontal, DirectionSpacing.cardPadding)
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(.container, edges: .bottom)
        .directionCoverSurface()
    }

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: metrics.filterGap) {
                ForEach(Self.chips.indices, id: \.self) { index in
                    let item = Self.chips[index]
                    DirectionFilterChip(item.title, selected: chip == index, width: item.width, dot: item.color) { chip = index }
                }
            }.padding(.horizontal, DirectionSpacing.controlPadding)
        }.scrollIndicators(.hidden).padding(.top, metrics.chipsTop)
    }

    private var pager: some View {
        HStack(spacing: 0) {
            icon(.left, label: "previous_day")
            Button {} label: {
                Text(String(DirectionDetailFormat.text("today_month_day", DirectionDetailFormat.monthDay(data.day, locale: locale))))
                    .directionText(.bodyMMedium)
                    .frame(maxWidth: .infinity, minHeight: metrics.chipHeight)
                    .background(DirectionColor.pure, in: Capsule())
                    .frame(minHeight: DirectionHeight.hitArea).contentShape(Rectangle())
            }.buttonStyle(.plain)
            icon(.calendar, label: "calendar")
            icon(.right, label: "next_day").foregroundStyle(DirectionColor.inactive)
        }.padding(.leading, metrics.pagerLeading).padding(.trailing, metrics.pagerTrailing)
    }

    private var listHeader: some View {
        HStack {
            Text("all_muscles", tableName: "Direction").directionText(.cardTitle).accessibilityAddTraits(.isHeader)
            Spacer()
            icon(.sort, label: "sort_muscles")
        }.padding(.leading, DirectionSpacing.titlePadding).padding(.trailing, DirectionSpacing.cardGap)
            .padding(.bottom, -DirectionCoverMetrics.selectedStroke)
    }

    private func icon(_ icon: DirectionIcon, label: LocalizedStringKey) -> some View {
        Button {} label: {
            DirectionIconView(icon, size: DirectionControlMetrics.circleIcon)
                .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(Text(label, tableName: "Direction"))
    }

    private func subtitle(_ row: DirectionMuscleRow) -> String {
        String.localizedStringWithFormat(String(localized: row.format, table: "Direction"), row.sets, data.comparisonDays,
                                         String(localized: row.state, table: "Direction"))
    }

    private func row(_ row: DirectionMuscleRow) -> some View {
        let subtitle = subtitle(row)
        return HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            HStack(spacing: metrics.muscleTextInset - DirectionDetailMetrics.cardInset - DirectionControlMetrics.dot) {
                DirectionStateDot(row.tint, alignedTo: .caption)
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                    Text(row.title, tableName: "Direction").directionText(.bodyLMedium)
                    Text(String(subtitle)).directionText(.caption)
                }
            }
            Spacer(minLength: 0)
            DirectionRulerGauge(row.title, value: subtitle, fraction: row.length / metrics.muscleGauge, tint: row.tint, indicator: .fill)
                .frame(width: metrics.muscleGauge).accessibilityHidden(true)
        }
        .padding(.horizontal, DirectionDetailMetrics.cardInset)
        .frame(minHeight: DirectionHeight.listRowTwoLines)
        .overlay(alignment: .bottom) {
            DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                .padding(.leading, metrics.muscleTextInset).padding(.trailing, DirectionDetailMetrics.cardInset)
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    DirectionMuscleGroups(data: DirectionDeviceFixtures.device.muscleData).directionPresented()
}
#endif
