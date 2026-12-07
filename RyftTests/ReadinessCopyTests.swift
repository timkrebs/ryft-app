import Foundation
import Testing
@testable import Ryft

@Suite("Readiness state and baselines")
struct ReadinessCopyTests {
    @Test func nightsToGoFromBaselineDays() {
        let s = DailyScore(day: "2026-10-18", state: .calibrating, baselineDays: 5, calibrating: true)
        #expect(s.nightsToGo == 2)
        // Never zero nights to go.
        #expect(DailyScore(day: "2026-10-18", baselineDays: 9, calibrating: true).nightsToGo == 1)
    }

    /// D4: `calibrating` also when the baseline is complete but there's no readiness.
    @Test func calibratingWithoutReadiness() {
        let s = DailyScore(day: "2026-10-18", readiness: nil, state: .calibrating, baselineDays: 30, calibrating: false,
                           computedAt: Date(timeIntervalSince1970: 1_792_300_000))
        #expect(s.resolvedState == .calibrating)
        #expect(DailyScore(day: "2026-10-18", baselineDays: 30).resolvedState == .calibrating)
    }

    @Test(arguments: [(90, ReadinessState.balanced), (67, .balanced), (66, .strained), (34, .strained), (33, .depleted)])
    func derivedStateWhenServerOmitsIt(readiness: Int, expected: ReadinessState) {
        #expect(DailyScore(day: "2026-10-18", readiness: readiness).resolvedState == expected)
    }

    @Test func serverStateWins() {
        #expect(DailyScore(day: "2026-10-18", readiness: 90, state: .strained).resolvedState == .strained)
    }
}
