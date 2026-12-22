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
                DirectionCoverHeader("muscle_groups") { dismiss() }
                DirectionSegmentedSwitch(data.live ? ["train_muscle_sets", "muscle_freshness"] : Self.segments, selection: $segment)
                    .padding(.horizontal, DirectionSpacing.controlPadding).padding(.top, metrics.filterTop)
                HStack(spacing: metrics.bodyGap) {
                    DirectionStudioFigure(.front, colors: bodyColors).accessibilityLabel(Text("body_front", tableName: "Direction"))
                    DirectionStudioFigure(.back, colors: bodyColors).accessibilityLabel(Text("body_back", tableName: "Direction"))
                }
                .frame(maxWidth: 2 * metrics.bodyWidth + metrics.bodyGap, maxHeight: metrics.bodyHeight)
                .padding(.horizontal, DirectionSpacing.controlPadding).padding(.top, metrics.bodyTop)
                chips
                pager
                listHeader
                DirectionCard {
                    VStack(spacing: 0) {
                        if rows.isEmpty {
                            DirectionMeasurementText(value: nil).directionText(.bodyL)
                                .padding(DirectionSpacing.controlPadding)
                        }
                        ForEach(rows.indices, id: \.self) { index in row(rows[index]) }
                    }.frame(minHeight: metrics.muscleListHeight, alignment: .top)
                }.padding(.horizontal, DirectionSpacing.cardPadding)
            }
        }
        .scrollIndicators(.hidden)
        .ignoresSafeArea(.container, edges: .bottom)
        .directionCoverSurface()
    }

    private var rows: [DirectionMuscleRow] {
        data.live && chip > 0 ? data.rows.filter { $0.filter == chip } : data.rows
    }

    private var bodyColors: [String: Color]? {
        Self.overlayColors(data: data, chip: chip, segment: segment)
    }

    static func overlayColors(data: DirectionMuscleData, chip: Int, segment: Int) -> [String: Color]? {
        guard data.live else { return nil }
        let rows = chip == 0 ? data.rows : data.rows.filter { $0.filter == chip }
        let peak = max(1, data.rows.map(\.sets).max() ?? 0)
        let colors = rows.flatMap { row in
            let tint = segment == 0 ? DirectionColor.strain.opacity(Double(row.sets) / Double(peak)) : row.tint
            return row.regions.map { ($0, tint) }
        }
        return Dictionary(colors, uniquingKeysWith: { first, _ in first })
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
                Text(String(DirectionDetailFormat.text("today_month_day", locale: locale, DirectionDetailFormat.monthDay(data.day, locale: locale))))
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
            Text(data.live && chip > 0 ? Self.chips[chip].title : "all_muscles", tableName: "Direction")
                .directionText(.cardTitle).accessibilityAddTraits(.isHeader)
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
        DirectionDetailFormat.text(row.format, locale: locale, row.sets, data.comparisonDays,
                                   DirectionDetailFormat.text(row.state, locale: locale))
    }

    private func row(_ row: DirectionMuscleRow) -> some View {
        let subtitle = subtitle(row)
        let fraction: CGFloat
        if data.live, segment == 0 {
            fraction = CGFloat(row.sets) / CGFloat(max(1, data.rows.map(\.sets).max() ?? 0))
        } else {
            fraction = row.length / metrics.muscleGauge
        }
        let spoken = row.freshness.map { subtitle + ", " + DirectionDetailFormat.percent($0, locale: locale) } ?? subtitle
        let dotOpacity: Double = switch row.filter {
        case 1: 0.75
        case 2: 0.6
        default: 0.85
        }
        return HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            HStack(spacing: metrics.muscleTextInset - DirectionDetailMetrics.cardInset - metrics.muscleRowDot) {
                Circle().fill(row.tint.opacity(dotOpacity))
                    .frame(width: metrics.muscleRowDot, height: metrics.muscleRowDot)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                    Text(row.title, tableName: "Direction").directionText(.bodyLMedium)
                    Text(String(subtitle)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
            }
            Spacer(minLength: 0)
            DirectionRulerGauge(row.title, value: spoken, fraction: fraction, tint: row.tint, indicator: .fill)
                .frame(width: metrics.muscleGauge).accessibilityHidden(true)
        }
        .padding(.horizontal, DirectionDetailMetrics.cardInset)
        .frame(minHeight: DirectionHeight.listRowTwoLines)
        .overlay(alignment: .bottom) {
            DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                .padding(.leading, metrics.muscleTextInset).padding(.trailing, DirectionDetailMetrics.cardInset)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(String(row.freshness.map { DirectionDetailFormat.percent($0, locale: locale) } ?? "")))
    }
}

#if DEBUG
#Preview {
    DirectionMuscleGroups(data: DirectionDeviceFixtures.device.muscleData).directionPresented()
}
#endif
