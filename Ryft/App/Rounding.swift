import Foundation

enum Rounding {
    /// Platform display rule: halves round away from zero (API.md:2981, SCORING.md:551).
    static let rule: FloatingPointRoundingRule = .toNearestOrAwayFromZero
}

extension Double {
    func servedRounded(toPlaces places: Int = 0) -> Double {
        guard places != 0 else { return rounded(Rounding.rule) }
        let scale = pow(10.0, Double(places))
        let scaled = self * scale
        guard scale > 0, scaled.isFinite else { return self }

        // Scaling can put an exact decimal tie just below the half (e.g. 1.005 × 100).
        let half = scaled.rounded(.towardZero) + (self < 0 ? -0.5 : 0.5)
        let value = half / scale == self ? half : scaled
        return value.rounded(Rounding.rule) / scale
    }
}

extension FloatingPointFormatStyle where Value == Double {
    func served(digits: Int) -> Self {
        servedPrecision(.fractionLength(digits))
    }

    func servedPrecision(_ precision: NumberFormatStyleConfiguration.Precision) -> Self {
        rounded(rule: Rounding.rule).precision(precision)
    }
}
