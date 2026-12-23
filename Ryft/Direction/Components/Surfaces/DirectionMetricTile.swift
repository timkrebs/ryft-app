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
    private let title: Text
    private let icon: DirectionIcon
    private let value: String
    private let unit: String
    private let delta: String
    private let state: DirectionMetricState?
    private let stateLabel: LocalizedStringKey?
    private let numericValue: Double?

    init(_ title: LocalizedStringKey, icon: DirectionIcon, value: String, unit: String, delta: String, state: DirectionMetricState?,
         stateLabel: LocalizedStringKey? = nil, numericValue: Double? = nil) {
        self.init(text: Text(title, tableName: "Direction"), icon: icon, value: value, unit: unit, delta: delta, state: state,
                  stateLabel: stateLabel, numericValue: numericValue)
    }

    init(text: Text, icon: DirectionIcon, value: String, unit: String, delta: String = "", state: DirectionMetricState? = nil,
         stateLabel: LocalizedStringKey? = nil, numericValue: Double? = nil) {
        title = text
        self.icon = icon
        self.value = value
        self.unit = unit
        self.delta = delta
        self.state = state
        self.numericValue = numericValue
        self.stateLabel = stateLabel ?? state?.label
    }

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.metricLineGap) {
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    DirectionIconView(icon, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                    title.directionText(.labelStrong)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        measurement.fixedSize()
                        if !delta.isEmpty {
                            Spacer(minLength: DirectionSurfaceMetrics.unitGap)
                            change.fixedSize()
                        }
                    }
                    VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                        measurement
                        if !delta.isEmpty { change }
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
            DirectionMeasurementText(value: value == "—" ? nil : value, numericValue: numericValue).directionText(.headline)
            if !unit.isEmpty { Text(String(unit)).directionText(.small).foregroundStyle(DirectionColor.muted) }
        }
    }

    private var change: some View {
        HStack(spacing: DirectionControlMetrics.dotGap) {
            if let state { DirectionStateDot(state.color.color, alignedTo: .smallMedium) }
            Text(String(delta)).directionText(.smallMedium).foregroundStyle(state == nil ? DirectionColor.muted : DirectionColor.carbon)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(stateLabel.map { Text($0, tableName: "Direction") } ?? Text(String()))
    }
}

#if DEBUG
#Preview {
    VStack {
        ForEach(DirectionMetricState.allCases, id: \.self) { state in
            DirectionSurfaceSample.metric(state)
        }
    }
    .directionPresented()
}
#endif
