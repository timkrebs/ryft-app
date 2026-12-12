#if DEBUG
import SwiftUI

@MainActor
enum DirectionInstrumentSample {
    static var ruler: some View {
        DirectionRulerGauge("strain", value: 52.formatted(.percent.scale(1)), fraction: 171 / 329,
                            band: (148 / 329)...(237 / 329), tint: DirectionColor.strain)
    }

    static var score: some View {
        DirectionScoreRing("recovery", score: 82, fraction: 0.82, tint: DirectionColor.recovery)
    }

    static var load: some View {
        // The labels and geometric spans are independent inputs in the master (131:881) and cardio detail (133:988).
        DirectionLoadDial("training_load", value: 17.formatted(), position: 0.55, domain: 0...1, optimal: 0.45...0.72)
    }

    static var trend: some View {
        // 116:1394 gives the visible 124 × 30 HRV curve. The master exports its curve as an external SVG.
        let ordinates = [26.0, 19.1, 23.2, 15, 19.1, 10.9, 13.6, 8.1, 10.9, 4]
        let value = Measurement(value: 68, unit: UnitDuration.milliseconds)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.served(digits: 0)))
        return DirectionTrend("heart_rate_variability", samples: ordinates.map { -$0 }, value: value, tint: DirectionColor.recovery)
    }

    static func bars(activeCount: Int) -> some View {
        let heights = [9, 12, 11, 15, 18, 14, 21, 27, 20, 15, 17]
        let fractions = heights.map { CGFloat($0) / DirectionInstrumentMetrics.barsSize.height }
        return DirectionBars("sleep", fractions: fractions, activeCount: activeCount, tint: DirectionColor.sleep)
    }

    static var weekDay: some View {
        // Noon UTC, Saturday 12 December 2026.
        DirectionWeekDay(date: Date(timeIntervalSince1970: 1_797_076_800), state: "activity", tint: DirectionColor.recovery)
            .environment(\.timeZone, .gmt)
    }
}

#Preview {
    DirectionComponentSpecimen.ruler.preview
}
#endif
