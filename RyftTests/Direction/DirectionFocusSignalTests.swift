import Testing
@testable import Ryft

@MainActor
struct DirectionFocusSignalTests {
    private typealias Pose = DirectionFocusSignal.Pose

    @Test func symbolPeriodsAreIndependentOfRingRotation() {
        let periods: [(DirectionFocusMetric, Double)] = [(.hrv, 2), (.rhr, 1.5), (.sleep, 6), (.spo2, 3)]
        for (metric, period) in periods {
            let start = Pose(metric: metric, seconds: 0.61)
            let next = Pose(metric: metric, seconds: 0.61 + period)
            #expect(abs(start.phase - next.phase) < 1e-12)
            #expect(abs(start.scale - next.scale) < 1e-12)
            #expect(abs(start.ring(7).rx - next.ring(7).rx) < 1e-12)
            #expect(Pose(metric: metric, seconds: period / 2).phase == 0.5)
        }
    }

    @Test func wholeSignalRepeatsAtSixSeconds() {
        #expect(Pose.ringCount == 15)
        for metric in DirectionFocusMetric.allCases {
            let start = Pose(metric: metric, seconds: 0)
            let end = Pose(metric: metric, seconds: 6)
            #expect(start.phase == end.phase)
            #expect(start.scale == end.scale)
            for index in 0..<Pose.ringCount {
                #expect(start.ring(index) == end.ring(index))
            }
        }
    }

    @Test func referencePoseMatchesExportedSymbolsAndRings() {
        // SVG samples at 610 ms, rounded to the precision of the exported attributes.
        let samples: [(DirectionFocusMetric, Double, Double, Double, Double)] = [
            (.hrv, 1.07975347, 29.8957, 28.5964, 0.95864),
            (.rhr, 1.09663535, 28.1794, 27.1511, 0.41665),
            (.sleep, 0.97683012, 29.8999, 28.5999, 0.95998),
            (.spo2, 0.95692062, 28.5759, 27.4849, 0.54185)
        ]
        for (metric, scale, rx, ry, opacity) in samples {
            let pose = Pose(metric: metric, seconds: 0.61)
            let inner = pose.ring(0)
            #expect(abs(pose.scale - scale) < 1e-8)
            #expect(abs(inner.rx - rx) < 0.00005)
            #expect(abs(inner.ry - ry) < 0.00005)
            #expect(abs(inner.opacity - opacity) < 0.000005)
            #expect(abs(pose.ring(14).angle + 24.1741) < 0.00005)
        }
    }

    @Test func heartReboundsBetweenTwoUnequalBeats() {
        let first = Pose(metric: .rhr, seconds: 0.23 * 1.5)
        let rebound = Pose(metric: .rhr, seconds: 0.32 * 1.5)
        let second = Pose(metric: .rhr, seconds: 0.405 * 1.5)
        #expect(first.scale > second.scale)
        #expect(second.scale > 1)
        #expect(rebound.scale > 0.97 && rebound.scale < 1.01)
    }
}
