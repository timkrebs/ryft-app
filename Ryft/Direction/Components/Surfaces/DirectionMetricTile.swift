#if DEBUG
import SwiftUI

enum DirectionMetricState: CaseIterable {
    case recovery, sleep, strain, stable

    var color: DirectionColorToken {
        switch self {
        case .recovery: .recovery
        case .sleep: .sleep
        case .strain: .strain
        case .stable: .muted
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .recovery: "recovery"
        case .sleep: "sleep"
        case .strain: "strain"
        case .stable: "stable"
        }
    }
}

struct DirectionMetricTile: View {
    private let title: LocalizedStringKey
    private let icon: DirectionIcon
    private let value: String
    private let unit: String
    private let delta: String
    private let state: DirectionMetricState

    init(_ title: LocalizedStringKey, icon: DirectionIcon, value: String, unit: String, delta: String, state: DirectionMetricState) {
        self.title = title
        self.icon = icon
        self.value = value
        self.unit = unit
        self.delta = delta
        self.state = state
    }

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.metricLineGap) {
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    DirectionIconView(icon, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                    Text(title, tableName: "Direction").directionText(.labelStrong)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                        measurement.fixedSize()
                        Spacer(minLength: 0)
                        change.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                        measurement
                        change
                    }
                }
            }
            .foregroundStyle(DirectionColor.carbon)
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .padding(.vertical, DirectionSurfaceMetrics.metricTop)
            .frame(minHeight: DirectionSurfaceMetrics.metricHeight, alignment: .top)
        }
        .accessibilityElement(children: .combine)
    }

    private var measurement: some View {
        HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
            Text(String(value)).directionText(.headline)
            Text(String(unit)).directionText(.small).foregroundStyle(DirectionColor.muted)
        }
    }

    private var change: some View {
        HStack(spacing: DirectionControlMetrics.dotGap) {
            Circle().fill(state.color.color)
                .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot)
                .accessibilityHidden(true)
            Text(String(delta)).directionText(.smallMedium).foregroundStyle(DirectionColor.carbon)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(state.label, tableName: "Direction"))
    }
}

#Preview {
    VStack {
        ForEach(DirectionMetricState.allCases, id: \.self) { state in
            DirectionSurfaceSample.metric(state)
        }
    }
    .directionPresented(typeface: .inter)
}
#endif
