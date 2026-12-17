import SwiftUI

private struct DirectionRowTrack: View {
    let fraction: CGFloat
    let tint: Color
    let height: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let track = Capsule(style: .circular)
            track.fill(DirectionColor.cloud)
                .overlay(alignment: .leading) {
                    track.fill(tint).frame(width: proxy.size.width * min(1, max(0, fraction)))
                        .directionValueAnimation(fraction)
                }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

struct DirectionStageRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption) private var percentWidth = DirectionSurfaceMetrics.stagePercentWidth
    private let title: LocalizedStringKey
    private let trackDrop: CGFloat
    private let trailingPercentColumn: CGFloat?
    private let percentOutset: CGFloat
    private let duration: String
    private let percentage: String
    private let minutes: Int?
    private let percent: Int?
    private let fraction: CGFloat
    private let tint: Color

    init(_ title: LocalizedStringKey, duration: String, percentage: String, fraction: CGFloat, tint: Color,
         trackDrop: CGFloat = 0, trailingPercentColumn: CGFloat? = nil, percentOutset: CGFloat = 0,
         minutes: Int? = nil, percent: Int? = nil) {
        self.trackDrop = trackDrop
        self.trailingPercentColumn = trailingPercentColumn
        self.percentOutset = percentOutset
        self.title = title
        self.duration = duration
        self.percentage = percentage
        self.minutes = minutes
        self.percent = percent
        self.fraction = fraction
        self.tint = tint
    }

    var body: some View {
        let track = DirectionRowTrack(fraction: fraction, tint: tint, height: DirectionSurfaceMetrics.stageTrackHeight)
        VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
            if typeSize.isAccessibilitySize {
                label
                track
                values
            } else {
                HStack(spacing: 0) {
                    label.frame(minWidth: DirectionSurfaceMetrics.stageLabelColumn, alignment: .leading)
                    track.offset(y: trackDrop)
                    values.frame(minWidth: DirectionSurfaceMetrics.stageValuesColumn, alignment: .trailing)
                }
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .frame(minHeight: DirectionSurfaceMetrics.barRowHeight)
        .accessibilityElement(children: .combine)
    }

    private var label: some View {
        HStack(spacing: DirectionSurfaceMetrics.iconGap) {
            Circle().fill(tint).frame(width: DirectionSurfaceMetrics.stageDot, height: DirectionSurfaceMetrics.stageDot)
                .accessibilityHidden(true)
            Text(title, tableName: "Direction").directionText(.caption)
        }
    }

    private var values: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(String(duration)).directionText(.captionMedium).directionNumericTransition(minutes.map(Double.init))
                .frame(minWidth: typeSize.isAccessibilitySize ? nil : DirectionSurfaceMetrics.stageDurationColumn,
                       alignment: trailingPercentColumn == nil ? .leading : .trailing)
            let percent = DirectionMeasurementText(value: percentage == "—" ? nil : percentage, numericValue: self.percent.map(Double.init)).directionText(.caption).foregroundStyle(DirectionColor.muted)
            if typeSize.isAccessibilitySize || trailingPercentColumn != nil {
                percent.fixedSize()
                    .offset(x: typeSize.isAccessibilitySize ? 0 : percentOutset)
                    .frame(minWidth: typeSize.isAccessibilitySize ? DirectionSurfaceMetrics.stagePercentColumn : trailingPercentColumn, alignment: .trailing)
            } else {
                // Reserve the master's slot. Wider localized runs can grow beyond it.
                percent.fixedSize().hidden()
                    .padding(.trailing, -DirectionSurfaceMetrics.stagePercentFit)
                    .frame(minWidth: percentWidth)
                    .overlay(alignment: .leading) {
                        percent.lineLimit(1).allowsTightening(true)
                            .minimumScaleFactor(percentWidth / (percentWidth + DirectionSurfaceMetrics.stagePercentFit))
                    }
            }
        }
    }
}

struct DirectionMacroRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    private let title: LocalizedStringKey
    private let amount: String?
    private let amountMinWidth: CGFloat
    private let fraction: CGFloat
    private let tint: Color

    init(_ title: LocalizedStringKey, amount: String?, fraction: CGFloat, tint: Color, amountMinWidth: CGFloat = 0) {
        self.title = title
        self.amount = amount
        self.amountMinWidth = amountMinWidth
        self.fraction = fraction
        self.tint = tint
    }

    var body: some View {
        let label = Text(title, tableName: "Direction").directionText(.caption)
        let value = DirectionMeasurementText(value: amount, placeholder: DirectionDetailFormat.text("macro_grams", locale: locale, "—", "—"))
            .directionText(.small).foregroundStyle(DirectionColor.muted)
        let track = DirectionRowTrack(fraction: fraction, tint: tint, height: DirectionSurfaceMetrics.macroTrackHeight)
        VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
            if typeSize.isAccessibilitySize {
                label
                track
                value
            } else {
                HStack(spacing: 0) {
                    label.frame(minWidth: DirectionSurfaceMetrics.macroLabelColumn, alignment: .leading)
                    track
                    value.frame(minWidth: amountMinWidth, alignment: .leading)
                        .frame(minWidth: DirectionSurfaceMetrics.macroValueColumn, alignment: .trailing)
                }
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .frame(minHeight: DirectionSurfaceMetrics.barRowHeight)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    VStack {
        DirectionComponentSpecimen.stageRow.preview
        DirectionComponentSpecimen.macroRow.preview
    }
}
#endif
