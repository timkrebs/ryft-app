import SwiftUI

struct DirectionRecoveryDriver {
    enum Metric: String {
        case hrv, rhr
        case sleep = "sleep_performance"
        case strain = "strain_previous_day"

        var title: LocalizedStringKey {
            switch self {
            case .hrv: "hrv"
            case .rhr: "resting_hr"
            case .sleep: "sleep_need_covered"
            case .strain: "strain_yesterday"
            }
        }

        var tint: Color {
            switch self {
            case .hrv, .rhr: DirectionColor.recovery
            case .sleep: DirectionColor.sleep
            case .strain: DirectionColor.strain
            }
        }

        func measurement(_ value: Double, locale: Locale, includesUnit: Bool = true) -> String {
            if self == .strain { return DirectionDetailFormat.decimal(value, locale: locale) }
            let digits = value.formatted(.number.served(digits: 0).locale(locale))
            guard includesUnit else { return digits }
            switch self {
            case .hrv: return digits + " " + UnitDuration.milliseconds.symbol
            case .rhr: return digits + " " + String(localized: "unit_bpm", table: "Direction", locale: locale)
            // The served rule (API.md: halves away from zero), spelled without the app's `servedRounded` (isolation rule).
            case .sleep: return DirectionDetailFormat.percent(Int(value.rounded(.toNearestOrAwayFromZero)), locale: locale)
            case .strain: return digits
            }
        }
    }

    let metric: Metric
    let value: Double
    let range: DirectionUsualRange?
    let hrvMetric: String?

    init(metric: Metric, value: Double, range: DirectionUsualRange?, hrvMetric: String? = nil) {
        self.metric = metric
        self.value = value
        self.range = range
        self.hrvMetric = hrvMetric
    }
}

struct DirectionRecoveryDriverRow: View {
    let driver: DirectionRecoveryDriver
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let title = Text(driver.metric.title, tableName: "Direction")
        let value = driver.metric.measurement(driver.value, locale: locale)
        let displayed = [value, driver.hrvMetric].compactMap { $0 }.joined(separator: " ")
        let ruler = DirectionUsualRangeRuler(value: driver.value, range: driver.range, tint: driver.metric.tint)
        let layout = typeSize > .large ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap))
            : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.unitGap))
        layout {
            title.directionText(.labelMedium)
                .frame(maxWidth: .infinity, alignment: .leading)
            if driver.range != nil { ruler }
            VStack(alignment: typeSize > .large ? .leading : .trailing, spacing: DirectionSurfaceMetrics.lineGap) {
                Text(String(displayed)).directionText(.labelStrong)
                if driver.range == nil {
                    Text("recovery_not_enough_data", tableName: "Direction").directionText(.caption)
                        .foregroundStyle(DirectionColor.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: typeSize > .large ? .leading : .trailing)
        }
        .frame(minHeight: DirectionDetailMetrics.baselineRow)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(Text(String(spokenValue(displayed))))
    }

    private func spokenValue(_ value: String) -> String {
        guard let range = driver.range else {
            let missing = DirectionUnwiredNotice.localized("recovery_not_enough_data", locale: locale)
            return [value, missing].joined(separator: ", ")
        }
        let low = driver.metric.measurement(range.bounds.lowerBound, locale: locale, includesUnit: false)
        let high = driver.metric.measurement(range.bounds.upperBound, locale: locale)
        let position = DirectionUnwiredNotice.localized(range.position.spoken, locale: locale)
        let format = DirectionUnwiredNotice.localized("usual_range_bounds", locale: locale)
        return [value, position, String(format: format, locale: locale, low, high)].joined(separator: ", ")
    }
}
