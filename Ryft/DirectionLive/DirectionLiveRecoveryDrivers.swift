import Foundation

/// D437. A day detail can arrive separately from the weekly scores. Only use an explanation
/// consistent with the displayed measurement. A bad comparison must not hide a valid reading.
extension DayDriver {
    func recoveryRow(today: DirectionTodayData, pulse: Double?, sleep: Int?, priorStrain: Double?) -> DirectionRecoveryDriver? {
        guard let kind = DirectionRecoveryDriver.Metric(rawValue: metric), validReading(value) else { return nil }
        switch kind {
        case .hrv:
            guard unit == "ms", today.hrvMetric != nil, let hrv = today.hrv, value == Double(hrv) else { return nil }
        case .rhr:
            guard unit == "bpm", value == pulse?.servedRounded() else { return nil }
        case .sleep:
            guard unit == "percent", let sleep, value == Double(sleep) else { return nil }
        case .strain:
            guard unit == "strain" else { return nil }
            // A detail response can be the only source of yesterday's strain on a cold launch.
            if let priorStrain, value != priorStrain.servedRounded(toPlaces: 1) { return nil }
        }
        return DirectionRecoveryDriver(metric: kind, value: value, range: verifiedRange,
                                       hrvMetric: kind == .hrv ? today.hrvMetric : nil)
    }

    func confirmsStableRespiration(_ rate: Double?) -> Bool {
        metric == "resp_rate" && unit == "per_min" && value == rate?.servedRounded(toPlaces: 1)
            && validReading(value) && verifiedRange?.position == .within
    }

    private func validReading(_ reading: Double) -> Bool {
        switch metric {
        case "hrv", "rhr": reading > 0 && Int(exactly: reading) != nil
        case "sleep_performance": (0...100).contains(reading) && Int(exactly: reading) != nil
        case "strain_previous_day": (0...21).contains(reading) && reading == reading.servedRounded(toPlaces: 1)
        case "resp_rate": reading > 0 && reading <= 100 && reading == reading.servedRounded(toPlaces: 1)
        default: false
        }
    }

    private var verifiedRange: DirectionUsualRange? {
        guard let usual, (14...30).contains(usual.days), validReading(usual.low), validReading(usual.high),
              usual.low <= usual.high, let position else { return nil }
        let bounds = usual.low...usual.high
        let expected: DriverPosition = value < usual.low ? .below : value > usual.high ? .above : .within
        guard position == expected, let placement = DirectionUsualRange.Position(rawValue: position.rawValue) else { return nil }
        return DirectionUsualRange(bounds: bounds, position: placement)
    }
}
