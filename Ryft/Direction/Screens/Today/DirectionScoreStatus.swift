enum DirectionScoreStatus: Equatable {
    case low, moderate, high, below, inRange, above

    static func recovery(_ value: Int?, band: String?) -> Self? {
        // The localized band only authorizes showing a rating. Its wording varies by locale.
        guard band != nil, let value, (0...100).contains(value) else { return nil }
        switch DirectionRecoveryBand.from(score: value) {
        case .low: return .low
        case .moderate: return .moderate
        case .high: return .high
        }
    }

    static func strain(_ value: Double?, target: ClosedRange<Double>?) -> Self? {
        guard let value = validStrain(value), let target = validTarget(target) else { return nil }
        if value < target.lowerBound { return .below }
        if value > target.upperBound { return .above }
        return .inRange
    }

    static func validStrain(_ value: Double?) -> Double? {
        guard let value, value.isFinite, (0...21).contains(value) else { return nil }
        return value
    }

    static func validTarget(_ target: ClosedRange<Double>?) -> ClosedRange<Double>? {
        guard let target, validStrain(target.lowerBound) != nil, validStrain(target.upperBound) != nil,
              target.lowerBound < target.upperBound else { return nil }
        return target
    }
}
