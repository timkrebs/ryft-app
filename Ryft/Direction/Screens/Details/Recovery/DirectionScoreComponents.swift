import SwiftUI

struct DirectionScoreHeader: View {
    let date: String
    let status: DirectionScoreStatus?
    @Environment(\.locale) private var locale

    var body: some View {
        let title = Text(String(date)).directionText(.bodyMStrong)
        ViewThatFits(in: .horizontal) {
            HStack { title.fixedSize(); Spacer(); badge.fixedSize() }
            VStack(alignment: .leading) { title; badge }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var badge: some View {
        if let status {
            Text(String(DirectionDetailFormat.text(status.key, locale: locale))).directionText(.smallStrong)
                .foregroundStyle(DirectionColor.scoreBadgeInk)
                .padding(.horizontal, DirectionSurfaceMetrics.iconGap)
                .padding(.vertical, DirectionSurfaceMetrics.unitGap)
                .background(status.tint, in: Capsule())
        }
    }
}

struct DirectionScoreRow: View {
    let icon: DirectionIcon
    let title: String
    let note: String?
    let value: String?
    var series: [Double?] = []
    var link = false
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        HStack(spacing: DirectionSpacing.cardGap) {
            DirectionIconView(icon, size: DirectionSurfaceMetrics.settingsIcon)
                .frame(width: DirectionSurfaceMetrics.settingsTile, height: DirectionSurfaceMetrics.settingsTile)
                .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileSmall))
                .accessibilityHidden(true)
            let row = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap))
                : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.iconGap))
            row {
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                    Text(String(title)).directionText(.bodyMStrong)
                    if let note { Text(String(note)).directionText(.caption).foregroundStyle(DirectionColor.muted) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if type <= .large, series.contains(where: { $0 != nil }) {
                    spark.frame(width: 50, height: 24).accessibilityHidden(true)
                }
                if let value {
                    Text(String(value)).directionText(.bodyMStrong).monospacedDigit().layoutPriority(1)
                }
            }
            if link {
                DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).foregroundStyle(DirectionColor.chevron).accessibilityHidden(true)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.vertical, DirectionSurfaceMetrics.iconGap)
        .frame(maxWidth: .infinity, minHeight: 57, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var spark: some View {
        let points = Self.sparkPoints(series)
        return Canvas { context, size in
            var previous: CGPoint?
            for point in points {
                guard let point else { previous = nil; continue }
                let here = CGPoint(x: 2 + point.x * (size.width - 4), y: 2 + point.y * (size.height - 4))
                if let previous {
                    var path = Path()
                    path.move(to: previous)
                    path.addLine(to: here)
                    context.stroke(path, with: .color(DirectionColor.recovery), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                }
                context.fill(Path(ellipseIn: CGRect(x: here.x - 1.5, y: here.y - 1.5, width: 3, height: 3)), with: .color(DirectionColor.recovery))
                previous = here
            }
        }
    }

    static func sparkPoints(_ values: [Double?]) -> [CGPoint?] {
        let served = values.compactMap { $0 }.filter(\.isFinite)
        guard let low = served.min(), let high = served.max() else { return [] }
        return values.enumerated().map { index, value in
            guard let value, value.isFinite else { return nil }
            let x = values.count > 1 ? Double(index) / Double(values.count - 1) : 0.5
            return CGPoint(x: x, y: high > low ? (high - value) / (high - low) : 0.5)
        }
    }
}

#if DEBUG
#Preview("Recovery • readings") {
    VStack {
        DirectionScoreHeader(date: "Today", status: .high).padding().background(DirectionColor.scoreSurface).foregroundStyle(DirectionColor.pure)
        DirectionScoreRow(icon: .pulse, title: "HRV", note: "SDNN", value: "68 ms", series: [60, 55, nil, 63, 68], link: true)
    }.directionPresented()
}
#endif
