#if DEBUG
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
                }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

struct DirectionStageRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private let title: LocalizedStringKey
    private let duration: String
    private let percentage: String
    private let fraction: CGFloat
    private let tint: Color

    init(_ title: LocalizedStringKey, duration: String, percentage: String, fraction: CGFloat, tint: Color) {
        self.title = title
        self.duration = duration
        self.percentage = percentage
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
                    track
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
            Text(String(duration)).directionText(.captionMedium)
            Text(String(percentage)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                .frame(minWidth: DirectionSurfaceMetrics.stagePercentColumn, alignment: .trailing)
        }
    }
}

struct DirectionMacroRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private let title: LocalizedStringKey
    private let amount: String
    private let fraction: CGFloat
    private let tint: Color

    init(_ title: LocalizedStringKey, amount: String, fraction: CGFloat, tint: Color) {
        self.title = title
        self.amount = amount
        self.fraction = fraction
        self.tint = tint
    }

    var body: some View {
        let label = Text(title, tableName: "Direction").directionText(.caption)
        let value = Text(String(amount)).directionText(.small).foregroundStyle(DirectionColor.muted)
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
                    value.frame(minWidth: DirectionSurfaceMetrics.macroValueColumn, alignment: .trailing)
                }
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .frame(minHeight: DirectionSurfaceMetrics.barRowHeight)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack {
        DirectionComponentSpecimen.stageRow.preview
        DirectionComponentSpecimen.macroRow.preview
    }
}
#endif
