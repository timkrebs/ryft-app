import Foundation
import Testing
@testable import Ryft

struct RoundingRuleTests {
    private let english = Locale(identifier: "en_US")

    @Test("F-01 HRV ties agree in the metric and Today's VoiceOver")
    func hrvTie() {
        let tiles = TodayTilesContent(recovery: nil, recoveryCaption: nil, hrvWeek: [49, 52.5], sleepMinutes: nil,
                                      caption: nil, sleepWeek: TodaySleepWeek(nights: []), strain: nil, isEarlierDay: false)
        #expect(MetricSpec.hrv.text(52.5, locale: english) == "53 ms")
        #expect(tiles.hrvSentence(locale: english)?.hasPrefix("HRV 53\u{00A0}milliseconds") == true)
    }

    @Test("F-01 workout heart rate agrees in the tile, chart head and list row")
    func workoutHeartRateTie() throws {
        for (average, shown) in [(148.5, "149"), (156.5, "157")] {
            let start = Date(timeIntervalSince1970: 1_792_400_000)
            let workout = Workout(id: UUID(), activity: "strength", start: start, end: start.addingTimeInterval(30 * 60),
                                  avgHr: average, maxHr: 175, energyKcal: nil, distanceM: nil, source: "Watch", strain: nil)
            let detail = WorkoutDetail(workout: workout, hr: [HRPoint(t: start, bpm: 130), HRPoint(t: workout.end, bpm: 175)])
            let board = WorkoutBoard(workout: workout, detail: detail, isLoading: false)
            let tile = try #require(board.stats(locale: english).first { $0.id == "averageHR" })
            let row = StrainRows.workout(workout, session: nil, locale: english)
            #expect(tile.value == shown)
            #expect(board.averageText(locale: english) == "avg \(shown)\u{00A0}bpm")
            #expect(row.meta?.hasSuffix("\(shown)\u{00A0}bpm") == true)
        }
    }

    @Test("F-01 heart rate recovery rounds 18.5 to 19")
    func heartRateRecoveryTie() {
        let score = DailyScore(day: "2026-12-01", hrrBpm: 18.5)
        #expect(FitnessCardio(score, locale: english)?.hrr?.value == "19")
    }

    @Test("F-01 the signed HRV delta and its percentage agree in both directions")
    @MainActor
    func signedDeltaTies() {
        let positive = MetricDelta(current: 102.5, reference: 100)
        let negative = MetricDelta(current: 97.5, reference: 100)
        #expect(DeltaLabel.text(positive, spec: .hrv, locale: english) == "▲\u{00A0}+3\u{00A0}ms · +3\u{00A0}%")
        #expect(DeltaLabel.text(negative, spec: .hrv, locale: english) == "▼\u{00A0}−3\u{00A0}ms · −3\u{00A0}%")
    }

    @Test("F-01 and F-33 Insights shows an average recovery of 80.5 as 81 percent")
    func recoveryAverageTie() {
        #expect(TrendCardContent.valueParts(.recovery, 80.5, locale: english).number == "81")
        #expect(TrendCardContent.valueText(.recovery, 80.5, locale: english) == "81\u{00A0}%")
    }

    @Test("F-01 shared formatters round ties away from zero and keep the decimal separator")
    func sharedFormatters() {
        #expect(Fmt.integer(0.5, locale: english) == "1")
        #expect(Fmt.integer(-0.5, locale: english) == "-1")
        #expect(Fmt.integer(2.5, locale: english) == "3")
        #expect(Fmt.integer(-2.5, locale: english) == "-3")
        #expect(Fmt.decimal(0.25, digits: 1, locale: english) == "0.3")
        #expect(Fmt.strain(12.25, locale: english) == "12.3")
        #expect(Fmt.strain(12.25, locale: Locale(identifier: "de_DE")) == "12,3")
    }

    @Test("F-01 scaling preserves decimal ties")
    func decimalScaling() {
        #expect(0.15.servedRounded(toPlaces: 1) == 0.2)
        #expect(1.005.servedRounded(toPlaces: 2) == 1.01)
        #expect((-1.005).servedRounded(toPlaces: 2) == -1.01)
        #expect(1.0049.servedRounded(toPlaces: 2) == 1.0)
    }
}
